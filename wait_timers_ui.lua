local W=require('wait_timers')
local Meta=require('wait_notice_state')
local M={inputs={}}
function M.draw(imgui,ctx,kind,key,step)
    if not step then return end
    local st,running=W.for_step(ctx.config,kind,key,step)
    if running then step=running end
    if W.retired(kind,key,step) then return end
    local rule=W.rule(kind,key,step)
    if not rule and not st and not imgui.CollapsingHeader('Add wait clock##'..kind..key..step) then return end
    local suffix='##wait_'..kind..key..step
    imgui.TextWrapped(st and st.clock_label or 'Wait clock not started - time unknown')
    if st and st.zone_label then imgui.TextWrapped(st.zone_label)end
    if rule and rule.note then imgui.TextWrapped(rule.note) end
    local t=st and st.timer
    if not t then
        if rule and imgui.Button('Start wait now'..suffix) then W.start(ctx.config,kind,key,step);ctx.save() end
        if rule and rule.manual_only then require('ui_help').tip(imgui,rule.manual_note or 'Start manually only after the applicable wait has begun.')end
    else
        if kind=='quest' or kind=='mission'then
            imgui.TextWrapped(require('wait_reminders').info(ctx.config,kind,key,step))
            local e=Meta.entry(ctx.config,kind,key,step)
            if rule and not t.custom and (not e or e.state=='retired' or not Meta.matches(ctx.config,e))then
                if Meta.context(ctx.config) and Meta.finite(t.due)then
                    if imgui.Button('Use clock for reminder'..suffix) and Meta.adopt(ctx.config,kind,key,step)then ctx.save()end
                    require('ui_help').tip(imgui,'Use this recorded clock for my reminder. This confirms only that the recorded clock belongs to this character and attempt; it does not confirm the server rule.')
                else imgui.TextWrapped('Reminder confirmation needs current character context and a known remaining time.')end
            end
        end
        if st.zone_pending and not (kind=='mission' and key=='toau:2' and step=='wait') and (not t.zone_after or st.elapsed) and imgui.Button('I have zoned'..suffix)then
            if Meta.context(ctx.config)then t.zoned=true;ctx.save()end
        end
    end
    if kind=='mission' and key=='toau:2' and step=='wait'then
        imgui.TextWrapped('Return to Naja to check.')
        if Meta.zone(ctx.config,kind,key,step)then
            if imgui.Button('Clear my travel record'..suffix) and Meta.clear_zone(ctx.config,kind,key,step)then ctx.save()end
        elseif not (t and t.zoned)then
            if require('wait_reminders').can_confirm(ctx.config,kind,key)then
                if imgui.Button('I left Whitegate\nand returned afterward'..suffix) and Meta.confirm_zone(ctx.config,kind,key,step)then ctx.save()end
                require('ui_help').tip(imgui,'I left Whitegate and returned after the explanation. Records your confirmation, not mission progress or a timer start.')
            else imgui.TextWrapped('Travel confirmation is available for your current, personally tracked President mission.')end
        end
    end
    if imgui.CollapsingHeader('Set / correct wait'..suffix) then
        if rule then imgui.TextWrapped(rule.manual_only and (rule.manual_note or 'Start manually only after the applicable wait has begun.') or 'Starts when the triggering checkpoint is newly checked or confirmed. Older checkmarks need a manual start.')end
        if t then
            if st.source_label then imgui.TextWrapped(st.source_label)end
            if Meta.finite(t.started)then imgui.TextWrapped('Started '..os.date('%b %d %H:%M',t.started)..' (local time)')end
            if Meta.finite(t.due)then imgui.TextWrapped('Due '..os.date('%b %d %H:%M:%S',t.due)..' (local time)')end
        end
        if kind=='mission' and key=='toau:2' and step=='wait'then
            imgui.TextWrapped('Travel confirmation: I left Whitegate and returned after the explanation. Not recorded means unknown, not a request to zone again. The confirmation does not start a clock or check a mission step.')
        end
        if M.config~=ctx.config then M.inputs={};M.config=ctx.config end
        M.inputs[suffix]=M.inputs[suffix] or {60};local input=M.inputs[suffix]
        imgui.InputInt('Minutes remaining'..suffix,input)
        if imgui.Button('Set remaining'..suffix) and W.set_remaining(ctx.config,kind,key,step,input[1]) then ctx.save() end
        if t and imgui.Button('Clear clock'..suffix) then W.clear(ctx.config,kind,key,step);ctx.save() end
        imgui.TextWrapped('For a wait already in progress, enter the remaining minutes. Estimates do not complete the task; confirm the NPC response. A date change is different from a full day.')
    end
end
return M
