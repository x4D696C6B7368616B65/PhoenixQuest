-- Presentation only: event facts, completion and reward rules remain in seasonal.lua.
local S=require('seasonal')
local P=require('preferences')
local Help=require('ui_help')
local Theme=require('theme')
local Travel=require('travel')
local Fit=require('board_tile_ui').fit
local M={}
local function x(v)
    if type(v)=='number' then return v end
    local ok,n=pcall(function()return v.x or v[1]end);return ok and n or 0
end
local function available(i)
    return type(i.GetContentRegionAvail)=='function' and math.max(1,x(i.GetContentRegionAvail())) or 500
end
local function field(i,label)
    i.TextWrapped(label)
    if type(i.SetNextItemWidth)=='function' then i.SetNextItemWidth(available(i)) end
end
local function colored(i,color,text)
    i.PushStyleColor(0,color);i.TextWrapped(text);i.PopStyleColor()
end
local function button(i,label,id)
    local padding=8
    if type(i.GetStyle)=='function' then padding=x(i.GetStyle().FramePadding) end
    local shown=Fit(i,label,math.max(1,available(i)-padding*2))
    local hit=i.Button(shown..'###'..id)
    if shown~=label then Help.tip(i,label) end
    return hit
end
local function checkbox(i,id,value,label,tip)
    local hit=i.Checkbox('##'..id,value);Help.tip(i,tip)
    i.SameLine();i.TextWrapped(label);Help.tip(i,tip)
    return hit
end
function M.view(c,key)
    local owner=type(c.mog_rank)=='table' and c.mog_rank.owner or nil
    if M.config~=c or M.owner~=owner then M.config=c;M.owner=owner;M.state={} end
    local v=M.state
    if key and v.key~=key then v.key=key;v.mode={0};v.step=nil;v.confirm=nil;v.date_error=nil end
    v.mode=v.mode or {0}
    return v
end
local function progress(a,r)
    local n=0;for _,step in ipairs(a.steps) do if r.steps[step.id]==true then n=n+1 end end
    return n
end
local function reminder_settings(i,ctx,a,r,v)
    local p=S.ensure(ctx.config);local event=p.events[a.event]
    field(i,'Event availability')
    if i.Combo('##seasonal_availability_'..a.event,event.availability,'Not checked\0Active (I checked)\0Inactive (I checked)\0\0') then ctx.save() end
    Help.tip(i,'Saved for this event only. Inactive suppresses automatic reminders; manual pins remain. Harvest inactive also suppresses cookie item hints. Update this observation when the event changes.')
    if checkbox(i,'seasonal_automatic',p.automatic,'Nearby seasons in MogJournal','Dates and nearby locations suggest a check-in. They do not confirm spawned NPCs, eligibility or game completion.') then ctx.save() end
    if checkbox(i,'seasonal_adjacent',p.adjacent,'Include town approach zones','Allow automatic reminders in mapped field zones near an event town.') then ctx.save() end
    field(i,'Reminder limit')
    if i.SliderInt('##seasonal_limit',p.auto_limit,1,4) then ctx.save() end
    colored(i,Theme.colors.accent,S.event_by_id[a.event].name..' dates (JST)')
    for _,field_name in ipairs({'start','finish'}) do
        field(i,field_name=='start' and 'Start MMDD' or 'End MMDD')
        local edit={event[field_name][1]}
        if i.InputInt('##seasonal_'..field_name..'_'..a.event,edit) then
            if S.valid_date(edit[1]) then event[field_name][1]=edit[1];v.date_error=nil;ctx.save()
            else v.date_error='Use a valid MMDD date, such as 701 for July 1.' end
        end
    end
    if v.date_error then i.TextWrapped(v.date_error) end
    i.TextWrapped('Reminder dates only; Phoenix schedules are unconfirmed.')
    Help.tip(i,'Dates use the real-world JST calendar. End before start crosses New Year. Change the event selector to edit another season. Finished routes, all-owned reward sets, hidden entries and season-dismissed activities leave automatic reminders.')
    i.Separator()
    if v.confirm then
        i.TextWrapped('Clear this route\'s manual checkmarks? Rewards and tracking stay saved.')
        if button(i,'Confirm clear','seasonal_confirm_'..a.key) then r.steps={};v.confirm=nil;v.step=nil;ctx.save() end
        if button(i,'Cancel','seasonal_cancel_'..a.key) then v.confirm=nil end
    elseif button(i,'Clear route checkmarks','seasonal_clear_'..a.key) then v.confirm=true end
    Help.tip(i,'Clears only this route\'s manual steps after confirmation. It does not reset game progress or remove rewards, tracking, other routes or previously earned XP.')
