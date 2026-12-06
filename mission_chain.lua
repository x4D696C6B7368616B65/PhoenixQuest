-- Continue only a personal mission witnessed while pinned/current, then freshly
-- confirmed at an explicitly reviewed successor. Never populate history or
-- eligibility, choose a numerically adjacent ID, check a step, or award XP.
local Missions=require('missions')
local Assist=require('mission_assist')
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
    return enabled(c) and q.paused[edge.group]~=true and type(c.mission_pins)=='table' and c.mission_pins[key]==true
        and not hidden(c,key) and not hidden(c,edge.key) and not Assist.helping(c,key) and not Assist.helping(c,edge.key)
end
local function live_current(state,key,edge)
    local s=state and state.missions
    if not s or type(s.seen)~='table' or not integer(s.seen[edge.section],1,2147483647) then return false end
    local status=Missions.status(state,key)
    return s.current[edge.group]==edge.from and (status.current or edge.initial==true and status.initial)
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
    run.transfers=nil
    require('mission_handoff').pin_changed(c,state,key,value)
    local edge=M.edges[key]
    if value and edge and personal(c,q,key,edge) and live_current(state,key,edge)then arm(q,key,edge,os.time())end
    return true
end
-- Preserve a live pre-update receipt during upgrade. No pins move here; the
-- matching accepted journal state is required by incoming after ingestion.
function M.before(c,state,event,owner,now)
    require('mission_handoff').before(c,state,event,owner,now)
    if not owner_ok(owner) or not state or state.owner~=owner or state.bound_config~=c
        or not integer(now,0,4102444800)then return false end
    local e=require('packet_event').read(event)
    if not e or e.id~=0x056 or e.size~=40 then return false end
    local snapshot=Missions.new();if not Missions.ingest(snapshot,e)then return false end
    local lo,hi=e.data:byte(37,38);local section=lo+hi*256
    local changed=M.bind(c,owner);local q=ready(c,state);if not q then return changed end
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
    local relevant=false;for _,edge in pairs(M.edges)do if edge.section==section then relevant=true;break end end
    if not relevant then return handoff_changed end
    local snapshot=Missions.new();if not Missions.ingest(snapshot,e)then return handoff_changed end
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
            if raw==edge.from and (Missions.status(next_state,key).current or edge.initial==true and Missions.status(next_state,key).initial) then
                changed=arm(q,key,edge,now) or changed
            elseif raw==edge.to and receipt(q,key,edge,now) and Missions.status(next_state,edge.key).current then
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
