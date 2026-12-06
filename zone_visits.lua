-- Passive, owner-scoped confirmed arrivals. Never grants quest/travel unlocks.
-- Two ready observations separated by >=1 second confirm a changed zone.
-- Login, reload, unknown identity and lost observations establish a new baseline.
local R=require('mog_rank')
local History=require('zone_history_store')
local Region=require('zone_history_data')
local M={}
local MAX=2147483647
local function int(v,a,b)return type(v)=='number' and v==v and v%1==0 and v>=a and v<=b end
local function id_key(v)return int(v,0,4294967295) and string.format('%d',v) or nil end
local function zone_ok(zone)
    return Region.classify(zone)==true
end
function M.reset()M.owner=nil;M.config=nil;M.zone=nil;M.candidate=nil;M.last_at=nil;M.loading_at=nil end
M.reset()
function M.ensure(c)
    local rank=R.ensure(c)
    local p=rank.zone_visits
    if type(p)~='table' or p.owner~=rank.owner then p={owner=rank.owner};rank.zone_visits=p end
    -- Versioned one-based mapping; original saved observations are retained.
    local ready,_,reason=History.ensure(p)
    if not ready then return {owner=rank.owner,zones={},regions={},arrivals=0,serial=0,recent={},history_error=reason} end
    for _,key in ipairs({'arrivals','serial'})do if not int(p[key],0,MAX)then p[key]=0 end end
    if type(p.recent)~='table'then p.recent={}end
    while #p.recent>12 do table.remove(p.recent)end
    return p
end
-- Read the same authenticated party identity used by fame.context, even during
-- loading. A missing/changed identity is not a zone transition.
function M.context(core,settings)
    local ok,ctx=pcall(function()
        local mem=core:GetMemoryManager();local player=mem:GetPlayer();local party=mem:GetParty()
        local name,id=party:GetMemberName(0),party:GetMemberServerId(0)
        if not settings or name~=settings.name or id~=settings.server_id or type(name)~='string' or name=='' or not int(id,1,4294967295)then return nil end
        local loading=player:GetIsZoning()
        if loading~=0 and loading~=1 then return nil end
        -- Keep the shared fame/settings owner convention; do not migrate saved
        -- ownership here. Canonical integer formatting is only for visit keys.
        local owner=tostring(id)..':'..name
        if loading==1 then return {owner=owner,loading=true}end
        if not int(player:GetMainJobLevel(),1,99)then return nil end
        local zone=party:GetMemberZone(0)
        if not zone_ok(zone)then return nil end
        return {owner=owner,zone=zone}
    end)
    return ok and ctx or nil
end
local function baseline(owner,c,zone,now)
    M.reset();M.owner=owner;M.config=c;M.zone=zone;M.last_at=now
end
-- Discovery is independent of arrival XP: observing the initial confirmed zone
-- must populate the atlas without fabricating a zoning event.
local function discover(c,zone)
    local p=M.ensure(c)
    local key=id_key(zone)
    local _,region=Region.classify(zone)
    local changed=p.zones[key]~=true
    if changed then p.zones[key]=true end
    if region then
        local rk=id_key(region)
        if p.regions[rk]~=true then p.regions[rk]=true;changed=true end
    end
    return changed
