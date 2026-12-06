-- Passive party-departure receiver evidence. Does not award XP or send packets.
-- One observer per genuine ingress session. Ordinary resets KEEP tombstones.
-- Never rebuild an observer to recover from saturation in the same session.
local M = {}
local tele = {[120]=true,[121]=true,[122]=true,[123]=true,[124]=true,[139]=true}
local cast = {[0x68776163]=true,[0x6B626163]=true,[0x6C626163]=true,[0x6F736163]=true,[0x6A6E6163]=true,[0x6D736163]=true,[0x65676163]=true,[0x61666163]=true}
local interrupts = {[0x68777073]=true,[0x6B627073]=true,[0x6C627073]=true,[0x6F737073]=true,[0x6A6E7073]=true,[0x6D737073]=true,[0x65677073]=true,[0x61667073]=true}
local TTL, MAX_PENDING, MAX_RAW, MAX_BYTES = 60, 5, 1024, 262144
local function supported(spell) return tele[spell] or spell == 262 end
-- Only this shape could ever establish transport eligibility. Do not depend on
-- CURRENT party, owner, or readiness: a negative first observation must stay
-- negative when its exact raw packet reappears after those facts change.
local function transport_start(a)
    if a.category~=8 or #a.targets~=1 or #a.targets[1].results~=1 then return end
    local t=a.targets[1]
    local r=t.results[1]
    if r.msg~=327 then return end
    if tele[r.value] then return a.arg==0x68776163 and t.id==a.actor end
    -- Warp II can target any potential future owner. Target=owner is still
    -- required below before actually creating a candidate for the current owner.
    return r.value==262 and a.arg==0x6B626163
end
local function integer(x,lo,hi) return type(x)=='number' and x==x and x%1==0 and x>=lo and x<=hi end
local function u(s,o,n)
    local v=0
    for i=n-1,0,-1 do v=v*256+s:byte(o+i+1) end
    return v
end
-- Input contract: pass Packet.read(event), not the backing host event/string.
-- Validate again, without changing any existing production normalization logic.
local function normalized(e,id,minimum)
    if type(e)~='table' or e.id~=id or e.injected or e.blocked then return end
    local s=e.data
    if type(s)~='string' or #s<(minimum or 4) or #s>1020
        or e.size~=nil and e.size~=#s
        or e.data_modified~=nil and e.data_modified~=s then return end
    local h=u(s,0,2)
    if h%512~=id or math.floor(h/512)*4~=#s then return end
    return s
end
function M.parse(e)
    local s=normalized(e,0x028,20)
    if not s then return end
    local at=40
    local function read(n)
        if at+n>#s*8 then error('truncated') end
        local v=0
        for i=0,n-1 do
            v=v+math.floor(s:byte(math.floor((at+i)/8)+1)/2^((at+i)%8))%2*2^i
        end
        at=at+n
        return v
    end
    local ok,a,reason=pcall(function()
        local actor=read(32)
        local count=read(6)
        local reserved=read(4)
        local category=read(4)
        local arg=read(32)
        read(32)
        if actor==0 or count<1 or count>15 or reserved~=0 then return end
        if category~=4 and category~=8 then return nil,'unrelated category' end
        local targets,seen={},{}
        for i=1,count do
            local id,countResult=read(32),read(4)
            if id==0 or countResult<1 or countResult>8 or seen[id] then return end
            seen[id]=true
            local target={id=id,results={}}
            targets[i]=target
            for j=1,countResult do
                read(27)
                local value,msg=read(17),read(10)
                read(31)
                if read(1)==1 then read(37) end
                if read(1)==1 then read(34) end
                target.results[j]={value=value,msg=msg}
            end
        end
        return {actor=actor,category=category,arg=arg,targets=targets,raw=s}
    end)
    return ok and a or nil,ok and reason or nil
end

