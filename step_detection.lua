-- Character-scoped, bounded evidence. Automatic is the first-use default.
-- Explicit no-XP journal confirmations apply in either enabled mode. Intermediate
-- evidence keeps its chosen Suggest/Auto behavior; Off disables both.
-- Applied observations never change the live quest journal or complete a quest.
local Events=require('step_events')
local Steps=require('quest_steps')
local WildcatReturn=require('wildcat_return_history')
local WildcatStart=require('wildcat_start_history')
local scoped,scope_keys,owners={},{},setmetatable({},{__mode='k'})
local M={events=Events,menu='Off\0Suggest detected steps\0Apply mapped steps automatically\0\0'}
-- Exact-two legacy negative commit. Capture dependency-free validation and denial hooks once.
local city_acceptance_validate=require('city_acceptance_history').validate
local city_acceptance_block=require('city_acceptance_history').block_context
local city_pcall,city_error=pcall,error
local city_rawget,city_rawset,city_type,city_rawequal=rawget,rawset,type,rawequal
local city_acceptance_targets={{name='flames',key='80:26',step='step1',rule='bounded-journal-80-26-accepted'},
    {name='headlines',key='96:37',step='accept',rule='bounded-journal-96-37-accepted'}}
-- Exact-three legacy negative commit. Capture dependency-free validation and denial hooks once.
local qualified_checkpoint_validate=require('qualified_checkpoint_history').validate
local qualified_checkpoint_block=require('qualified_checkpoint_history').block_context
local qualified_pcall,qualified_error=pcall,error
local qualified_rawget,qualified_rawset,qualified_type,qualified_rawequal=rawget,rawset,type,rawequal
local qualified_checkpoint_targets={{name='sorcery',key='80:83',step='step1',rule='bounded-journal-80-83-accepted'},
    {name='oath',key='80:92',step='step1',rule='bounded-journal-80-92-accepted'},
    {name='mini',key='80:107',step='step1',rule='inventory-possession-80-107-step1',inventory=true}}
local ArtifactHistory=require('artifact_acceptance_history')
local artifact_prepare,artifact_validate,artifact_abort=ArtifactHistory.prepare_commit,ArtifactHistory.validate_commit,ArtifactHistory.abort_commit
local artifact_reject_authority=ArtifactHistory.reject_host_authority
local artifact_get,artifact_set,artifact_type,artifact_equal,artifact_pcall,artifact_error=rawget,rawset,type,rawequal,pcall,error
local LiteralHistory=require('literal_completion_history')
local literal_prepare,literal_validate,literal_abort=LiteralHistory.prepare_commit,LiteralHistory.validate_commit,LiteralHistory.abort_commit
local literal_reject_authority=LiteralHistory.reject_host_authority
local literal_get,literal_set,literal_type,literal_equal,literal_pcall,literal_error=rawget,rawset,type,rawequal,pcall,error
function M.ensure(c)
    require('die_cast_step_history').capture(c)
    require('rock_bottom_step_history').capture(c)
    if type(c.step_detection)~='table' then c.step_detection={} end
    local q=c.step_detection
    if type(q.mode)~='table' or type(q.mode[1])~='number' or q.mode[1]%1~=0 or q.mode[1]<0 or q.mode[1]>2 then q.mode={2} end
    -- Older releases saved Suggest for both the default and explicit choices,
    -- with no provenance. Move only unmarked legacy Suggest to the new default
    -- once; all marked choices and Off/Automatic remain authoritative.
    if q.default_mode_version==nil then
        if q.mode[1]==1 and q.mode_explicit~=true then q.mode[1]=2 end
        q.default_mode_version=1
    end
    if type(q.observations)~='table' then q.observations={} end
    require('rock_bottom_step_history').normalized(c)
    return q
end
-- Only the explicitly registered checkpoint families use owner-bound evidence.
-- Legacy/Wildcat observation semantics are unchanged.
local function owner_ok(owner)return type(owner)=='string' and owner~='' end
local function includes(rule,key,step)
    if not rule or rule.key~=key then return false end
    for _,id in ipairs(rule.steps or {})do if id==step then return true end end
    return false
end
function M.register(rule)
    if type(rule)~='table' or type(rule.id)~='string' or rule.id=='' or
        type(rule.reason)~='string' or type(rule.steps)~='table' or #rule.steps==0 or
        (rule.no_xp~=nil and rule.no_xp~=true) or
        (rule.journal_confirmation~=nil and (rule.no_xp~=true or
            rule.journal_confirmation~='accepted' and rule.journal_confirmation~='completed')) or
        (rule.prior_state_confirmation~=nil and (rule.no_xp~=true or rule.prior_state_confirmation~=true)) or
        (rule.respect_mode~=nil and (rule.respect_mode~=true or rule.no_xp~=true or rule.prior_state_confirmation~=true or rule.journal_confirmation~=nil)) or
        Events.by_id[rule.id] then return false end
    -- Delegated keys cannot silently expand into legacy badge/NPC authority.
    if not WildcatReturn.registration(rule) and not WildcatStart.registration(rule)then return false end
    local guide=Steps.guides[rule.key];if not guide then return false end
    for _,id in ipairs(rule.steps)do
        local found=false;for _,step in ipairs(guide.steps or {})do if step.id==id then found=true end end
        if not found then return false end
    end
    scoped[rule.id]=rule;Events.by_id[rule.id]=rule;scope_keys[rule.key]=true
    require('quest_pipeline_trace').registered(rule);return true
