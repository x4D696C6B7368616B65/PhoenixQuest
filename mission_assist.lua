-- Completed-mission helper checklists never write personal mission steps or timers.
local Steps=require('mission_steps')
local Data=require('mission_data')
local M={}
local function sessions(c)
    c.quest_shares=type(c.quest_shares)=='table' and c.quest_shares or {}
    local p=c.quest_shares
    p.mission_sessions=type(p.mission_sessions)=='table' and p.mission_sessions or {}
    return p.mission_sessions
end
function M.session(c,key)
    local r=sessions(c)[key]
    if Data.by_key[key] and type(r)=='table' and r.active==true and (r.mode=='mission' or r.mode=='help') then return r end
end
function M.helping(c,key)
    local r=M.session(c,key);return r~=nil and r.mode=='help'
end
function M.visible(c,state,key)
    local r=M.session(c,key)
    return r~=nil and (r.mode=='help' or not require('missions').status(state,key).completed)
end
function M.start(c,state,key,mode,sender,anchor)
    if not Data.by_key[key] or (mode~='mission' and mode~='help') then return false end
    local status=require('missions').status(state,key)
    if (mode=='help')~=(status.completed==true) then return false end
    local old=M.session(c,key);if old and old.mode==mode then return true end
    local own=c.mission_steps and c.mission_steps[key]
    sessions(c)[key]={active=true,mode=mode,sender=sender,completion_label=status.label,
        checklist={done={},route=type(own)=='table' and own.route or nil}}
    local a=mode=='help' and require('share_targets').anchor(key,anchor)
    if a then
        local r=sessions(c)[key];r.start_step=a.step;r.start_index=a.index;r.checklist.route=a.route;r.seeded={}
        for _,step in ipairs(Steps.guides[key].steps)do
            if not step.route or step.route==a.route then
                if step.id==a.step then break end;r.checklist.done[step.id]=true;r.seeded[step.id]=true
            end
        end
    end
    return true
end
function M.finish(c,key)
    local r=M.session(c,key);if not r then return false end
    if r.mode=='help' then
        local v=M.view(c,key)
        if v and not v.needs_route then
            local required={}
            for _,step in ipairs(v.steps)do if step.optional~=true then required[#required+1]=step end end
            require('mog_rank').help(c,key,'mission',r,required)
        end
    end
    r.active=false;return true
end
function M.refresh(c,state)
    local changed=false
    for key,r in pairs(sessions(c))do
        if type(r)=='table' and r.active and r.mode=='mission' and Data.by_key[key] and require('missions').status(state,key).completed then
            r.active=false;changed=true
        end
    end
    return changed
end
local function helper_config(c,key)
    local r=M.session(c,key);if not r or r.mode~='help' then return end
    r.checklist=type(r.checklist)=='table' and r.checklist or {done={}}
    return {mission_steps={[key]=r.checklist}}
end
function M.view(c,key)
    local private=helper_config(c,key);return private and Steps.view(private,key)
end
function M.objective(c,key)
    local private=helper_config(c,key);if not private then return end
    local title,zone,progress,step=Steps.objective(private,key)
    if step or M.view(c,key).needs_route then return title,zone,progress,step end
    return 'All helper steps checked; Finish helping in mission details.',nil,progress
end
function M.choose(c,key,route)
    local private=helper_config(c,key);return private and Steps.choose(private,key,route) or false
end
function M.mark(c,key,id,value)
    if type(value)~='boolean' then return false end
    local v=M.view(c,key);if not v then return false end
    for _,step in ipairs(v.steps)do
        if step.id==id and (v.record.done[id]==true)~=value then
            v.record.done[id]=value or nil
            if value and not (M.session(c,key).seeded or {})[id]then M.session(c,key).help_work=true;require('mog_rank').step(c,key,'mission',id,nil,true)end
            return true
        end
    end
    return false
end
function M.reset(c,key)
    local v=M.view(c,key);if not v then return false end;v.record.done={};return true
end
return M