end
local function route(i,ctx,a,r,s,v)
    local selected=v.step
    local valid=false;for _,step in ipairs(a.steps) do if step.id==selected then valid=true end end
    if not valid then selected=(s.next_step or a.steps[1]).id end
    local chosen
    for n,step in ipairs(a.steps) do
        local value={r.steps[step.id]==true}
        if i.Checkbox('##seasonal_step_'..a.key..'_'..step.id,value) then
            S.mark_step(ctx.config,a.key,step.id,value[1]);ctx.save()
        end
        Help.tip(i,'Manual checkmark. '..(step.note or ''))
        i.SameLine()
        local title=n..'. '..step.title
        local shown=Fit(i,title,math.max(1,available(i)-4))
        if i.Selectable(shown..'###seasonal_note_'..a.key..'_'..step.id,selected==step.id) then selected=step.id;v.step=step.id end
        Help.tip(i,title..'\n'..(step.note or ''))
        if selected==step.id then chosen=step end
    end
    -- A later clicked row replaces an earlier selected row in this same frame.
    for _,step in ipairs(a.steps) do if selected==step.id then chosen=step end end
    if chosen then
        i.Separator();colored(i,Theme.colors.accent,chosen.title)
        if chosen.note then i.TextWrapped(chosen.note) end
        local target=S.destination(a,chosen,Travel.live.zone,true)
        if target then i.TextWrapped(target)
        elseif chosen.locations then
            for _,place in ipairs(chosen.locations) do i.TextWrapped(place.where..' | '..place.zone) end
        else i.TextWrapped(a.location) end
    end
