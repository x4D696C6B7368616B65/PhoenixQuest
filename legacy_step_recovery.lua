-- Bounded legacy detector recovery, extracted from the ToAU R2 migration.
-- Archives are recovery data only; retained provenance cannot authorize Apply.
local Detection=require('step_detection')
local M={}
local function legacy_row(spec,row,key,id)
    local r=type(row)=='table' and spec.legacy[row.rule_id]
    if not r or r.key~=key or not spec.allow_owned_legacy and type(row.owner)=='string' and row.owner~='' then return false end
    for _,step in ipairs(r.steps)do if step==id then return true end end
    return false
end
-- A retirement marker alone is not authority to keep old live proof. Only
-- opted-in retirements recheck their exact IDs after settings imports/edits.
function M.pending(c,spec)
    local q=Detection.ensure(c)
    if q[spec.version_key]~=spec.version then return true end
    if not spec.recheck_legacy then return false end
    local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
    for _,key in ipairs(spec.keys)do
        local function rows(t)
            if type(t)=='table'then for id,row in pairs(t)do if legacy_row(spec,row,key,id)then return true end end end
            return false
        end
        local rec=type(progress)=='table' and progress[key]
        if rows(q.observations[key]) or rows(type(q.historical_steps)=='table' and q.historical_steps[key]) or
            rows(type(rec)=='table' and rec.detected)then return true end
        for _,r in ipairs(type(rec)=='table' and type(rec.history)=='table' and rec.history or {})do
            if rows(type(r)=='table' and r.detected)then return true end
        end
    end
    return false
end
-- Preserve exact legacy data before changing its interpretation. Existing checks
-- may be retained only under a trustworthy saved character binding. Their
-- provenance deliberately has no registered rule: it can suppress old XP but
-- can never appear as a new source-confirmed suggestion or authorize Apply.
local function clone(v,seen)
    if type(v)~='table'then return v end
    seen=seen or {};if seen[v]then return seen[v]end
    local out={};seen[v]=out;for k,x in pairs(v)do out[k]=clone(x,seen)end;return out
