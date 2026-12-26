-- Per-overlay browsing is transient. Only the middle bracket writes a check.
local M={selected={},anchors={},contexts={}}
function M.reset()M.selected={};M.anchors={};M.contexts={}end
local function source(c,state,row)
    if not require('tracker').can_complete(row)then return end
    if row.kind=='mission'then
        local a=require('mission_assist')
        if row.helping and not a.helping(c,row.key) then return end
        if not row.helping then
            local status=require('missions').status(state,row.key)
            if status.completed and not status.current then return end
        end
        local model=row.helping and a or require('mission_steps');local v=model.view(c,row.key)
        if v and not v.needs_route and type(v.steps)=='table' and v.record then
            return v.steps,v.checked or v.record.done,function(id,value)return model.mark(c,row.key,id,value)end
        end
    elseif row.kind=='seasonal'then
        local s=require('seasonal');local a=s.by_key[row.key];local r=s.record(c,row.key)
        if a and r then return a.steps,r.steps,function(id,value)return s.mark_step(c,row.key,id,value)end end
    else
        local key=row.quest_key or row.key;local s=require('quest_steps');local a=require('quest_assist')
        local v=a.view(c,state,key);local helping=a.helping(c,key);local session=helping and a.session(c,key)
        if (row.helping==true)~=helping then return end
        local owner=state and state.owner
        local r=helping and session or s.record(c,key)
        if v.guide and r and not v.completed then
            local bounded=require('quest_checklist_view').supported(key)
            local run_done,repeat_run,manual_complete=r.done,r.repeat_run,r.manual_complete
            return v.guide.steps,r.done,function(id,value)
                -- A rendered helper callback must never fall through to personal checks.
                if not state or state.owner~=owner or state.bound_config~=c or a.helping(c,key)~=helping then return false end
                if helping then return a.session(c,key)==session and a.mark(c,key,id,value) end
                -- Start/Reset/Undo/reload replace the done table. A cached
                -- Cook/Fear callback cannot write into a different personal run,
                -- even when its ingredient ID also exists in the new view.
                if bounded then
                    local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
                    local live=type(progress)=='table' and progress[key]
                    if live~=r or live.done~=run_done or live.repeat_run~=repeat_run or live.manual_complete~=manual_complete then return false end
                end
                return s.mark_step(c,key,id,value)
            end
        end
    end
end
function M.view(c,state,row)
    if not row or row.completed_hold then return end -- Transient completion copies are read-only.
    local session=row.kind=='quest' and require('quest_assist').session(c,row.quest_key or row.key)
    local steps,done,mark=source(c,state,row);if type(steps)~='table' or type(done)~='table' then return end
    local run=row.kind=='quest' and require('quest_checklist_view').supported(row.quest_key or row.key) and done or nil
    local context=M.contexts[row.id]
    local owner=state and state.owner
    if not context or context.config~=c or context.owner~=owner or context.session~=session or context.run~=run then
        M.selected[row.id]=nil;M.anchors[row.id]=nil
        M.contexts[row.id]={config=c,owner=owner,session=session,run=run}
    end
    if M.anchors[row.id]~=row.step_id then M.selected[row.id]=nil;M.anchors[row.id]=row.step_id end
    local selected=M.selected[row.id] or row.step_id;local index,current
    for n,s in ipairs(steps)do if s.id==selected then index=n end;if s.id==row.step_id then current=n end end
    index=index or current;if not index then return end
    local step=steps[index];local checked=done[step.id]==true
    return {steps=steps,index=index,current=current,step=step,checked=checked,mark=mark,
        label=checked and 'Checked' or index==current and 'Current' or 'Upcoming',preview=index~=current}
end
function M.move(row,v,delta)
    local index=v.index+delta;if index<1 or index>#v.steps then return false end
    M.selected[row.id]=v.steps[index].id;return true
end
function M.toggle(row,v)
    if not v.mark(v.step.id,not v.checked)then return false end
    M.selected[row.id]=nil;return true
end
-- Suggestions belong to the displayed personal step. Off retains queued
-- evidence without offering Apply; legacy ownerless quest receipts stay out.
local function detection(row)
    if row.kind=='mission'then return require('mission_step_detection'),row.key end
    if row.kind=='quest'then return require('step_detection'),row.quest_key or row.key end
end
function M.pending_detected(c,row,v)
    if not row or row.helping or row.completed_hold or not v or v.checked
        or require('step_detection').ensure(c).mode[1]==0 then return end
    local detector,key=detection(row);if not detector then return end
    -- Only this step can show Apply. Keep full validation for pending evidence.
    if row.kind=='quest' then
        local observations=c.step_detection.observations
        local entries=type(observations)=='table' and observations[key]
        local evidence=type(entries)=='table' and entries[v.step.id]
        if type(evidence)~='table' or evidence.status~='pending' then return end
    end
    for _,pending in ipairs(detector.pending(c,key))do
        local owner=pending.evidence.owner
        local owned=row.kind=='mission' or type(owner)=='string' and owner~='' and
            owner==c.step_detection.evidence_owner and type(c.mog_rank)=='table' and owner==c.mog_rank.owner and
            pending.rule.no_xp==true and pending.evidence.no_xp==true
        if pending.step.id==v.step.id and owned then
            pending.owner=owner;pending.kind=row.kind;pending.key=key;return pending
        end
    end
end
function M.apply_detected(c,state,row,v,pending)
    local current=M.view(c,state,row)
    if not current or not v or current.step.id~=v.step.id or not pending then return false end
    local fresh=M.pending_detected(c,row,current)
    if not fresh or pending.owner~=fresh.owner or pending.evidence~=fresh.evidence or
        pending.kind~=fresh.kind or pending.key~=fresh.key then return false end
    local detector,key=detection(row)
    if not detector.apply(c,key,current.step.id)then return false end
    M.selected[row.id]=nil;return true
end
-- The overlay reads the saved tally directly for this one displayed step.
-- No per-frame inventory reads, quest detection or additional model refresh.
function M.chaosbringer_label(c,state,row)
    if not row or row.helping or row.completed_hold or row.step_id~='kills' or
        (row.quest_key or row.key)~='88:28' or (row.kind~='quest' and row.kind~='travel') or
        not state or state.bound_config~=c or type(state.owner)~='string' or state.owner=='' or
        require('detector').flag(state,'completed',88,28)==true then return nil end
    local n=require('chaosbringer_progress').count(c,state)
    if n>=100 then return '100/100 kills | Confirm in Beadeaux' end
    return string.format('%d/100 kills | %d left',n,100-n)
end
function M.row(c,row,v)
    if not v.preview then return row end
    local out={};for k,value in pairs(row)do out[k]=value end
    out.objective=v.step.title;out.step_id=v.step.id;out.detail=v.step.text;out.hint=v.step.hint;out.wait_label=nil;out.alt_label=nil
    if row.kind=='seasonal'then
        local s=require('seasonal');out.location=s.destination(s.by_key[row.key],v.step,require('travel').live.zone,s.ensure(c).adjacent[1])
    else out.location=require('quest_steps').location(v.step)end
    if not row.helping then
        local kind=row.kind=='travel' and 'quest' or row.kind
        local wait=require('wait_timers').for_step(c,kind,row.quest_key or row.key,v.step.wait_step or v.step.id,os.time())
        out.wait_label=wait and (wait.compact_label or wait.label)
    end
    return out
end
return M