end
local function rewards(i,ctx,a)
    i.TextWrapped('Checkmarks = received, recorded by you')
    Help.tip(i,'Green: in Inventory. Amber: owned in another known bag. Gray: missing, unknown or only manually recorded. Check a reward to remember receiving it, including items left with an event storage NPC. Bag observations do not write saved checkmarks, detect equipped gear or prove a trade or battle. An unchecked reward can still be owned.')
    if #a.rewards==0 then
        i.TextWrapped('No individual rewards mapped for this route. Check the current event NPC for prizes.')
    end
    for _,reward in ipairs(a.rewards) do
        local evidence=S.reward_status(ctx.config,a.key,reward,ctx.counts)
        local value={evidence.recorded}
        if i.Checkbox('##seasonal_reward_'..a.key..'_'..reward[1],value) then S.mark_reward(ctx.config,a.key,reward[1],value[1]);ctx.save() end
        Help.tip(i,'Record receiving '..reward[2]..'. This checkbox is your note, separate from live item ownership.')
        i.SameLine();colored(i,Theme.material_color(evidence.in_inventory,evidence.owned),reward[2]..' | '..evidence.label)
        local hints={}
        if evidence.locations~='' then hints[#hints+1]='Known bags: '..evidence.locations end
        if reward[3] then
            local name;for _,base in ipairs(a.rewards) do if base[1]==reward[3] then name=base[2] end end
            hints[#hints+1]='Upgrade of '..(name or tostring(reward[3]))..'. See the route for the equipment and activity checks; ownership alone does not verify them.'
        end
        if #hints>0 then Help.tip(i,table.concat(hints,'\n')) end
    end
end
function M.detail(i,ctx,key)
    local s=S.status(ctx.config,key,ctx.counts);if not s then return end
    local a,r=s.activity,s.record;local v=M.view(ctx.config,key)
    colored(i,Theme.colors.accent,a.name)
    i.TextWrapped(progress(a,r)..'/'..#a.steps..' Steps Checked (manual route)')
    if #a.rewards>0 then i.TextWrapped(s.summary) else i.TextWrapped('Reward details unverified') end
    Help.tip(i,'Manual route notes, not detected event flags. Live Phoenix event settings, eligibility, repeat limits and rewards need checking. Item ownership and saved reward notes do not prove trades, equipped gear or battle completion.')
    local _,calendar,year=S.calendar(ctx.config,a.event)
    i.TextWrapped(S.availability(ctx.config,a.event)..' | '..calendar)
    if a.warning then i.TextWrapped(a.warning) end
    if a.summary then i.TextWrapped(a.summary) end
    if a.caution then Help.tip(i,a.caution) end
    local tracked={r.tracked}
    if checkbox(i,'seasonal_track_'..key,tracked,'Track in MogJournal','Pin the next unchecked step, then missing rewards. Checklist progress is manual. Hide also removes the pin; Mute only suppresses item alerts.') then S.track(ctx.config,key,tracked[1]);ctx.save() end
    local dismissed={year~=nil and S.ensure(ctx.config).dismissed[key]==year}
    if year and checkbox(i,'seasonal_dismiss_'..key,dismissed,'Hide reminder this season','Hide only this automatic reminder for the current seasonal window. Manual pins, item ownership and route checkmarks remain unchanged.') then S.dismiss(ctx.config,key,dismissed[1]);ctx.save() end
    if P.hidden(ctx.config,'uses',key) then
        i.TextWrapped('Hidden from item suggestions and MogJournal.')
        if button(i,'Show again','seasonal_show_'..key) then P.set(ctx.config,'uses',key,nil);ctx.save() end
    end
    field(i,'Details')
    local choices='Route\0Rewards\0Locations\0Reminder settings\0'
    if key=='seasonal:harvest_treats' then choices=choices..'Treat choices\0' end
    if i.Combo('##seasonal_detail_view_'..key,v.mode,choices..'\0') then v.confirm=nil;v.date_error=nil end
    i.Separator()
    if v.mode[1]==1 then rewards(i,ctx,a)
    elseif v.mode[1]==2 then
        i.TextWrapped(a.location)
        if key=='seasonal:harvest_cloaks' then i.TextWrapped('Other field Moogle locations: North Gustaberg (L-8), South Gustaberg (J-7), West Sarutabaruta (J-8), East Sarutabaruta (G-11).') end
    elseif v.mode[1]==3 then reminder_settings(i,ctx,a,r,v)
    elseif v.mode[1]==4 and key=='seasonal:harvest_treats' then
        i.TextWrapped(s.treats and (s.treats..' mapped treats in known bags | '..(s.held or '?')..' in Inventory') or 'Treat inventory unknown')
        i.TextWrapped('One treat per attempt. Random rewards; no guaranteed cookie count.')
        Help.tip(i,'Use any ONE of these per attempt. This is a reviewed subset, not every sweet. HQ versions are not assumed accepted. For upgrades equip only the matching normal event item.')
        for _,treat in ipairs(S.treats) do i.TextWrapped(treat[2]) end
    else
        if key=='seasonal:harvest_treats' then i.TextWrapped('Random rewards | equip the matching normal item for upgrades') end
        route(i,ctx,a,r,s,v)
    end
end
function M.draw(i,ctx)
    local p=S.ensure(ctx.config)
    local selected=S.by_key[p.selected]
    local events,event_index={},0
    for n,event in ipairs(S.events) do events[n]=event.name;if event.id==selected.event then event_index=n-1 end end
    field(i,'Event')
    local event_value={event_index}
    if i.Combo('##seasonal_event',event_value,table.concat(events,'\0')..'\0\0') then
        local event=S.events[event_value[1]+1]
        for _,a in ipairs(S.activities) do if a.event==event.id then p.selected=a.key;selected=a;ctx.save();break end end
    end
    local routes,names,index={},{},0
    for _,a in ipairs(S.activities) do if a.event==selected.event then
        routes[#routes+1]=a;names[#names+1]=a.name:match(': (.*)') or a.name
        if a.key==p.selected then index=#routes-1 end
    end end
    field(i,'Activity')
    local route_value={index}
    if i.Combo('##seasonal_activity',route_value,table.concat(names,'\0')..'\0\0') then p.selected=routes[route_value[1]+1].key;ctx.save() end
    M.detail(i,ctx,p.selected)
end
return M
