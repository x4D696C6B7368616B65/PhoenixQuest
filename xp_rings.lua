-- Passive EXP-band ownership/charges and nearby recharge reminders.
local Data=require('xp_ring_data')
local I=require('inventory')
local Planner=require('planner')
local M={data=Data,by_id={},live={}}
for _,r in ipairs(Data.rings) do M.by_id[r.id]=r end
local function finite(n)return type(n)=='number' and n==n and math.abs(n)<1e12 end
local function integer(n,a,b)return finite(n) and n%1==0 and n>=a and n<=b end
local function call(f)local ok,v=pcall(f);if ok then return v end end
function M.ensure(c)
    if type(c.xp_rings)~='table' then c.xp_rings={} end
    local p=c.xp_rings
    if type(p.enabled)~='table' or type(p.enabled[1])~='boolean' then p.enabled={true} end
    if type(p.radius)~='table' or not integer(p.radius[1],10,100) then p.radius={50} end
    if type(p.snoozed)~='table' then p.snoozed={} end
    if p.last_service~=nil and not integer(p.last_service,0,9999999999) then p.last_service=nil end
    return p
end
function M.decode(extra,id)
    local ring=M.by_id[id]
    -- Standard enchanted-equipment layout: marker at byte 1, charges at byte 2.
    -- Empty/uninitialized or unsupported Extra data is unknown, never zero.
    if not ring or type(extra)~='string' or #extra<12 or extra:byte(1)~=1 then return nil end
    local charges=extra:byte(2)
    if not integer(charges,0,ring.max) then return nil end
    return charges
end
function M.statuses(counts)
    local out={}
    for _,ring in ipairs(Data.rings) do
        if counts and (counts[ring.id] or 0)>0 then
            local charges,instance,number=nil,nil,0
            for _,v in ipairs(counts._xp_instances or {}) do if v.id==ring.id then
                number=number+1
                local n=M.decode(v.extra,ring.id)
                if n~=nil and (charges==nil or n<charges) then charges=n;instance=v end
            end end
            local main=I.main(counts)
            out[#out+1]={ring=ring,charges=charges,missing=charges and (ring.max-charges) or nil,
                cost=charges and (ring.max-charges)*ring.cost or nil,full=charges==ring.max,
                main=instance and instance.bag==0 or not instance and main and (main[ring.id] or 0)>0 or false,
                location=I.location(counts,ring.id),copies=number}
        end
    end
    return out
end
function M.week(c,now)
    local p=M.ensure(c);local start,reset=Planner.window(Planner.ensure(c),'weekly',now)
    local used=p.last_service and p.last_service>=start and p.last_service<=now or false
    return {used=used,reset=reset,remaining=math.max(0,reset-now)}
end
function M.mark_service(c,now)M.ensure(c).last_service=now end
function M.snooze(c,id,now)if M.by_id[id] then M.ensure(c).snoozed[tostring(id)]=now+1800 end end
function M.reset_live()M.live={} end
function M.refresh(core,c,now)
    M.reset_live()
    local memory=call(function()return core:GetMemoryManager()end);if not memory then return end
    local player=call(function()return memory:GetPlayer()end)
    if not player or call(function()return player:GetIsZoning()end)~=0 then return end
    local level=call(function()return player:GetMainJobLevel()end)
    if not integer(level,1,99) then return end
    local party=call(function()return memory:GetParty()end)
    local zone=call(function()return party:GetMemberZone(0)end)
    local nation=call(function()return player:GetNation()end)
    if not integer(zone,1,1023) or not integer(nation,0,2) then return end
    local live={zone=zone,nation=nation,at=now,guards={}};M.live=live
    local candidates={}
    for _,g in ipairs(Data.guards)do if g.zone==zone and (g.nation==nation or g.nation==3) then candidates[#candidates+1]=g end end
    if #candidates==0 then return end
    local entities=call(function()return memory:GetEntity()end)
    local index=call(function()return party:GetMemberTargetIndex(0)end)
    if not entities or not integer(index,1,2047) then return end
    local function pos(i)
        local x=call(function()return entities:GetLocalPositionX(i)end)
        local y=call(function()return entities:GetLocalPositionY(i)end)
        local z=call(function()return entities:GetLocalPositionZ(i)end)
        if finite(x) and finite(y) and finite(z) then return {x,y,z} end
    end
    local self=pos(index);if not self then return end
    for _,g in ipairs(candidates) do
        if call(function()return entities:GetServerId(g.index)end)==g.id then
            local p=pos(g.index)
            if p then
                local d=math.sqrt((self[1]-p[1])^2+(self[2]-p[2])^2+(self[3]-p[3])^2)
                if d<=M.ensure(c).radius[1] then live.guards[#live.guards+1]={guard=g,distance=d} end
            end
        end
    end
    table.sort(live.guards,function(a,b)return a.distance<b.distance end)
end
function M.nearest(now)
    if not M.live.at or now<M.live.at or now-M.live.at>10 then return nil end
    return M.live.guards and M.live.guards[1]
end
function M.location(entry)
    local g=entry.guard;local zone=require('travel_routes_data').zone_names[g.zone] or ('Zone '..g.zone)
    return g.name..' | '..zone..' ('..g.grid..') | '..math.floor(entry.distance+0.5)..'y away'
end
-- The automatic reminder is for the last use only. Legacy mode settings
-- remain inert; manual charge inspection still shows all states.
function M.at_reminder_charge(status) return status.charges==1 end
function M.rows(c,counts,now)
    local p=M.ensure(c);local nearby=M.nearest(now);local rows={}
    if not p.enabled[1] or not nearby or M.week(c,now).used then return rows end
    for _,s in ipairs(M.statuses(counts))do
        local snooze=p.snoozed[tostring(s.ring.id)]
        if M.at_reminder_charge(s) and not (finite(snooze) and snooze>now) then
            rows[#rows+1]={id='xp_ring:'..s.ring.id,key=tostring(s.ring.id),kind='xp_ring',title=s.ring.name..' recharge',
                objective=s.charges..' / '..s.ring.max..' charges left | refill '..s.cost..' CP',
                location=M.location(nearby),hint=(s.main and 'Trade the ring to the guard.' or 'Move the ring to Inventory, then trade it.')..' Check this week\'s purchase/recharge allowance.',
                progress='Click for recharge details / snooze',automatic=true,auto_order=-100+#rows}
        end
    end
    return rows
end
return M
