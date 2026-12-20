-- Passive evidence. Live encounter state stays private until a credited defeat.
local R=require('mog_rank');local H=require('nm_hunts');local T=require('trophies');local S=require('mastery');local P=require('packet_event')
local Pops=require('nm_pops')
local M={};local u=S.u
function M.reset()M.owner=nil;M.zone=nil;M.encounters={};M.pool={};Pops.reset()end
M.reset()
local function ready(c,ctx)
    local owner=R.ensure(c).owner
    if not ctx or ctx.owner~=owner or not S.integer(ctx.zone,1,65535)then M.reset();return end
    local own=type(owner)=='string' and tonumber(owner:match('^(%d+):'));if not own then return end
    if owner~=M.owner or ctx.zone~=M.zone then M.reset();M.owner=owner;M.zone=ctx.zone end
    return own
end
local function packet(e,size,min)
    e=P.read(e);if not e or e.injected or e.blocked then return end
    local s=e.data
    if type(s)~='string' or #s<(min or size or 4) or #s>256 or size and #s~=size or e.size and e.size~=#s or e.data_modified and e.data_modified~=s then return end
    local h=u(s,0,2);if h%512~=e.id or math.floor(h/512)*4~=#s then return end
    return s
end
local function duplicate(c,s,now)
    local recent=H.ensure(c,now).recent;local digest=require('sha256')(s);local previous=recent[digest]
    if type(previous)=='number' and now-previous<600 then return true end
    local n=0;local oldest,oldtime
    for k,t in pairs(recent)do
        if type(t)~='number' or now-t>=600 then recent[k]=nil
        else n=n+1;if not oldtime or t<oldtime then oldest=k;oldtime=t end end
    end
    if n>=512 and oldest then recent[oldest]=nil end
    recent[digest]=now;return false
end
local function load_players(ctx,core)
    local players={}
    local ok=pcall(function()
        local party=core:GetMemoryManager():GetParty()
        for i=0,17 do local id=party:GetMemberServerId(i);if type(id)=='number' and id>0 then players[id]=true end end
    end)
    ctx.players=ok and players or {}
    ctx.read_players=nil
end
function M.allied(ctx,id,own)
    if id==own then return true end
    if type(id)~='number' or id<=0 then return false end
    if ctx.read_players then load_players(ctx,ctx.read_players) end
    return ctx.players and ctx.players[id]==true
end
local allied=M.allied
local function entity(id,index,ctx)
    -- Entity IDs encode zone and index on the supported server.
    if math.floor(id/4096)%4096~=ctx.zone or id%4096~=index then return end
    return H.data.entities[id]
end
local function bit(n,b)return math.floor(n/b)%2==1 end
function M.context(core,settings,lazy_players)
    local ctx=require('fame').context(core,settings);if not ctx then return end
    -- Entity bursts normally have no allied claim to verify. Defer the
    -- roster read within this event only, never reuse it on another packet.
    if lazy_players then ctx.read_players=core else load_players(ctx,core) end
    return ctx
end
function M.refresh(c,ctx,counts,now)
    now=now or os.time();if not ready(c,ctx)then return false end
    Pops.expire(ctx,now)
    local changed=T.scan(c,counts,now)
    for id,a in pairs(M.encounters)do
        if a.dead and not a.sampled and now>=a.dead+10 then
            if now-a.dead<=20 then H.sample(c,a.key,a.drops);changed=true end
            a.sampled=true
        end
        if now<a.at or now-a.at>900 then M.encounters[id]=nil end
    end
    for slot,p in pairs(M.pool)do if now<p.at or now-p.at>300 then M.pool[slot]=nil end end
    for token,p in pairs(H.ensure(c,now).receipts)do
        if now<p.at or now-p.at>60 then H.ensure(c,now).receipts[token]=nil
        elseif type(counts)=='table' and type(counts[p.item])=='number' and counts[p.item]>0 then
            if T.hunt_reward(c,p.item,now)then changed=true end
            H.ensure(c,now).receipts[token]=nil
        end
    end
    return changed
end
function M.outgoing(c,event,ctx,inv,now)
    now=now or os.time();if not ready(c,ctx)then return false end
    return Pops.outgoing(event,ctx,inv,now)
end
function M.charm_start(c,ctx,id,now)
    if not ready(c,ctx)then return end
    local a=M.encounters[id]
    if a and not a.dead and a.claim==0 and now>=a.at and now-a.at<=5 then a.charm_at=now;a.charm_result=nil end
end
function M.charm_result(c,ctx,id,now)
    if not ready(c,ctx)then return end
    local a=M.encounters[id]
    if a and not a.dead and a.charm_at and now>=a.charm_at and now-a.charm_at<=5 then a.charm_result=now end
