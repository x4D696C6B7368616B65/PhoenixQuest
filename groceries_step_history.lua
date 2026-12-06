-- Groceries' positive KI baseline proves prior acceptance, never new step XP.
-- This ledger only denies credit; it cannot create checks or authorize Apply.
local M={key='88:37',step='accept',rule='groceries-note-owned',retained='groceries-legacy-retained'}
M.recovery={legacy={[M.rule]={key=M.key,steps={M.step}}},retired_conversations={},
    keys={M.key},version_key='groceries_scoped_version',version=1,
    recovery_key='groceries_detection_recovery',retained_id=M.retained}
local function owner(v)return type(v)=='string' and v~='' end
local function row(v)return type(v)=='table' and (v.rule_id==M.rule or v.rule_id==M.retained)end
local function at(t,key)return type(t)=='table' and t[key] or nil end
local function q(c)return type(c.step_detection)=='table' and c.step_detection or {}end
local function record(c)return at(at(c.quest_steps,'progress'),M.key)end
local function identity(c)
    -- Before a bind, a saved rank binding is stronger than a rebound detector.
    local p=type(c.mog_rank)=='table' and c.mog_rank.owner
    return owner(p) and p or q(c).evidence_owner
end
local function evidence(c,fn,history)
    local d=q(c);fn(at(at(d.observations,M.key),M.step));fn(at(at(d.historical_steps,M.key),M.step))
    local r=record(c);fn(at(at(r,'detected'),M.step))
    if history~=false then for _,snapshot in pairs(type(at(r,'history'))=='table' and r.history or {})do fn(at(at(snapshot,'detected'),M.step))end end
end
local function entries(c)return at(q(c).groceries_history,'owners')end
local function saved(c,who)return owner(who) and at(entries(c),who)end
-- Versioned recovery captures old undo provenance once. The ordinary credit
-- path needs only fixed checkpoint lookups after that migration.
local function known(c,who)
    if row(saved(c,who))then return true end
    local d=q(c);local r=record(c)
    for _,e in pairs({at(at(d.observations,M.key),M.step),at(at(d.historical_steps,M.key),M.step),at(at(r,'detected'),M.step)})do
        if row(e) and (not owner(e.owner) or e.owner==who)then return true end
    end
    local found=false
    evidence(c,function(e)if row(e) and (not owner(e.owner) or e.owner==who)then found=true end end,q(c).groceries_scoped_version~=1)
    return found==true
end
function M.historical(c,key,step)
    if key~=M.key or step~=M.step then return false end
    -- Missing or malformed no_xp booleans cannot erase a known rule's meaning.
    local historical=known(c,identity(c))
    if not historical then evidence(c,function(e)if row(e)then historical=true end end,q(c).groceries_scoped_version~=1)end
    if not historical then return false end
    -- Capture once before mutable checkbox/undo data can discard old evidence.
    if not row(saved(c,identity(c)))then M.capture(c)end
    return true
end
function M.capture(c)
    if type(c.step_detection)~='table'then c.step_detection={groceries_previous=c.step_detection}end
    local d=q(c);local prior=identity(c);local changed=false
    local found={}
    evidence(c,function(e)if row(e)then local who=owner(e.owner) and e.owner or prior;if owner(who)then found[who]=true end end end)
    for who in pairs(found)do
        if type(d.groceries_history)~='table' or type(d.groceries_history.owners)~='table'then
            d.groceries_history={owners={},previous=d.groceries_history};changed=true
        end
        local all=d.groceries_history.owners
        if not row(all[who])then all[who]={rule_id=M.retained,previous=all[who]};changed=true end
    end
    local evidence_owner=owner(d.evidence_owner) and d.evidence_owner or prior
    local stored=saved(c,evidence_owner)
    local override=at(at(d.manual_overrides,M.key),M.step)
    local observation=at(at(d.observations,M.key),M.step)
    if override==true or row(observation) and observation.status=='dismissed' then
        if row(stored) and stored.suppressed~=true then stored.suppressed=true;changed=true end
        for who in pairs(found)do local retained=saved(c,who)
            if row(retained) and retained.suppressed~=true then retained.suppressed=true;changed=true end
        end
    end
    return changed
end
function M.suppress(c,key,step)
    if key~=M.key or step~=M.step then return false end
    local changed=M.capture(c);local d=q(c)
    local who=owner(d.evidence_owner) and d.evidence_owner or identity(c)
    local stored=saved(c,who)
    if row(stored) and stored.suppressed~=true then stored.suppressed=true;changed=true end
    -- Cold corrections can precede the global owner binding. An explicit owner
    -- on the removed checkpoint still identifies whose correction to retain.
    evidence(c,function(e)
        local retained=row(e) and owner(e.owner) and saved(c,e.owner)
        if row(retained) and retained.suppressed~=true then retained.suppressed=true;changed=true end
    end)
    return changed
end
local function clone(v,seen)
    if type(v)~='table'then return v end
    seen=seen or {};if seen[v]then return seen[v]end
    local out={};seen[v]=out;for k,x in pairs(v)do out[k]=clone(x,seen)end;return out
