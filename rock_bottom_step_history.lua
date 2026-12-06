-- Exact Rock Bottom acceptance retirement. Archives never authorize a check.
-- Capture before any normalizer/binder, then reuse bounded recovery unchanged.
local M={}
local key,step='128:20','accept'
local old,retained='bounded-journal-128-20-accepted','rock-bottom-accept-legacy-retained'
local recovery_key='rock_bottom_accept_detection_recovery'
local denial_field='rock_bottom_accept_denied'
local captures=setmetatable({},{__mode='k'})
local busy=setmetatable({},{__mode='k'})
local bound=setmetatable({},{__mode='k'})
local choices=setmetatable({},{__mode='k'})
local changing=setmetatable({},{__mode='k'})
local function at(t,k)if type(t)=='table'then return t[k]end;return nil end
local function owner(v)return type(v)=='string' and v~=''end
local function clone(v,seen)
    if type(v)~='table'then return v end
    seen=seen or {};if seen[v]then return seen[v]end
    local out={};seen[v]=out;for k,x in pairs(v)do out[k]=clone(x,seen)end;return out
end
local function row(e,id)return type(e)=='table' and e.rule_id==id end
local function record(c)return at(at(c.quest_steps,'progress'),key)end
local function distinct(e)
    return type(e)=='table' and type(e.rule_id)=='string' and e.rule_id~='' and e.rule_id~=old and e.rule_id~=retained
end
local function marked(v)return at(v,denial_field)~=nil end
local function active_denial(v)
    return marked(v) and at(at(v,'done'),step)==true and not distinct(at(at(v,'detected'),step))
end
local function has_denial(c,active)
    -- The current-record marker is a pending denied Undo transition. It keeps
    -- owner isolation through a save before the next bind, then is resolved.
    if marked(record(c))then return true end
    for _,v in pairs(type(at(record(c),'history'))=='table' and record(c).history or {})do
        if active and active_denial(v) or not active and marked(v)then return true end
    end
    return false
end
local function archive(c,raw)
    local prior=c[recovery_key]
    if type(prior)=='table' and prior.version==1 and prior.legacy==raw then return prior end
    local result={version=1,legacy=raw,previous=prior};c[recovery_key]=result;return result
end
local function each(c,fn)
    local q=c.step_detection;local r=record(c)
    fn(at(at(at(q,'observations'),key),step),'observation');fn(at(at(at(q,'historical_steps'),key),step),'historical');fn(at(at(r,'detected'),step),'current')
    for id,s in pairs(type(at(r,'history'))=='table' and r.history or {})do fn(at(at(s,'detected'),step),'undo:'..type(id)..':'..tostring(id))end
end
local function scalar(v)if type(v)~='table'then return v end;return nil end
local function snapshot(c)
    local q=c.step_detection;local rank=at(c.mog_rank,'owner');local evidence=at(q,'evidence_owner')
    return {owner=clone(rank or evidence),rank_owner=clone(rank),evidence_owner=clone(evidence),records={[key]=clone(record(c))},
        observations={[key]=clone(at(at(q,'observations'),key))},historical_steps={[key]=clone(at(at(q,'historical_steps'),key))},
        manual_overrides={[key]=clone(at(at(q,'manual_overrides'),key))},
        raw_step_detection=scalar(q),
        raw_observations=scalar(at(q,'observations')),
        raw_historical_steps=scalar(at(q,'historical_steps')),
        raw_manual_overrides=scalar(at(q,'manual_overrides'))}
end
-- A pending capture has two distinct roles: immutable raw archival and an
-- expected live state after explicitly allowed normalization/action APIs.
-- Any other target-state change is a new payload, even in reused containers.
local function equal(a,b,seen)
    if type(a)~=type(b)then return false end
    if type(a)~='table'then return a==b or type(a)=='number' and a~=a and b~=b end
    seen=seen or {};if seen[a]==b then return true end;seen[a]=b
    for k,v in pairs(a)do if not equal(v,b[k],seen)then return false end end
    for k in pairs(b)do if a[k]==nil then return false end end
    return true
end
-- Denial provenance concerns only acceptance. Metadata and other steps in
-- the same Undo snapshot cannot turn its generated origin into manual proof.
local function acceptance(v)
    local done,detected=at(v,'done'),at(v,'detected')
    return {done=at(done,step),detected=at(detected,step),raw_done=scalar(done),raw_detected=scalar(detected)}