end
local function bind(c,owner)
    local Die=require('die_cast_step_history');Die.normalize(c)
    local repaired=Steps.normalize(c,owners[c]~=owner)
    owners[c]=owner_ok(owner) and owner or nil
    if not owner_ok(owner)then return repaired end
    local q=M.ensure(c)
    if q.evidence_owner==owner then return repaired end
    local die_kept=Die.keep(c,owner)
    -- Clear only this extension's other-owner checked evidence. Manual settings
    -- remain controlled by the existing per-character configuration machinery.
    -- Only the four mixed legacy/new Wildcat keys delegate cleanup. Their
    -- return helper preserves badge/manual Undo instead of wiping a whole key.
    local keys={};for key in pairs(scope_keys)do if not WildcatReturn.manages(key)then keys[key]=true end end
    for key in pairs(type(q.historical_steps)=='table' and q.historical_steps or {})do if Steps.guides[key] and not WildcatReturn.manages(key)then keys[key]=true end end
    local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
    for key in pairs(keys)do
        local r=type(progress)=='table' and progress[key]
        if type(r)=='table'then
            r.done=type(r.done)=='table' and r.done or {}
            r.detected=type(r.detected)=='table' and r.detected or {}
            local touched=false
            local history=type(q.historical_steps)=='table' and q.historical_steps[key]
            for id,e in pairs(type(history)=='table' and history or {})do
                if type(e)=='table' and not Die.owns(key,id,e)and (scoped[e.rule_id] or e.owner==q.evidence_owner and e.no_xp==true)then r.done[id]=nil;r.detected[id]=nil;touched=true end
            end
            local observations=q.observations[key]
            for id,e in pairs(type(observations)=='table' and observations or {})do
                if type(e)=='table' and not Die.owns(key,id,e)and e.owner==q.evidence_owner and (scoped[e.rule_id] or e.no_xp==true)then r.done[id]=nil;r.detected[id]=nil;touched=true end
            end
            for id,e in pairs(r.detected)do
                if type(e)=='table' and not Die.owns(key,id,e)and scoped[e.rule_id]then r.detected[id]=nil;r.done[id]=nil;touched=true end
            end
            if touched then r.history=Die.project_history(c,key,r.history)or {} end
        end
        local rows=q.observations[key]
        if type(rows)=='table'then for id,e in pairs(rows)do if type(e)=='table' and not Die.owns(key,id,e)and (scoped[e.rule_id] or e.owner==q.evidence_owner and e.no_xp==true)then rows[id]=nil end end end
    end
    q.evidence_owner=owner;q.historical_steps={};q.manual_overrides={};Die.restore(c,die_kept);return true
end
-- Historical provenance is outside mutable checkbox/undo history. Rank import
-- can consult it before a session bind. Old-owner history also blocks credit
-- until bind clears it; it can never transfer checks or authorize Apply.
function M.historical(c,key,step)
    if require('die_cast_step_history').historical(c,key,step)then return true end
    if require('rock_bottom_step_history').historical(c,key,step)then return true end
    local prior=require('toau_prior_scene_detection')
    if type(prior)=='table' and prior.historical(c,key,step)then return true end
    if WildcatReturn.historical(c,key,step) or WildcatStart.historical(c,key,step)then return true end
    if require('blu_guide_migration').historical(c,key,step)then return true end
    if require('groceries_step_history').historical(c,key,step)then return true end
    if require('loose_sam_step_history').historical(c,key,step)then return true end
    local q=c.step_detection
    if type(q)~='table' or not owner_ok(q.evidence_owner)then return false end
    local function valid(row)
        if type(row)~='table' or row.owner~=q.evidence_owner or
            type(row.rule_id)~='string' or row.rule_id=='' or #row.rule_id>128 then return false end
        local rule=scoped[row.rule_id]
        if rule then return rule.no_xp==true and includes(rule,key,step) end
        if row.no_xp~=true then return false end
        -- Missing registration can suppress historical credit, never apply it.
        for _,s in ipairs((Steps.guides[key] or {}).steps or {})do if s.id==step then return true end end
        return false
    end
    local rows=type(q.historical_steps)=='table' and q.historical_steps[key]
    if valid(type(rows)=='table' and rows[step])then return true end
    -- Validated observations are a second persisted safeguard if a damaged
    -- settings edit removed the independent historical-credit ledger.
    rows=type(q.observations)=='table' and q.observations[key]
    return valid(type(rows)=='table' and rows[step])
