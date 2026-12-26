-- Session-only current-mission receipts. Presentation is not acceptance inference,
-- completion history, checklist evidence, a timer, or a rank award.
local Missions=require('missions')
local Packet=require('packet_event')
local M={}
local sessions=setmetatable({},{__mode='k'})
local serial=0
local nations={[0]='sandoria',[1]='bastok',[2]='windurst'}
local current_sections={[0x80]=true,[0xFFFF]=true}
local completed_sections={[0xD0]={'sandoria','bastok','windurst','zilart'},[0xD8]={'toau'}}
local function integer(v,lo,hi)return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
local function owner_ok(v)return type(v)=='string' and v~=''end
local function next_serial()serial=serial+1;return serial end
function M.reset(c)
    if c then sessions[c]=nil else sessions=setmetatable({},{__mode='k'})end
end
local function bound(c,state,owner,create)
    if not owner_ok(owner) or not state or state.owner~=owner or state.bound_config~=c or type(state.missions)~='table'then M.reset(c);return end
    local r=sessions[c]
    if r and (r.owner~=owner or r.state~=state or r.missions~=state.missions)then M.reset(c);r=nil end
    if not r and create then
        r={owner=owner,state=state,missions=state.missions,epoch=next_serial(),groups={},completed={},queue={}};sessions[c]=r
    end
    return r
end
local function section(e)local a,b=e.data:byte(37,38);return a+b*256 end
local function decode(event)
    local e=Packet.read(event)
    if not e or e.id~=0x056 or e.size~=40 then return end
    local sec=section(e);if not current_sections[sec] and not completed_sections[sec]then return end
    local snapshot=Missions.new();if not Missions.ingest(snapshot,e)then return end
    return e,sec,snapshot
end
local function bit(bits,id)
    if type(bits)~='string' or not integer(id,0,63) or #bits~=8 then return nil end
    return math.floor(bits:byte(math.floor(id/8)+1)/2^(id%8))%2==1
end
local function muted(c,key)
    return type(c.dismissals)=='table' and type(c.dismissals.uses)=='table' and c.dismissals.uses[key]~=nil
end
local function allowed(c,from,to,group)
    local q=c.mission_chain
    return not (type(q)=='table' and type(q.paused)=='table' and q.paused[group]==true)
        and not muted(c,from) and not muted(c,to)
        and not require('mission_assist').helping(c,from) and not require('mission_assist').helping(c,to)
end
local function capture(c,state,g)
    if not g or not g.active or not g.key then return end
    return require('mission_chain').intent(c,state,g.key)
end
local function intent_valid(c,state,g)
    return g and g.intent and require('mission_chain').can_continue(c,state,g.key,g.key,g.group)
end
local function current(snapshot,group)
    local state={missions=snapshot};local row,raw=Missions.current(state,group)
    if not row then return nil,raw,false,false end
    local status=Missions.status(state,row.key)
    return row.key,raw,status.current==true,status.initial==true
end
-- Explicit pin/unpin invalidates an older continuation transaction even when
-- the same checkbox is subsequently pinned again. It does not invent a journal.
function M.pin_changed(c,state,key,value)
    local r=bound(c,state,state and state.owner,false);local row=Missions.data.by_key[key]
    if not r or not row then return end
    local g=r.groups[row.group];if not g then return end
    -- Details draw before the popup. Pinning the newly current President
    -- must not invalidate the original queued notice before its first draw.
    -- A producer-held, unready event has not passed the popup's enabled gate.
    local notice=g.salaheem_notice
    local popup=c.quest_progress_popup
    local retain=value and g.key==key and notice and notice.ready_at and not notice.shown
        and type(popup)=='table' and type(popup.enabled)=='table' and popup.enabled[1]==true
        and M.valid(c,state,notice)==true
    g.pair=nil;g.proof=nil;g.intent=nil
    g.policy=next_serial()
    if retain then notice.policy=g.policy end
    if value and g.key==key then g.intent=capture(c,state,g)end
