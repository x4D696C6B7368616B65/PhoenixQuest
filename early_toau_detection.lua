-- Exact, session-only early ToAU receipts. Phoenix 21dff3a01128c1905fd794ae667429beeae30cb4.
-- Never infers waits, temple/topics, a scene's own finish, or ordered mission completion.
local Packet=require('packet_event')
local Missions=require('missions')
local M={PREPARATION_RECEIPT_SECONDS=600}
local function integer(v,lo,hi)return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
local function u16(d,o)local a,b=d:byte(o+1,o+2);return a+b*256 end
local function u32(d,o)local a,b,c,f=d:byte(o+1,o+4);return a+b*256+c*65536+f*16777216 end
-- Each exact bit is an independent final endpoint, never a progression ladder.
local completed_rules={
    {2,'toau-2-completed-readiness-prior'},
    {7,'toau-7-completed-readiness-prior'},
    {10,'toau-10-completed-readiness-prior'},
    {17,'toau-17-completed-readiness-prior'},
    {23,'toau-23-completed-readiness-prior'},
    {24,'toau-24-completed-readiness-prior'},
    {32,'toau-32-completed-readiness-prior'},
    {37,'toau-37-completed-readiness-prior'},
    {39,'toau-39-completed-readiness-prior'},
    {2,'toau-2-completed-raillefal'},
    {3,'toau-3-completed-temple-prior'},
    {3,'toau-3-completed-teahouse'},
    {4,'toau-4-completed-halver'},
    {5,'toau-5-completed-palace'},
    {6,'toau-6-completed-naja'},
    {7,'toau-7-completed-report'},
    {8,'toau-8-completed-ruins'},
    {9,'toau-9-completed-naja'},
    {10,'toau-10-completed-naja'},
    {11,'toau-11-completed-spectral-scent'},
    {11,'toau-11-completed-pyopyoroon-prior'},
    {12,'toau-12-completed-jazaraat'},
    {12,'toau-12-completed-headstone-prior'},
    {13,'toau-13-completed-naja'},
    {14,'toau-14-completed-aftermath'},
    {14,'toau-14-completed-ship-prior'},
    {14,'toau-14-completed-fight-prior'},
    {15,'toau-15-completed-naja'},
    {16,'toau-16-completed-audience'},
    {16,'toau-16-completed-naja-prior'},
    {17,'toau-17-completed-naja'},
    {18,'toau-18-completed-teahouse'},
    {19,'toau-19-completed-investigate'},
    {19,'toau-19-completed-arrival-prior'},
    {20,'toau-20-completed-naja'},
    {21,'toau-21-completed-battle'},
    {21,'toau-21-completed-arrival-prior'},
    {21,'toau-21-completed-gate-prior'},
    {22,'toau-22-completed-naja'},
    {23,'toau-23-completed-naja'},
    {24,'toau-24-completed-naja'},
    {25,'toau-25-completed-palace'},
    {26,'toau-26-completed-investigate'},
    {27,'toau-27-completed-temple'},
    {28,'toau-28-completed-battle'},
    {28,'toau-28-completed-door-prior'},
    {29,'toau-29-completed-ship'},
    {29,'toau-29-completed-reef-prior'},
    {30,'toau-30-completed-aftermath'},
    {30,'toau-30-completed-entry-prior'},
    {30,'toau-30-completed-battle-prior'},
    {31,'toau-31-completed-naja'},
    {32,'toau-32-completed-naja'},
    {33,'toau-33-completed-ship-prior'},
    {33,'toau-33-completed-cove'},
    {34,'toau-34-completed-battle'},
    {34,'toau-34-completed-entry-prior'},
    {35,'toau-35-completed-arrival-prior'},
    {36,'toau-36-completed-approach-prior'},
    {39,'toau-39-completed-departure-prior'},
    {35,'toau-35-completed-gate'},
    {36,'toau-36-completed-followup'},
    {37,'toau-37-completed-teahouse'},
    {38,'toau-38-completed-council'},
    {39,'toau-39-completed-scenes'},
    {40,'toau-40-completed-rodin'},
    {41,'toau-41-completed-lamp-prior'},
    {41,'toau-41-completed-entry-prior'},
    {41,'toau-41-completed-battle-prior'},
    {43,'toau-43-completed-lamp-prior'},
    {43,'toau-43-completed-battle-prior'},
    {41,'toau-41-completed-return'},
    {42,'toau-42-completed-naja'},
    {43,'toau-43-completed-return'},
    {44,'toau-44-completed-naja'},
    {45,'toau-45-completed-palace'},
    {46,'toau-46-completed-naja'},
}
local function completed_ids(d)
    if type(d)~='string' or #d~=8 then return end
    local out={}
    for _,r in ipairs(completed_rules)do
        if math.floor(d:byte(math.floor(r[1]/8)+1)/2^(r[1]%8))%2==1 then out[#out+1]=r[2]end
    end
    return out
end
function M.reset()M.config=nil;M.owner=nil;M.zone=nil;M.last_time=nil;M.current=nil;M.completed=nil end
M.reset()
local function identity(core,ctx,early)
    local ok,valid=pcall(function()
        local mem=core:GetMemoryManager();local p=mem:GetPlayer();local party=mem:GetParty()
        local name,id,zone=party:GetMemberName(0),party:GetMemberServerId(0),party:GetMemberZone(0)
        return type(name)=='string' and name~='' and integer(id,1,4294967295)
            and tostring(id)..':'..name==ctx.owner and zone==ctx.zone
            and (early or p:GetIsZoning()==0 and integer(p:GetMainJobLevel(),1,99))
    end)
    return ok and valid==true
end
local function ready(c,state,core,ctx,now,early)
    if type(c)~='table' or type(state)~='table' or type(ctx)~='table'
        or type(ctx.owner)~='string' or ctx.owner=='' or not integer(ctx.zone,1,511)
        or state.owner~=ctx.owner or state.bound_config~=c or type(state.missions)~='table'
        or not integer(now,0,4102444800) or not identity(core,ctx,early)then M.reset();return false end
    if M.config~=c or M.owner~=ctx.owner or M.zone~=ctx.zone or M.last_time and now<M.last_time then
        M.reset();M.config=c;M.owner=ctx.owner;M.zone=ctx.zone
    end
    M.last_time=now
    if require('step_detection').ensure(c).mode[1]==0 then M.current=nil;M.completed=nil;return false end
    return true
end
function M.suspend(c,state,core,settings,now)
    return ready(c,state,core,require('toau_unlock_detection').journal_context(core,settings),now,true)
end
function M.invalid(event)
    local ok,id,data,modified=pcall(function()return event.id,event.data,event.data_modified end)
    local function matches(d,n)return type(d)=='string' and #d>=2 and u16(d,0)%512==n end
    if not ok or not integer(id,0,511) or not matches(data,id) or modified~=nil and not matches(modified,id)
        or id==0x032 or id==0x034 or id==0x056 or id==0x00A or id==0x00B then M.reset();return true end
    return false
end
local function current(state,raw)
    local r=M.current;local s=state.missions
    return r and r.raw==raw and r.missions==s and s.current and s.current.toau==raw
        and s.seen and s.seen[0x80]==r.generation and not (s.postponed and s.postponed.toau)
        and not (s.completed and type(s.completed.toau)=='string' and #s.completed.toau==8
            and math.floor(s.completed.toau:byte(math.floor(raw/8)+1)/2^(raw%8))%2==1)
end
-- Exact source-gated offers record preparation at the server check, never
-- continuing inventory/equipment, replacement awards or the offered scene finishing.
-- Keep their stricter guard isolated from the existing historical scene rules.
local function preparation(c,state,e,core,ctx,now)
    if type(ctx)~='table' then return end
    local d=e.data;local raw,rule
    if e.id==0x032 and e.size==20 then
        -- _1s0 offers scene 2 only at status 1, set by finishing zone-in scene 1.
        -- This is arrival proof, not the gate scene finishing or a battle receipt.
        if u16(d,10)~=ctx.zone or u16(d,14)~=0 or u16(d,16)~=ctx.zone or u16(d,18)~=0 then return end
        if ctx.zone==64 and u32(d,4)==17039442 and u16(d,8)==82 and u16(d,12)==2 then
            raw=21;rule='toau-21-navukgo-arrival-prior-scene'
        elseif ctx.zone==50 and u32(d,4)==16982156 and u16(d,8)==140 and u16(d,12)==3110 then
            -- Naja's ready offer is not the 3098 reminder or an elapsed-clock receipt.
            raw=24;rule='toau-24-naja-ready-prior-scene'
        elseif ctx.zone==78 and u32(d,4)==17097343 and u16(d,8)==639 and u16(d,12)==7 then
            -- Exact Entry Gate offer requires the finished zone-in scene.
            raw=35;rule='toau-35-hazhalm-arrival-prior-scene'
        elseif ctx.zone==243 and u32(d,4)==17772559 and u16(d,8)==15 and u16(d,12)==10098 then
            -- This is the ready offer, not 10099, acceptance, or departure.
            raw=39;rule='toau-39-pherimociel-ready-prior-scene'
        else return end
    elseif e.id~=0x034 or e.size~=52 then return
    elseif ctx.zone==50 and u16(d,44)==3149 then
        raw=43;rule='toau-43-mirror-owned-at-offer'
        if u32(d,4)~=16982156 or u16(d,40)~=140 or u16(d,48)~=0 then return end
        for n=0,7 do
            local v=u32(d,8+n*4)
            if n==0 then if not integer(v,0,11)then return end
            elseif v~=(n==1 and 1 or 0)then return end
        end
    elseif ctx.zone==50 and u16(d,44)==3140 then
        raw=45;rule='toau-45-coronation-dress-at-offer'
        if u32(d,4)~=16982081 or u16(d,40)~=65 or u16(d,48)~=0 then return end
        -- Accepted attire at this offer only; the title parameter is uint16.
        for n=0,7 do
            local v=u32(d,8+n*4)
            if n==1 then if not integer(v,0,65535)then return end
            elseif v~=(n==7 and 1 or 0)then return end
        end
    elseif ctx.zone==54 and (u16(d,44)==14 or u16(d,44)==15) then
        local reef_prior=u16(d,44)==14
        if reef_prior then raw=29;rule='toau-29-cutter-reef-prior-scene'
        else raw=33;rule='toau-33-coin-owned-at-offer' end
        if u16(d,48)~=54 then return end
        for n=0,7 do if u32(d,8+n*4)~=(reef_prior and n==1 and 4 or 0)then return end end
    else return end
    if type(c)~='table' or type(state)~='table' or type(state.missions)~='table'
        or (e.id==0x034 and (u16(d,42)~=ctx.zone or u16(d,46)~=8 or u16(d,50)~=0))
        or not integer(now,0,4102444800)then return end
    local receipt,m,owner,zone=M.current,state.missions,ctx.owner,ctx.zone
    -- An unrelated current mission keeps the original path and timing.
    if receipt and receipt.raw~=raw and type(m.current)=='table' and m.current.toau==receipt.raw then return end
    local detector,settings=c.mission_step_detection,c.step_detection
    local mode=type(settings)=='table' and settings.mode
    local value=type(mode)=='table' and mode[1]
    if value==0 then M.current=nil;M.completed=nil;return nil,nil,true end
    if not receipt or type(owner)~='string' or owner=='' or (value~=1 and value~=2)
        or type(detector)~='table' or type(detector.observations)~='table'
        or not integer(receipt.received_at,0,4102444800)then return end
    local observations=detector.observations
    local current_lane,seen,saved,postponed,completed=m.current,m.seen,m.saved,m.postponed,m.completed
    local completed_bits=type(completed)=='table' and completed.toau
    local saved_value=type(saved)=='table' and saved.toau
    local postponed_value=type(postponed)=='table' and postponed.toau
    local generation,received_at=receipt.generation,receipt.received_at
    local last_time=M.last_time
    local function eligible()
        local shares=c.quest_shares
        local sessions=type(shares)=='table' and shares.mission_sessions
        local help=type(sessions)=='table' and sessions['toau:'..raw]
        return state.owner==owner and state.bound_config==c and state.missions==m
            and ctx.owner==owner and ctx.zone==zone
            and M.config==c and M.owner==owner and M.zone==zone and M.last_time==last_time
            and integer(last_time,0,4102444800) and now>=last_time
            and M.current==receipt and receipt.missions==m and receipt.raw==raw
            and integer(generation,1,2147483647) and receipt.generation==generation and receipt.received_at==received_at
            and m.current==current_lane and m.seen==seen and m.saved==saved
            and m.postponed==postponed and m.completed==completed
            and type(current_lane)=='table' and current_lane.toau==raw
            and type(seen)=='table' and seen[0x80]==generation
            and type(saved)=='table' and saved.toau==saved_value and not saved_value
            and type(postponed)=='table' and postponed.toau==postponed_value and not postponed_value
            and type(completed)=='table' and completed.toau==completed_bits
            and (completed_bits==nil or type(completed_bits)=='string' and #completed_bits==8)
            and current(state,raw)
            and c.mission_step_detection==detector and detector.owner==owner
            and detector.observations==observations and require('mission_step_detection').owner(c)==owner
            and c.step_detection==settings and settings.mode==mode and mode[1]==value
            and not (type(help)=='table' and help.active==true and help.mode=='help')
    end
    if not eligible()then M.reset();return nil,nil,true end
    if now<received_at or now-received_at>M.PREPARATION_RECEIPT_SECONDS then
        M.current=nil;M.last_time=now;return nil,nil,true
    end
    -- Every native call precedes the final pure-state guard, including both
    -- own-player target/entity revalidation and the final readiness check.
    local match=true
    if raw==29 or raw==33 then
        local ok,same=pcall(function()
            local mem=core:GetMemoryManager();local party=mem:GetParty()
            local id,index,name=party:GetMemberServerId(0),party:GetMemberTargetIndex(0),party:GetMemberName(0)
            if not integer(id,1,4294967295) or not integer(index,1,2047)
                or tostring(id)..':'..tostring(name)~=owner or party:GetMemberZone(0)~=zone
                or u32(d,4)~=id or u16(d,40)~=index then return false end
            local ent=mem:GetEntity()
            return ent:GetServerId(index)==id and ent:GetName(index)==name
        end)
        match=ok and same==true
    elseif raw==35 or raw==39 then
        local actor,index,name=17097343,639,'Entry Gate'
        if raw==39 then actor,index,name=17772559,15,'Pherimociel' end
        local ok,same=pcall(function()
            local ent=core:GetMemoryManager():GetEntity()
            return ent:GetServerId(index)==actor and ent:GetName(index)==name
                and ent:GetSpawnFlags(index)==2 and ent:GetType(index)==1
        end)
        match=ok and same==true
    end
    local live=match and identity(core,ctx,false)
    if live and eligible()then
        M.last_time=now;last_time=now
        return rule,eligible,true
    end
    -- A native or reentrant mismatch invalidates this session receipt. It must
    -- not revive merely because the former owner/zone/config returns later.
    M.reset();return nil,nil,true
end
function M.refresh(c,state,core,ctx,now)
    if not ready(c,state,core,ctx,now,false)then return end
    local r=M.completed;local s=state.missions
    if r and r.missions==s and s.seen and s.seen[0xD8]==r.generation
        and s.completed and s.completed.toau==r.bits
        and not (s.saved and s.saved.toau)then
        local ids=completed_ids(r.bits)
        -- The opening receipt alone requires a fresh later current lane.
        -- Character-creation current0 and active/completed conflicts prove no introduction.
        local raw=type(s.current)=='table' and s.current.toau
        if r.bits:byte(1)%2==1 and integer(raw,1,47) and current(state,raw)
            and state.owner==ctx.owner and state.bound_config==c
            and require('mission_step_detection').owner(c)==ctx.owner then
            ids[#ids+1]='toau-0-completed-introduction'
        end
        if math.floor(r.bits:byte(1)/2)%2==1 and integer(raw,2,47) and current(state,raw)
            and state.owner==ctx.owner and state.bound_config==c
            and require('mission_step_detection').owner(c)==ctx.owner then
            ids[#ids+1]='toau-1-completed-registration'
        end
        return ids
    end
end
function M.incoming(c,state,event,core,ctx,now)
    local e=Packet.read(event);if not e then M.invalid(event);return end
    if e.id==0x00A or e.id==0x00B then M.reset();return end
    if e.id~=0x032 and e.id~=0x034 and e.id~=0x056 then return end
    -- A matching preparation receipt gets its captured-state path. Everything
    -- else retains ready() identity validation/reset, including wrong-owner or
    -- wrong-zone scenes and malformed/irrelevant preparation fingerprints.
    if (e.id==0x034 and e.size==52 and (u16(e.data,44)==3149 or u16(e.data,44)==14 or u16(e.data,44)==15 or u16(e.data,44)==3140))
        or (e.id==0x032 and e.size==20 and ((u32(e.data,4)==17039442 and u16(e.data,12)==2)
          or (u32(e.data,4)==16982156 and u16(e.data,12)==3110)
          or (u32(e.data,4)==17097343 and u16(e.data,12)==7)
          or (u32(e.data,4)==17772559 and u16(e.data,12)==10098)))then
        local id,guard,handled=preparation(c,state,e,core,ctx,now)
        if handled then return id,guard end
    end
    if not ready(c,state,core,ctx,now,e.id==0x056)then return end
    if e.id==0x056 then
        if e.size~=40 then M.reset();return end
        local section=u16(e.data,36);if section~=0x80 and section~=0xD8 then return end
        local fresh=Missions.new();if not Missions.ingest(fresh,e)then M.reset();return end
        local s=state.missions;local generation=s.seen and s.seen[section]
        if not integer(generation,1,2147483647)then M.reset();return end
        if section==0x80 then
            M.current=nil
            if s.current and s.current.toau==fresh.current.toau then
                M.current={raw=fresh.current.toau,missions=s,generation=generation,received_at=now}
            end
        else
            M.completed=nil
            if s.completed and s.completed.toau==fresh.completed.toau and not (s.saved and s.saved.toau)then
                M.completed={bits=fresh.completed.toau,missions=s,generation=generation}
            end
        end
        -- Early receipts may wait for job readiness; scenes are never queued.
        if identity(core,ctx,false)then return M.refresh(c,state,core,ctx,now)end
        return
    end
    -- Exact no-argument prior-state offers, never their own finish or award.
    if e.id==0x032 then
        if e.size~=20 or state.missions.saved and state.missions.saved.toau then return end
        local d=e.data;local actor,index,scene=u32(d,4),u16(d,8),u16(d,12)
        if u16(d,10)~=ctx.zone or u16(d,14)~=0
            or u16(d,16)~=ctx.zone or u16(d,18)~=0 then return end
        if ctx.zone==53 and actor==16994372 and index==68
            and (scene==278 or scene==279) and current(state,11)then
            return 'toau-11-pyopyoroon-prior-scene'
        end
        -- Status 2 follows the introduction and credited battle. The combined
        -- battle/recheck objective stays unchecked until its own final endpoint.
        if ctx.zone==79 and actor==17101343 and index==543 and scene==9
            and state.owner==ctx.owner and state.bound_config==c and current(state,12)then
            return 'toau-12-headstone-prior-scene'
        end
        return
    end
    if e.id~=0x034 then return end
    if e.size~=52 then M.reset();return end
    local d=e.data
    -- A fresh, exact own-player teahouse offer proves the PRIOR temple scene.
    -- Never treat this opening as teahouse completion or a letter receipt.
    if ctx.zone==50 and u16(d,44)==3026 then
        if not current(state,3) or state.missions.saved and state.missions.saved.toau
            or u16(d,42)~=50 or u16(d,46)~=8 or u16(d,48)~=50 or u16(d,50)~=0 then return end
        for n=0,7 do if u32(d,8+n*4)~=0 then return end end
        local receipt=M.current
        local ok,match=pcall(function()
            local mem=core:GetMemoryManager();local party=mem:GetParty()
            local id,index,name=party:GetMemberServerId(0),party:GetMemberTargetIndex(0),party:GetMemberName(0)
            if not integer(id,1,4294967295) or not integer(index,1,2047)
                or tostring(id)..':'..tostring(name)~=ctx.owner or party:GetMemberZone(0)~=50
                or u32(d,4)~=id or u16(d,40)~=index then return false end
            local ent=mem:GetEntity()
            return ent:GetServerId(index)==id and ent:GetName(index)==name
        end)
        -- Complete memory reads BEFORE the final pure-state receipt checks.
        local live=ok and match==true and identity(core,ctx,false)
        if live and state.owner==ctx.owner and state.bound_config==c
            and M.current==receipt and current(state,3)
            and not (state.missions.saved and state.missions.saved.toau)
            and require('step_detection').ensure(c).mode[1]~=0 then
            return 'toau-3-teahouse-offer-temple-prior'
        end
        return
    end
    -- Exact Aydeewa investigation opening proves the PRIOR entry scene only.
    if ctx.zone==68 then
        if not current(state,19) or state.missions.saved and state.missions.saved.toau then return end
        if u32(d,4)~=17056425 or u16(d,40)~=681 or u16(d,42)~=68
            or u16(d,44)~=11 or u16(d,46)~=8 or u16(d,48)~=68 or u16(d,50)~=0 then return end
        for n=0,7 do if u32(d,8+n*4)~=0 then return end end
        return 'toau-19-aydeewa-arrival-prior-scene'
    end
    if ctx.zone~=50 or u16(d,42)~=50 or u16(d,46)~=8 or u16(d,50)~=0 then return end
    local actor,index,scene=u32(d,4),u16(d,40),u16(d,44)
    if u16(d,48)~=(scene==3077 and 50 or 0)then return end
    local rule
    if actor==16982156 and index==140 and (scene==3003 or scene==3020) and current(state,2)then
        rule='toau-2-naja-locker-prior'
    elseif actor==16982156 and index==140 and scene==3077 and current(state,16)
        and not (state.missions.saved and state.missions.saved.toau)then
        rule='toau-16-naja-approval-prior-scene'
    elseif actor==16982081 and index==65 and scene==3078 and current(state,16)
        and state.owner==ctx.owner and state.bound_config==c
        and not (state.missions.saved and state.missions.saved.toau)then
        -- Source accepted the equipped attire before offering this audience.
        -- Numeric params are {0,1,0,0,0,0,0,1}; text-table remains exactly 0.
        rule='toau-16-palace-dress-prior-scene'
    else return end
    for n=0,7 do
        local v=u32(d,8+n*4)
        -- Pinned besieged.getMercenaryRank returns 0..11, not a constant zero.
        if (scene==3003 or scene==3077) and n==0 then if not integer(v,0,11)then return end
        elseif scene==3077 and n==7 then if not integer(v,0,1)then return end
        elseif scene==3078 and (n==1 or n==7)then if v~=1 then return end
        elseif v~=0 then return end
    end
    return rule
end
return M