end
local function remember_history(c,rule,step,owner)
    require('die_cast_step_history').remember(c,rule.key,step)
    local q=M.ensure(c)
    q.historical_steps=type(q.historical_steps)=='table' and q.historical_steps or {}
    q.historical_steps[rule.key]=type(q.historical_steps[rule.key])=='table' and q.historical_steps[rule.key] or {}
    q.historical_steps[rule.key][step]={rule_id=rule.id,owner=owner,no_xp=true}
end

local function overridden(c,key,step)
    if require('die_cast_step_history').denied(c,key,step)then return true end
    if WildcatReturn.overridden(c,key,step) or WildcatStart.overridden(c,key,step)then return true end
    if require('blu_guide_migration').overridden(c,key,step)then return true end
    local q=M.ensure(c);local rows=type(q.manual_overrides)=='table' and q.manual_overrides[key]
    return owners[c]==q.evidence_owner and owner_ok(q.evidence_owner) and type(rows)=='table' and rows[step]==true
end
function M.invalidate_history(c)
    local prior=package.loaded.toau_prior_scene_detection;if type(prior)=='table'then prior.reset()end
    WildcatReturn.invalidate(c);WildcatStart.invalidate(c)
    require('groceries_step_history').invalidate(c)
    require('loose_sam_step_history').invalidate(c)
end
function M.capture_history(c,key)
    require('die_cast_step_history').capture(c)
    local changed=WildcatReturn.capture(c,key);WildcatReturn.invalidate(c)
    changed=WildcatStart.capture(c,key) or changed;WildcatStart.invalidate(c)
    if key==nil or key=='88:37'then changed=require('groceries_step_history').capture(c) or changed end
    return require('loose_sam_step_history').capture(c,key) or changed
end
function M.suppress(c,key,step)
    require('die_cast_step_history').suppress(c,key,step)
    local prior=package.loaded.toau_prior_scene_detection
    local next_denied=type(prior)=='table'and prior.suppress(c,key,step)or false
    local split_denied=require('blu_guide_migration').suppress(c,key,step)
    local denied=require('groceries_step_history').suppress(c,key,step) or split_denied or next_denied
    denied=require('loose_sam_step_history').suppress(c,key,step) or denied
    denied=WildcatReturn.suppress(c,key,step) or denied
    denied=WildcatStart.suppress(c,key,step) or denied
    -- Adding return must not acquire generic authority over legacy NPC steps.
    if WildcatReturn.manages(key)then return denied end
    local q=M.ensure(c)
    if not scope_keys[key] or not owner_ok(q.evidence_owner) or owners[c]~=q.evidence_owner then return denied end
    q.manual_overrides=type(q.manual_overrides)=='table' and q.manual_overrides or {}
    q.manual_overrides[key]=type(q.manual_overrides[key])=='table' and q.manual_overrides[key] or {}
    q.manual_overrides[key][step]=true
    local rows=q.observations[key];local row=type(rows)=='table' and rows[step]
    if type(row)=='table' and scoped[row.rule_id]then row.status='dismissed' end
    return true
end
-- Exact-two only; no caller-supplied key, target, policy or callback. Canonical
-- mutable preparation precedes private bound-owner and raw token validation.
function M.preserve_city_acceptance(c,owner,ticket)
    if city_type(c)~='table' then return false end
    local ok,q=city_pcall(M.ensure,c)
    if not ok then city_acceptance_block(c,ticket);city_error(q,0) end
    local spare_overrides,spare_rows={},{{},{}}
    if city_type(owner)~='string' or owner=='' or owners[c]~=owner or
        city_type(q)~='table' or not city_rawequal(city_rawget(c,'step_detection'),q) or city_rawget(q,'evidence_owner')~=owner then city_acceptance_block(c,ticket);return false end
    local changed=false
    for index=1,2 do
        local target=city_acceptance_targets[index]
        local registered=scoped[target.rule]
        local steps=city_type(registered)=='table' and city_rawget(registered,'steps')
        if scope_keys[target.key] and city_type(registered)=='table' and city_rawget(registered,'key')==target.key and
            city_rawget(registered,'no_xp')==true and city_rawget(registered,'journal_confirmation')=='accepted' and
            city_type(steps)=='table' and city_rawget(steps,1)==target.step and city_rawget(steps,2)==nil then
            local live,marker=city_acceptance_validate(c,owner,ticket,target.name)
            if city_rawequal(live,q) and city_type(marker)=='table' then
                -- No callback or notification occurs between final validation and
                -- any protected override, dismissal, or marker write.
                local overrides=city_rawget(q,'manual_overrides')
                if city_type(overrides)~='table' then overrides=spare_overrides;city_rawset(q,'manual_overrides',overrides) end
                local row=city_rawget(overrides,target.key)
                if city_type(row)~='table' then row=spare_rows[index];city_rawset(overrides,target.key,row) end
                city_rawset(row,target.step,true)
                local observations=city_rawget(q,'observations')
                local rows=city_type(observations)=='table' and city_rawget(observations,target.key)
                local observation=city_type(rows)=='table' and city_rawget(rows,target.step)
                if city_type(observation)=='table' and scoped[city_rawget(observation,'rule_id')] then city_rawset(observation,'status','dismissed') end
                city_rawset(marker,'applied',true);changed=true
            end
        end
    end
    return changed