end
local function authority(raw)
    local r=raw.records[key];local h=at(r,'history');local history={}
    for id,v in pairs(type(h)=='table' and h or {})do if type(v)=='table'then history[id]=acceptance(v)end end
    return {rank_owner=raw.rank_owner,evidence_owner=raw.evidence_owner,current=acceptance(r),history=history,raw_history=scalar(h),
        observation=at(raw.observations[key],step),historical=at(raw.historical_steps[key],step),override=at(raw.manual_overrides[key],step),
        raw_step_detection=raw.raw_step_detection,raw_observations=raw.raw_observations,
        raw_historical_steps=raw.raw_historical_steps,raw_manual_overrides=raw.raw_manual_overrides}
end
local function history_refs(c)
    local out={};local history=at(record(c),'history')
    for id,v in pairs(type(history)=='table' and history or {})do out[id]=v end
    return out
end
local function equivalent_history(c,capture,live)
    local old_history=at(capture.expected.records[key],'history')
    local new_history=at(live.records[key],'history')
    local exact=equal(old_history,new_history);local refs=history_refs(c);local alive={}
    for _,value in pairs(refs)do alive[value]=true end
    for id,value in pairs(refs)do
        local prior=capture.expected_history[id]
        if prior~=value and type(value)=='table'then
            -- Positive original-manual provenance moves only with the complete
            -- equivalent history. Known denial can additionally survive clones
            -- with unrelated edits, never transferring a positive grant.
            if exact then
                capture.history_refs[value]=capture.history_refs[prior]
                capture.history_manual[value]=capture.history_manual[prior]
            end
            for _,entry in ipairs(choices[c] and choices[c].snapshots or {})do
                if entry.value==prior and (exact or not alive[prior] and entry.manual==false and equal(acceptance(entry.saved),acceptance(value)))then entry.value=value end
            end
        end
    end
    if exact then capture.expected_history=refs end
end