end
function M.observe(c,ctx,now)
    if not History.compatible(type(c)=='table' and type(c.mog_rank)=='table' and c.mog_rank.zone_visits)then M.reset();return false end
    local owner=R.ensure(c).owner
    if not int(now,0,4102444800) or type(owner)~='string' or owner=='' or not ctx or ctx.owner~=owner then M.reset();return false end
    if M.owner~=owner or M.config~=c then baseline(owner,c,nil,now)end
    if M.last_at and (now<M.last_at or now-M.last_at>120)then baseline(owner,c,nil,now)end
    M.last_at=now
    if ctx.loading==true then
        M.candidate=nil;M.loading_at=M.loading_at or now
        if now-M.loading_at>120 then M.zone=nil end
        return false
    end
    M.loading_at=nil
    if ctx.in_mog_house==true or not zone_ok(ctx.zone)then baseline(owner,c,nil,now);return false end
    if not M.zone then M.zone=ctx.zone;return discover(c,ctx.zone) end
    if M.zone==ctx.zone then M.candidate=nil;return discover(c,ctx.zone) end
    local pending=M.candidate
    if not pending or pending.zone~=ctx.zone then M.candidate={zone=ctx.zone,at=now};return false end
    if now-pending.at<1 then return false end
    local from=M.zone;M.zone=ctx.zone;M.candidate=nil
    local p=M.ensure(c);p.arrivals=math.min(MAX,p.arrivals+1);p.serial=math.min(MAX,p.serial+1)
    local key=id_key(ctx.zone);local _,region=Region.classify(ctx.zone)
    local new_zone=p.zones[key]~=true;p.zones[key]=true
    local new_region=region~=nil and p.regions[id_key(region)]~=true
    if region then p.regions[id_key(region)]=true end
    -- The central ledger is the sole XP authority. Repeat arrivals continue
    -- lifetime title progress after its daily cap. No generic travel payout.
    local event_id='zone:'..owner..':'..id_key(p.serial)..':'..id_key(now)..':'..id_key(from)..':'..id_key(ctx.zone)
    local paid,reason=require('activity_xp').award(c,'zoning',now,event_id)
    local receipt={owner=owner,serial=p.serial,from=from,zone=ctx.zone,region=region,at=now,xp=paid or 0,new_zone=new_zone,new_region=new_region,event_id=event_id,reason=reason}
    table.insert(p.recent,1,receipt);while #p.recent>12 do table.remove(p.recent)end
    require('travel_roles').arrival(c,receipt,now)
    return true,receipt
end
-- The observer itself is unchanged; diagnostics wrap its result only when enabled.
local observe=M.observe
local Trace=require('zone_visit_trace')
function M.observe(c,ctx,now)
 if not Trace.enabled(now)then return observe(c,ctx,now)end
 local owner=type(c)=='table' and type(c.mog_rank)=='table' and c.mog_rank.owner
 local previous=M.owner==owner and M.config==c and M.zone or nil
 local valid_owner=ctx and type(owner)=='string' and owner~='' and ctx.owner==owner
 if not Trace.bind(owner,valid_owner==true)then return observe(c,ctx,now)end
 local reason
 if not ctx then reason='context unavailable; baseline cleared'
 elseif not valid_owner then reason='owner unverified; baseline cleared'
 elseif ctx.loading then reason='loading; waiting'
 elseif ctx.in_mog_house or not zone_ok(ctx.zone)then reason='zone excluded; baseline cleared'
 elseif M.owner~=owner or M.config~=c or not previous or M.last_at and (now<M.last_at or now-M.last_at>120)then reason='silent baseline'
 elseif previous==ctx.zone then reason='same zone; no arrival'
 else reason='changed zone; waiting for stable second observation'end
 local changed,receipt=observe(c,ctx,now)
 if changed and receipt then reason='arrival recorded; unique='..tostring(receipt.new_zone)..'; XP='..tostring(receipt.xp)
 elseif changed then reason='discovery recorded; no arrival or XP'end
 Trace.record(now,{owner=valid_owner==true,ready=valid_owner==true and ctx.loading~=true,zone=ctx and ctx.zone,previous=previous,candidate=M.candidate and M.candidate.zone,reason=reason})
 return changed,receipt
end
M.ladders={
 arrivals={{1,'First Footsteps'},{10,'Road Wanderer'},{50,'Seasoned Traveler'},{100,'Long Road Walker'},{500,'Far Traveler'},{1000,'Vana\'diel Wayfarer'}},
 zones={{1,'Zone Visitor'},{5,'Curious Explorer'},{10,'Horizon Seeker'},{25,'World Explorer'},{50,'Atlas Adventurer'},{100,'Living Atlas'}},
 regions={{1,'Regional Visitor'},{3,'Regional Roamer'},{5,'Border Crosser'},{10,'Regional Explorer'},{15,'Continental Wayfarer'}}
}
function M.summary(c)
    local p=M.ensure(c);local counts=History.counts(p);counts.arrivals=p.arrivals
    local result={counts=counts,titles={},next={},recent=p.recent}
    for key,ladder in pairs(M.ladders)do
        for _,rung in ipairs(ladder)do
            if counts[key]>=rung[1]then result.titles[key]=rung[2]
            elseif not result.next[key]then result.next[key]={count=rung[1],title=rung[2]}end
        end
    end
    return result
end
return M