end
local function quarantine(c,who)
    if not owner(who)then return false end
    local d=q(c);local r=record(c)
    local function foreign(e)return row(e) and owner(e.owner) and e.owner~=who end
    local observed=at(at(d.observations,M.key),M.step)
    local historical=at(at(d.historical_steps,M.key),M.step)
    local general=foreign(observed) or foreign(historical)
    local found=general or foreign(at(at(r,'detected'),M.step))
    for _,snapshot in pairs(type(at(r,'history'))=='table' and r.history or {})do
        if foreign(at(at(snapshot,'detected'),M.step))then found=true end
    end
    if not found then return false end
    -- Per-row ownership wins over an absent, malformed, or prematurely rebound
    -- surrounding owner. Archive originals before clearing active/undo copies.
    local archive=c.groceries_detection_recovery
    if type(archive)~='table'then archive={version=1,previous=archive};c.groceries_detection_recovery=archive end
    if type(archive.owned_rows)~='table'then archive.owned_rows={previous=archive.owned_rows}end
    archive.owned_rows[#archive.owned_rows+1]={bound_owner=who,evidence_owner=d.evidence_owner,rank_owner=identity(c),
        record=clone(r),observations=clone(at(d.observations,M.key)),historical_steps=clone(at(d.historical_steps,M.key)),manual_overrides=clone(at(d.manual_overrides,M.key))}
    local function clear(rec)
        if type(rec)~='table'then return end
        local detected=at(rec.detected,M.step)
        if foreign(detected) or general and not (row(detected) and detected.owner==who)then
            if type(rec.done)=='table'then rec.done[M.step]=nil end
            if type(rec.detected)=='table'then rec.detected[M.step]=nil end
        end
    end
    clear(r);for _,snapshot in pairs(type(at(r,'history'))=='table' and r.history or {})do clear(snapshot)end
    if foreign(observed)then d.observations[M.key][M.step]=nil end
    if foreign(historical)then d.historical_steps[M.key][M.step]=nil end
    local current=at(at(r,'detected'),M.step)
    if not (row(current) and current.owner==who or row(observed) and observed.owner==who or row(historical) and historical.owner==who)then
        local overrides=at(d.manual_overrides,M.key);if type(overrides)=='table'then overrides[M.step]=nil end
    end
    return true
end
local bound=setmetatable({},{__mode='k'})
function M.invalidate(c)bound[c]=nil end
local function row_stamp(e)return {value=e,owner=at(e,'owner'),rule=at(e,'rule_id'),status=at(e,'status')}end
local function same_row(old,e)return old and old.value==e and old.owner==at(e,'owner') and old.rule==at(e,'rule_id') and old.status==at(e,'status')end
local function same_binding(c,who)
    local old=bound[c];if not old then return false end
    local d=q(c);local r=record(c)
    return old.owner==who and old.q==c.step_detection and old.evidence_owner==d.evidence_owner
        and old.progress==at(c.quest_steps,'progress') and old.record==r and old.history==at(r,'history')
        and old.ledger==d.groceries_history and old.override==at(at(d.manual_overrides,M.key),M.step)
        and same_row(old.detected,at(at(r,'detected'),M.step))
        and same_row(old.observed,at(at(d.observations,M.key),M.step))
        and same_row(old.historical,at(at(d.historical_steps,M.key),M.step))
end
local function cache_binding(c,who)
    if same_binding(c,who)then return end
    local d=q(c);local r=record(c)
    bound[c]={owner=who,q=c.step_detection,evidence_owner=d.evidence_owner,progress=at(c.quest_steps,'progress'),record=r,history=at(r,'history'),
        ledger=d.groceries_history,override=at(at(d.manual_overrides,M.key),M.step),detected=row_stamp(at(at(r,'detected'),M.step)),
        observed=row_stamp(at(at(d.observations,M.key),M.step)),historical=row_stamp(at(at(d.historical_steps,M.key),M.step))}
end
function M.before_bind(c,who)
    -- Fixed checkpoint/container checks handle direct replacements. Explicit
    -- settings/import invalidation also catches in-place history-only edits;
    -- unchanged packet/scan binds never traverse history or clone recovery.
    if same_binding(c,who)then return false end
    local changed=M.capture(c)
    changed=quarantine(c,who) or changed
    local d=q(c);local prior=d.evidence_owner
    if not owner(who) or not owner(prior) or who==prior or not known(c,prior)then return changed end
    -- Retained rows are deliberately unregistered. Clear only this historical
    -- checkpoint when changing characters, including undo snapshots, even if
    -- a saved no_xp flag was damaged. Paid rank totals are never edited here.
    local r=record(c)
    local function clear(r)
        if type(r)~='table'then return end
        if type(r.done)=='table' and r.done[M.step]~=nil then r.done[M.step]=nil;changed=true end
        if type(r.detected)=='table' and r.detected[M.step]~=nil then r.detected[M.step]=nil;changed=true end
    end
    clear(r);for _,snapshot in pairs(type(at(r,'history'))=='table' and r.history or {})do clear(snapshot)end
    return changed
end
function M.after_bind(c,who)
    local stored=saved(c,who);if not row(stored)then cache_binding(c,who);return false end
    local d=q(c);local changed=false
    d.historical_steps=type(d.historical_steps)=='table' and d.historical_steps or {}
    d.historical_steps[M.key]=type(d.historical_steps[M.key])=='table' and d.historical_steps[M.key] or {}
    local r=d.historical_steps[M.key][M.step]
    if not row(r) or r.owner~=who or r.no_xp~=true then
        d.historical_steps[M.key][M.step]={rule_id=M.retained,owner=who,no_xp=true};changed=true
    end
    if stored.suppressed==true then
        d.manual_overrides=type(d.manual_overrides)=='table' and d.manual_overrides or {}
        d.manual_overrides[M.key]=type(d.manual_overrides[M.key])=='table' and d.manual_overrides[M.key] or {}
        if d.manual_overrides[M.key][M.step]~=true then d.manual_overrides[M.key][M.step]=true;changed=true end
    end
    cache_binding(c,who)
    return changed
end
return M