function M.capture(c)
    if busy[c] or changing[c]then return false end
    local previous=captures[c];local found,legacy=false,false
    each(c,function(e)if row(e,old)then found=true;legacy=true elseif row(e,retained)then found=true end end)
    local denied=has_denial(c,true);found=found or denied
    if not found and not previous then return false end
    local raw=snapshot(c)
    if previous then equivalent_history(c,previous,raw)end
    if previous and equal(previous.expected,raw)then return false end
    local history=at(record(c),'history');local alive={}
    for _,v in pairs(type(history)=='table' and history or {})do alive[v]=true end
    local denied_origins={}
    if previous then
        raw.before_import=previous.raw
        local intent=choices[c] and choices[c].acceptance
        if intent and not equal(authority(previous.expected),authority(raw))then intent=nil end
        -- An import cannot turn a snapshot made from unsupported current proof
        -- into an ORIGINAL nil-proof manual Undo. Carry only denial metadata
        -- for the unchanged live snapshot object, never an acceptance grant.
        for _,entry in ipairs(choices[c] and choices[c].snapshots or {})do
            if entry.manual==false and alive[entry.value] and equal(acceptance(entry.saved),acceptance(entry.value))then denied_origins[#denied_origins+1]=entry end
        end
        choices[c]=(intent or #denied_origins>0) and {before=snapshot(c),after=snapshot(c),snapshots=denied_origins,acceptance=intent} or nil
    end
    local refs,manual={},{};local original=at(raw.records[key],'history')
    for id,v in pairs(type(history)=='table' and history or {})do if type(v)=='table'then refs[v]=at(original,id)end end
    for _,entry in ipairs(denied_origins)do refs[entry.value]=entry.before.records[key];manual[entry.value]=false end
    captures[c]={raw=raw,legacy=legacy,denied=denied,archive_only=not found,history_refs=refs,history_manual=manual,expected=snapshot(c),expected_history=history_refs(c)}
    -- Persist the exact original before normalization. This archive is never
    -- read to authorize a check, even after a fresh-runtime recovery.
    if legacy or denied then archive(c,raw)end
    return false
end
-- Called only after the normalizers whose pre-entry capture ran first.
function M.normalized(c)
    local capture=captures[c]
    if capture and not busy[c]then capture.expected=snapshot(c);capture.expected_history=history_refs(c)end
end
-- A protected action boundary prevents intermediate internal API mutations
-- from being mistaken for an import. Only changed() records a completed choice.
function M.action(c,k,fn,...)
    if k~=key then return fn(c,k,...)end
    M.capture(c)
    local previous=changing[c];changing[c]=true
    local ok,result=pcall(fn,c,k,...)
    changing[c]=previous
    if not ok and marked(record(c))then
        -- A partial denied Undo is current input, never a reason to restore
        -- the stale pre-action checkbox. Preserve the original archive chain.
        local captured=pcall(M.capture,c)
        if not captured then captures[c]=nil;choices[c]=nil;bound[c]=nil end
    end
    M.normalized(c)
    if not ok then error(result,0)end
    return result
end
-- Only completed real progress APIs can supply a later personal correction.
-- Imported checkbox values cannot create this session-only action record.
local function nil_manual(r)
    local e=at(r,'detected')
    return at(at(r,'done'),step)==true and (e==nil or type(e)=='table') and at(e,step)==nil
end
function M.begin_change(c,k)
    if k~=key then return nil end
    M.capture(c)
    local capture=captures[c];if not capture then return nil end
    local before=snapshot(c);local h=at(record(c),'history')
    before.undo_ref=type(h)=='table' and h[#h] or nil
    before.undo_original=capture.history_refs[before.undo_ref]
    before.undo_original_manual=capture.history_manual[before.undo_ref]
    before.undo_marked=marked(before.undo_ref)
    if before.undo_marked then before.undo_original_manual=false end
    return before
end
-- Resolve a known denial before Undo can consume its sole marker or throw
-- while copying malformed restored evidence. The archived snapshot is exact;
-- only the live acceptance column is projected, with unrelated fields intact.
function M.before_undo(c,k,before)
    if k~=key or not before or not before.undo_marked then return end
    local value=before.undo_ref
    if distinct(at(at(value,'detected'),step))then return end
    local r=record(c);local h=at(r,'history')
    if type(r)~='table' or type(h)~='table' or h[#h]~=value then return end
    local capture=captures[c]
    if capture then archive(c,capture.raw);capture.denied=true end
    r[denial_field]={version=1,key=key,step=step}
    -- A later failure must not erase a genuine current choice before restored
    -- fields were assigned. Unsupported current acceptance is denied now.
    local proof=at(at(r,'detected'),step);local who=before.rank_owner
    local coherent=owner(who) and before.evidence_owner==who and capture and capture.raw.rank_owner==who and capture.raw.evidence_owner==who
    local personal=coherent and nil_manual(r) and at(before.manual_overrides[key],step)==true
    local owned=coherent and (row(proof,old) or row(proof,retained)) and proof.owner==who
    if not distinct(proof) and not personal and not owned and type(r.done)=='table'then r.done[step]=nil end
    local safe=clone(value)
    if type(safe.done)=='table'then safe.done[step]=nil end
    safe.detected=type(safe.detected)=='table' and safe.detected or {}
    safe.detected[step]=nil
    h[#h]=safe
    if coherent then require('loose_sam_step_history').remember_manual(c,k,step)end
end
function M.changed(c,k,before,appended,kind,no_xp)
    if k~=key or not before then return end
    -- Consuming a known denied Undo entry must resolve its unsupported check
    -- in this action, before serialization can remove its only live marker.
    if kind=='undo' and before.undo_marked then
        local restored=record(c)
        if not distinct(at(at(restored,'detected'),step))then
            if type(at(restored,'done'))=='table'then restored.done[step]=nil end
            if type(at(restored,'detected'))=='table'then restored.detected[step]=nil end
            restored[denial_field]={version=1,key=key,step=step}
            if captures[c]then captures[c].denied=true end
        end
    end
    local state=choices[c] or {snapshots={}}
    local after=snapshot(c);local previous=state.acceptance
    local manual=nil_manual(before.records[key]) and (at(at(before.manual_overrides,key),step)==true or
        previous and previous.manual and nil_manual(previous.after.records[key]) and previous.after.rank_owner==before.rank_owner and previous.after.evidence_owner==before.evidence_owner)
    local undo_manual=before.undo_original_manual~=false and before.undo_original and nil_manual(before.undo_original) or false
    if not before.undo_original then
        for _,entry in ipairs(state.snapshots)do if entry.value==before.undo_ref then undo_manual=entry.manual;break end end
    end
    if kind=='accept' or kind=='reset' or kind=='undo'then
        state.acceptance={before=before,after=after,manual=kind=='accept' or kind=='undo' and undo_manual,kind=kind}
    end
    state.before=before;state.after=after
    local r=record(c);local history=at(r,'history');local alive={}
    for _,v in pairs(type(history)=='table' and history or {})do alive[v]=true end
    local kept={}
    for _,entry in ipairs(state.snapshots)do if alive[entry.value]then kept[#kept+1]=entry end end
    local original=captures[c] and captures[c].raw
    local who=after.rank_owner
    local coherent=owner(who) and before.rank_owner==who and before.evidence_owner==who and after.evidence_owner==who and
        original and original.rank_owner==who and original.evidence_owner==who
    local persisted_denial=false
    if appended and type(history)=='table' and type(history[#history])=='table'then
        local value=history[#history];local proof=at(at(before.records[key],'detected'),step)
        local owned=(row(proof,old) or row(proof,retained)) and owner(before.rank_owner) and before.rank_owner==before.evidence_owner and proof.owner==before.rank_owner
        local real_manual=manual==true and coherent
        if at(at(value,'done'),step)==true and not real_manual and not owned and not distinct(proof)then
            if original then archive(c,original)end
            value[denial_field]={version=1,key=key,step=step};persisted_denial=true
        end
        kept[#kept+1]={value=value,saved=clone(value),before=before,manual=real_manual}
    end
    state.snapshots=kept;choices[c]=state
    if (kind=='accept' and no_xp and nil_manual(after.records[key])) or persisted_denial or before.undo_marked then
        require('loose_sam_step_history').remember_manual(c,k,step)
    end
    -- The existing explicit-manual representation survives restart. Only a
    -- completed real manual action with unchanged valid original owners writes it.
    local intent=state.acceptance
    if coherent and (kind=='accept' or kind=='undo') and intent and intent.manual and nil_manual(after.records[key])then
        local pending=captures[c]
        if original and pending and (pending.legacy or pending.denied)then archive(c,original)end
        local q=c.step_detection
        q.manual_overrides=type(q.manual_overrides)=='table' and q.manual_overrides or {}
        q.manual_overrides[key]=type(q.manual_overrides[key])=='table' and q.manual_overrides[key] or {}
        q.manual_overrides[key][step]=true
        state.after=snapshot(c);intent.after=state.after
    end
end
function M.historical(c,k,s)
    if k~=key or s~=step then return false end
    return has_denial(c,false) or captures[c] and captures[c].denied==true or false
end

local spec={legacy={[old]={key=key,steps={step}}},retired_conversations={},keys={key},
    allow_owned_legacy=true,require_owned_legacy=true,retire_historical=true,recheck_legacy=true,
    version_key='rock_bottom_accept_retired_version',version=1,
    recovery_key=recovery_key,retained_id=retained,
    capture=function(c)require('loose_sam_step_history').capture(c,key)end}
local function before_bind(c,who,run)
    M.capture(c)
    local captured=captures[c];local raw=captured and captured.raw;local foreign=false
    if captured and captured.archive_only then
        raw.bound_owner=who;raw.trusted=false
        archive(c,raw)
        captures[c]=nil;choices[c]=nil;bound[c]=nil;return true
    end
    local rank_live=at(c.mog_rank,'owner');local evidence_live=at(c.step_detection,'evidence_owner')
    local rank,evidence=rank_live,evidence_live
    if raw and (captured.legacy or captured.denied)then rank=raw.rank_owner;evidence=raw.evidence_owner end
    local prior=bound[c];local rebound=prior and prior.owner==who and prior.q==c.step_detection and (rank_live==who or rank_live==prior.rank) and (evidence_live==who or evidence_live==prior.evidence)
    each(c,function(e)if row(e,retained) and (not rebound and (rank~=who or evidence~=who) or e.owner~=who)then foreign=true end end)
    if not (captured and (captured.legacy or captured.denied)) and not foreign then
        captures[c]=nil;choices[c]=nil;bound[c]={owner=who,q=c.step_detection,rank=rank_live,evidence=evidence_live};return false
    end
    raw=raw or snapshot(c);busy[c]=true
    local migration=spec
    if foreign then
        migration={};for k,v in pairs(spec)do migration[k]=v end
        migration.legacy={[old]={key=key,steps={step}},[retained]={key=key,steps={step}}}
    end
    local original=raw
    if not (captured and (captured.legacy or captured.denied))then original=snapshot(c);raw.before_projection=clone(original)end
    local choice=choices[c];local undo_originals={};local undo_manual={}
    local trusted=rank==who and evidence==who
    if choice then
        -- Preserve every completed action's live Undo structure for quarantine,
        -- even for an untrusted original profile. Only the owner checks below
        -- can authorize a personal acceptance choice; denial never needs one.
        original=snapshot(c)
        raw.manual_after_capture=clone(choice.after);raw.before_projection=clone(original)
    end
    -- Use the unchanged recovery helper on an isolated exact-key projection.
    -- Calling its full binder on the live config here would rebind unrelated
    -- families before their own startup migrations have archived their data.
    local shadow={mog_rank={owner=clone(rank)},quest_steps={progress={[key]=clone(original.records[key])}},
        step_detection={evidence_owner=clone(evidence),observations={[key]=clone(original.observations[key])},
            historical_steps={[key]=clone(original.historical_steps[key])},manual_overrides={[key]=clone(original.manual_overrides[key])}}}
    run.shadow=shadow;busy[shadow]=true
    local r=record(c);local projected=record(shadow);local undo={}
    if choice and type(projected)=='table'then
        local acceptance=choice.acceptance
        if acceptance and (acceptance.before.rank_owner~=who or acceptance.before.evidence_owner~=who or acceptance.after.rank_owner~=who or acceptance.after.evidence_owner~=who)then acceptance=nil end
        local payload=acceptance and acceptance.after or (captured and captured.legacy and raw or original)
        local latest=payload.records[key]
        projected.done=type(projected.done)=='table' and projected.done or {}
        projected.detected=type(projected.detected)=='table' and projected.detected or {}
        projected.done[step]=at(at(latest,'done'),step);projected.detected[step]=clone(at(at(latest,'detected'),step))
        local overrides=at(payload.manual_overrides,key)
        shadow.step_detection.manual_overrides[key]=type(shadow.step_detection.manual_overrides[key])=='table' and shadow.step_detection.manual_overrides[key] or {}
        shadow.step_detection.manual_overrides[key][step]=clone(at(overrides,step))
        if acceptance and nil_manual(latest)then
            shadow.step_detection.manual_overrides[key][step]=acceptance.manual and true or nil
        end
        for id,value in pairs(type(at(r,'history'))=='table' and r.history or {})do
            if not (captured and captured.history_refs[value])then undo_manual[id]=false end
            for _,entry in ipairs(choice.snapshots)do if value==entry.value then
                local before=entry.before.records[key];local target=at(projected.history,id)
                if type(target)=='table' and type(before)=='table'then
                    target.done=type(target.done)=='table' and target.done or {};target.done[step]=at(at(before,'done'),step)
                    local detected=at(before,'detected')
                    if type(detected)=='table' or detected==nil then
                        target.detected=type(target.detected)=='table' and target.detected or {};target.detected[step]=clone(at(detected,step))
                    else target.detected=clone(detected)end
                    undo_originals[id]=before;undo_manual[id]=trusted and entry.manual or false
                end
            end end
        end
    end
    local function malformed(v)
        local e=at(at(v,'detected'),step)
        if type(e)=='table' and e.rule_id=='' then e.rule_id=nil end
    end
    malformed(projected)
    if captured and captured.denied and type(projected)=='table' and not distinct(at(at(projected,'detected'),step))then
        local e=at(at(projected,'detected'),step)
        local owned=trusted and (row(e,old) or row(e,retained)) and e.owner==who
        local personal=trusted and nil_manual(projected) and at(shadow.step_detection.manual_overrides[key],step)==true
        if not owned and not personal then
            if type(projected.done)=='table'then projected.done[step]=nil end
            if type(projected.detected)=='table'then projected.detected[step]=nil end
        end
    end
    local history=at(projected,'history')
    if type(history)=='table'then
        local dense={}
        for id,v in pairs(history)do
            if type(v)=='table'then
                malformed(v)
                if active_denial(v)then
                    if type(v.done)=='table'then v.done[step]=nil end
                    if type(v.detected)=='table'then v.detected[step]=nil end
                    undo_manual[id]=false
                end
                dense[#dense+1]=v;undo[id]=v
            end
        end
        projected.history=dense
    end
    require('legacy_step_recovery').bind(shadow,who,{migration})
    busy[shadow]=nil
    -- Archive all original affected records before projecting only acceptance.
    raw.bound_owner=who;raw.trusted=trusted
    archive(c,raw)
    require('loose_sam_step_history').capture(c,key)
    local function project(target,value,original,is_undo,allow_manual)
        if type(target)~='table' or type(value)~='table'then return end
        -- Only genuinely absent proof on a trustworthy owner's manual Undo is
        -- preserved. False/scalar/table-without-ID rows are not that identity.
        local proof=at(at(original,'detected'),step)
        if type(proof)=='table' and type(proof.rule_id)=='string' and proof.rule_id~='' and proof.rule_id~=old and proof.rule_id~=retained then return end
        local container=at(original,'detected')
        local manual=is_undo and allow_manual~=false and not marked(original) and trusted and at(at(original,'done'),step)==true and (container==nil or type(container)=='table') and at(container,step)==nil
        if is_undo and container~=nil and type(container)~='table' and at(at(original,'done'),step)==true and type(target.detected)~='table' then target.detected={}end
        if type(target.done)=='table'then target.done[step]=manual and true or at(at(value,'done'),step)end
        if type(target.detected)=='table'then
            if manual then target.detected[step]=nil else target.detected[step]=clone(at(at(value,'detected'),step))end
        end
    end
    project(r,projected,original.records[key],false)
    local original_history=at(original.records[key],'history');local current_history=at(r,'history')
    for id,value in pairs(undo)do project(at(current_history,id),value,undo_originals[id] or at(original_history,id),true,undo_manual[id])end
    if type(c.step_detection)~='table'then c.step_detection={}end
    local q=c.step_detection
    for _,field in ipairs({'observations','historical_steps','manual_overrides'})do
        local current=at(q[field],key);local original=at(original[field],key)
        local value=at(at(shadow.step_detection[field],key),step)
        -- Do not create unrelated containers, erase malformed raw shapes or
        -- replace explicit distinct identities because this key was touched.
        local original_row=at(original,step)
        local distinct=field~='manual_overrides' and type(original_row)=='table' and type(original_row.rule_id)=='string' and original_row.rule_id~='' and original_row.rule_id~=old and original_row.rule_id~=retained
        if type(current)=='table' and not distinct then current[step]=clone(value)
        elseif value~=nil and not distinct then
            if type(q[field])~='table'then q[field]={}end
            q[field][key]=type(original)=='table' and clone(original) or {};q[field][key][step]=clone(value)
        end
    end
    require('loose_sam_step_history').capture(c,key)
    -- A current-record denial marker is resolved only after the target was
    -- projected under its original owners. Historical markers remain intact.
    if type(r)=='table'then r[denial_field]=nil end
    q[spec.version_key]=spec.version
    bound[c]={owner=who,q=c.step_detection,rank=rank_live,evidence=evidence_live};captures[c]=nil;choices[c]=nil;busy[c]=nil;return true
end

function M.before_bind(c,who)
    if busy[c] or changing[c] or not owner(who)then return false end
    local run={};local ok,result=pcall(before_bind,c,who,run)
    if run.shadow then busy[run.shadow]=nil end
    busy[c]=nil
    if not ok then
        bound[c]=nil
        -- Keep original raw capture. Any changed live state on retry must be
        -- reconciled as current input, never blessed by an exceptional exit.
        error(result,0)
    end
    return result
end

function M.label(c,e,h)
    local who=at(c.mog_rank,'owner');local q=c.step_detection
    if not owner(who) or at(q,'evidence_owner')~=who then return false end
    return row(e,retained) and e.owner==who or row(h,retained) and h.owner==who
end
return M