end
-- Exact-three only; no caller-supplied key, target, policy or callback. Canonical
-- mutable preparation precedes private bound-owner and raw token validation.
function M.preserve_qualified_checkpoint(c,owner,ticket)
    if qualified_type(c)~='table' then return false end
    local ok,q=qualified_pcall(M.ensure,c)
    if not ok then qualified_checkpoint_block(c,ticket);qualified_error(q,0) end
    local spare_overrides,spare_rows={},{{},{},{}}
    if qualified_type(owner)~='string' or owner=='' or owners[c]~=owner or
        qualified_type(q)~='table' or not qualified_rawequal(qualified_rawget(c,'step_detection'),q) or qualified_rawget(q,'evidence_owner')~=owner then qualified_checkpoint_block(c,ticket);return false end
    local changed=false
    for index=1,3 do
        local target=qualified_checkpoint_targets[index]
        local registered=scoped[target.rule]
        local steps=qualified_type(registered)=='table' and qualified_rawget(registered,'steps')
        if scope_keys[target.key] and qualified_type(registered)=='table' and qualified_rawget(registered,'key')==target.key and
            qualified_rawget(registered,'no_xp')==true and (target.inventory and qualified_rawget(registered,'journal_confirmation')==nil or not target.inventory and qualified_rawget(registered,'journal_confirmation')=='accepted') and
            qualified_type(steps)=='table' and qualified_rawget(steps,1)==target.step and qualified_rawget(steps,2)==nil then
            local live,marker=qualified_checkpoint_validate(c,owner,ticket,target.name)
            if qualified_rawequal(live,q) and qualified_type(marker)=='table' then
                -- No callback or notification occurs between final validation and
                -- any protected override, dismissal, or marker write.
                local overrides=qualified_rawget(q,'manual_overrides')
                if qualified_type(overrides)~='table' then overrides=spare_overrides;qualified_rawset(q,'manual_overrides',overrides) end
                local row=qualified_rawget(overrides,target.key)
                if qualified_type(row)~='table' then row=spare_rows[index];qualified_rawset(overrides,target.key,row) end
                qualified_rawset(row,target.step,true)
                local observations=qualified_rawget(q,'observations')
                local rows=qualified_type(observations)=='table' and qualified_rawget(observations,target.key)
                local observation=qualified_type(rows)=='table' and qualified_rawget(rows,target.step)
                if qualified_type(observation)=='table' and scoped[qualified_rawget(observation,'rule_id')] then qualified_rawset(observation,'status','dismissed') end
                qualified_rawset(marker,'applied',true);changed=true
            end
        end
    end
    return changed
end
-- Exact-six negative migration only. No caller-selected key, policy or callback.
-- All normalization/allocation precedes private owner/token validation. After
-- that boundary only raw writes occur; public suppress remains unchanged.
local function artifact_owner_equal(a,b)
    return artifact_type(a)=='string' and artifact_type(b)=='string' and a==b
end
function M.commit_artifact_acceptance(c,owner)
    if artifact_type(c)~='table'then return false end
    if not artifact_owner_equal(artifact_get(owners,c),owner) or artifact_type(owner)~='string' or owner==''then
        artifact_reject_authority(c);return false
    end
    local token,q,plans=artifact_prepare(c,owner)
    if not token then return false end
    local prepared,result=artifact_pcall(M.ensure,c)
    if not prepared or not artifact_equal(result,q)then
        if not artifact_owner_equal(artifact_get(owners,c),owner) then artifact_abort(token)
        else artifact_validate(token,c,owner)end
        if not prepared then artifact_error(result,0)end
        return false
    end
    local overrides=artifact_get(q,'manual_overrides')
    if artifact_type(overrides)~='table'then overrides={} end
    local writes={}
    for i=1,#plans do
        local p=plans[i];local row=artifact_get(overrides,p.key)
        if artifact_type(row)~='table'then row={} end
        local observations=artifact_get(q,'observations')
        local observed=artifact_type(observations)=='table' and artifact_get(observations,p.key)
        observed=artifact_type(observed)=='table' and artifact_get(observed,'step1')
        writes[i]={key=p.key,entry=p.entry,suppress=p.suppress,override=row,
            observation=artifact_type(observed)=='table' and observed or nil}
    end
    if artifact_type(owner)~='string' or owner=='' or not artifact_owner_equal(artifact_get(owners,c),owner) or
        not artifact_equal(artifact_get(c,'step_detection'),q) or not artifact_owner_equal(artifact_get(q,'evidence_owner'),owner) then artifact_abort(token);return false end
    if not artifact_validate(token,c,owner)then return false end
    local changed=false
    for i=1,#writes do local w=writes[i]
        -- Match generic suppression's private per-quest scope eligibility.
        -- An unregistered target remains retryable, never falsely consumed.
        if artifact_get(scope_keys,w.key)then
            if w.suppress then
                artifact_set(q,'manual_overrides',overrides);artifact_set(overrides,w.key,w.override);artifact_set(w.override,'step1',true)
                local row=w.observation
                if row and artifact_get(scoped,artifact_get(row,'rule_id'))then artifact_set(row,'status','dismissed')end
                changed=true
            end
            artifact_set(w.entry,'applied',true)
        end
    end
    return changed
