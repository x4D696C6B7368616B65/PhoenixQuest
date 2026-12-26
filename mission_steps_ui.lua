local Steps=require('mission_steps')
local Theme=require('theme')
local Help=require('ui_help')
local WaitUI=require('wait_timers_ui')
local Detection=require('mission_step_detection')
local Notes=require('guide_notes_ui')
local M={}
local function text(imgui,color,value)
    imgui.PushStyleColor(0,color);imgui.TextWrapped(value);imgui.PopStyleColor()
end
function M.draw(imgui,ctx,key)
    local helping=require('mission_assist').helping(ctx.config,key)
    local Steps=helping and require('mission_assist') or Steps
    local v=Steps.view(ctx.config,key);if not v then return end
    local g=v.guide
    if not helping then require('story_fight_history_ui').draw(imgui,ctx,key) end
    if key=='toau:1' and not helping then
        require('immortal_route_choice_ui').draw(imgui,ctx,v)
        v=Steps.view(ctx.config,key);g=v.guide
    end
    if g.availability then text(imgui,Theme.colors.amber,g.availability) end
    if g.routes then
        text(imgui,Theme.colors.muted,'Destination order — choose the trip you took')
        for _,r in ipairs(g.routes) do
            if Theme.button(imgui,ctx.config,r.label..'##route_'..key,v.record.route==r.id) then
                Steps.choose(ctx.config,key,r.id);ctx.save();v=Steps.view(ctx.config,key)
            end
        end
        Help.tip(imgui,'The first destination has a different assignment from the second. Changing routes preserves checkmarks for both itineraries. This does not change your game mission.')
    end
    if not helping then
        local pending=Detection.pending(ctx.config,key)
        if #pending>0 then
            text(imgui,Theme.colors.amber,'Detected mission checkpoints')
            for _,row in ipairs(pending)do
                imgui.TextWrapped(row.step.title)
                Help.tip(imgui,row.rule.reason..' Source-reviewed mapping; live server revision unverified.')
                if imgui.Button('Apply detected step##mission_detect_'..key..'_'..row.step.id)then Detection.apply(ctx.config,key,row.step.id);ctx.save()end
                if imgui.Button('Ignore suggestion##mission_ignore_'..key..'_'..row.step.id)then Detection.dismiss(ctx.config,key,row.step.id);ctx.save()end
            end
            v=Steps.view(ctx.config,key)
        end
        local _,raw=require('missions').current(ctx.state,'cop')
        if key=='cop:110' and raw==110 and require('missions').status(ctx.state,key).current and not v.checked.jeuno then
            text(imgui,Theme.colors.muted,'The journal confirms the tower. It cannot tell whether the Upper Jeuno arrival scene is finished. If you saw it, check that step to continue to Monberaux.')
        end
    end
    local title,zone,progress,step=Steps.objective(ctx.config,key)
    text(imgui,Theme.colors.accent,title)
    if zone then text(imgui,Theme.colors.muted,zone) end
    if step then
        if not helping then WaitUI.draw(imgui,ctx,'mission',key,step.wait_step or step.id)end
        if step.text then imgui.TextWrapped(step.text) end
        if step.warning then text(imgui,Theme.colors.amber,'Check: '..step.warning) end
        if imgui.Button('Check step##'..key) then Steps.mark(ctx.config,key,step.id,true);ctx.save();v=Steps.view(ctx.config,key) end
    end
    text(imgui,Theme.colors.muted,progress)
    if imgui.CollapsingHeader('Walkthrough##'..key) then
        for i,s in ipairs(v.steps) do
            local value={v.checked[s.id]==true}
            if imgui.Checkbox('##mission_step_'..key..'_'..s.id,value) then Steps.mark(ctx.config,key,s.id,value[1]);ctx.save() end
            Help.tip(imgui,s.text)
            imgui.SameLine();imgui.TextWrapped(i..'. '..s.title)
            local location=require('step_locations').format(s)
            if location then text(imgui,Theme.colors.muted,location) end
            Help.tip(imgui,s.text)
            if s.warning then text(imgui,Theme.colors.amber,'Check: '..s.warning) end
        end
        Help.tip(imgui,'Checkmarks do not change the server mission journal.')
    end
    Notes.group(imgui,ctx,'mission:'..key..(helping and ':helper' or ':personal')..':checks','Open checks',g.checks,Theme.colors.amber)
    if imgui.CollapsingHeader('Checkpoint controls##'..key) then
        if imgui.Button((helping and 'Clear helper checkmarks##' or 'Clear checkpoint checks##')..key) then Steps.reset(ctx.config,key);ctx.save() end
        Help.tip(imgui,helping and 'Clear helper checks only; your personal mission checklist, timers and completion are preserved.' or 'Clear this mission checklist only. Pins, destination order and server completion history are preserved. Individual steps can also be unchecked.')
    end
end
return M