end
local function migrate(c,owner,spec,original_conversations)
    local q=Detection.ensure(c);if not M.pending(c,spec)then return nil end
    if type(owner)~='string' or owner==''then return nil end
    local rank_owner=type(c.mog_rank)=='table' and c.mog_rank.owner
    local prior_owner=rank_owner or q.evidence_owner
    -- Other detector bind hooks may already have rebound evidence_owner. The
    -- saved rank owner must also match; a new binding alone is not provenance.
    local trusted=rank_owner==owner and (q.evidence_owner==owner or not spec.require_owned_legacy and q.evidence_owner==nil)
    local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
    local saved={owner=prior_owner,evidence_owner=q.evidence_owner,bound_owner=owner,trusted=trusted,records={},observations={},historical_steps={},manual_overrides={}}
    local result={history={},overrides={},keep_empty=spec.keep_empty};local found=false
    local conversations=type(c.quest_conversation_detection)=='table' and c.quest_conversation_detection
    local original=type(original_conversations)=='table' and original_conversations or conversations
    local observed=original and type(original.observed)=='table' and original.observed
    local conversation_steps={};local conversation_found=false
    for rule,r in pairs(spec.retired_conversations)do
        if observed and observed[rule] then conversation_found=true end
        if original and original.last==rule then conversation_found=true end
        for _,id in ipairs(r.steps)do
            if observed and (observed[rule] or observed[r.key..':'..id])then
                conversation_found=true;conversation_steps[r.key]=conversation_steps[r.key] or {};conversation_steps[r.key][id]=true
            end
        end
    end
    if conversation_found then
        found=true;saved.quest_conversation_detection=clone(original)
        -- Archive first, then retire only the selected IDs and their step markers.
        -- Unrelated observed entries/settings and Wildcat badge state stay intact.
        for rule,r in pairs(spec.retired_conversations)do
            local current=conversations and type(conversations.observed)=='table' and conversations.observed
            if current then current[rule]=nil;for _,id in ipairs(r.steps)do current[r.key..':'..id]=nil end end
            if conversations.last==rule then conversations.last=nil end
        end
    end
    local function trusted_row(row)return trusted and (not spec.require_owned_legacy or row.owner==owner) and
        (not spec.allow_owned_legacy or row.owner==nil or row.owner=='' or row.owner==owner)end
    local function historical(key,id)
        result.history[key]=result.history[key] or {}
        result.history[key][id]={rule_id=spec.retained_id,owner=owner,no_xp=true}
    end
    for _,key in ipairs(spec.keys)do
        local rec=type(progress)=='table' and progress[key]
        local rows=type(q.observations[key])=='table' and q.observations[key]
        local historical_rows=spec.retire_historical and type(q.historical_steps)=='table' and q.historical_steps[key]
        local relevant=conversation_steps[key]~=nil
        if type(historical_rows)=='table'then for id,row in pairs(historical_rows)do if legacy_row(spec,row,key,id)then relevant=true end end end
        if rows then for id,row in pairs(rows)do if legacy_row(spec,row,key,id)then relevant=true end end end
        local function has_legacy(r)
            if type(r)=='table' and type(r.detected)=='table'then for id,row in pairs(r.detected)do if legacy_row(spec,row,key,id)then return true end end end
            return false
        end
        relevant=relevant or has_legacy(rec)
        if type(rec)=='table' and type(rec.history)=='table'then for _,r in ipairs(rec.history)do relevant=relevant or has_legacy(r)end end
        if relevant then
            found=true;saved.records[key]=clone(rec);saved.observations[key]=clone(rows)
            if spec.retire_historical then
                saved.observations[key]=clone(q.observations[key])
                if type(progress)~='table'then saved.records[key]=nil end
            end
            saved.historical_steps[key]=clone(type(q.historical_steps)=='table' and q.historical_steps[key] or nil)
            saved.manual_overrides[key]=clone(type(q.manual_overrides)=='table' and q.manual_overrides[key] or nil)
            -- A retired owned rule can survive only in the independent ledger.
            -- This opt-in also quarantines orphaned foreign/unknown proof before
            -- deleting it, so it cannot become an apparently manual own check.
            local function retire_untrusted(id,row)
                if not spec.require_owned_legacy or trusted_row(row)then return end
                local function clear(r)
                    if type(r)~='table'then return end
                    local e=type(r.detected)=='table' and r.detected[id]
                    -- This retirement owns only its exact legacy rule IDs.
                    if type(e)=='table' and type(e.rule_id)=='string' and not spec.legacy[e.rule_id]then return end
                    -- A bound character's explicit uncheck then manual recheck
                    -- is their choice, even beside stale foreign receipts.
                    local overrides=type(q.manual_overrides)=='table' and q.manual_overrides[key]
                    if r==rec and trusted and e==nil and type(overrides)=='table' and overrides[id]==true then return end
                    if legacy_row(spec,e,key,id) and trusted_row(e)then return end
                    if type(r.done)=='table'then r.done[id]=nil end
                    if type(r.detected)=='table'then r.detected[id]=nil end
                end
                clear(rec);for _,r in ipairs(type(rec)=='table' and type(rec.history)=='table' and rec.history or {})do clear(r)end
            end
            if type(historical_rows)=='table'then for id,row in pairs(historical_rows)do if legacy_row(spec,row,key,id)then
                retire_untrusted(id,row)
                if trusted_row(row)then historical(key,id)end
                historical_rows[id]=nil
            end end end
            if trusted then for id in pairs(conversation_steps[key] or {})do
                historical(key,id)
                if not (type(rec)=='table' and type(rec.done)=='table' and rec.done[id])then
                    result.overrides[key]=result.overrides[key] or {};result.overrides[key][id]=true
                end
            end end
            if rows then for id,row in pairs(rows)do if legacy_row(spec,row,key,id)then
                retire_untrusted(id,row)
                if trusted_row(row)then
                    historical(key,id)
                    if row.status=='dismissed' or row.status=='applied' and not (type(rec)=='table' and type(rec.done)=='table' and rec.done[id])then
                        result.overrides[key]=result.overrides[key] or {};result.overrides[key][id]=true
                    end
                end
                -- Pending pilot rows have no trustworthy receipt context. Fresh
                -- incoming evidence is required before any new application.
                rows[id]=nil
            end end end
            local function retain(r)
                if type(r)~='table' or type(r.detected)~='table'then return end
                for id,row in pairs(r.detected)do if legacy_row(spec,row,key,id)then
                    if trusted_row(row)then
                        historical(key,id)
                        r.detected[id]={rule_id=spec.retained_id,owner=owner,seen_at=row.seen_at}
                    else
                        r.detected[id]=nil;if type(r.done)=='table'then r.done[id]=nil end
                    end
                end end
            end
            retain(rec);if type(rec)=='table' and type(rec.history)=='table'then for _,r in ipairs(rec.history)do retain(r)end end
        end
    end
    if found then
        local prior=c[spec.recovery_key]
        -- A family-specific versioned recovery record keeps a pre-existing value.
        c[spec.recovery_key]={version=spec.version,legacy=saved,previous=prior}
    end
    q[spec.version_key]=spec.version
    return result
end
function M.bind(c,owner,specs)
    local q=Detection.ensure(c)
    if type(owner)~='string' or owner=='' then return Detection.bind(c,owner)end
    -- Snapshot the shared legacy observer before retiring any family's entries.
    -- All family migrations complete before the owner bind can clear old history.
    local needed=false
    for _,spec in ipairs(specs)do if M.pending(c,spec)then needed=true end end
    if not needed then return Detection.bind(c,owner)end
    for _,spec in ipairs(specs)do if M.pending(c,spec)and spec.capture then spec.capture(c)end end
    local original=clone(c.quest_conversation_detection)
    local migrated={}
    for _,spec in ipairs(specs)do
        local result=migrate(c,owner,spec,original)
        if result then migrated[#migrated+1]=result end
    end
    local changed=Detection.bind(c,owner)
    for _,migrated in ipairs(migrated)do
        if migrated.keep_empty or next(migrated.history) or next(migrated.overrides)then
        local q=Detection.ensure(c)
        q.historical_steps=type(q.historical_steps)=='table' and q.historical_steps or {}
        q.manual_overrides=type(q.manual_overrides)=='table' and q.manual_overrides or {}
        for key,rows in pairs(migrated.history)do
            q.historical_steps[key]=type(q.historical_steps[key])=='table' and q.historical_steps[key] or {}
            for id,row in pairs(rows)do q.historical_steps[key][id]=row end
        end
        for key,rows in pairs(migrated.overrides)do
            q.manual_overrides[key]=type(q.manual_overrides[key])=='table' and q.manual_overrides[key] or {}
            for id in pairs(rows)do q.manual_overrides[key][id]=true end
        end
        end
        changed=true
    end
    return changed
end
return M