end
local function literal_owner_equal(a,b)
    return literal_type(a)=='string' and literal_type(b)=='string' and a==b
end
function M.commit_literal_completion(c,owner)
    if literal_type(c)~='table'then return false end
    if not literal_owner_equal(literal_get(owners,c),owner) or literal_type(owner)~='string' or owner==''then
        literal_reject_authority(c);return false
    end
    local token,q,plans=literal_prepare(c,owner)
    if not token then return false end
    local prepared,result=literal_pcall(M.ensure,c)
    if not prepared or not literal_equal(result,q)then
        if not literal_owner_equal(literal_get(owners,c),owner) then literal_abort(token)
        else literal_validate(token,c,owner)end
        if not prepared then literal_error(result,0)end
        return false
    end
    local overrides=literal_get(q,'manual_overrides')
    if literal_type(overrides)~='table'then overrides={} end
    local writes={}
    for i=1,#plans do
        local p=plans[i];local row=literal_get(overrides,p.key)
        if literal_type(row)~='table'then row={} end
        local observations=literal_get(q,'observations')
        local observed=literal_type(observations)=='table' and literal_get(observations,p.key)
        observed=literal_type(observed)=='table' and literal_get(observed,'complete')
        local registered=literal_get(scoped,'bounded-journal-'..p.key:gsub(':','-')..'-completed')
        local steps=literal_type(registered)=='table' and literal_get(registered,'steps')
        local eligible=literal_get(scope_keys,p.key) and literal_type(registered)=='table' and literal_get(registered,'key')==p.key and literal_get(registered,'no_xp')==true and literal_get(registered,'journal_confirmation')=='completed' and literal_type(steps)=='table' and literal_get(steps,1)=='complete' and literal_get(steps,2)==nil
        writes[i]={eligible=eligible,key=p.key,entry=p.entry,suppress=p.suppress,override=row,
            observation=literal_type(observed)=='table' and literal_type(registered)=='table' and literal_get(observed,'rule_id')==literal_get(registered,'id') and observed or nil}
    end
    if literal_type(owner)~='string' or owner=='' or not literal_owner_equal(literal_get(owners,c),owner) or
        not literal_equal(literal_get(c,'step_detection'),q) or not literal_owner_equal(literal_get(q,'evidence_owner'),owner) then literal_abort(token);return false end
    if not literal_validate(token,c,owner)then return false end
    local changed=false
    for i=1,#writes do local w=writes[i]
        -- Match generic suppression's private per-quest scope eligibility.
        -- An unregistered target remains retryable, never falsely consumed.
        if w.eligible then
            if w.suppress then
                literal_set(q,'manual_overrides',overrides);literal_set(overrides,w.key,w.override);literal_set(w.override,'complete',true)
                local row=w.observation
                if row and literal_get(scoped,literal_get(row,'rule_id'))then literal_set(row,'status','dismissed')end
                changed=true
            end
            literal_set(w.entry,'applied',true)
        end
    end
    return changed
end
local function observation(c,key,step)
    local rows=M.ensure(c).observations[key]
    local row=type(rows)=='table' and rows[step]
    if type(row)~='table' then return nil end
    local rule=Events.by_id[row.rule_id]
    if not rule or rule.key~=key then return nil end
    if scoped[rule.id] and (not owner_ok(row.owner) or row.owner~=M.ensure(c).evidence_owner or owners[c]~=row.owner)then return nil end
    for _,id in ipairs(rule.steps) do if id==step then return row,rule end end
end
-- Read-only navigation evidence from an already applied, owner-bound mapping.
-- This does not bind/normalize settings, register rules, apply pending receipts,
-- or recreate live proof from saved journal flags. Valid same-owner history can
-- remain useful after the quest item is consumed or settings are reloaded.
function M.applied_no_xp(c,key,step,rule_id)
    if WildcatReturn.denied(c,key,step) or WildcatStart.denied(c,key,step)then return false end
    local q=type(c)=='table' and c.step_detection
    if type(q)~='table' or not owner_ok(q.evidence_owner) or owners[c]~=q.evidence_owner or
        type(c.mog_rank)~='table' or c.mog_rank.owner~=q.evidence_owner then return false end
    local overrides=type(q.manual_overrides)=='table' and q.manual_overrides[key]
    if type(overrides)=='table' and overrides[step]==true then return false end
    local rows=type(q.observations)=='table' and q.observations[key]
    local row=type(rows)=='table' and rows[step]
    if type(row)~='table' or row.status~='applied' or row.owner~=q.evidence_owner or row.no_xp~=true or
        type(row.seen_at)~='number' or row.seen_at%1~=0 or row.seen_at<0 or row.seen_at>4102444800 then return false end
    local rule=scoped[row.rule_id]
    if not rule or rule.no_xp~=true or not includes(rule,key,step) or
        rule_id~=nil and rule.id~=rule_id then return false end
    local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
    local r=type(progress)=='table' and progress[key]
    local evidence=type(r)=='table' and type(r.detected)=='table' and r.detected[step]
    return type(r)=='table' and type(r.done)=='table' and r.done[step]==true and
        type(evidence)=='table' and evidence.rule_id==row.rule_id and
        evidence.owner==row.owner and evidence.seen_at==row.seen_at or false
