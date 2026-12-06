-- Passive travel recognition. Packet layouts: pinned Phoenix sources in notes/rank_sources.md.
local R=require('mog_rank');local Taxi=require('tele_taxi');local Packet=require('packet_event')
local receiver=require('travel_receiver_snapshot')
local warp_items=require('warp_item_uses')
local M={renters={}}
for _,r in ipairs(require('rental_data'))do M.renters[r.npc]=r end
local function u(s,o,n)local v=0;for i=n-1,0,-1 do v=v*256+s:byte(o+i+1)end;return v end
local function valid(e,id,size)
    if not e or e.id~=id or e.injected or e.blocked then return end
    local s=e.data
    if type(s)~='string' or #s<4 or size and #s~=size or #s>1020 or e.size and e.size~=#s or e.data_modified and e.data_modified~=s then return end
    local h=u(s,0,2);if h%512~=id or math.floor(h/512)*4~=#s then return end
    return s
end
-- Receiver cleanup must not clear a rental awaiting its destination 0x00A.
function M.reset_receiver()receiver:reset()end
function M.receiver_poll(c,core,settings,now)receiver:sync(c,M.context(core,settings),now)end
function M.receiver_status()
    local s=receiver:status()
    return string.format('Party-departure fallback: %s | pending %d/%d | packets %d/%d | bytes %d/%d',
        s.disabled and ('inactive ('..s.disabled_reason..')') or s.active and 'active' or 'inactive (awaiting ready player)',
        s.pending_count,s.pending_capacity,s.seen_count,s.raw_capacity,s.seen_bytes,s.byte_capacity)
end
function M.reset()M.reset_receiver();M.owner=nil;M.config=nil;M.pending=nil;M.last_at=nil end
local function ready(c,now)
    if type(now)~='number' or now~=now or now%1~=0 or now<0 or now>4102444800 then M.pending=nil;return end
    local owner=R.ensure(c).owner
    if owner~=M.owner or c~=M.config then M.reset();M.owner=owner;M.config=c end
    if M.last_at and now<M.last_at then M.pending=nil;return end
    M.last_at=now
    if M.pending and (now<M.pending.at or now-M.pending.at>120)then M.pending=nil end
    return type(owner)=='string' and tonumber(owner:match('^(%d+):'))
