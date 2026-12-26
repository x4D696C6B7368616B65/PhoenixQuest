-- Continue a personal pinned mission at an explicitly reviewed successor. CoP
-- uses fresh canonical linear story progress (including after reload); ToAU
-- still requires a witnessed source receipt. Never populate history or
-- eligibility, choose a numerically adjacent ID, check a step, or award XP.
local Missions=require('missions')
local Assist=require('mission_assist')
local first_clear=require('mission_first_clear_routes').edges
local M={edges={
    -- ToAU01 at the same pin completes only after Naja scene3000.
    -- The initial raw0 is not active-story proof: it may only arm an explicitly
    -- pinned route. The successor MUST be freshly active1 before any handoff.
    ['toau:0']={group='toau',from=0,to=1,key='toau:1',section=0x80,initial=true},
    -- Pinned Immortal Sentries finish3002 completes registration and sets President.
    ['toau:1']={group='toau',from=1,to=2,key='toau:2',section=0x80},
    -- Phoenix 21dff3a01128c1905fd794ae667429beeae30cb4:
    -- scripts/missions/cop/1_1_The_Rites_of_Life.lua, Monberaux finish207.
    ['cop:110']={group='cop',from=110,to=118,key='cop:118',section=0xFFFF},
    -- Same pinned source: 1_2_Below_the_Arks reward.nextMission and
    -- cop/helpers.lua spireEventFinish complete118 after the first new crag.
    ['cop:118']={group='cop',from=118,to=128,key='cop:128',section=0xFFFF},
}}
-- Phoenix source 197a6cf3092fa21bb08c41b8a24c1358b875bed0:
-- scripts/missions/cop/{1_3..8_4} reward.nextMission, matched to the
-- mission_data IDs. These are fixed story edges, not inferred arithmetic.
for _,pair in ipairs({
    {128,138},
    {138,218},
    {218,228},
    {228,238},
    {238,248},
    {248,258},
    {258,318},
    {318,325},
    {325,350},
    {350,358},
    {358,368},
    {368,418},
    {418,428},
    {428,438},
    {438,448},
    {448,518},
    {518,530},
    {530,578},
    {578,618},
    {618,628},
    {628,638},
    {638,648},
    {648,718},
    {718,728},
    {728,738},
    {738,748},
    {748,800},
    {800,818},
    {818,828},
    {828,840},
    {840,850},
})do
    local a,b=pair[1],pair[2]
    M.edges['cop:'..a]={group='cop',from=a,to=b,key='cop:'..b,section=0xFFFF}
end

local sessions=setmetatable({},{__mode='k'})
local function owner_ok(v)return type(v)=='string' and v~=''end
local function integer(v,lo,hi)return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
local function group_for(key)
    local row=Missions.data.by_key[key];return row and row.group
end
local function hidden(c,key)
    return type(c.dismissals)=='table' and type(c.dismissals.uses)=='table' and c.dismissals.uses[key]~=nil
end
local function enabled(c)
    return not (type(c.tracker)=='table' and type(c.tracker.enabled)=='table' and c.tracker.enabled[1]==false)
end
function M.bind(c,owner)
    local run=sessions[c]
    if not run or run.owner~=owner then run={owner=owner};sessions[c]=run end
    if not owner_ok(owner)then run.transfers=nil;return false end
    local q=c.mission_chain
    if type(q)=='table' and q.version==1 and q.owner==owner and type(q.tracked)=='table' and type(q.paused)=='table'then return false end
    local paused={}
    -- Reusing a settings table for another character is not permission to
    -- continue that character's pins. Explicit pinning resumes the new owner.
    if type(q)=='table' and owner_ok(q.owner) and q.owner~=owner then
        for _,campaign in ipairs(Missions.data.campaigns)do paused[campaign.key]=true end
    end
    c.mission_chain={version=1,owner=owner,tracked={},paused=paused};run.transfers=nil;return true
end
local function ready(c,state)
    local run=sessions[c];local q=c.mission_chain
    return run and owner_ok(run.owner) and state and state.owner==run.owner and state.bound_config==c
        and type(q)=='table' and q.version==1 and q.owner==run.owner and type(q.tracked)=='table' and type(q.paused)=='table' and q,run