end
function M.pending(c,key)
    local out={}
    if require('quest_checklist_view').is_repeat(c,key) then return out end
    if require('quest_assist').helping(c,key) then return out end
    local progress=Steps.record(c,key)
    for _,step in ipairs((Steps.guides[key] or {}).steps or {}) do
        local row,rule=observation(c,key,step.id)
        if row and row.status=='pending' and not progress.done[step.id] and not overridden(c,key,step.id) and not Steps.preparation_passed(c,key,step.id,progress) then
            out[#out+1]={step=step,evidence=row,rule=rule}
        end
    end
    return out
end
function M.queue(c)
    local out={}
    for key in pairs(M.ensure(c).observations) do
        if Steps.guides[key] then
            local count=#M.pending(c,key)
            if count>0 then out[#out+1]={key=key,name=Steps.guides[key].name,count=count} end
        end
    end
    table.sort(out,function(a,b)return a.name<b.name end)
    return out
end
function M.apply(c,key,step,observed_at)
    -- Only a fresh opted-in prior-scene observation may carry its already
    -- captured clock through the synchronous commit. Manual Apply and every
    -- historical caller retain the existing current-time helper checks.
    if observed_at~=nil then
        local row,rule=observation(c,key,step)
        if not row or not rule or rule.respect_mode~=true or rule.no_xp~=true or rule.prior_state_confirmation~=true or
            type(observed_at)~='number' or observed_at%1~=0 or observed_at<0 or observed_at>4102444800 or row.seen_at~=observed_at then return false end
    end
    if require('quest_checklist_view').is_repeat(c,key) then return false end
    if require('quest_assist').helping(c,key,observed_at) then return false end
    local row,rule=observation(c,key,step)
    if not row or row.status~='pending' or overridden(c,key,step) then return false end
    if scoped[rule.id]then
        if type(c.mog_rank)~='table' or c.mog_rank.owner~=row.owner then return false end
        if rule.no_xp==true then remember_history(c,rule,step,row.owner)end
    end
    -- Trace only a validated pending application; no alternate authorization path.
    require('quest_pipeline_trace').matched(c,rule,step,'observed')
    local changed=Steps.mark_detected(c,key,step,{rule_id=row.rule_id,seen_at=row.seen_at,owner=row.owner},observed_at)
    require('quest_pipeline_trace').applied(c,key,step,changed)
    row.status='applied'
    return true,changed
end
function M.dismiss(c,key,step)
    local row=observation(c,key,step)
    if not row or row.status~='pending' then return false end
    row.status='dismissed';return true
end
local function observe(c,rule,now,owner)
    local q=M.ensure(c)
    if q.mode[1]==0 or not rule then require('quest_pipeline_trace').matched(c,rule,nil,'off');return false end
    local owned=scoped[rule.id]~=nil
    if owned and (not owner_ok(owner) or owners[c]~=owner or q.evidence_owner~=owner or type(c.mog_rank)~='table' or c.mog_rank.owner~=owner)then require('quest_pipeline_trace').matched(c,rule,nil,'owner_mismatch');return false end
    local observed_at=rule.respect_mode==true and now or nil
    if require('quest_assist').helping(c,rule.key,observed_at) then require('quest_pipeline_trace').matched(c,rule,nil,'helper');return false end
    if type(now)~='number' or now~=now or now%1~=0 or now<0 or now>4102444800 then require('quest_pipeline_trace').matched(c,rule,nil,'invalid_time');return false end
    local progress=Steps.record(c,rule.key)
    if progress.manual_complete or progress.repeat_run then require('quest_pipeline_trace').matched(c,rule,nil,progress.manual_complete and 'manual_complete' or 'repeat_run');return false end
    if type(q.observations[rule.key])~='table' then q.observations[rule.key]={} end
    local changed=false
    for _,step in ipairs(rule.steps) do
        -- One observation per checkpoint across all its rules. Applied/ignored
        -- evidence survives reload, so an undo cannot be silently re-applied.
        local prior=observation(c,rule.key,step)
        local confirmed=owned and rule.respect_mode~=true and (rule.journal_confirmation~=nil or rule.prior_state_confirmation==true)
        if require('quest_pipeline_trace').enabled(c) then require('quest_pipeline_trace').matched(c,rule,step,progress.done[step] and 'already_checked' or
            overridden(c,rule.key,step) and 'manual_override' or prior and prior.status=='dismissed' and 'dismissed' or
            prior and prior.status=='applied' and 'already_applied' or q.mode[1]~=2 and not confirmed and 'suggest_mode' or 'observed')end
        -- Only a fresh validated observation can promote a pending row.
        -- Auto additionally promotes owner-bound no-XP intermediate proof;
        -- legacy/unscoped XP-bearing observations retain their original policy.
        local automatic_proof=q.mode[1]==2 and owned and rule.no_xp==true
        -- Persisted pending data alone is never enough, and dismissed/applied
        -- rows or manual overrides remain authoritative after reload/undo.
        if not progress.done[step] and not overridden(c,rule.key,step) and
            (not prior or (confirmed or automatic_proof) and prior.status=='pending') then
            if owned and rule.no_xp==true then
                remember_history(c,rule,step,owner)
            end
            q.observations[rule.key][step]={rule_id=rule.id,seen_at=now,status='pending',owner=owned and owner or nil,no_xp=owned and rule.no_xp==true or nil}
            if q.mode[1]==2 or confirmed then
                local historical_auto=rule.no_xp==true
                local focus=historical_auto and Steps.ensure(c).focus_key
                M.apply(c,rule.key,step,observed_at)
                -- Passive historical reconciliation must not steal an explicit
                -- selection or reorder the user's current quest browser.
                if historical_auto then Steps.ensure(c).focus_key=focus end
            end
            changed=true
        end
    end
    return changed,rule
end
function M.observe(c,rule,now,owner)
    if type(rule)=='string'then rule=scoped[rule] end
    if type(rule)~='table' or scoped[rule.id]~=rule then return false end
    return observe(c,rule,now,owner)
end
-- Ownership proves only receipt, never that the note was read or delivered.
-- Pinned Phoenix Groceries.lua awards key item 152 after acceptance finishes.
local note_rule={id='groceries-note-owned',key='88:37',steps={'accept'},
    reason='Tami’s Note is currently owned while Groceries is active.',no_xp=true}
assert(M.register(note_rule),'Invalid/duplicate Groceries evidence rule')
-- Current possession only, not inferred acquisition or a quest completion.
-- Client KI identifiers: Windower/Resources resources_data/key_items.lua.
local barrel_rules={
    [260]={id='whining-empty-barrel-owned',key='120:132',steps={'barrel'},
        reason='Empty Barrel is currently in your Key Items.',no_xp=true},
    [261]={id='whining-brew-owned',key='120:132',steps={'brew'},
        reason='Barrel of Opo-opo Brew is currently in your Key Items.',no_xp=true},
}
for _,rule in pairs(barrel_rules)do assert(M.register(rule),'Invalid barrel evidence rule')end
local function barrel_identity(core,ctx)
    local ok,p=pcall(function()
        local mem=core:GetMemoryManager();local player=mem:GetPlayer();local party=mem:GetParty()
        local name,id,zone=party:GetMemberName(0),party:GetMemberServerId(0),party:GetMemberZone(0)
        if type(name)~='string' or name=='' or type(id)~='number' or id<=0 or id%1~=0 or
            tostring(id)..':'..name~=ctx.owner or zone~=ctx.zone or player:GetIsZoning()~=0 or
            player:GetMainJobLevel()<=0 then return nil end
        return player
    end)
    return ok and p or nil
end
local function refresh_barrels(c,state,core,ctx,now)
    local D=require('detector')
    local function active()
        return state.bound_config==c and state.owner==ctx.owner and
            D.flag(state,'active',120,132)==true and D.flag(state,'completed',120,132)==false and
            not (state.saved and state.saved[120])
    end
    if not active()then return false end
    local changed=false
    for _,id in ipairs({260,261})do
        local player=barrel_identity(core,ctx)
        if not player then return changed end
        local ok,has=pcall(function()return player:HasKeyItem(id)end)
        if ok and has==true and barrel_identity(core,ctx)==player and active()then
            changed=observe(c,barrel_rules[id],now,ctx.owner) or changed
        end
    end
    return changed
end

-- Quest-specific receipts from the existing passive KI refresh. Shared weapon
-- trial keys are intentionally excluded; they cannot identify which trial.
local quest_receipts={
    {port=120,quest=193,zone=208,keys={274},rule={
        id='altep-tablet-fragment-owned',key='120:193',steps={'step2'},no_xp=true,
        reason='Your Ancient Tablet Fragment is present while The Missing Piece is active.'}},
    {port=120,quest=193,zone=247,keys={277,278},rule={
        id='altep-alfesar-exchange-owned',key='120:193',steps={'step3'},no_xp=true,
        reason='You have both the Tablet of Ancient Magic and the Letter from Alfesar.'}},
    {port=104,quest=62,zone=244,keys={217},rule={
        id='bst-af3-tamers-whistle-owned',key='104:62',steps={'lumber_whistle'},no_xp=true,
        reason='Your Tamer’s Whistle confirms the Osker handoff, not the tomb battle.'}},
}
for _,row in ipairs(quest_receipts) do
    assert(M.register(row.rule),'Invalid quest receipt rule')
end
local function refresh_quest_receipts(c,state,core,ctx,now)
    if M.ensure(c).mode[1]==0 then return false end
    local D=require('detector')
    local changed=false
    for _,row in ipairs(quest_receipts) do
        if row.zone==ctx.zone then
            local function active()
                return state.bound_config==c and state.owner==ctx.owner and
                    not (state.saved and state.saved[row.port]) and D.flag(state,'active',row.port,row.quest)==true and
                    D.flag(state,'completed',row.port,row.quest)==false
            end
            local rec=type(c.quest_steps)=='table' and type(c.quest_steps.progress)=='table' and c.quest_steps.progress[row.rule.key]
            local done=type(rec)=='table' and type(rec.done)=='table' and rec.done[row.rule.steps[1]]==true
            if not done and active() then
                local player=barrel_identity(core,ctx)
                if player then
                    local ok,owned=pcall(function()
                        for _,id in ipairs(row.keys) do
                            if player:HasKeyItem(id)~=true then return false end
                        end
                        return true
                    end)
                    if ok and owned and barrel_identity(core,ctx)==player and active() then
                        changed=observe(c,row.rule,now,ctx.owner) or changed
                    end
                end
            end
        end
    end
    return changed
end

-- Retire only Honey's journal acceptance inference. Keep trusted old checks as
-- unregistered, no-XP history, never as current proof of the Qutiba visit.
local honey_recovery={legacy={['honey-accepted-journal']={key='128:12',steps={'accept'}}},
    retired_conversations={},allow_owned_legacy=true,require_owned_legacy=true,retire_historical=true,recheck_legacy=true,keys={'128:12'},
    capture=function(c)require('loose_sam_step_history').capture(c,'128:12')end,
    version_key='honey_accept_retired_version',version=1,
    recovery_key='honey_accept_detection_recovery',retained_id='honey-accept-legacy-retained'}
local function bind_all(c,owner)
    local rock_changed=require('rock_bottom_step_history').before_bind(c,owner)
    if not owner_ok(owner)then owner=nil end
    -- Before migration recursion or rank binding can overwrite saved identity.
    local wildcat_changed=WildcatReturn.before_bind(c,owner)
    wildcat_changed=WildcatStart.before_bind(c,owner) or wildcat_changed
    local Groceries=require('groceries_step_history');local LooseSam=require('loose_sam_step_history');local q=M.ensure(c)
    if owner_ok(owner) and (q.groceries_scoped_version~=Groceries.recovery.version or q.loose_scoped_version~=2 or q.sam_reminder_scoped_version~=2 or require('legacy_step_recovery').pending(c,honey_recovery))then
        Groceries.capture(c)
        local remaining=require('loose_sam_reminder_detection').recoveries
        return require('legacy_step_recovery').bind(c,owner,{Groceries.recovery,remaining[1],remaining[2],honey_recovery}) or wildcat_changed
    end
    local changed=Groceries.before_bind(c,owner)
    changed=LooseSam.before_bind(c,owner) or changed
    changed=bind(c,owner) or changed
    changed=Groceries.after_bind(c,owner) or changed
    changed=LooseSam.after_bind(c,owner) or changed
    WildcatReturn.after_bind(c,owner);WildcatStart.after_bind(c,owner)
    return changed or wildcat_changed or rock_changed
end
function M.bind(c,owner)
    require('die_cast_step_history').invalidate(c)
    local prior=require('toau_prior_scene_detection')
    local ticket=prior.before_generic_bind(c,owner)
    local ok,changed=pcall(bind_all,c,owner)
    if not ok then prior.abort_generic_bind(c,ticket);error(changed,0)end
    return prior.after_generic_bind(c,ticket)or changed
end
function M.ingest(c,e,now)
    return observe(c,Events.parse(e),now)
end
function M.refresh(c,state,core,context,now)
    if not context or type(context.owner)~='string' or context.owner=='' or
        not state or context.owner~=state.owner or state.bound_config~=c then return false end
    local changed=refresh_barrels(c,state,core,context,now)
    changed=refresh_quest_receipts(c,state,core,context,now) or changed
    local D=require('detector')
    if D.flag(state,'active',88,37)~=true or D.flag(state,'completed',88,37)==true then return changed end
    local ok,owned=pcall(function()
        local player=core:GetMemoryManager():GetPlayer()
        if player:GetIsZoning()~=0 or player:GetMainJobLevel()<=0 then return nil end
        return player:HasKeyItem(152)
    end)
    if not ok or owned~=true then return changed end
    -- A current login baseline is valid ownership evidence, not an acquisition
    -- event. Existing observation/undo/dismiss semantics prevent re-awards.
    return observe(c,note_rule,now,context.owner) or changed
end
return M
