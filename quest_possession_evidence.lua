-- Bounded first-clear checkpoints from existing guide possession semantics.
-- Current named key items prove only their own acquisition checkpoint, never
-- NPC scene completion, other prerequisites, later trades or final rewards.
local Detection=require('step_detection')
local M={quests={
    {key='80:6',port=80,id=6,accept='accept',items={{step='document',ki=129,name="Gulemont's Document"}}},
    {key='80:30',port=80,id=30,accept='step1',items={{step='step2',ki=148,name="Amaura's Formula"},{step='step3',ki=147,name='Cold Medicine',retired=true}}},
    {key='112:29',port=112,id=29,accept='accept',items={{step='catalogue',ki=509,name='Ye Olde Mannequin Catalogue'},{step='diagrams',ki=510,name='Mannequin Joint Diagrams'}}},
}}
for _,q in ipairs(M.quests)do
    q.steps={q.accept}
    for _,item in ipairs(q.items)do
        q.steps[#q.steps+1]=item.step
        item.rule={id='quest-possession-'..q.port..'-'..q.id..'-'..item.step,key=q.key,steps={item.step},no_xp=true,
            reason=item.name..' is currently in your Key Items while this quest is active. Other steps and later delivery are not inferred.'}
        -- Retired full-trade objectives remain in legacy intent capture only.
        if not item.retired then assert(Detection.register(item.rule),'Invalid/duplicate quest possession checkpoint') end
    end
end
-- Prior manual-only checklists can represent an earlier manual uncheck through
-- a checked historical snapshot. Preserve that intent once before owner bind.
function M.capture(c)
    local q=Detection.ensure(c)
    local saved=q.possession_legacy_corrections
    if type(saved)=='table' and saved.version==1 then return saved end
    local who=type(c.mog_rank)=='table' and c.mog_rank.owner
    saved={version=1,owner=type(who)=='string' and who~='' and who or false,steps={},previous=saved}
    local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
    for _,entry in ipairs(M.quests)do
        local r=type(progress)=='table' and progress[entry.key]
        if type(r)=='table' and type(r.done)=='table' and type(r.history)=='table' then
            for _,id in ipairs(entry.steps)do
                if r.done[id]~=true then
                    for _,prior in pairs(r.history)do
                        if type(prior)=='table' and type(prior.done)=='table' and prior.done[id]==true then
                            saved.steps[entry.key]=saved.steps[entry.key] or {};saved.steps[entry.key][id]=true;break
                        end
                    end
                end
            end
        end
    end
    q.possession_legacy_corrections=saved;return saved
end
function M.restore(c,owner,saved)
    if type(saved)~='table' or saved.owner~=owner or type(saved.steps)~='table' then return false end
    local changed=false
    for _,entry in ipairs(M.quests)do
        local corrections=saved.steps[entry.key]
        if type(corrections)=='table' then
            local r=require('quest_steps').record(c,entry.key)
            for _,id in ipairs(entry.steps)do
                if corrections[id]==true and r.done[id]~=true then
                    local q=Detection.ensure(c);local overrides=type(q.manual_overrides)=='table' and q.manual_overrides[entry.key]
                    if type(overrides)~='table' or overrides[id]~=true then changed=Detection.suppress(c,entry.key,id) or changed end
                end
            end
        end
    end
    return changed
end
-- Caller requires current owner/zone/client identity and both fresh journal
-- sections: active=true, completed=false. Failed API reads remain unknown.
function M.observe(c,entry,player,now,owner)
    local changed=false
    for _,item in ipairs(entry.items)do
        if not item.retired then
            local ok,owned=pcall(function()return player:HasKeyItem(item.ki)end)
            if ok and owned==true then changed=Detection.observe(c,item.rule,now,owner) or changed end
        end
    end
    return changed
end
return M