end
local function personal(c,q,key,edge)
    -- Hiding the overlay is only presentation. Explicit unpin/pausing, not MJ visibility, stops continuation.
    return q.paused[edge.group]~=true and type(c.mission_pins)=='table' and c.mission_pins[key]==true
        and not hidden(c,key) and not hidden(c,edge.key) and not Assist.helping(c,key) and not Assist.helping(c,edge.key)
end
local function live_current(state,key,edge)
    local s=state and state.missions
    if not s or type(s.seen)~='table' or not integer(s.seen[edge.section],1,2147483647) then return false end
    local status=Missions.status(state,key)
    return (s.current[edge.group]==edge.from or edge.group=='cop' and status.current) and (status.current or edge.initial==true and status.initial)
        and not status.saved and not status.completed
end
local function receipt(q,key,edge,now)
    local r=q.tracked[key]
    return type(r)=='table' and r.raw==edge.from and r.source=='fresh_current_journal'
        and integer(r.seen_at,0,now)
end
local function arm(q,key,edge,now)
    if receipt(q,key,edge,now)then return false end
    q.tracked[key]={raw=edge.from,seen_at=now,source='fresh_current_journal'};return true
end
-- Used by every explicit personal pin/unpin control. Unpin is a persistent
-- chain pause, including after the pin has moved to its successor.
function M.set_pinned(c,state,key,value)
    if not Missions.data.by_key[key] or type(value)~='boolean'then return false end
    Missions.ensure(c);c.mission_pins[key]=value or nil
    local group=group_for(key);if not group then return true end
    M.bind(c,state and state.owner)
    local q,run=ready(c,state);if not q then return true end
    if value and Assist.helping(c,key)then return true end
    q.paused[group]=not value or nil
    for from,edge in pairs(M.edges)do if edge.group==group then q.tracked[from]=nil end end
    for from,edge in pairs(first_clear)do if edge.group==group then q.tracked[from]=nil end end
    run.transfers=nil
    require('mission_handoff').pin_changed(c,state,key,value)
    local edge=M.edges[key]
    if value and edge and personal(c,q,key,edge) and live_current(state,key,edge)then arm(q,key,edge,os.time())end
    return true
end
-- City missions have a genuine NONE gap between assignments and lasting
-- completion bits, not CoP's monotonic mission number. Requires independently
-- received current and completed sections; never use a saved bit or rank.
local function first_clear_current(c,state,edge)
    local m=state and state.missions
    if type(m)~='table' or type(m.seen)~='table' or type(m.current)~='table'
        or type(m.saved)~='table' or type(m.completed)~='table'
        or not integer(m.seen[edge.section],1,2147483647) or not integer(m.seen[edge.done_section],1,2147483647)
        or m.saved[edge.group] or edge.nation~=nil and m.nation~=edge.nation
        or type(m.completed[edge.group])~='string' or #m.completed[edge.group]~=8
        or type(m.postponed)~='table' or m.postponed[edge.group] then return end
    return Missions.current(state,edge.group), m.current[edge.group]
end
local function first_receipt(q,key,edge,now)
    local r=q.tracked[key]
    return type(r)=='table' and r.raw==edge.from and r.source=='fresh_first_clear_journal'
        and integer(r.seen_at,0,now)
end
local function first_arm(q,key,edge,now)
    if first_receipt(q,key,edge,now) then return false end
    q.tracked[key]={raw=edge.from,seen_at=now,source='fresh_first_clear_journal'}
    return true
