-- Beauty and the Galka legacy-intent preservation only.
-- The full objective requires a Zinc Ore trade; Logs possession alone cannot
-- prove successful consumption. Retired prospectively; retain saved history.
local Detection=require('step_detection')
local M={key='88:1',steps={'accept','trade'},key_item=2}
M.rule={id='galka-palborough-logs-owned',key=M.key,steps={'trade'},no_xp=true,
    reason='Palborough Mines Logs is currently in your Key Items while Beauty and the Galka is active. Delivery to Parraggoh is not inferred.'}
-- Deliberately not registered: old pending metadata remains inert.
-- These steps were previously manual-only. Capture represented legacy
-- removals before the generic detector binds; do not invent missing history.
function M.capture(c)
    local q=Detection.ensure(c)
    if type(q.galka_legacy_corrections)=='table' and q.galka_legacy_corrections.version==1 then return q.galka_legacy_corrections end
    local who=type(c.mog_rank)=='table' and c.mog_rank.owner
    local saved={version=1,owner=type(who)=='string' and who~='' and who or false,steps={},previous=q.galka_legacy_corrections}
    local r=type(c.quest_steps)=='table' and type(c.quest_steps.progress)=='table' and c.quest_steps.progress[M.key]
    if type(r)=='table' and type(r.done)=='table' and type(r.history)=='table' then
        for _,id in ipairs(M.steps)do
            if r.done[id]~=true then
                for _,prior in pairs(r.history)do
                    if type(prior)=='table' and type(prior.done)=='table' and prior.done[id]==true then saved.steps[id]=true;break end
                end
            end
        end
    end
    q.galka_legacy_corrections=saved;return saved
end
function M.restore(c,owner,saved)
    if type(saved)~='table' or saved.owner~=owner or type(saved.steps)~='table' or not next(saved.steps) then return false end
    local changed=false
    local r=require('quest_steps').record(c,M.key)
    for _,id in ipairs(M.steps)do
        if saved.steps[id]==true and r.done[id]~=true then
            local q=Detection.ensure(c);local overrides=type(q.manual_overrides)=='table' and q.manual_overrides[M.key]
            if type(overrides)~='table' or overrides[id]~=true then changed=Detection.suppress(c,M.key,id) or changed end
        end
    end
    return changed
end
-- Caller already validates current character, zone, client readiness and both
-- fresh journal sections. A failed/missing KI API is unknown, never positive.
function M.observe(c,player,now,owner)
    return false
end
return M