end
function M.incoming(c,event,ctx,now)
    now=now or os.time();local own=ready(c,ctx);local e=P.read(event);if not own or not e then return false end
    if e.id==0x01E then return Pops.incoming(e,ctx,now)
    elseif e.id==0x00E then
        local s=packet(e,nil,48);if not s then return false end
        local id=u(s,4,4);local ref=entity(id,u(s,8,2),ctx);if not ref then return false end
        local mask=s:byte(11);local a=M.encounters[id]
        if bit(mask,32)then
            if a and a.dead then a.gone=true elseif a then M.encounters[id]=nil end
            return false
        end
        local hp=bit(mask,4) and s:byte(31) or nil
        if hp and hp>100 then return false end
        if a and a.dead and hp and hp>0 then
            if now<a.dead+10 or hp~=100 or not bit(mask,2)then return false end
            if u(s,44,4)~=0 and not a.gone and not Pops.candidate(id,u(s,44,4),now)then return false end
            a=nil
        end
        if hp and hp>0 and not a then a={key=ref.key,tier=ref.tier,at=now,drops={}};M.encounters[id]=a end
        if not a or a.dead then return false end
        a.at=now
        if bit(mask,2)then
            local owner=u(s,44,4);local previous=a.claim;a.claim=owner
            if owner==own and previous~=own and not a.pop then a.pop=Pops.attach(id,owner,now)end
            if previous==0 and allied(ctx,owner,own) and ref.field and not a.claimed then
                a.claimed=true;a.personal=owner==own;a.claim_at=now
            end
        end
        return false
    elseif e.id==0x029 then
        local s=packet(e,28);if not s then return false end
        local msg=u(s,24,2);if msg~=6 and msg~=20 then return false end
        local id=u(s,8,4);local ref=entity(id,u(s,22,2),ctx);local a=M.encounters[id]
        if not ref or not a or a.dead or now<a.at or now-a.at>120 or not allied(ctx,a.claim,own)then return false end
        if msg==20 and u(s,4,4)~=id then return false end
        if msg==6 and not allied(ctx,u(s,4,4),own) and u(s,4,4)<16777216 then return false end
        if duplicate(c,s,now)then return false end
        local popped=Pops.confirmed(a.pop,ctx,now)
        if a.claimed then
            H.claim(c,a.key,a.personal,now)
            if a.personal and a.charm_at and a.charm_result and a.claim_at>=a.charm_at and a.claim_at-a.charm_at<=5 and math.abs(a.charm_result-a.claim_at)<=3 then
                local r=H.record(c,a.key,now);r.charm_claims=(r.charm_claims or 0)+1
            end
        end
        if popped then H.pop(c,a.key,a.pop,now);a.pop.used=true end
        a.dead=now;a.at=now
        a.serial=H.kill(c,a.key,a.personal==true or popped==true,now,a.tier,popped and 'pop' or nil)
        return true
    elseif e.id==0x0D2 then
        local s=packet(e,60);if not s then return false end
        local slot=s:byte(21);if slot>9 then return false end
        local item=u(s,16,2);local qty=u(s,4,4);local old=s:byte(22)
        if item==0 or not S.integer(qty,1,255)then M.pool[slot]=nil;return false end
        -- Old pool refreshes neither prove origin nor repeat a live drop.
        if old~=0 then if not M.pool[slot] or M.pool[slot].item~=item then M.pool[slot]={item=item,qty=qty,at=now,source='unknown'}end;return false end
        if duplicate(c,s,now)then return false end
        local id=u(s,8,4);local ref=entity(id,u(s,18,2),ctx);local a=M.encounters[id]
        local p={item=item,qty=qty,at=now,key=ref and ref.key}
        M.pool[slot]=p
        if a and a.dead and not a.sampled and now>=a.dead and now-a.dead<=10 then
            a.drops[item]=(a.drops[item] or 0)+qty;p.serial=a.serial
        end
        return true
    elseif e.id==0x0D3 then
        local s=packet(e,60);if not s then return false end
        local slot=s:byte(21);local judge=s:byte(22);if slot>9 or judge<1 or judge>3 then return false end
        local p=M.pool[slot];M.pool[slot]=nil
        if judge~=1 or u(s,4,4)~=own or not p or now<p.at or now-p.at>300 or duplicate(c,s,now)then return false end
        if p.key then
            H.received(c,p.key,p.item,p.qty)
            H.ensure(c,now).receipts[require('sha256')(s)]={item=p.item,at=now}
            return true
        end
    end
    return false
end
return M
