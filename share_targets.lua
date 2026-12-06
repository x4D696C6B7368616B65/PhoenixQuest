-- Local catalog references only. Shared messages never carry code, progress or recipes.
local Catalog=require('catalog')
local Detector=require('detector')
local Missions=require('mission_data')
local Recipes=require('recipes')
local M={types={'quest','mission','recipe'}}
function M.get(key)
    if type(key)~='string' or #key>32 then return end
    local p,id=key:match('^(%d+):(%d+)$');p,id=tonumber(p),tonumber(id)
    if p and id and key==p..':'..id and Detector.valid(p,id) and Catalog[key] then
        return {kind='quest',code='Q',key=key,title=Catalog[key],port=p,id=id,version=1,payload=key}
    end
    local mission=Missions.by_key[key]
    if mission then
        return {kind='mission',code='M',key=key,title=Missions.campaign_by_key[mission.group].short..' '..mission.number..': '..mission.name,version=2,payload=key}
    end
    local recipe=Recipes[key];local recipe_id=key:match('^craft:([%w_]+)$')
    if recipe and recipe.kind=='craft' and recipe_id then
        return {kind='recipe',code='R',key=key,title=recipe.name,version=2,payload=recipe_id}
    end
end
function M.anchor(key,anchor)
    local target=M.get(key)
    if not target or target.kind=='recipe' or type(anchor)~='table' or type(anchor.step)~='string' then return end
    local guide=require(target.kind=='quest' and 'quest_guides' or 'mission_guides')[key]
    if not guide then return end
    local route
    if guide.routes then
        for _,r in ipairs(guide.routes)do if r.id==anchor.route then route=r.id end end
        if not route then return end
    elseif anchor.route~=nil then return end
    local index=0
    for _,step in ipairs(guide.steps or {})do
        if not step.route or step.route==route then
            index=index+1
            if step.id==anchor.step and step.id:match('^[%w_-]+$') then return {step=step.id,route=route,index=index,title=step.title} end
        end
    end
end
return M
