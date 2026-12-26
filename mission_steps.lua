-- Manual route notes and bounded detected evidence remain separate from the journal.
-- Detected checks never enter done, which the existing rank importer credits.
local Guides=require('mission_guides')
local Wait=require('wait_timers')
local M={guides=Guides}
function M.record(c,key)
    c.mission_steps=type(c.mission_steps)=='table' and c.mission_steps or {}
    local r=c.mission_steps[key]
    if type(r)~='table' then r={};c.mission_steps[key]=r end
    r.done=type(r.done)=='table' and r.done or {}
    r.detected=type(r.detected)=='table' and r.detected or {}
    return r
end
function M.view(c,key)
    local g=Guides[key];if type(g)~='table' or type(g.steps)~='table' then return nil end
    if key=='toau:1' then g=require('immortal_route_choice').guide(c,g) end
    if g.routes~=nil and type(g.routes)~='table'then return nil end
    local r=M.record(c,key);local route
    for _,v in ipairs(g.routes or {}) do if type(v)=='table' and v.id==r.route then route=v end end
    local steps,checked,done,total,next_step={},{},0,0,nil
    for _,s in ipairs(g.steps) do
        if type(s)=='table' and type(s.id)=='string' and s.id~='' and type(s.title)=='string' and s.title~='' and (not s.route or route and s.route==route.id) then
            steps[#steps+1]=s
            local evidence=r.detected[s.id]
            local detector=package.loaded.mission_step_detection
            local owner=detector and detector.owner(c)
            checked[s.id]=r.done[s.id]==true or type(evidence)=='table' and type(owner)=='string' and evidence.owner==owner and evidence.checked==true
            -- Optional dialogue stays visible and manually editable, but cannot
            -- block the required route or inflate required completion counts.
            if s.optional~=true then
                total=total+1
                if checked[s.id] then done=done+1 else next_step=next_step or s end
            end
        end
    end
    return {guide=g,record=r,route=route,needs_route=g.routes and not route,steps=steps,checked=checked,done=done,total=total,next_step=next_step}
end
function M.choose(c,key,route)
    local g=Guides[key];if not g then return false end
    for _,v in ipairs(g.routes or {}) do
        if v.id==route then M.record(c,key).route=route;return true end
    end
    return false
end
function M.mark(c,key,id,value,now)
    local v=M.view(c,key);if not v then return false end
    for _,s in ipairs(v.steps) do
        if s.id==id then
            if (v.checked[id]==true)==(value==true) then return false end
            require('immortal_handover_detection').cancel(c,key)
            local detector=package.loaded.mission_step_detection
            if value~=true and detector then detector.suppress(c,key,id)end
            v.record.detected[id]=nil
            v.record.done[id]=value==true or nil;Wait.trigger(c,'mission',key,id,value==true,now,'manual checkpoint')
            if value==true then require('wait_notice_state').completed(c,'mission',key,id)end
            if value==true then require('mog_rank').step(c,key,'mission',id,now)end
            return true
        end
    end
    return false
end
-- Do not use mark here: that is an explicit manual action with rank rewards.
function M.mark_detected(c,key,id,evidence)
    if require('mission_assist').helping(c,key)then return false end
    local v=M.view(c,key);if not v or v.checked[id] or type(evidence)~='table'then return false end
    local detector=package.loaded.mission_step_detection
    local owner=detector and detector.owner(c)
    if type(owner)~='string' or owner=='' or evidence.owner~=owner then return false end
    for _,step in ipairs(v.steps)do
        if step.id==id then
            v.record.detected[id]={checked=true,rule_id=evidence.rule_id,owner=owner,seen_at=evidence.seen_at}
            require('wait_notice_state').completed(c,'mission',key,id)
            return true
        end
    end
    return false
end
function M.reset(c,key)
    require('wait_notice_state').invalidate_key(c,'mission',key)
    require('immortal_handover_detection').cancel(c,key)
    local v=M.view(c,key);if not v then return false end
    local detector=package.loaded.mission_step_detection
    for id,checked in pairs(v.checked)do if checked and detector then detector.suppress(c,key,id)end end
    for id in pairs(v.record.done) do Wait.trigger(c,'mission',key,id,false) end
    v.record.done={};v.record.detected={};v.record.timers={};return true
end
function M.objective(c,key)
    local v=M.view(c,key);if not v then return nil end
    if v.needs_route then return 'Choose your 2-3 destination order in Missions.',nil,'Route not selected' end
    local progress=v.done..'/'..v.total..' Steps Checked'
    if v.next_step then return v.next_step.title,require('step_locations').format(v.next_step),progress,v.next_step end
    return v.guide.terminal and 'Story epilogue reached; see mission details.' or 'Checklist finished; check the game journal.',nil,progress
end
return M
