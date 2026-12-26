local M={data=require('food_stats')}
local source=require('item_effects_source')
for id,v in pairs(source)do
 if v.kind=='food' or v.kind=='consumable' then
  M.data[id]={duration=v.duration or 0,stats=v.stats,note=v.note or '',source='Phoenix public source',name=v.script}
 end
end
function M.ensure(config) config.food_overrides=config.food_overrides or {} end
function M.groups(def)
    local groups,seen={},{}
    local function add(id,label,name)
        if not id then return end
        if seen[id] then seen[id].label=seen[id].label..'/'..label
        else local row={id=id,label=label,name=name};seen[id]=row;groups[#groups+1]=row end
    end
    add(def.result_id,'NQ',def.name)
    for tier=1,3 do local q=def.hq_outputs and def.hq_outputs[tier];if q then add(q.id,'HQ'..tier,q.name) end end
    return groups
end
function M.get(config,id)
    M.ensure(config)
    local override=config.food_overrides[tostring(id)]
    if override and override.enabled[1] then
        return {duration=override.duration[1],text=override.text[1],note='',origin='Manual'}
    end
    local data=M.data[id]
    if not data then return nil end
    return {duration=data.duration,text=table.concat(data.stats,' | '),note=data.note,origin=data.source=='Phoenix public source' and 'Phoenix source' or 'Reference'}
end
function M.edit(config,id)
    M.ensure(config)
    local key=tostring(id)
    if not config.food_overrides[key] then
        local data=M.get(config,id)
        config.food_overrides[key]={enabled={false},duration={data and data.duration or 0},text={data and data.text or ''}}
    end
    return config.food_overrides[key]
end
function M.duration(seconds)
    if not seconds or seconds<=0 then return '?' end
    if seconds%3600==0 then return string.format('%gh',seconds/3600) end
    if seconds%60==0 then return string.format('%gm',seconds/60) end
    return seconds..'s'
end
return M
