-- Saved personal progress is independent from passive, current journal flags.
-- No packet writes, clicks or trades. Mapped evidence is recorded separately.
local D=require('detector')
local P=require('preferences')
local J=require('journal')
local I=require('inventory')
local Wait=require('wait_timers')
local Checklist=require('quest_checklist_view')
local M={guides=require('quest_guides')}
local levels_ok,level_data=pcall(require,'quest_levels')
M.levels=levels_ok and level_data or {}
local function split(key)
    if type(key)~='string' then return nil,nil end
    local p,id=key:match('^(%d+):(%d+)$');return tonumber(p),tonumber(id)
end
local function valid(key) local p,id=split(key);return D.valid(p,id) end
-- The live objective needs the actual target and district, not just a zone
-- proximity label. Keep landmarks and map subsections from the authored step.
M.location=require('step_locations').format
local function copy_done(done)
    local out={};for k,v in pairs(done or {}) do if v==true then out[k]=true end end;return out
end
local function copy_evidence(values)
    local out={}
    for id,v in pairs(values or {}) do
        if type(v)=='table' then out[id]={rule_id=v.rule_id,seen_at=v.seen_at,owner=v.owner} end
    end
    return out
end
-- Repair only displaced scalar containers. Valid tables, including unknown
-- fields, keep their identity; evidence/XP ledgers are never reconstructed.
local normalized=setmetatable({},{__mode='k'})
local function scalar(v)
    local t=type(v);return t=='string' or t=='number' or t=='boolean'