end
function M.parse_action(e)
    local s=valid(e,0x028);if not s or #s<20 then return end
    local at=40;local limit=#s*8
    local function read(n)
        if at+n>limit then error('truncated action')end
        local v=0
        for i=0,n-1 do v=v+math.floor(s:byte(math.floor((at+i)/8)+1)/2^((at+i)%8))%2*2^i end
        at=at+n;return v
    end
    local ok,result=pcall(function()
        local actor=read(32);local count=read(6);local reserved=read(4);local category=read(4);local spell=read(32);read(32)
        if count<1 or count>15 or reserved~=0 or category~=4 or not (Taxi.spells[spell] or spell==261)then return nil end
        local targets={};local seen={}
        for _=1,count do
            local id=read(32);local actions=read(4);if actions<1 or actions>8 or seen[id]then return nil end;seen[id]=true
            local success=false
            for _=1,actions do
                read(27);read(17);local message=read(10);read(31)
                if read(1)==1 then read(37)end
                if read(1)==1 then read(34)end
                if message==93 or message==273 then success=true end -- MAGIC_TELEPORT / its later-target AoE variant; failed eligibility reports NONE.
            end
            if success then targets[#targets+1]=id end
        end
        return {actor=actor,spell=spell,targets=targets,raw=s}
    end)
    return ok and result or nil
end
local function duplicate(c,s,now)
    local recent=Taxi.ensure(c).recent;local id=require('sha256')(s);local at=recent[id]
    if type(at)=='number' and now-at<120 then return true end
    recent[id]=now;for k,t in pairs(recent)do if type(t)~='number' or now-t>=120 then recent[k]=nil end end
    return false
end
function M.incoming(c,e,context,now)
    e=Packet.read(e);now=now or os.time();local own=ready(c,now)
    if not e then M.reset_receiver();return false end
    -- No proof survives a context change, even on a canonical duplicate result.
    receiver:sync(c,context,now)
    if e.id==0x028 then
        if warp_items.incoming(c,e,context,now,own,M.owner)then return true end
        local a=M.parse_action(e)
        if not own or not a or not context or context.owner~=M.owner then
            receiver:observe(c,e,context,now);return false
        end
        local self=false;local others={}
        for _,id in ipairs(a.targets)do
            if id==own then self=true
            elseif context.players and context.players[id]then others[#others+1]=id end
        end
        local taxi=a.actor==own and #others>0 and (a.spell==262 or self) and Taxi.service_origin(a.spell,context.zone)
        if not self and not taxi then receiver:observe(c,e,context,now);return false end
        -- The canonical accepted-result duplicate gate precedes snapshot
        -- consumption. Known old completions must not consume a newer start.
        if duplicate(c,a.raw,now)then return false end
        local proof=receiver:observe(c,e,context,now)
        local own_xp=0;local taxi_receipt
        if self then local ok,paid=R.travel_award(c,5,'Teleport / Warp',now);own_xp=ok and paid or 0 end
        if taxi then local _,receipt=Taxi.trip(c,a.spell,others,now,context.zone);taxi_receipt=receipt end
        require('travel_roles').spell(c,a,context,now,own_xp or 0,taxi_receipt,proof)
        return true
    end
    receiver:observe(c,e,context,now)
    if not own then return false end
    if e.id==0x032 or e.id==0x034 then
        M.pending=nil;local plain=e.id==0x032;local s=valid(e,e.id,plain and 20 or 52);if not s then return false end
        local npc=u(s,4,4);local r=M.renters[npc];local o=plain and 8 or 40
        if r and context and context.owner==M.owner and context.zone==r.zone and u(s,o,2)==r.index and u(s,o+2,2)==r.zone and u(s,o+4,2)==r.event
            and u(s,o+6,2)==(plain and 0 or 8) and u(s,o+8,2)==r.zone and u(s,o+10,2)==0 then
            M.pending={r=r,at=now,owner=M.owner}
        end
    elseif e.id==0x00A or e.id==0x037 then
        local p=M.pending;if not p or not p.finished or now-p.finished>60 then return false end
        if context and context.owner~=M.owner then M.pending=nil;return false end
        local s=valid(e,e.id,e.id==0x037 and 96 or 260);if not s then return false end
        local actor=u(s,e.id==0x037 and 36 or 4,4)
        local status=s:byte(e.id==0x037 and 49 or 32)
        local zone=e.id==0x00A and u(s,48,4) or context and context.zone
        if actor~=own then return false end
        -- A failed finish sends an explicit self unmounted update. It cannot
        -- remain eligible for a later unrelated mount within the time window.
        if status==0 then M.pending=nil;return false end
        -- 037 Flags0 Chocobo_Index is bits 13..15; ordinary rentals use 1.
        -- Personal/Noble/other mounts are not rental proof, even with animation 5.
        local ordinary=e.id==0x037 and math.floor(u(s,40,4)/8192)%8==1 and s:byte(92)==0
            or e.id==0x00A and math.floor(s:byte(33)/64)%2==0 -- 00A subpower: reject the personal-chocobo flag.
        if status==5 and not ordinary then M.pending=nil;return false end
        if status==5 and zone==p.r.destination then
            M.pending=nil;if duplicate(c,s,now)then return false end
            -- Reuse the same confirmed ride. Collection adds no second XP payout.
            local paid=Taxi.rental(c,now)
            local collected=require('rental_collection').record(c,p.r,now)
            return paid or collected
        elseif e.id==0x00A then M.pending=nil end
    elseif e.id==0x00B then
        local s=valid(e,0x00B);if s and #s>=8 and s:byte(5)~=2 then M.pending=nil end
    end
    return false
end
function M.outgoing(c,e,now)
    e=Packet.read(e);now=now or os.time();if not ready(c,now)then return end
    local p=M.pending;local s=valid(e,0x05B,20);if not p or not s then return end
    local r=p.r
    if u(s,4,4)~=r.npc or u(s,12,2)~=r.index or u(s,16,2)~=r.zone or u(s,18,2)~=r.event then M.pending=nil;return end
    if u(s,14,2)==0 and u(s,8,4)==0 then p.finished=now else M.pending=nil end
end
function M.context(core,settings)
    local ctx=require('fame').context(core,settings);if not ctx then return end
    ctx.players={};ctx.receiver_players={};ctx.ready=false;ctx.connected=false
    local ok=pcall(function()
        local party=core:GetMemoryManager():GetParty()
        for i=0,5 do local id=party:GetMemberServerId(i);if type(id)=='number' and id>0 then ctx.players[id]=true end end
    end)
    if not ok then ctx.players={}end
    -- The fallback needs an explicitly active local party slot and active caster
    -- slots. Missing/unknown host methods fail closed without changing the legacy
    -- roster map used by normal travel, Taxi, and passenger classification.
    local connected,active,player_ready=pcall(function()
        local mem=core:GetMemoryManager();local party=mem:GetParty();local player=mem:GetPlayer()
        local level=player:GetMainJobLevel()
        local local_active=party:GetMemberIsActive(0)
        for i=0,5 do
            local present,id=party:GetMemberIsActive(i),party:GetMemberServerId(i)
            if (present==true or present==1) and type(id)=='number' and id%1==0 and id>0 and id<=4294967295 then ctx.receiver_players[id]=true end
        end
        return local_active==true or local_active==1,
            type(level)=='number' and level%1==0 and level>0 and level<=255 and player:GetIsZoning()==0
    end)
    ctx.connected=connected and active==true;ctx.ready=connected and player_ready==true
    if not ctx.connected or not ctx.ready then ctx.receiver_players={}end
    return ctx
end
return M