function M.new()
    -- Private state prevents a caller accidentally resetting only the ledger.
    local pending,pending_count={},0
    local seen,seen_count,seen_bytes={},0,0
    local owner,config,rank,zone,last
    local generation=0
    local issued -- One result-scoped identity, never a persisted receipt.
    local disabled,disabled_reason=false,nil
    local S={}

    local function clear_candidates()
        issued=nil
        pending,pending_count={},0
        owner,config,rank,zone=nil,nil,nil,nil
        generation=generation+1
    end
    local function remove(actor)
        if pending[actor] then pending[actor]=nil; pending_count=pending_count-1 end
    end
    local function disable(reason)
        clear_candidates()
        disabled,disabled_reason=true,reason
    end
    -- Readiness loss, disconnect, unload, and owner/zone/config lifecycle hooks
    -- must use this reset. It cannot clear history, clock high-water, or disable.
    function S:reset() clear_candidates() end
    function S:status()
        return {
            pending_count=pending_count, seen_count=seen_count, seen_bytes=seen_bytes,
            disabled=disabled, disabled_reason=disabled_reason, generation=generation,
            active=not disabled and owner~=nil,
            ttl=TTL, pending_capacity=MAX_PENDING, raw_capacity=MAX_RAW, byte_capacity=MAX_BYTES,
        }
    end
    local function prepare(c,ctx,now)
        if not integer(now,0,4102444800) or last and now<last then
            clear_candidates(); return
        end
        last=now
        local r=type(c)=='table' and c.mog_rank
        local who=type(r)=='table' and r.owner
        local own=type(who)=='string' and tonumber(who:match('^(%d+):'))
        if not integer(own,1,4294967295) or type(ctx)~='table' or ctx.owner~=who
            or not integer(ctx.zone,1,65535) or ctx.ready~=true or ctx.connected~=true then
            clear_candidates(); return
        end
        if owner~=who or config~=c or rank~=r or zone~=ctx.zone then
            clear_candidates()
            owner,config,rank,zone=who,c,r,ctx.zone
        end
        for actor,p in pairs(pending) do
            if now-p.at>TTL then remove(actor) end
        end
        return own
    end
    -- Synchronize lifecycle even when the canonical travel duplicate gate rejects
    -- a result. This must not consume the later candidate that result could match.
    function S:sync(c,ctx,now) issued=nil;prepare(c,ctx,now) end
    function S:discard() issued=nil end
    function S:consume(c,a,ctx,now,proof)
        local exact=issued;issued=nil
        if not exact or proof~=exact.token or type(a)~='table' or type(ctx)~='table'
            or c~=config or c.mog_rank~=rank or rank.owner~=owner or exact.config~=c or exact.rank~=rank or exact.owner~=owner
            or ctx.owner~=owner or ctx.zone~=zone or exact.zone~=zone
            or ctx.ready~=true or ctx.connected~=true or exact.generation~=generation
            or exact.at~=now or a.actor~=exact.actor or a.spell~=exact.spell
            or a.raw~=exact.raw or disabled then return end
        local own=tonumber(owner:match('^(%d+):'))
        for _,id in ipairs(a.targets or {})do if id==own then return exact.kind end end
    end
    local function eligibility_relevant(a)
        -- Remember supported results even without a candidate. Replaying a known
        -- old finish must not consume a later, genuinely new same-spell start.
        if a.category==4 then return supported(a.arg) end
        return transport_start(a)
    end
    local function remember(raw)
        if seen[raw] then return false end
        if seen_count>=MAX_RAW or seen_bytes+#raw>MAX_BYTES then
            disable('raw tombstone capacity'); return false
        end
        seen[raw]=true
        seen_count,seen_bytes=seen_count+1,seen_bytes+#raw
        if seen_count==MAX_RAW or seen_bytes==MAX_BYTES then
            disable('raw tombstone capacity'); return false
        end
        return true
    end
    function S:observe(c,e,ctx,now)
        issued=nil
        -- Context changes invalidate pending facts even for duplicate/invalid
        -- packets. They never make a tombstoned packet eligible again.
        local own=prepare(c,ctx,now)
        if disabled then return end
        -- A lifecycle ID invalidates evidence even if the body is undersized or
        -- otherwise rejected. Malformed lifecycle data can never grant proof.
        if type(e)=='table' and (e.id==0x00A or e.id==0x00B) then
            clear_candidates(); return
        end
        local a,reason=M.parse(e)
        if not a then
            -- A rejected/unreadable action can hide an intervening cast event.
            -- Host normalization failure must also call reset even if observe
            -- is skipped; unrelated valid packet types need not reset state.
            if reason~='unrelated category' and (type(e)~='table' or e.id==0x028) then clear_candidates() end
            return
        end
        -- Eligibility-bearing duplicates are checked before any state effect.
        if seen[a.raw] then return end
        if not eligibility_relevant(a) then
            -- Cancellation-only traffic cannot create or refresh eligibility.
            -- Do not retain its raw bytes: unrelated combat must not exhaust
            -- transport replay protection. Replaying an old cancellation can
            -- only lose a newer candidate (documented conservative miss).
            remove(a.actor)
            return
        end
        if not remember(a.raw) then return end
        if not own then return end
        if a.category==8 then
            remove(a.actor)
            if interrupts[a.arg] or not cast[a.arg] or #a.targets~=1
                or #a.targets[1].results~=1 then return end
            local t=a.targets[1]
            local r=t.results[1]
            local spell=r.value
            if r.msg~=327 or a.actor==own or type(ctx.players)~='table'
                or type(ctx.receiver_players)~='table' or ctx.receiver_players[a.actor]~=true or not supported(spell) then return end
            if tele[spell] and (t.id~=a.actor or a.arg~=0x68776163)
                or spell==262 and (t.id~=own or a.arg~=0x6B626163) then return end
            if pending_count>=MAX_PENDING then disable('pending capacity'); return end
            pending[a.actor]={
                at=now,spell=spell,owner=owner,zone=zone,config=c,rank=rank,
                generation=generation,start_raw=a.raw,
            }
            pending_count=pending_count+1
            return
        end
        local p=pending[a.actor]
        remove(a.actor) -- Every new parsed completion invalidates that candidate.
        if not p or p.spell~=a.arg or p.owner~=owner or p.zone~=zone
            or p.config~=c or p.rank~=rank or p.generation~=generation then return end
        local success=false
        for _,target in ipairs(a.targets) do
            if target.id==own then
                for _,r in ipairs(target.results) do
                    if r.msg==93 or r.msg==273 then success=true end
                end
            end
        end
        if not success then return end
        -- Ephemeral evidence, not payout authority. travel_xp calls this only
        -- after its accepted-result duplicate gate; travel_roles uses current
        -- roster classification first and consumes this token at most once.
        local proof={
            kind=tele[a.arg] and 'teleport_receiver' or 'warp_receiver',
            owner=owner,zone=zone,config=c,actor=a.actor,spell=a.arg,raw=a.raw,
            start_raw=p.start_raw,start_at=p.at,at=now,generation=generation,
            evidence='successful own-target result; PC caster verified in party at observed cast start',
        }
        -- Exposed fields are diagnostic only. Credit checks the private copy,
        -- so mutation/copying of the token cannot retarget a successful result.
        issued={token=proof,kind=proof.kind,config=c,rank=rank,owner=owner,zone=zone,
            actor=a.actor,spell=a.arg,raw=a.raw,at=now,generation=generation}
        return proof
    end
    return S
end
-- A single private observer survives all owner, readiness and zone resets.
-- Reloading the addon is a genuinely new observation instance; old bytes cannot
-- be authenticated across that boundary. Never recreate to evade saturation.
return M.new()