end
-- Called immediately before the actual detector. Existing state is not seeded
-- as a witness: the first accepted snapshot in this module's lifetime is quiet.
function M.before(c,state,event,owner,now)
    if not integer(now,0,4102444800)then M.reset(c);return false end
    local r=bound(c,state,owner,true);if not r then return false end
    -- An earlier relevant packet with no accepted post-ingest callback breaks
    -- the witness. Never join through a rejected/omitted ingestion.
    local interrupted=r.transaction~=nil or r.nation~=nil and state.missions.nation~=nil and r.nation~=state.missions.nation
    for group,g in pairs(r.groups)do
        local actual,raw=Missions.current(state,group)
        -- nil during ordinary loading is not a mission change. A distinct
        -- already-applied current outside our accepted callback breaks the epoch.
        if raw~=nil and (actual and actual.key or nil)~=g.key then interrupted=true end
    end
    if interrupted then M.reset(c);r=bound(c,state,owner,true)end
    local e,sec,snapshot=decode(event)
    if not e then
        local raw,_,rejected=Packet.read(event)
        if not raw and rejected and rejected.id==0x056 then M.reset(c)end
        if raw and raw.id==0x056 and raw.size==40 then
            local sec=section(raw);if current_sections[sec] or completed_sections[sec]then M.reset(c)end
        end
        return false
    end
    local generation=state.missions.seen and state.missions.seen[sec] or 0
    if not integer(generation,0,2147483646)then return false end
    for _,g in pairs(r.groups)do
        if g.intent and not intent_valid(c,state,g)then g.intent=nil;g.proof=nil;g.pair=nil;g.policy=next_serial()end
        if not g.intent then g.intent=capture(c,state,g)end
        if g.pair and not require('mission_chain').can_continue(c,state,g.pair.from,g.key,g.group)then g.pair=nil end
    end
    r.transaction={data=e.data,section=sec,generation=generation,snapshot=snapshot,epoch=r.epoch}
    return false
end
local function matches(actual,snapshot,sec)
    if current_sections[sec]then
        if sec==0x80 then return actual.current.toau==snapshot.current.toau end
        if actual.nation~=snapshot.nation then return false end
        for _,group in ipairs({nations[snapshot.nation],'zilart','cop'})do
            if actual.current[group]~=snapshot.current[group] or actual.postponed[group]~=snapshot.postponed[group]then return false end
        end
        return true
    end
    for _,group in ipairs(completed_sections[sec])do
        if actual.completed[group]~=snapshot.completed[group] or actual.saved[group]then return false end
    end
    return true
