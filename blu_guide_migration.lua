-- One-time split of the old combined BLU acceptance/offering checkpoint.
-- Preserve existing IDs, values and undo snapshots. This is saved-checklist
-- migration only: no journal authority, XP, timer, popup, focus or item guesses.
local M={}
local key,old,target='128:5','divination','identify-offering'
local offering_rule='blu-offering-identified'
local function at(t,k)return type(t)=='table' and t[k] or nil end
local function clone(t,seen)
    if type(t)~='table'then return t end
    seen=seen or {};if seen[t]then return seen[t]end
    local out={};seen[t]=out;for k,v in pairs(t)do out[k]=clone(v,seen)end;return out
end
local function offering(e)return type(e)=='table' and e.rule_id==offering_rule end
local prior_steps={old,'requested-item','show-item','pool','accept-yasfel','followup'}
local function ledger(c)return at(c.quest_steps,'blu_guide_split')end
function M.migrate(c)
    local q=c.quest_steps;if type(q)~='table'then return false end
    local previous=q.blu_guide_split
    if type(previous)=='table' and previous.version==1 then return false end
    local saved={version=1,no_xp={},suppressed={},previous=previous}
    -- Set the revision even when no old record exists. New acceptance-only
    -- checks must never be reinterpreted as legacy offering proof on reload.
    q.blu_guide_split=saved
    local d=c.step_detection
    local overrides=at(at(d,'manual_overrides'),key)
    local observations=at(at(d,'observations'),key)
    local observed=at(observations,old)
    local blocked=at(overrides,old)==true or offering(observed) and observed.status=='dismissed'
    if blocked then saved.suppressed[target]=true end
    local function prior_identity(r,is_helper)
        -- Each old checkbox already meant the exact requested item was known.
        -- Preserve automatic provenance, including later-stage proof, so an
        -- owner switch cannot turn old detected progress into a manual check.
        local who=at(d,'evidence_owner') or at(c.mog_rank,'owner')
        for _,id in ipairs(prior_steps)do if r.done[id]==true then
            local proof=not is_helper and (at(r.detected,id) or at(at(at(d,'historical_steps'),key),id) or at(observations,id))
            local foreign=type(proof)=='table' and type(proof.owner)=='string' and proof.owner~='' and type(who)=='string' and who~='' and proof.owner~=who
            if not foreign then return true,type(proof)=='table' and proof or nil end
        end end
        return false
    end
    local function seed(r,suppressed,is_helper)
        if type(r)~='table' or type(r.done)~='table'then return false end
        local known,proof=prior_identity(r,is_helper)
        if not known then return false end
        if not is_helper then saved.no_xp[target]=true end
        if r.done[target]~=nil or suppressed then return false end
        r.done[target]=true
        if proof then
            r.detected=type(r.detected)=='table' and r.detected or {}
            r.detected[target]=clone(proof)
        end
        return true
    end
    local r=at(q.progress,key)
    seed(r,blocked)
    for _,snapshot in pairs(type(at(r,'history'))=='table' and r.history or {})do seed(snapshot,false)end
    -- The same offering rule still accepts the old target. Copy its receipt to
    -- the new target rather than invalidating old historical credit or Undo.
    for _,field in ipairs({'observations','historical_steps'})do
        local rows=at(at(d,field),key);local proof=at(rows,old)
        if offering(proof)then
            saved.no_xp[target]=true
            if rows[target]==nil then rows[target]=clone(proof)end
        end
    end
    if type(overrides)=='table' and overrides[old]==true and overrides[target]==nil then overrides[target]=true end
    -- Only the first split may separate an item-specific ignored suggestion
    -- from the newly independent acceptance checkpoint. Never reinterpret an
    -- explicit Undo, a foreign/unbound row, or any already-migrated profile.
    local owner=at(d,'evidence_owner')
    local same_owner=type(owner)=='string' and owner~='' and at(c.mog_rank,'owner')==owner and at(observed,'owner')==owner
    local unchecked=at(at(r,'done'),old)
    local seen=at(observed,'seen_at');local manual=at(overrides,old)
    if previous==nil and same_owner and offering(observed) and observed.status=='dismissed' and observed.no_xp==true and
        type(seen)=='number' and seen==seen and seen%1==0 and seen>=0 and seen<=4102444800 and
        (unchecked==nil or unchecked==false) and (manual==nil or manual==false) then
        -- Keep the exact old decision and an independent XP denial even if its
        -- mutable history was absent. No new check or pending receipt is made.
        saved.released_acceptance={observation=clone(observed),no_xp=true}
        observations[old]=nil
    end
    -- Existing helper checklists also used the combined checkbox. Seed only
    -- that already-recorded work and mark it as seeded, never new helper work.
    local helper=at(at(c.quest_shares,'sessions'),key)
    if type(helper)=='table' and helper.mode=='help'then
        if seed(helper,false,true)then
            helper.seeded=type(helper.seeded)=='table' and helper.seeded or {}
            helper.seeded[target]=true
        end
        for _,entry in pairs(type(helper.history)=='table' and helper.history or {})do
            if type(entry)=='table' and entry.id==old and type(entry.done)=='boolean'then entry.blu_split_identify=entry.done end
        end
    end
    return true
end
-- This independent ledger only denies historical credit or re-application.
-- It cannot create progress after the one-time migration, even after Undo,
-- reset, observation deletion, owner rebinding or serialization/reload.
function M.historical(c,k,step)
    return k==key and (step==target and at(at(ledger(c),'no_xp'),step)==true or
        step==old and at(at(ledger(c),'released_acceptance'),'no_xp')==true)
end
function M.overridden(c,k,step)
    return k==key and step==target and at(at(ledger(c),'suppressed'),step)==true
end
function M.suppress(c,k,step)
    if k~=key or step~=target or not M.historical(c,k,step)then return false end
    local saved=ledger(c);saved.suppressed=type(saved.suppressed)=='table' and saved.suppressed or {}
    saved.suppressed[step]=true;return true
end
return M
