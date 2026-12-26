local Missions=require('missions')
local Theme=require('theme')
local Help=require('ui_help')
local Nav=require('colored_nav_ui')
local StepsUI=require('mission_steps_ui')
local Assist=require('mission_assist')
local M={search={''}}
function M.reset() M.search={''} end
local function text(imgui,color,value)
    imgui.PushStyleColor(0,color);imgui.TextWrapped(value);imgui.PopStyleColor()
end
local function status_color(s)
    return s.current and Theme.colors.accent or s.completed and Theme.colors.green or s.skipped and Theme.colors.optional or s.initial and Theme.colors.amber or Theme.colors.muted
end
function M.draw(imgui,ctx)
    local c=ctx.config;local p=Missions.ensure(c);local group=Missions.campaign(c,ctx.state)
    local available=Nav.width(imgui,c.ui.width[1]-24)
    local accents={sandoria=Nav.colors.rose,bastok=Nav.colors.blue,windurst=Nav.colors.green,
        zilart=Nav.colors.violet,cop=Nav.colors.ice,toau=Nav.colors.gold,wotg=Nav.colors.copper}
    local stories={}
    for _,story in ipairs(Missions.data.campaigns)do
        stories[#stories+1]={key=story.key,label=story.short,id='mission_campaign_'..story.key,color=accents[story.key],tip=story.name}
    end
    local chosen=Nav.draw(imgui,stories,group,available,3)
    if chosen and chosen~=group then
        p.campaign=chosen;group=chosen;p.selected=nil;M.search={''}
        (ctx.save_navigation or ctx.save)()
    end
    imgui.Spacing()
    text(imgui,Theme.colors.accent,Missions.data.campaign_by_key[group].name)
    local campaign=Missions.data.campaign_by_key[group]
    if campaign.unavailable then
        text(imgui,Theme.colors.muted,campaign.unavailable)
        return
    end
    if imgui.Button('Visual mission tree##pq_mission_tree_open') then require('progression_atlas_hub').open(c,'missions',group) end
    Help.tip(imgui,'Open a skill-tree-style map with live mission status, branching routes, and major rewards.')
    if imgui.Button('Battle Atlas##pq_missions_atlas') then require('progression_atlas_hub').open(c,'battles') end
    local current,raw=Missions.current(ctx.state,group)
    if current then
        local s=Missions.status(ctx.state,current.key)
        local prefix=s.initial and 'Starting entry: ' or s.postponed and 'Postponed: ' or 'Journal: '
        text(imgui,Theme.colors.muted,prefix..current.number..' '..current.name)
    elseif raw==65535 then text(imgui,Theme.colors.muted,'No current mission.')
    elseif raw then text(imgui,Theme.colors.amber,'Unmapped journal entry #'..raw..'; progress not inferred.')
    elseif Missions.data.campaign_by_key[group].nation~=nil and ctx.state.missions and ctx.state.missions.nation~=nil and Missions.data.campaign_by_key[group].nation~=ctx.state.missions.nation then
        text(imgui,Theme.colors.muted,'Current mission is reported for your present nation only.')
    else text(imgui,Theme.colors.muted,'Awaiting mission journal. Zone once after loading.') end
    local filters={
        {key='all',label='All',id='mission_filter_all',color=Theme.colors.accent},
        {key='current',label='Current',id='mission_filter_current',color=Theme.colors.amber},
        {key='completed',label='Completed',id='mission_filter_completed',color=Theme.colors.green},
        {key='pinned',label='Pinned',id='mission_filter_pinned',color=Nav.colors.gold},
    }
    local filter=Nav.draw(imgui,filters,p.filter,available,4)
    if filter and filter~=p.filter then p.filter=filter;p.selected=nil;(ctx.save_navigation or ctx.save)()end
    Help.fit(imgui,'Find mission');imgui.InputText('Find mission',M.search,160)
    local rows=Missions.rows(c,ctx.state,group,p.filter,M.search[1])
    if p.filter=='completed' then
        local live=ctx.state.missions or Missions.new()
        local received=group=='cop' and live.completion_progress~=nil or live.completed[group]~=nil
        if not received then text(imgui,Theme.colors.amber,'Completion journal not received. Zone once with MogJournal loaded, then check /pq logs.')
        elseif live.saved and live.saved[group] then text(imgui,Theme.colors.muted,'Saved completion history; waiting for a fresh journal update.') end
    end
    text(imgui,Theme.colors.muted,#rows..' missions')
    if imgui.BeginChild('MissionList',{0,c.ui.list_height[1]},1,0) then
        for _,row in ipairs(rows) do
            local r=row.mission
            imgui.PushStyleColor(0,status_color(row.status))
            if imgui.Selectable(r.number..' '..r.name..(row.status.skipped and ' [Skipped]' or '')..'##mission_'..r.key,p.selected==r.key) and p.selected~=r.key then p.selected=r.key;(ctx.save_navigation or ctx.save)() end
            imgui.PopStyleColor()
            Help.tip(imgui,row.status.label..' — '..r.name..(row.status.skipped and '\nOptional mission bypassed according to later journal progress. Still available to revisit; not completed.' or ''))
        end
        if #rows==0 then text(imgui,Theme.colors.muted,'No matching missions. Try All or another story.') end
    end
    imgui.EndChild()
    -- Resolve outside the clipped child so scrolling never removes the detail.
    local selected
    for _,row in ipairs(rows) do if row.mission.key==p.selected then selected=row;break end end
    if not selected then return end
    local r,s=selected.mission,selected.status
    imgui.Separator();text(imgui,Theme.colors.accent,r.number..' '..r.name)
    if require('show_in_tree_ui').draw(imgui,ctx,'mission',r.key)then return end
    require('quest_share_ui').actions(imgui,ctx,r.key,'mission_')
    text(imgui,status_color(s),s.label)
    if s.optional then
        text(imgui,s.skipped and Theme.colors.optional or Theme.colors.muted,
            s.skipped and 'Optional mission bypassed. You can revisit it; it is not required to catch up.' or 'Optional assignment. You can continue the story without completing this mission when rank points permit.')
    end
    if s.saved then text(imgui,Theme.colors.muted,'Completion history from the last saved journal; current mission still requires a live update.') end
    if s.by_progress then Help.tip(imgui,'Completed according to later CoP chapter progress reported by the server.')
    else Help.tip(imgui,'Current and completed mission journal data. Unknown means the required journal update has not arrived. This does not confirm every intermediate step or entry requirement.') end
    local pinned=c.mission_pins[r.key]==true
    if imgui.Button((pinned and 'Unpin mission' or 'Pin mission')..'##'..r.key) then
        Missions.set_pinned(c,ctx.state,r.key,not pinned);if pinned then Assist.finish(c,r.key)end;ctx.save()
    end
    Help.tip(imgui,'Show this mission in MogJournal. A tracked, verified chain follows its next mission after a fresh journal confirmation. Unpin pauses that chain until you pin again. Browser filters do not affect pinned missions.')
    local xp,difficulty=require('mog_rank').reward('mission',r.key)
    text(imgui,Theme.colors.muted,'PhoenixQuest: '..xp..' XP total | '..difficulty)
    if s.initial then text(imgui,Theme.colors.amber,'This starting entry alone does not confirm that you have begun the story.') end
    if s.raw and s.raw~=r.id and s.current then
        local route
        if r.id==5 then
            local destinations=r.group=='sandoria' and {'Bastok','Windurst'} or r.group=='bastok' and {"San d'Oria",'Windurst'} or {"San d'Oria",'Bastok'}
            route=destinations[(s.raw-6)%2+1]..(s.raw<8 and ' — first destination' or ' — second destination')
        end
        if route then text(imgui,Theme.colors.muted,'2-3 route: '..route) end
    end
    for _,branch in ipairs(Missions.branches(ctx.state,r.key)) do text(imgui,branch.done and Theme.colors.green or Theme.colors.muted,branch.name..': '..branch.label) end
    if s.completed and not Assist.helping(c,r.key) and imgui.Button('Help someone with this mission##help_start_'..r.key)then
        if Assist.start(c,ctx.state,r.key,'help')then c.mission_pins[r.key]=true;ctx.save()end
    end
    if Assist.helping(c,r.key)then
        local session=Assist.session(c,r.key)
        text(imgui,Theme.colors.honor,'* MISSION GUIDE *')
        text(imgui,Theme.colors.helper,'<* HELPING *> '..r.name)
        text(imgui,Theme.colors.muted,'Your mission completion, personal steps and timers are preserved.')
        if session.sender then text(imgui,Theme.colors.helper,'Helping '..session.sender)end
        if session.start_index then text(imgui,Theme.colors.muted,'Started at shared step '..session.start_index..'; earlier helper steps were prechecked.')end
        if imgui.Button('Finish helping##mission_help_'..r.key)then Assist.finish(c,r.key);ctx.save();return end
    elseif s.completed and not s.current then text(imgui,Theme.colors.muted,'Completed in the journal. Checkpoints below are kept for reference.') end
    StepsUI.draw(imgui,ctx,r.key)
end
return M