end
local function first_candidates(c,section)
    local keys={}
    for key,pinned in pairs(c.mission_pins or {})do
        local edge=first_clear[key]
        if pinned==true and edge and (section==edge.section or section==edge.done_section or edge.nation~=nil and section==0xFFFF) then
            keys[#keys+1]=key
        end
    end
    return keys
end
local function first_clear_update(c,state,q,run,now,section)
    local changed=false
    -- Copy the small set of actual pins first. Transfer modifies the pin
    -- table, and scanning 119 unrelated campaign entries on every packet
    -- is unnecessary. Stable static route data never runs per-frame.
    for _,key in ipairs(first_candidates(c,section))do
        local edge=first_clear[key]
        if not personal(c,q,key,{group=edge.group,key=key}) then
            if q.tracked[key]~=nil then q.tracked[key]=nil;changed=true end
        else
            local current,raw=first_clear_current(c,state,edge)
            -- A missing lane is unknown, never a transition. On an observed
            -- nation switch discard the prior city's witness.
            if edge.nation~=nil and type(state.missions.nation)=='number' and state.missions.nation~=edge.nation then
                if q.tracked[key]~=nil then q.tracked[key]=nil;changed=true end
            elseif raw~=nil then
                local status=Missions.status(state,key)
                if current and current.key==key then
                    if status.completed==false and (status.current or status.initial) then changed=first_arm(q,key,edge,now) or changed
                    elseif status.completed==true and first_receipt(q,key,edge,now) and q.tracked[key].idle_verified then
                        -- A new acceptance of the same already-cleared assignment
                        -- after confirmed NONE is a replay, not continuation.
                        q.tracked[key]=nil;changed=true
                    end
                elseif current and edge.targets[current.key] then
                    local target=Missions.status(state,current.key)
                    if target.current and target.completed==false and status.completed==true
                        and (not edge.repeatable or first_receipt(q,key,edge,now))
                        and personal(c,q,key,{group=edge.group,key=current.key}) then
                        changed=M.transfer(c,state,key,current.key,edge.group) or changed
                    elseif target.completed==true and q.tracked[key]~=nil then
                        q.tracked[key]=nil;changed=true
                    end
                    -- Current successor may arrive before its source completion
                    -- bit. Keep the prior witness until the completion section.
                elseif raw==65535 and status.completed==true and first_receipt(q,key,edge,now) then
                    if not q.tracked[key].idle_verified then q.tracked[key].idle_verified=true;changed=true end
                elseif raw~=65535 and q.tracked[key]~=nil then
                    q.tracked[key]=nil;changed=true
                end
            end
        end
    end
    return changed
end
local function accepted_first_clear_packet(c,state,e,section,snapshot,transaction)
    local m=state.missions
    if not transaction or transaction.data~=e.data or transaction.section~=section
        or transaction.state~=state or transaction.missions~=m
        or not integer(transaction.generation,0,2147483646)
        or m.seen[section]~=transaction.generation+1 then return false end
    if section==0xFFFF then
        if m.nation~=snapshot.nation then return false end
        for _,g in ipairs({'sandoria','bastok','windurst','zilart'})do
            if m.current[g]~=snapshot.current[g] or m.postponed[g]~=snapshot.postponed[g] then return false end
        end
    elseif section==0x80 then
        if m.current.toau~=snapshot.current.toau then return false end
    elseif section==0xD0 or section==0xD8 then
        local groups=section==0xD0 and {'sandoria','bastok','windurst','zilart'} or {'toau'}
        for _,g in ipairs(groups)do if m.completed[g]~=snapshot.completed[g] or m.saved[g] then return false end end
    else return false end
    return true
end
-- While the actual city journal is NONE, retain a witnessed first-clear
-- personal pin as a continuation prompt. Do not choose or pin a future
-- assignment, predict rank-point eligibility, or revive terminal/replay pins.
function M.waiting_city(c,state,key)
    local q=ready(c,state);local edge=first_clear[key]
    if not q or not edge or edge.nation==nil or not personal(c,q,key,{group=edge.group,key=key})
        or not first_receipt(q,key,edge,os.time()) then return end
    local _,raw=first_clear_current(c,state,edge)
    if raw~=65535 or Missions.status(state,key).completed~=true then return end
    local choices={}
    for target in pairs(edge.targets)do
        local status=Missions.status(state,target)
        if status.completed==false and personal(c,q,key,{group=edge.group,key=target}) then
            choices[#choices+1]=Missions.data.by_key[target]
        end
    end
    if #choices==0 then return end
    table.sort(choices,function(a,b)return a.id<b.id end)
    return choices
end
-- Used by the short-lived generic handoff observer to avoid bypassing this
-- explicit first-clear policy, including arbitrary or historical city replays.
function M.first_clear_policy(from)
    return first_clear[from]~=nil or (Missions.data.by_key[from] and Missions.data.campaign_by_key[Missions.data.by_key[from].group].nation~=nil) or false
end
function M.reviewed_successor(from,to)
    local edge=first_clear[from]
    return edge~=nil and edge.targets[to]==true
end
-- Preserve a live pre-update receipt during upgrade. No pins move here; the
-- matching accepted journal state is required by incoming after ingestion.
function M.before(c,state,event,owner,now)
    require('mission_handoff').before(c,state,event,owner,now)
    if not owner_ok(owner) or not state or state.owner~=owner or state.bound_config~=c
        or not integer(now,0,4102444800)then return false end
    local prior=sessions[c];if prior then prior.first_transaction=nil end
    local e=require('packet_event').read(event)
    if not e or e.id~=0x056 or e.size~=40 then return false end
    local snapshot=Missions.new();if not Missions.ingest(snapshot,e)then return false end
    local lo,hi=e.data:byte(37,38);local section=lo+hi*256
    local changed=M.bind(c,owner);local q,run=ready(c,state);if not q then return changed end
    if section==0xFFFF or section==0xD0 or section==0x80 or section==0xD8 then
        run.first_transaction={data=e.data,section=section,state=state,missions=state.missions,generation=state.missions.seen[section] or 0}
        -- A player can pin a mission after its journal snapshots arrived.
        -- Preserve that incomplete-current witness before a completion packet.
        for _,key in ipairs(first_candidates(c,section))do
            local edge=first_clear[key]
            if personal(c,q,key,{group=edge.group,key=key}) then
                local current=first_clear_current(c,state,edge)
                local status=Missions.status(state,key)
                if current and current.key==key and status.completed==false and (status.current or status.initial) then
                    changed=first_arm(q,key,edge,now) or changed
                end
            end
        end
    end
    for key,edge in pairs(M.edges)do
        if edge.section==section and personal(c,q,key,edge) and live_current(state,key,edge)then
            changed=arm(q,key,edge,now) or changed
        end
    end
    return changed
end
-- Called after the actual detector accepted the same current-mission section.
function M.incoming(c,state,event,owner,now)
    local handoff_changed=require('mission_handoff').incoming(c,state,event,owner,now)
    if not owner_ok(owner) or not state or state.owner~=owner or state.bound_config~=c
        or not integer(now,0,4102444800)then return handoff_changed end
    local e=require('packet_event').read(event)
    if not e or e.id~=0x056 or e.size~=40 then return handoff_changed end
    local lo,hi=e.data:byte(37,38);local section=lo+hi*256
    local snapshot=Missions.new();if not Missions.ingest(snapshot,e)then return handoff_changed end
    local q,run=ready(c,state)
    if q and run then
        local transaction=run.first_transaction;run.first_transaction=nil
        if accepted_first_clear_packet(c,state,e,section,snapshot,transaction) then
            handoff_changed=first_clear_update(c,state,q,run,now,section) or handoff_changed
        end
    end
    local relevant=false;for _,edge in pairs(M.edges)do if edge.section==section then relevant=true;break end end
    if not relevant then return handoff_changed end
    local actual=state.missions
    if not actual or not actual.seen or not integer(actual.seen[section],1,2147483647)then return handoff_changed end
    for _,edge in pairs(M.edges)do if edge.section==section then
        if actual.current[edge.group]~=snapshot.current[edge.group] or actual.postponed[edge.group]~=snapshot.postponed[edge.group]
            or actual.saved[edge.group]then return handoff_changed end
    end end
    local changed=M.bind(c,owner) or handoff_changed;local q,run=ready(c,state);if not q then return changed end
    local next_state={missions=snapshot}
    for key,edge in pairs(M.edges)do if section==edge.section then
        if personal(c,q,key,edge)then
            local raw=snapshot.current[edge.group]
            local source_status=Missions.status(next_state,key)
            local successor_status=Missions.status(next_state,edge.key)
            local cop_recovery=edge.group=='cop' and not snapshot.postponed.cop
                and source_status.completed==true and successor_status.current==true
            if (raw==edge.from or edge.group=='cop' and source_status.current)
                and (source_status.current or edge.initial==true and source_status.initial) then
                changed=arm(q,key,edge,now) or changed
            elseif successor_status.current and ((raw==edge.to and receipt(q,key,edge,now)) or cop_recovery) then
                -- Transfer only the pin/focus. All personal, helper and detected
                -- checkpoint records are intentionally untouched.
                c.mission_pins[key]=nil;c.mission_pins[edge.key]=true;q.tracked[key]=nil
                -- The successor is freshly current while its transferred pin
                -- is active. Save that receipt atomically for an immediate reload.
                local following=M.edges[edge.key]
                if following and personal(c,q,edge.key,following)then arm(q,edge.key,following,now)end
                if type(c.tracker)=='table' and c.tracker.focus=='mission:'..key then c.tracker.focus='mission:'..edge.key end
                if type(c.missions)=='table' and c.missions.selected==key then c.missions.selected=edge.key end
                run.transfers=run.transfers or {}
                -- A second verified handoff can happen before an earlier echo
                -- expires. Retain each source token along this witnessed path.
                for _,prior in pairs(run.transfers)do
                    if prior.state==state and prior.to==key then prior.to=edge.key end
                end
                run.transfers[key]={from=key,to=edge.key,group=edge.group,state=state};changed=true
            elseif q.tracked[key]~=nil then q.tracked[key]=nil;changed=true end
        elseif q.tracked[key]~=nil then q.tracked[key]=nil;changed=true end
    end end
    return changed
end
-- The caller must hold a fresh source epoch (or a reviewed durable edge receipt).
-- This operation moves presentation intent only and never writes mission history.
function M.can_continue(c,state,from,to,group)
    local q=ready(c,state);local a,b=Missions.data.by_key[from],Missions.data.by_key[to]
    return q~=nil and a~=nil and b~=nil and a.group==group and b.group==group
        and personal(c,q,from,{group=group,key=to}) or false
end
function M.intent(c,state,key)
    local row=Missions.data.by_key[key]
    if not row or not M.can_continue(c,state,key,key,row.group)then return end
    return {key=key,group=row.group,focus=type(c.tracker)=='table' and c.tracker.focus=='mission:'..key,
        selected=type(c.missions)=='table' and c.missions.selected==key}
end
function M.transfer(c,state,from,to,group,intent)
    if from==to or not M.can_continue(c,state,from,to,group) or not Missions.status(state,to).current then return false end
    local q,run=ready(c,state)
    c.mission_pins[from]=nil;c.mission_pins[to]=true;q.tracked[from]=nil
    local edge=M.edges[to]
    if edge and personal(c,q,to,edge)then arm(q,to,edge,os.time())end
    if type(c.tracker)=='table' and c.tracker.focus=='mission:'..from and (not intent or intent.focus)then c.tracker.focus='mission:'..to end
    if type(c.missions)=='table' and c.missions.selected==from and (not intent or intent.selected)then c.missions.selected=to end
    run.transfers=run.transfers or {}
    for _,prior in pairs(run.transfers)do if prior.state==state and prior.to==from then prior.to=to end end
    run.transfers[from]={from=from,to=to,group=group,state=state}
    return true
end
-- Display-only handoff evidence preserves the existing completion echo after
-- automatic unpin. It is session/state-bound and is never restored on reload.
function M.successor(c,state,key)
    local q,run=ready(c,state);local t=run and run.transfers and run.transfers[key]
    if not q or not t or t.state~=state or t.from~=key or q.paused[t.group]==true or not enabled(c)then return false end
    if type(c.mission_pins)~='table' or c.mission_pins[t.to]~=true or hidden(c,key) or hidden(c,t.to)
        or Assist.helping(c,key) or Assist.helping(c,t.to)then return false end
    return Missions.status(state,t.to).current==true and t.to or nil
end
function M.continued(c,state,key)return type(M.successor(c,state,key))=='string'end
return M
