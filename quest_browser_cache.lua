-- A single bounded, character-owned quest row model. Only list dependencies are
-- inspected on a hit: no catalog scan, guide traversal, sorting or serialization
-- of checklist history/timers. Selected quest details are still read live.
local Steps=require('quest_steps')
local Journal=require('journal')
local M={}
local goal_fields={'label','port','id'}
local progress_fields={'manual_complete','repeat_run'}
local session_fields={'active','mode'}
local function field_value(value,field)
    if type(value)=='table' then return value[field] end
end
local function same_map(values,saved,fields)
    if not saved then return false end
    for key,value in pairs(values or {}) do
        local old=saved[key]
        if fields then
            if not old or old.record~=value then return false end
            for _,field in ipairs(fields) do if field_value(value,field)~=old[field] then return false end end
        elseif old~=value then return false end
    end
    for key in pairs(saved) do if not values or values[key]==nil then return false end end
    return true
end
local function snapshot(values,fields)
    local out={}
    for key,value in pairs(values or {}) do
        if fields then
            local record={record=value}
            for _,field in ipairs(fields) do record[field]=field_value(value,field) end
            out[key]=record
        else out[key]=value end
    end
    return out
end
local function same_key(a,b)
    if not b or #a~=#b then return false end
    for index,value in ipairs(a) do if b[index]~=value then return false end end
    return true
end
function M.reset() M.cached=nil end
function M.rows(ctx,region,filter,query,level,zone,build)
    local c,s=ctx.config,ctx.state
    local q,u=c.quest_steps,c.ui
    local completed=filter==1
    local shares=c.quest_shares
    -- False placeholders keep the key dense even before the character journal
    -- arrives. Identity protects against account/config swaps and data reloads.
    local key={c,s,c.owner or false,s.owner or false,shares and shares.owner or false,
        c.mog_rank and c.mog_rank.owner or false,ctx.catalog,Steps.guides,Steps.levels,Journal.data,
        ctx.quest_name or false,ctx.goal_name or false,q,region,filter,query,level or false,zone or false,
        q.reward_tail_owner or false,q.reward_tail_revision or 0,not completed and q.guides_only[1],completed and 0 or q.level_filter[1],q.level_basis[1],q.level_window[1],
        not completed and u.quest_zone[1],completed and 0 or u.quest_reward[1],completed and 0 or u.quest_repeat[1],completed and 0 or u.quest_activity[1]}
    local old=M.cached
    local uses=c.dismissals and c.dismissals.uses
    local sessions=shares and shares.sessions
    if old and same_key(key,old.key)
        and same_map(s.active,old.active) and same_map(s.completed,old.completed)
        and same_map(s.saved,old.saved) and same_map(c.goals,old.goals,goal_fields)
        and same_map(q.progress,old.progress,progress_fields)
        and same_map(q.hidden_categories,old.hidden) and same_map(uses,old.uses)
        and same_map(sessions,old.sessions,session_fields) then return old.rows end
    local rows=build(ctx,region,filter,query,level,zone)
    M.cached={key=key,rows=rows,active=snapshot(s.active),completed=snapshot(s.completed),saved=snapshot(s.saved),
        goals=snapshot(c.goals,goal_fields),progress=snapshot(q.progress,progress_fields),
        hidden=snapshot(q.hidden_categories),uses=snapshot(uses),sessions=snapshot(sessions,session_fields)}
    return rows
end
return M