end
local function publish(c,r,g,from,now)
    if not allowed(c,from,g.key,g.group)then return end
    local event={kind='mission_handoff',key=g.key,to=g.key,from=from,group=g.group,owner=r.owner,
        epoch=r.epoch,generation=g.generation,policy=g.policy,at=now,source='fresh_current_journal'}
    -- One campaign has one actual current instruction; never queue stale steps.
    for n=#r.queue,1,-1 do if r.queue[n].group==g.group then table.remove(r.queue,n)end end
    r.queue[#r.queue+1]=event
    if from=='toau:1' and g.key=='toau:2' then g.salaheem_notice=event end
end
local function continue(c,state,g)
    local p=g and g.pair
    if not p or not p.proof or p.to~=g.key or p.generation~=g.generation then return false end
    local actual=Missions.current(state,g.group)
    if not actual or actual.key~=g.key then return false end -- loading: wait for a coherent current section
    g.pair=nil
    return require('mission_chain').transfer(c,state,p.from,g.key,g.group,p.intent)
end
function M.incoming(c,state,event,owner,now)
    if not integer(now,0,4102444800)then M.reset(c);return false end
    local r=bound(c,state,owner,false);if not r then return false end
    local transaction=r.transaction;r.transaction=nil
    local e,sec,snapshot=decode(event)
    if not e or not transaction then return false end
    if transaction.epoch~=r.epoch or transaction.data~=e.data or transaction.section~=sec
        or state.missions.seen[sec]~=transaction.generation+1 or not matches(state.missions,snapshot,sec)then M.reset(c);return false end
    local changed=false
    if current_sections[sec]then
        if sec==0xFFFF and r.nation~=nil and r.nation~=snapshot.nation then
            -- A nation/context switch is not continuation of any old source epoch.
            r.groups={};r.queue={};r.completed={};r.epoch=next_serial()
        end
        if sec==0xFFFF then r.nation=snapshot.nation end
        local groups=sec==0x80 and {'toau'} or {nations[snapshot.nation],'zilart','cop'}
        for _,group in ipairs(groups)do
            local key,raw,active,initial=current(snapshot,group);local old=r.groups[group]
            if old and old.key==key and old.active==active and old.initial==initial then
                old.raw=raw
                changed=continue(c,state,old) or changed
            else
                local g={group=group,key=key,raw=raw,active=active,initial=initial,generation=next_serial(),policy=next_serial()}
                r.groups[group]=g
                if old and key and active and old.key and old.key~=key then
                    local edge=require('mission_chain').edges[old.key]
                    local opening=old.initial and edge and edge.initial and edge.key==key
                    local chain=require('mission_chain')
                    local first_clear=chain.first_clear_policy(old.key)
                    -- Do not announce an arbitrary replacement/replay as city
                    -- progression. The durable observer transfers only after
                    -- current and completion sections agree; no fabricated pair.
                    if (old.active or opening) and (not first_clear or chain.reviewed_successor(old.key,key)
                        and Missions.status(state,key).completed==false) then publish(c,r,g,old.key,now)end
                    if not first_clear and old.active and old.intent and require('mission_chain').can_continue(c,state,old.key,key,group)then
                        -- Join only this exact source epoch and its actual replacement.
                        g.pair={from=old.key,to=key,intent=old.intent,generation=g.generation,
                            source_generation=old.generation,proof=old.proof==true,
                            before_complete=bit(r.completed[group],Missions.data.by_key[old.key].id)}
                        changed=continue(c,state,g) or changed
                    end
                end
                g.intent=capture(c,state,g)
            end
        end
    else
        for _,group in ipairs(completed_sections[sec])do
            local prior=r.completed[group];local bits=snapshot.completed[group];local g=r.groups[group]
            if g then
                local p=g.pair
                if p then
                    local id=Missions.data.by_key[p.from].id
                    if p.before_complete==false and bit(prior,id)==false and bit(bits,id)==true then
                        p.proof=true;changed=continue(c,state,g) or changed
                    end
                elseif g.active and g.intent and g.key then
                    local id=Missions.data.by_key[g.key].id
                    if bit(prior,id)==false and bit(bits,id)==true then g.proof=true end
                end
            end
            r.completed[group]=bits
        end
    end
    return changed
end
function M.valid(c,state,event)
    if type(event)~='table' or event.kind~='mission_handoff'then return false end
    local r=bound(c,state,state and state.owner,false);if not r or event.owner~=r.owner or event.epoch~=r.epoch then return false end
    local g=r.groups[event.group]
    if not g or not g.active or g.key~=event.key or g.generation~=event.generation or g.policy~=event.policy then return false end
    if not allowed(c,event.from,event.key,event.group)then return false end
    if r.transaction or not r.context_ready then return nil end
    local actual,raw=Missions.current(state,event.group)
    if raw==nil then return nil end -- an ordinary zone cleared transient state
    return actual~=nil and actual.key==event.key and Missions.status(state,event.key).current==true
end
function M.take(c,state)
    local r=bound(c,state,state and state.owner,false);if not r then return end
    while #r.queue>0 do
        local event=r.queue[1];local valid=M.valid(c,state,event)
        if valid==nil then return end
        table.remove(r.queue,1);if valid then return event end
    end
end
-- Missing native readiness only suspends display. It never erases a valid
-- current receipt delivered early in loading, nor expires a long staging trip.
function M.ready(c,state,context)
    local r=bound(c,state,state and state.owner,true)
    if not r then return false end
    r.context_ready=false
    if type(context)~='table'then return false end
    if context.owner~=r.owner then M.reset(c);return false end
    r.context_ready=integer(context.zone,1,511) and context.ready~=false
    return r.context_ready
end
return M