end
local function equal(a,b)return a==b or type(a)=='number' and type(b)=='number' and a~=a and b~=b end
local function preserve(c,path,value)
    local q=c.step_detection;local rank=c.mog_rank
    local owner=type(q)=='table' and q.evidence_owner
    if type(owner)~='string' or owner=='' then owner=type(rank)=='table' and rank.owner end
    if type(owner)~='string' then owner=nil end
    local archive=c.quest_steps_recovery
    if archive~=nil and type(archive)~='table' and not scalar(archive)then return false end
    if type(archive)~='table' or archive.version~=1 or type(archive.entries)~='table' then
        -- Keep any pre-existing value under this new recovery field intact.
        archive={version=1,entries={},previous=archive};c.quest_steps_recovery=archive
    end
    for _,row in pairs(archive.entries)do
        if type(row)=='table' and row.owner==owner and row.value_type==type(value) and equal(row.value,value) and type(row.path)=='table' and #row.path==#path then
            local same=true;for i,part in ipairs(path)do if not equal(row.path[i],part)then same=false;break end end
            if same then return true end
        end
    end
    archive.entries[#archive.entries+1]={owner=owner,path=path,value_type=type(value),value=value}
    return true
end
local function repair(c,parent,key,record_key,field)
    local value=parent[key]
    -- Functions/userdata/threads cannot originate in serialized settings. Leave
    -- those unsupported runtime mutations alone rather than archive them.
    if value==nil or type(value)=='table' or not scalar(value)then return false end
    local path={'quest_steps'}
    if parent~=c then path[2]='progress' end
    if record_key~=nil then path[3]=record_key;if field then path[4]=field end end
    if not preserve(c,path,value)then return false end
    parent[key]={};return true
end
local function repair_record(c,progress,key)
    local changed=repair(c,progress,key,key)
    if changed then progress[key]={done={},history={},manual_complete=false} end
    local r=progress[key]
    if type(r)=='table'then
        changed=repair(c,r,'done',key,'done') or changed
        changed=repair(c,r,'history',key,'history') or changed
    end
    return changed
end
local function die_valid(c,t)
    return not t or require('die_cast_step_history').valid(c,t)
end
local function allocate_default(c,t,field,parent,key,value)
    if t then local h=require('die_cast_step_history');local allocated=h.allocate(c,t,field,parent,key);return allocated and h.valid(c,t)end
    parent[key]=value;return true
end
function M.normalize(c,force,die_token)
    if not die_valid(c,die_token)then return false end
    local die_guarded=require('die_cast_step_history').normalize(c)
    if not die_valid(c,die_token)then return false end
    require('rock_bottom_step_history').capture(c)
    if not die_valid(c,die_token)then return false end
    -- The Got It All guard captures raw identity/proof before normalization can
    -- turn malformed evidence into nil or copy unsupported checks into Undo.
    local guarded=require('toau_prior_scene_detection').before_steps_normalize(c)
    if not die_valid(c,die_token)then return false end
    local changed=repair(c,c,'quest_steps') or guarded or die_guarded
    local q=c.quest_steps;if type(q)~='table'then require('rock_bottom_step_history').normalized(c);return changed end
    changed=repair(c,q,'progress') or changed
    local progress=q.progress;if type(progress)~='table'then require('rock_bottom_step_history').normalized(c);return changed end
    local seen=normalized[c]
    if force or not seen or seen.q~=q or seen.progress~=progress then
        for key in pairs(progress)do changed=repair_record(c,progress,key) or changed end
        normalized[c]={q=q,progress=progress}
    end
    if not die_valid(c,die_token)then return false end
    changed=require('blu_guide_migration').migrate(c) or changed
    if not die_valid(c,die_token)then return false end
    require('rock_bottom_step_history').normalized(c)
    return changed
end
function M.ensure(c,die_token)
    M.normalize(c,nil,die_token)
    if not die_valid(c,die_token)then return nil end
    if c.quest_steps==nil and not allocate_default(c,die_token,'quest',c,'quest_steps',{})then return nil end
    local q=c.quest_steps
    q.version=q.version or 1
    if q.progress==nil and not allocate_default(c,die_token,'progress',q,'progress',{})then return nil end
    q.hidden_categories=q.hidden_categories or {}
    q.level_filter=q.level_filter or {0};q.level_basis=q.level_basis or {0};q.level_window=q.level_window or {5}
    q.guides_only=q.guides_only or {false}
    if not die_valid(c,die_token)then return nil end
    require('blu_guide_migration').migrate(c)
    if not die_valid(c,die_token)then return nil end
    return q
end
function M.record(c,key,die_token)
    local q=M.ensure(c,die_token)
    if not q or not die_valid(c,die_token)then return nil end
    if not valid(key) then return nil end
    if not die_valid(c,die_token)then return nil end
    repair_record(c,q.progress,key)
    if not die_valid(c,die_token)then return nil end
    if q.progress[key]==nil and not allocate_default(c,die_token,'record',q.progress,key,{done={},history={},manual_complete=false})then return nil end
    local r=q.progress[key]
    if r.done==nil and not allocate_default(c,die_token,'done',r,'done',{})then return nil end
    if r.history==nil and not allocate_default(c,die_token,'history',r,'history',{})then return nil end
    if type(r.detected)~='table'then
        if die_token then if not allocate_default(c,die_token,'detected',r,'detected',{})then return nil end
        else r.detected={} end
    end
    require('rock_bottom_step_history').normalized(c)
    if not die_valid(c,die_token)then return nil end
    require('toau_prior_scene_detection').after_steps_edit(c,key)
    if not die_valid(c,die_token)then return nil end
    return r
end
local function current(c,key)
    local progress=M.ensure(c).progress
    repair_record(c,progress,key)
    return progress[key] or {done={},history={},manual_complete=false}
end
local function capture_history(c,key)
    local detection=package.loaded.step_detection
    if not detection and (type(c.step_detection)=='table' or key=='88:37' or key=='104:92' or key=='120:129' or key=='104:17' or key=='128:5')then detection=require('step_detection')end
    if detection then detection.capture_history(c,key)end
    return detection
end
local function snapshot(r)
    r.history[#r.history+1]={timers=Wait.copy(r.timers),done=copy_done(r.done),detected=copy_evidence(r.detected),manual_complete=r.manual_complete==true,repeat_run=r.repeat_run==true}
    while #r.history>20 do table.remove(r.history,1) end
end
-- All personal checklist consumers share this projection. Helper sessions have
-- their own canonical route; neither view writes progress or migrates old IDs.
function M.effective_guide(c,key,context)
    return Checklist.guide(c,key,M.guides[key],context)
end
local function mark_step(c,key,step_id,done,now,source,die_token,entry_historical)
    if type(done)~='boolean' then return false end
    local Die=require('die_cast_step_history')
    if not Die.valid(c,die_token)then return false end
    local prior_scene=require('toau_prior_scene_detection')
    local manual_profile,manual_blocked=prior_scene.manual_check_profile(c,key,step_id,done,source)
    if not Die.valid(c,die_token)then return false end
    local rock_change=require('rock_bottom_step_history').begin_change(c,key)
    if not Die.valid(c,die_token)then return false end
    local guide=M.effective_guide(c,key);local found=false
    if not Die.valid(c,die_token)then return false end
    for _,step in ipairs(guide and guide.steps or {}) do if step.id==step_id then found=true;break end end
    if not found then return false end
    local r=M.record(c,key,die_token)
    if not Die.seal(c,die_token)then return false end
    if not Die.valid(c,die_token)then return false end
    if manual_blocked then return false end
    if not r or (r.done[step_id]==true)==done then return false end
    local detection=capture_history(c,key)
    if manual_profile and not prior_scene.confirm_manual_check(c,key,step_id,manual_profile)then return false end
    if not Die.valid(c,die_token)then return false end
    if not done and detection and not die_token then detection.suppress(c,key,step_id)end
    local historical=done and detection and detection.historical(c,key,step_id)
    historical=done and(entry_historical or historical)
    if not Die.valid(c,die_token)then return false end
    if die_token then
        -- The helper validates and commits privately, including denial/manual
        -- suppression. No protected write or finish notification follows it.
        return Die.commit(c,die_token)
    end
    snapshot(r);r.done[step_id]=done or nil
    Die.finished(c,key,step_id,die_token)
    require('toau_prior_scene_detection').after_steps_edit(c,key)
    if not historical then Wait.trigger(c,'quest',key,step_id,done,now,source or 'manual checkpoint')end
    if done then require('wait_notice_state').completed(c,'quest',key,step_id)end
    if done then M.ensure(c).focus_key=key;if not historical and not Checklist.no_step_xp(key,step_id) then require('mog_rank').step(c,key,'quest',step_id,now)end end
    if done and not historical then require('quest_progress_notifications').completed_step(c,key,step_id,source)end
    if not die_token then r.detected[step_id]=nil end
    -- A correction reopens only the personal checklist, never the server flag.
    if not done and not die_token then r.manual_complete=false end
    require('rock_bottom_step_history').changed(c,key,rock_change,true,step_id=='accept' and source==nil and 'accept' or 'other',historical)
    return true
end
function M.mark_step(c,key,step_id,done,now,source)
    if type(done)~='boolean'then return false end
    local Die=require('die_cast_step_history')
    return Die.run(c,key,step_id,done,now,source,mark_step)
end
function M.mark_detected(c,key,step_id,evidence,observed_at)
    if observed_at~=nil then
        local rule=require('step_events').by_id[evidence.rule_id]
        if not rule or rule.respect_mode~=true or rule.no_xp~=true or rule.prior_state_confirmation~=true or
            type(observed_at)~='number' or observed_at%1~=0 or observed_at<0 or observed_at>4102444800 or evidence.seen_at~=observed_at then return false end
    end
    if Checklist.manual_only(key,step_id) or Checklist.is_repeat(c,key) then return false end
    if require('quest_assist').helping(c,key,observed_at) then return false end
    if not M.mark_step(c,key,step_id,true,evidence.seen_at,'confirmed checkpoint') then return false end
    M.record(c,key).detected[step_id]={rule_id=evidence.rule_id,seen_at=evidence.seen_at,owner=evidence.owner}
    return true
end
function M.mark_complete(c,key,done)
    if type(done)~='boolean' then return false end
    local rock_change=require('rock_bottom_step_history').begin_change(c,key)
    local r=M.record(c,key)
    if not r or (r.manual_complete==true)==done then return false end
    capture_history(c,key)
    snapshot(r);r.manual_complete=done
    if done then require('wait_notice_state').invalidate_key(c,'quest',key)end
    if done then require('mog_rank').complete(c,key,'quest')end
    local shared=require('quest_assist').session(c,key)
    if done and shared and shared.mode=='quest' then require('quest_assist').finish(c,key)end
    require('rock_bottom_step_history').changed(c,key,rock_change,true,'other')
    return true
end
function M.has_undo(c,key) return #(current(c,key).history or {})>0 end
function M.undo(c,key)
    require('die_cast_step_history').invalidate(c,key)
    local rock_change=require('rock_bottom_step_history').begin_change(c,key)
    require('rock_bottom_step_history').before_undo(c,key,rock_change)
    local notice_changed=require('wait_notice_state').invalidate_key(c,'quest',key)
    local r=M.record(c,key);if not r then return false end
    if #r.history==0 then return notice_changed end
    local detection=capture_history(c,key)
    local prior=table.remove(r.history);if not prior then return false end
    if detection then for id,done in pairs(r.done)do if done and not (prior.done or {})[id]then detection.suppress(c,key,id)end end end
    r.timers=Wait.copy(prior.timers);r.done=copy_done(prior.done);r.detected=copy_evidence(prior.detected);r.manual_complete=prior.manual_complete==true;r.repeat_run=prior.repeat_run==true;require('toau_prior_scene_detection').after_steps_edit(c,key,prior);require('die_cast_step_history').after_undo(c,key,prior);require('rock_bottom_step_history').changed(c,key,rock_change,false,'undo');return true
end
function M.reset(c,key)
    require('die_cast_step_history').invalidate(c,key)
    local rock_change=require('rock_bottom_step_history').begin_change(c,key)
    local notice_changed=require('wait_notice_state').invalidate_key(c,'quest',key)
    local r=M.record(c,key);if not r then return false end
    if not next(r.done) and not next(r.timers or {}) and not r.manual_complete and not r.repeat_run then return notice_changed end
    local detection=capture_history(c,key)
    if detection then for id,done in pairs(r.done)do if done then detection.suppress(c,key,id)end end end
    snapshot(r);r.timers={};r.done={};r.detected={};r.manual_complete=false;r.repeat_run=false;require('toau_prior_scene_detection').after_steps_edit(c,key);require('rock_bottom_step_history').changed(c,key,rock_change,true,'reset');return true
end
-- Explicit opt-in starts a personal repeat checklist. The lifetime journal bit
-- stays visible but cannot finish this run. Only reviewed repeatable guides opt in.
function M.start_repeat(c,state,key)
    local g=M.guides[key]
    if not g or g.repeatable~=true or not M.status(c,state,key).completed then return false end
    local r=M.record(c,key);if not r then return false end
    require('wait_notice_state').invalidate_key(c,'quest',key)
    capture_history(c,key)
    snapshot(r);r.timers={};r.done={};r.detected={};r.manual_complete=false;r.repeat_run=true;return true
end
-- Navigation only: the inserted Hatchet preparation must not displace an
-- existing Treant route. Starter-material checks keep their original semantics.
-- Explicit corrections/ignored suggestions remain authoritative. Forger alone
-- cannot supersede Hatchet preparation: the Treant route may still be ahead.
function M.preparation_passed(c,key,step,r)
    if key~='120:129' or step~='hatchet-prep'then return false end
    r=r or current(c,key)
    if r.done[step] or r.repeat_run then return false end
    local q=type(c.step_detection)=='table' and c.step_detection or {}
    local overrides=type(q.manual_overrides)=='table' and q.manual_overrides[key]
    local rows=type(q.observations)=='table' and q.observations[key]
    local row=type(rows)=='table' and rows[step]
    if type(overrides)=='table' and overrides[step]==true or type(row)=='table' and row.status=='dismissed'then return false end
    for _,id in ipairs({'treant','branch','materials','wait','reward'})do
        if r.done[id]==true then return true end
    end
    return false
end
-- Navigation only for reviewed PUP/COR route guidance. Actual downstream
-- quest proof can move the next-action card without asserting a path or key.
-- Required story conversations and COR's post-unlock followup are never skipped.
local cor_routes={travel=true,key=true,irongates=true,talacca=true}
-- Each allowed producer is already at/past Talacca: exact qm1 scene2, the
-- Hexagun award stage, or quest completion. Generic ship/manual checks, Whitegate
-- Mafwahb647 and the unfinished ship211 scene are deliberately insufficient.
local cor_route_proofs={
    {'ship','cor-ship-finished'}, {'ship','cor-hexagun-prior'},
    {'ship','cor-completed-prior'}, {'hexagun','cor-hexagun'},
    {'hexagun','cor-hexagun-owned'}, {'hexagun','cor-completed-prior'},
    {'unlock','cor-completed-unlocked'},
}
-- Exact later source evidence may bypass obsolete route/preparation guidance
-- on the next-action card without checking it or granting rank XP.
local tav_route_proofs={
 ['112:68']={key={{'floorplans','dialogue-ki-112-68-605'},{'floorplans','dialogue-112-68-228-prior'}}},
 ['112:69']={step2={{'step4','dialogue-112-69-234-prior'}},step3={{'step4','dialogue-112-69-234-prior'}}},
 ['112:77']={step3={{'step5','dialogue-112-77-534-prior'},{'step5','dialogue-ki-112-77-704'}}},
 ['112:81']={step2={{'step5','dialogue-112-81-572-prior'}},step3={{'step5','dialogue-112-81-572-prior'}},step4={{'step5','dialogue-112-81-572-prior'}}},
 ['112:82']={step2={{'step3','dialogue-journal-112-82-accepted'},{'step3','bounded-journal-112-82-accepted'}}},
 ['112:83']={step2={{'step3','dialogue-journal-112-83-accepted'},{'step3','bounded-journal-112-83-accepted'}}},
}
function M.route_passed(c,state,key,step,r)
    local tav=tav_route_proofs[key] and tav_route_proofs[key][step]
    if not (tav or key=='128:7' and step=='travel' or key=='128:6' and cor_routes[step]) or type(state)~='table' or
        type(c)~='table' or state.bound_config~=c or type(state.owner)~='string' or state.owner=='' or
        type(c.mog_rank)~='table' or c.mog_rank.owner~=state.owner then return false end
    local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
    r=r or type(progress)=='table' and progress[key]
    if type(r)~='table' or type(r.done)~='table' or r.done[step] or r.repeat_run then return false end
    local sessions=type(c.quest_shares)=='table' and c.quest_shares.sessions
    local session=type(sessions)=='table' and sessions[key]
    if type(session)=='table' and session.active==true and session.mode=='help' then return false end
    local q=type(c.step_detection)=='table' and c.step_detection
    if not q or q.evidence_owner~=state.owner or type(q.mode)~='table' or q.mode[1]==0 then return false end
    local overrides=type(q.manual_overrides)=='table' and q.manual_overrides[key]
    local rows=type(q.observations)=='table' and q.observations[key]
    local row=type(rows)=='table' and rows[step]
    if type(overrides)=='table' and overrides[step]==true or type(row)=='table' and row.status=='dismissed' then return false end
    local detection=package.loaded.step_detection
    if not detection or type(detection.applied_no_xp)~='function' then return false end
    if tav then
        for _,proof in ipairs(tav)do
            if detection.applied_no_xp(c,key,proof[1],proof[2])then return true end
        end
    elseif key=='128:6' then
        for _,proof in ipairs(cor_route_proofs)do
            if detection.applied_no_xp(c,key,proof[1],proof[2])then return true end
        end
    else
        for _,id in ipairs({'automaton','repair','day-change','reward'})do
            if detection.applied_no_xp(c,key,id)then return true end
        end
    end
    return false
end
-- Stash Next projection uses current statue possession at either end of this
-- route and the existing applied observations. It cannot check manual rows.
local stash_outbound={prepare=true,['leave-norg']=true,['first-drop']=true,
    ['silver-door']=true,['open-silver-door']=true,['second-drop']=true,['storage-door']=true}
local function stash_route(c,state,r)
    if type(r.done)~='table' or r.manual_complete or r.repeat_run or not r.done['collect-statue']then return nil end
    local shares=type(c.quest_shares)=='table' and c.quest_shares.sessions
    local help=type(shares)=='table' and shares['120:136']
    if type(help)=='table' and help.active==true and help.mode=='help'then return nil end
    local observer,detection=package.loaded.stash_sam_detection,package.loaded.step_detection
    if not observer or not detection then return nil end
    local zone=observer.navigation_zone(c,state,os.time())
    if zone~=176 and zone~=252 or not detection.applied_no_xp(c,'120:136','collect-statue','stash-statue-owned')then return nil end
    if zone==252 and not detection.applied_no_xp(c,'120:136','return-norg','stash-norg-statue')then return nil end
    -- Do not send a player who already checked the return toward a turn-in in
    -- a different zone, or recreate a manually completed turn-in objective.
    if zone==176 and r.done['return-norg'] or r.done['turn-in']then return nil end
    return zone
end
local function stash_route_passed(c,zone,id)
    if not zone or not stash_outbound[id]then return false end
    local q=c.step_detection -- Bound by stash_route and the applied-proof read.
    local entries=type(q.manual_overrides)=='table' and q.manual_overrides['120:136']
    local observations=type(q.observations)=='table' and q.observations['120:136']
    local row=type(observations)=='table' and observations[id]
    return not (type(entries)=='table' and entries[id]==true or type(row)=='table' and row.status=='dismissed')
end
function M.status(c,state,key)
    local p,id=split(key);local a,live
    if state and D.valid(p,id) then a=D.flag(state,'active',p,id);live=D.flag(state,'completed',p,id) end
    local r=current(c,key);local g=M.effective_guide(c,key)
    if key=='128:5' and g and not require('quest_assist').helping(c,key) then g=require('waoud_offering').guide(c,g)end
    local repeat_run=g and g.repeatable==true and r.repeat_run==true or false
    local out={guide=g,active=a,live_complete=live,saved_complete=state and state.saved and state.saved[p]==true,manual_complete=r.manual_complete==true,repeat_run=repeat_run,
        completed=(live==true and not repeat_run) or r.manual_complete==true,known=a~=nil and live~=nil,done=0,total=g and #g.steps or 0}
    local stash_zone=key=='120:136' and not out.completed and stash_route(c,state,r)
    for index,step in ipairs(g and g.steps or {}) do
        if r.done[step.id] then out.done=out.done+1
        elseif not out.next_step and not stash_route_passed(c,stash_zone,step.id)
            and not M.preparation_passed(c,key,step.id,r) and not M.route_passed(c,state,key,step.id,r) then out.next_step=step;out.next_index=index end
    end
    if repeat_run then out.label=r.manual_complete and 'Repeat run complete (manual)' or 'Repeat run in progress (manual)'
    elseif live then out.label=state.saved and state.saved[p] and 'Completed (saved journal)' or 'Completed (journal)'
    elseif r.manual_complete then out.label='Completed (manual; journal '..(live==nil and 'unknown)' or 'not completed)')
    elseif a then out.label=live==nil and 'Active / completion unknown' or 'Active'
    elseif a==false and live==false then out.label='Not active'
    else out.label='Awaiting journal' end
    out.journal_or_manual_complete=out.completed
    -- Required reward work is a separate view of an already completed journal.
    out.reward_tail=require('quest_reward_tail').view(c,state,key,g,r.done or {},repeat_run)
    if out.reward_tail then
        local tail=out.reward_tail
        out.label=out.label..' | '..tail.label
        if tail.active then out.completed=false;out.next_step=tail.next_step;out.next_index=tail.next_index end
    end
    -- Finishing the checklist is not proof that the reward was received.
    if out.completed then out.next_step=nil;out.next_index=nil end
    return out
end
function M.checklist_label(status,next_index)
    local label=status.done..'/'..status.total..' Steps Checked'
    local index=next_index or status.next_index
    return index and (label..' | Next: '..index) or label
end
local function category_label(id)
    local p=id:match('^region:(%d+)$')
    if p then return D.logs[tonumber(p)] and ('Region: '..D.logs[tonumber(p)].name) or id end
    if id=='state:completed' then return 'Completed quests (journal or manual)' end
    if id=='repeat:repeatable' then return 'Repeatable reference quests' end
    if id=='guide:unmapped' then return 'Quests without a step guide' end
    return id:gsub('^category:','Guide category: '):gsub('^activity:','Reference activity: ')
end
function M.categories(c,state,key)
    local out={};local p=split(key)
    local function add(id) out[#out+1]={id=id,label=category_label(id)} end
    if D.logs[p] then add('region:'..p) end
    local g=M.guides[key];local reference=J.data[key]
    if g and g.category then add('category:'..g.category) elseif not g then add('guide:unmapped') end
    if reference and reference.activity then add('activity:'..reference.activity) end
    if (g and g.repeatable) or (reference and reference.repeat_status=='Repeatable (conditions)') then add('repeat:repeatable') end
    if M.status(c,state,key).journal_or_manual_complete then add('state:completed') end
    return out
end
function M.hide_category(c,id,hide)
    if type(id)~='string' or type(hide)~='boolean' then return false end
    local q=M.ensure(c);if (q.hidden_categories[id]==true)==hide then return false end
    q.hidden_categories[id]=hide or nil;return true
end
function M.hidden_categories(c)
    local out={}
    for id,value in pairs(M.ensure(c).hidden_categories) do if value then out[#out+1]={id=id,label=category_label(id)} end end
    table.sort(out,function(a,b)return a.label<b.label end);return out
end
function M.hidden(c,state,key)
    if require('quest_assist').visible(c,state,key) then return false end
    if P.hidden(c,'uses',key) then return true end
    local hidden=M.ensure(c).hidden_categories
    for _,category in ipairs(M.categories(c,state,key)) do if hidden[category.id] then return true end end
    return false
end
function M.level(core)
    local ok,value=pcall(function()
        local player=core:GetMemoryManager():GetPlayer()
        if player:GetIsZoning()~=0 then return nil end
        return player:GetMainJobLevel()
    end)
    if not ok or type(value)~='number' or value%1~=0 or value<1 or value>99 then return nil end
    return value
end
function M.level_info(key,level,basis,window)
    local g=M.guides[key] or {};local d=M.levels[key] or {}
    local field=basis==1 and 'minimum_level' or 'recommended_solo_level'
    local value=g[field] or d[field]
    if type(value)~='number' or value<1 then value=nil end
    window=math.max(0,math.min(20,tonumber(window) or 5))
    local bucket='unknown'
    if value and level then bucket=value<=level and 'current' or value<=level+window and 'above' or 'later' end
    local label=(basis==1 and 'Minimum unlock level: ' or 'Recommended solo level: ')..(value and tostring(value) or 'unknown')
    if value and not level then label=label..' | character level unknown'
    elseif bucket=='above' then label=label..' | '..(value-level)..' above you'
    elseif bucket=='later' then label=label..' | later'
    elseif bucket=='current' then label=label..' | within your level' end
    return {value=value,basis=field,label=label,bucket=bucket,source=g[field] and g.source or d.source}
end
function M.level_matches(c,key,level)
    local q=M.ensure(c);local filter=q.level_filter[1]
    if filter==0 then return true end
    local info=M.level_info(key,level,q.level_basis[1],q.level_window[1])
    if filter==1 then return info.bucket=='current' or info.bucket=='above' end
    if filter==2 then return info.value==nil end
    return true
end
function M.level_summary(key,level)
    local minimum=M.level_info(key,level,1,0)
    local solo=M.level_info(key,level,0,0)
    local low=minimum.value and level and level<minimum.value or false
    local label='Min Lv. '..(minimum.value or '?')..' | Suggested solo '..(solo.value and ('Lv. '..solo.value) or '?')
    if low then label=label..' | Above your level'
    elseif solo.value and level and solo.value>level then label=label..' | Suggested above your level' end
    local data=M.levels[key] or {}
    return {label=label,below_minimum=low,minimum=minimum.value,recommended=solo.value,
        detail=(data.level_note or 'Minimum level is the mapped starting requirement. Suggested solo level is separate; it is not a guarantee of safe completion.')..' Unknown values stay ?. Other prerequisites, fame, travel access and party needs still apply.'}
end
function M.search_text(key)
    local g=M.guides[key];if not g then return '' end
    local parts={g.name or '',g.category or '',g.reward_summary or ''}
    for _,s in ipairs(g.steps or {}) do parts[#parts+1]=(s.title or '')..' '..(s.zone or '')..' '..(s.where or '') end
    for _,r in ipairs(g.requirements or {}) do parts[#parts+1]=r.name or '' end
    return table.concat(parts,' ')
end
function M.reference_matches(key,reward,repeat_filter,activity)
    local g=M.guides[key]
    -- A reviewed repeat guide can fill an unknown upstream repeat classification.
    if g and g.repeatable==true then
        if repeat_filter==2 or repeat_filter==3 then return false end
        repeat_filter=0
    end
    return J.matches(J.data[key],reward,repeat_filter,activity)
end
function M.in_zone(key,zone)
    if not zone then return false end
    for _,s in ipairs((M.guides[key] or {}).steps or {}) do if s.zone_id==zone then return true end end
    return false
end
-- Generic warnings support immediate-fight and party-readiness gates in future
-- guides. They describe hazards; the addon never verifies party readiness.
function M.warning_text(warning)
    if type(warning)=='string' then return warning end
    if type(warning)~='table' then return 'Unmapped warning; check the source.' end
    local prefixes={immediate_fight='IMMEDIATE FIGHT: ',party_ready='PARTY CHECK: ',one_way='ONE-WAY ROUTE: ',aggro='AGGRO: '}
    return (prefixes[warning.kind] or 'CAUTION: ')..(warning.text or '')
end
-- Resolve travel lazily: travel itself loads quest_steps. Ownership of consumed
-- chest keys never proves or disproves the permanent pass.
function M.travel_requirements(c,state,key,counts)
    local s=M.status(c,state,key);local out={}
    if not s.guide or s.completed or s.reward_tail then return out end
    local requirements=s.guide.travel_requirements or {}
    if #requirements==0 then return out end
    local T=require('travel');local done=current(c,key).done
    for _,req in ipairs(requirements) do
        local arrived=T.live.zone==req.destination
        for _,zone in ipairs(req.arrived_zones or {}) do if T.live.zone==zone then arrived=true end end
        if not done[req.until_step] and not done[req.finished_step] and not arrived then
            local unlock=T.by_id[req.unlock]
            if unlock then
                local access=T.access(c,state,unlock,counts)
                if access.value~=true then
                    out[#out+1]={unlock=req.unlock,value=access.value,
                        short='Norg trip: Kazham pass '..(access.value==false and 'missing' or 'unverified')..'. Open Tasks > Travel > Kazham for 3 key farms or the 148,000-gil option.',
                        text=req.label..': '..(access.value==false and 'Kazham pass MISSING. ' or 'Kazham pass UNVERIFIED. ')..req.reason}
                end
            end
        end
    end
    return out
end
function M.fame_requirement(c,state,key)
    local s=M.status(c,state,key);local req=s.guide and s.guide.fame_requirement
    if req and not s.completed and not s.reward_tail and s.active~=true then return require('fame').requirement(c,req.area,req.level) end
end
function M.blockers(c,state,key,counts,level)
    local s=M.status(c,state,key);local g=Checklist.supported(key) and s.guide or M.guides[key];local out={};if not g or s.completed or s.reward_tail then return out end
    for _,text in ipairs(g.prerequisites or {}) do out[#out+1]='Confirm: '..text end
    local fame=M.fame_requirement(c,state,key);if fame then out[#out+1]=fame.text end
    for _,travel in ipairs(M.travel_requirements(c,state,key,counts)) do out[#out+1]=travel.text end
    local info=M.level_info(key,level,1,0)
    if info.value and level and level<info.value then out[#out+1]='Minimum unlock level '..info.value..'; current level '..level..'.' end
    local main=I.main(counts)
    for _,req in ipairs(g.requirements or {}) do
        if not (req.required_until and current(c,key).done[req.required_until]) then
        local name=req.name or ('Item #'..req.id)
        if not main then out[#out+1]=name..': Inventory unknown.'
        elseif (main[req.id] or 0)<req.count then
            local owned=counts and (counts[req.id] or 0) or 0
            out[#out+1]=(owned>=req.count and 'Move to Inventory: ' or 'Need in Inventory: ')..name..' x'..req.count..'.'
        end
        end
    end
    return out
end
-- Exact Rock retirement tracks only completed real APIs across normalizers.
for _,name in ipairs({'mark_step','mark_detected','mark_complete','undo','reset'})do
    local action=M[name]
    M[name]=function(c,key,...)return require('rock_bottom_step_history').action(c,key,action,...)end
end
return M
