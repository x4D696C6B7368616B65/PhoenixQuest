-- Reusable manual walkthrough panel. Never sends input or writes game state.
local Steps=require('quest_steps')
local Availability=require('phoenix_availability')
local Detection=require('step_detection')
local WaitUI=require('wait_timers_ui')
local Assist=require('quest_assist')
local ShareUI=require('quest_share_ui')
local M={pending_reset=nil,views=setmetatable({},{__mode='k'})}
local Wait=require('wait_timers')
local Journal=require('journal')
local Fit=require('board_tile_ui').fit
local Help=require('ui_help')
local Notes=require('guide_notes_ui')
local Presentation=require('guide_note_presentations')
local Theme=require('theme')
local BellyRepeat=require('belly_repeat_guidance')
local accent,muted,green,amber=Theme.colors.accent,Theme.colors.muted,Theme.colors.green,Theme.colors.amber
local function wrapped(imgui,color,text)
    imgui.PushStyleColor(0,color);imgui.TextWrapped(text);imgui.PopStyleColor()
end
local function belly_guidance(imgui,belly)
    wrapped(imgui,accent,belly.title)
    wrapped(imgui,Theme.colors.text,belly.action)
    wrapped(imgui,muted,belly.rules)
end
local function save(ctx,changed) if changed then ctx.save() end end
local reference_only={
    ["No Marauder’s Knife equipment check appears in acceptance predicate. Do not add one based solely on retail anecdotes."]=true,
    ["No targeted enabled override found; configured AF2 level unknown on deployed server."]=true,
    ["Eligible era/Phoenix/custom Lua and relevant reward helpers reviewed; no additional targeted override found except where stated. This does not clear all data-layer, acquisition, access or interaction-priority effects."]=true,
    ["Rewards are source amounts; configured gil and EXP rates may apply."]=true,
    ["Source-qualified route; live gameplay and server settings are unverified."]=true,
    ["Public beta is not proof of the deployed server revision."]=true,
    ["Quest completion must be confirmed by the quest journal; checklist marks are not server state."]=true,
    ["Checklist marks are notes; journal completion remains authoritative."]=true,
    ["Checklist marks are notes; quest journal completion remains authoritative."]=true,
    ["Checklist marks do not set server quest state; confirm the quest journal."]=true,
    ["Checklists do not set server quest state; confirm the quest journal."]=true,
    ["Every checklist step is manual. Checking the final step is not live journal completion."]=true,
    ["Listed rewards are reference/beta amounts. Live gil rates and deployed rewards may differ."]=true,
    ["Listed rewards are source values; live gil and EXP rates may differ."]=true,
    ["Listed rewards are source values; live gil rates may differ."]=true,
    ["Manual checkpoints do not set the server quest journal."]=true,
    ["Module review covers 232 rehashed cached eligible Lua/loader sources plus the listed source/data/item/content helpers. It found no direct quest, Atelloune, wing or gloves override; it is not an exhaustive audit of every engine/SQL override or live setting."]=true,
    ["Module review covers the 232 cached eligible Lua/loader files and listed source/data/helper scope, not every engine/SQL override or live setting."]=true,
    ["Module review covers232 cached eligible Lua/loader records and listed sources, not all deployment configuration or client behavior."]=true,
    ["Module review is bounded to the 232 cached eligible Lua/loader files plus listed source/data scope, not all engine/SQL behavior or deployed settings."]=true,
    ["Pinned public source only; deployed revision, local settings, live NPC priority and packet detection unverified."]=true,
    ["Pinned public source only; not tested on the live server."]=true,
    ["Pinned public source review only. Deployed revision/configuration and live gameplay remain unverified; checklist completion does not update the server quest journal."]=true,
    ["Pinned public source; deployed revision, local configuration and live detection unverified."]=true,
    ["Pinned public-source candidate only. Deployed revision, settings, module enablement and live gameplay are unverified. Manual checks do not update the game quest journal."]=true,
    ["Pinned public-source review only. Deployed configuration, client mob layout, combat, navigation and drop rates are unverified. Manual checkpoints do not update the server journal."]=true,
    ["Pinned public-source review only. Deployed revision, configuration and live gameplay are unverified. Manual checklist checks do not update the game journal."]=true,
    ["Pinned public-source review only. Deployed revision, configuration and live gameplay are unverified. Manual checklist completion does not update the server journal."]=true,
    ["Pinned public-source review only. Deployed revision, configuration, live combat and group-credit behavior are unverified. Manual checks do not update the server journal."]=true,
    ["Pinned public-source review only. Deployed revision, configuration, live gameplay and party-credit behavior are unverified. Manual checks do not update the game journal."]=true,
    ["Pinned public-source review only. Deployed revision, era settings, market stock/prices and live gameplay are unverified. This manual checklist does not change the server journal."]=true,
    ["Pinned public-source review only. Deployed revision, runtime configuration and live gameplay are unverified. Manual checklist completion does not update the server quest journal."]=true,
    ["Pinned public-source review only. Deployed revision, settings, market stock/prices and live quest behavior are unverified. Manual guide checks do not update the server journal."]=true,
    ["Pinned public-source review only. Live revision, configuration, client navigation, combat and group credit are unverified. Manual checks do not update server progress."]=true,
    ["Pinned public-source review only; deployed revision/configuration and live gameplay are unverified. Checklist completion does not change the server journal."]=true,
    ["Pinned public-source review only; deployed revision/configuration and live gameplay are unverified. Manual checkmarks do not update the game journal."]=true,
    ["Pinned public-source review only; deployed revision/configuration and live gameplay are unverified. NPC map-grid labels are supplemental wiki guidance; XYZ coordinates come from pinned spawn data. Checklist completion does not change the server journal."]=true,
    ["Pinned public-source review only; deployed revision/configuration, market stock and live gameplay unverified. Manual checkpoints do not update the game journal."]=true,
    ["Public Phoenix beta source checked; deployed revision and live behavior untested."]=true,
    ["Source-checked manual guide; deployed revision and live behavior untested."]=true,
    ["Source-reviewed at pinned public revision; deployed revision/settings and live behavior remain unverified. Manual checklist marks do not change server quest state."]=true,
    ["Source-reviewed manual guide; deployed revision/configuration and live behavior unverified."]=true,
    ["The source uses a gil multiplier. Displayed reference values are not verified Phoenix vendor prices or a promise of profit."]=true,
}
local function warnings(imgui,values)
    Notes.list(imgui,values,amber,Steps.warning_text)
end
-- These six route-research reports remain complete in Help. Concrete route
-- cautions are already carried by the step text, hints and guide warnings.
local help_only_review={['PQ-024']=true,['PQ-025']=true,['PQ-026']=true,['PQ-027']=true,['PQ-028']=true,['PQ-029']=true}
-- Guide-wide cautions are discoverable without occupying the whole route.
-- Only explicit editorial mappings or typed hazards are promoted; there is no
-- keyword-based guessing of safety advice and no truncation of original notes.
local function guide_notes(imgui,ctx,key,guide,surface)
    local cautions,references,important={},{},{}
    local hazards={immediate_fight=true,party_ready=true,one_way=true,aggro=true}
    for _,value in ipairs(guide.warnings or {}) do
        local original=Steps.warning_text(value)
        if reference_only[original] then references[#references+1]=value
        else
            cautions[#cautions+1]=value
            if type(value)=='table' and hazards[value.kind] then important[#important+1]=original end
        end
    end
    for _,value in ipairs(guide.prerequisites or {}) do
        if Presentation.changed(value) then references[#references+1]='Original prerequisite: '..value end
    end
    Notes.list(imgui,important,amber)
    local scope='quest:'..key..':'..surface
    Notes.group(imgui,ctx,scope..':cautions',key=='96:70' and 'Route notes' or 'Cautions',cautions,amber,Steps.warning_text)
    Notes.group(imgui,ctx,scope..':reference','Reference notes',references,muted,Steps.warning_text)
end
local function review_note(imgui,note)
    wrapped(imgui,note.status=='open' and amber or muted,
        (note.status=='open' and 'NEEDS CHECK ' or 'CORRECTION ')..note.id..': '..note.issue)
    if note.check then wrapped(imgui,muted,'Follow-up: '..note.check) end
end
local function offering_controls(imgui,ctx,key)
    if key~='128:5' or Assist.helping(ctx.config,key)then return end
    local Offering=require('waoud_offering');local b,kind=Offering.selection(ctx.config)
    wrapped(imgui,accent,b and ((kind=='manual' and 'Selected offering: ' or 'Waoud requested: ')..Offering.items[b].name) or 'Offering not saved: repeat Waoud’s hint conversation or select your recorded clue.')
    local detected=Offering.detected(ctx.config)
    if detected and kind=='manual' and detected~=b then wrapped(imgui,amber,'New Waoud reminder differs: '..Offering.items[detected].name..'. Your manual selection is kept; verify before changing it.')end
    local value={b or 0}
    if imgui.Combo('Offering###waoud_offering_choice',value,"Unknown / ask Waoud again\0Siren's Tear - bluish jewel / river\0Valkurm Sunsand - golden sand / beach\0Dangruf Stone - red stone / geysers\0\0")then save(ctx,Offering.choose(ctx.config,value[1]))end
    if detected and imgui.Button('Use detected '..Offering.items[detected].name..'###waoud_use_detected')then save(ctx,Offering.use_detected(ctx.config))end
    wrapped(imgui,muted,'Item selection changes guidance only, not checkmarks. Keep the requested item in main Inventory.')
    if Detection.ensure(ctx.config).mode[1]==1 then wrapped(imgui,muted,'Suggest mode: the item route updates immediately; Apply detected checks the suggested step. Automatic mode is a separate setting.')end
end
local button
local function step_text(imgui,ctx,key,guide,step,surface,requirements_shown)
    local location=Steps.location(step)
    if location then wrapped(imgui,accent,location) end
    if step.hint then wrapped(imgui,amber,Presentation.text(step.hint)) end
    if step.text then imgui.TextWrapped(requirements_shown and Presentation.action(step.text) or Presentation.text(step.text)) end
    if key=='88:28' and step.id=='kills' and surface~='helper' and surface~='helper_list' and not require('quest_assist').helping(ctx.config,key) then
        local tally=require('chaosbringer_progress')
        wrapped(imgui,accent,tally.line(ctx.config,ctx.state))
        wrapped(imgui,muted,'Earlier or missed kills? Use /pq chaosbringer set <0-100>. This only changes the local tally.')
    end
    if step.complete_when then wrapped(imgui,muted,'Mark done when: '..Presentation.text(step.complete_when)) end
    -- Current-step hazards remain visible, including typed immediate fights.
    warnings(imgui,step.warnings)
    Notes.list(imgui,Presentation.for_step(guide,key,step.id),amber)
    local references={}
    for _,note in ipairs(guide.review_notes or {}) do
        for _,id in ipairs(note.step_ids or {}) do
            if id==step.id and not help_only_review[note.id] then
                references[#references+1]=(note.status=='open' and 'NEEDS CHECK ' or 'CORRECTION ')..note.id..': '..note.issue..
                    (note.check and ('\nFollow-up: '..note.check) or '')
                break
            end
        end
    end
    for _,index in ipairs(step.map_refs or {}) do
        local map=guide.maps and guide.maps[index]
        if map then
            wrapped(imgui,muted,'Map reference: '..map.label)
            if map.source_note then references[#references+1]=map.source_note end
        end
    end
    if Presentation.changed(step.text) then references[#references+1]='Original step text: '..step.text end
    if Presentation.changed(step.hint) then references[#references+1]='Original hint: '..step.hint end
    if Presentation.changed(step.complete_when) then references[#references+1]='Original completion note: '..step.complete_when end
    Notes.group(imgui,ctx,'quest:'..key..':'..surface..':step:'..step.id..':reference','Step reference',references,muted)
end
function M.reset() M.pending_reset=nil;M.views=setmetatable({},{__mode='k'});Notes.reset() end
local function later_reference(imgui,ctx,key,s)
    if not Availability.later_gobbiebag(key) then return false end
    s=s or Steps.status(ctx.config,ctx.state,key)
    wrapped(imgui,amber,'Later era: Wings of the Goddess. Current Phoenix Inventory limit: 60.')
    wrapped(imgui,muted,'Reference only | '..s.label..' | '..s.done..'/'..s.total..' Steps Checked')
    return true
end
function M.preview(imgui,ctx,key)
    if later_reference(imgui,ctx,key) then return end
    local guide=require('quest_checklist_view').supported(key) and Assist.view(ctx.config,ctx.state,key).guide or Steps.guides[key]
    wrapped(imgui,muted,'Quest preview | Reviewing does not accept the invitation or check any steps.')
    if not guide then
        wrapped(imgui,muted,'No ordered walkthrough is mapped for this quest.')
        return
    end
    if guide.reward_summary then wrapped(imgui,accent,'Estimated reward: '..guide.reward_summary)end
    Notes.list(imgui,guide.prerequisites,amber,Presentation.text)
    guide_notes(imgui,ctx,key,guide,'preview')
    for _,travel in ipairs(Steps.travel_requirements(ctx.config,ctx.state,key,ctx.counts))do wrapped(imgui,amber,travel.text)end
    for i,step in ipairs(guide.steps or {})do
        wrapped(imgui,accent,i..'. '..step.title)
        step_text(imgui,ctx,key,guide,step,'preview',true)
    end
end
function M.summary(imgui,ctx,key)
    if later_reference(imgui,ctx,key) then return end
    local s=Assist.view(ctx.config,ctx.state,key)
    if ctx.config.ui.compact and ctx.config.ui.compact[1] then ShareUI.actions(imgui,ctx,key,'summary_')end
    if s.helping then
        wrapped(imgui,Theme.colors.honor,'* QUEST GUIDE *')
        wrapped(imgui,Theme.colors.helper,Steps.checklist_label(s)..' | helper checklist')
        if s.next_step then wrapped(imgui,accent,'Next: '..s.next_step.title);local where=Steps.location(s.next_step);if where then wrapped(imgui,muted,where)end end
        return
    end
    if s.guide then
        local belly=BellyRepeat.view(ctx.config,ctx.state,key)
        if belly then
            belly_guidance(imgui,belly)
            wrapped(imgui,muted,BellyRepeat.checklist)
        end
        for _,travel in ipairs(Steps.travel_requirements(ctx.config,ctx.state,key,ctx.counts)) do wrapped(imgui,amber,travel.text) end
        if s.next_step and not s.completed then warnings(imgui,s.next_step.warnings) end
        if s.next_step and not s.completed then Notes.list(imgui,Presentation.for_step(s.guide,key,s.next_step.id),amber) end
        wrapped(imgui,muted,string.format('%d/%d Steps Checked',s.done,s.total))
        if s.next_step and not s.completed then
            wrapped(imgui,amber,(belly and 'First-time step: ' or 'Next: ')..s.next_step.title..(s.next_step.zone and (' | '..s.next_step.zone) or ''))
            local target=Steps.location(s.next_step);if target then wrapped(imgui,accent,target) end
            if s.next_step.hint then wrapped(imgui,amber,s.next_step.hint) end
            if key=='88:28' and s.next_step.id=='kills' then wrapped(imgui,accent,require('chaosbringer_progress').line(ctx.config,ctx.state)) end
        elseif s.reward_tail and s.reward_tail.active then wrapped(imgui,amber,s.reward_tail.note)
        elseif not s.completed then wrapped(imgui,amber,'Steps checked. Confirm the quest outcome before marking complete.') end
        guide_notes(imgui,ctx,key,s.guide,'summary')
    end
end
function M.helper(imgui,ctx,key)
    local s=Assist.view(ctx.config,ctx.state,key);local r=Assist.session(ctx.config,key)
    if not s.helping or not r then return end
    imgui.Separator()
    wrapped(imgui,Theme.colors.honor,'* QUEST GUIDE *')
    wrapped(imgui,Theme.colors.helper,'<* HELPING *> '..(s.guide and s.guide.name or require('catalog')[key]))
    wrapped(imgui,muted,r.completion_label..' | Your completion and personal checklist are preserved.')
    if r.sender then wrapped(imgui,Theme.colors.helper,'Helping '..r.sender)end
    if r.start_index then wrapped(imgui,muted,'Started at shared step '..r.start_index..'; browsing does not check earlier steps.')end
    wrapped(imgui,muted,'Hides are temporarily overridden. Check helper steps as your friend progresses; nothing is sent to them.')
    if s.total>0 then
        imgui.PushStyleColor(45,Theme.colors.helper)
        wrapped(imgui,Theme.colors.helper,s.done..'/'..s.total..' Steps Checked')
        imgui.ProgressBar(s.done/s.total,{-1,8},'')
        imgui.PopStyleColor()
    end
    if s.next_step then
        wrapped(imgui,Theme.colors.helper,'HELPER STEP '..s.next_index..': '..s.next_step.title)
        step_text(imgui,ctx,key,s.guide,s.next_step,'helper')
        if s.next_index>1 and button(imgui,'Previous helper step','help_previous_'..key)then save(ctx,Assist.focus(ctx.config,key,s.guide.steps[s.next_index-1].id))end
        if s.next_index<#s.guide.steps and button(imgui,'Next helper step','help_next_'..key)then save(ctx,Assist.focus(ctx.config,key,s.guide.steps[s.next_index+1].id))end
        if button(imgui,'Check helper step','help_Check helper step_'..key)then save(ctx,Assist.mark(ctx.config,key,s.next_step.id,true))end
    elseif s.total>0 then wrapped(imgui,Theme.colors.honor,'All helper steps checked. Finish helping when your friend is done.')
    else wrapped(imgui,muted,'No ordered walkthrough mapped. Use the quest references below and finish helping when done.')end
    if #(r.history or {})>0 and button(imgui,'Undo helper check','help_Undo helper check_'..key)then save(ctx,Assist.undo(ctx.config,key))end
    if button(imgui,'Finish helping','help_Finish helping_'..key)then save(ctx,Assist.finish(ctx.config,key));return end
    if s.guide and imgui.CollapsingHeader('All helper steps##help_'..key)then
        for i,step in ipairs(s.guide.steps or {})do
            local checked={(r.done or {})[step.id]==true}
            if imgui.Checkbox(i..'. '..step.title..'##help_step_'..key..'_'..step.id,checked)then save(ctx,Assist.mark(ctx.config,key,step.id,checked[1]))end
            if imgui.CollapsingHeader('Helper step details##help_'..key..'_'..step.id)then step_text(imgui,ctx,key,s.guide,step,'helper_list')end
        end
    end
end
function M.filters(imgui,ctx)
    if not imgui.CollapsingHeader('Quest level suggestions') then return false end
    local q=Steps.ensure(ctx.config)
    local level=Steps.level(AshitaCore)
    wrapped(imgui,level and accent or amber,level and ('Current main-job level: '..level) or 'Main-job level unknown. Level suggestions need a fresh character read.')
    local keys={}
    for key in pairs(Steps.guides) do keys[key]=true end
    for key in pairs(Steps.levels) do keys[key]=true end
    local minimum,solo=0,0
    for key in pairs(keys) do
        if Steps.level_info(key,level,1,0).value then minimum=minimum+1 end
        if Steps.level_info(key,level,0,0).value then solo=solo+1 end
    end
    wrapped(imgui,muted,string.format('Level coverage: %d minimum unlock / %d solo recommendations. Remaining quests are unknown.',minimum,solo))
    local changed=false
    if imgui.Combo('Quest levels',q.level_filter,'All levels\0Current / slightly above\0Unknown level data\0\0') then changed=true end
    if imgui.Combo('Level basis',q.level_basis,'Recommended solo\0Minimum unlock\0\0') then changed=true end
    if imgui.SliderInt('Levels above you',q.level_window,0,10) then changed=true end
    wrapped(imgui,muted,'Suggestions use reference levels at or below yours, plus the selected range above. Minimum unlock is not a solo difficulty rating. Prerequisites and PhoenixXI differences still need checking.')
    wrapped(imgui,amber,'Level coverage is limited. Unknown level data is separate; it never means easy. With no live level, current / slightly above has no matches.')
    if changed then (ctx.save_navigation or ctx.save)() end
    return changed
end
function M.categories(imgui,ctx,key,expanded)
    if not expanded and not imgui.CollapsingHeader('Hide quest categories##'..key) then return end
    wrapped(imgui,muted,'Categories hide quests from Quests, Nearby and Pinned. Items suggestions, crafting and alerts are unchanged. Restore categories here or in Settings; pins and progress are kept.')
    local q=Steps.ensure(ctx.config)
    for _,category in ipairs(Steps.categories(ctx.config,ctx.state,key)) do
        local hidden=q.hidden_categories[category.id]==true
        imgui.TextWrapped(category.label)
        if imgui.Button((hidden and 'Restore' or 'Hide')..'###category_'..key..'_'..category.id) then
            save(ctx,Steps.hide_category(ctx.config,category.id,not hidden))
        end
    end
end
function M.restore(imgui,ctx)
    if not imgui.CollapsingHeader('Hidden quest categories') then return end
    wrapped(imgui,muted,'Only Quests, Nearby and Pinned are filtered. Individual Hide also stops alerts; category hiding does not. Restoring keeps every pin and manual step.')
    local rows=Steps.hidden_categories(ctx.config)
    for _,category in ipairs(rows) do
        wrapped(imgui,amber,category.label)
        if imgui.Button('Restore category##'..category.id) then save(ctx,Steps.hide_category(ctx.config,category.id,false)) end
    end
    if #rows==0 then wrapped(imgui,muted,'No quest categories hidden.') end
end
-- Detail navigation is runtime-only, isolated by quest and character owner.
-- Per-quest views also keep multiple expanded pinned entries independent.
function M.state(config,key)
    local owner=type(config.mog_rank)=='table' and config.mog_rank.owner or nil
    local state=M.views[config]
    if not state or state.owner~=owner then
        state={owner=owner,entries={}};M.views[config]=state;M.pending_reset=nil
    end
    state.entries[key]=state.entries[key] or {key=key,panel='Overview'}
    return state.entries[key]
end
local function metrics(imgui)
    local function x(v) return type(v)=='number' and v or v and (v.x or v[1]) end
    local style=type(imgui.GetStyle)=='function' and imgui.GetStyle() or {}
    return x(style.FramePadding) or 14,x(style.ItemSpacing) or 12,x
end
button=function(imgui,label,id)
    local width=math.max(1,Theme.available_width(imgui))
    local padding=metrics(imgui)
    local shown=Fit(imgui,label,math.max(1,width-2*padding))
    local clicked=imgui.Button(shown..'###'..id)
    if shown~=label then Help.tip(imgui,label) end
    return clicked
end
M.button=button
local function action_row(imgui)
    local available=math.max(1,Theme.available_width(imgui));local used=0
    local padding,spacing,x=metrics(imgui)
    return function(label)
        local full,id=label:match('^(.-)###(.*)$');full=full or label;id=id or label
        local shown=Fit(imgui,full,math.max(1,available-2*padding))
        local measured=type(imgui.CalcTextSize)=='function' and x(imgui.CalcTextSize(shown)) or #shown*8
        local width=math.min(available,measured+2*padding)
        if used>0 and used+spacing+width<=available then imgui.SameLine();used=used+spacing+width else used=width end
        local clicked=imgui.Button(shown..'###'..id,{width,0})
        if shown~=full then Help.tip(imgui,full) end
        return clicked
    end
end
local function wait_panel(imgui,ctx,key,step)
    local adapted=setmetatable({}, {__index=imgui})
    adapted.Button=function(label) return button(imgui,label:match('^(.-)##') or label,'quest_'..label) end
    adapted.CollapsingHeader=function(label)
        local padding=metrics(imgui);local full=label:match('^(.-)##') or label
        local shown=Fit(imgui,full,math.max(1,Theme.available_width(imgui)-2*padding))
        local open=imgui.CollapsingHeader(shown..'###quest_'..label)
        if shown~=full then Help.tip(imgui,full) end
        return open
    end
    adapted.InputInt=function(label,value)
        imgui.TextWrapped(label:match('^(.-)##') or label)
        if imgui.SetNextItemWidth then imgui.SetNextItemWidth(math.max(40,Theme.available_width(imgui))) end
        return imgui.InputInt('###quest_'..label,value)
    end
    WaitUI.draw(adapted,ctx,'quest',key,step)
end
local function section(imgui,label)
    imgui.Separator();wrapped(imgui,accent,label)
end
local function progress_controls(imgui,ctx,key,s)
    if s.reward_tail then
        local tail=s.reward_tail;local Rewards=require('quest_reward_tail')
        wrapped(imgui,tail.state=='received' and green or amber,tail.label..': '..tail.note)
        local function reward_button(label,action)
            if button(imgui,label,'reward_tail_'..action..'_'..key) then save(ctx,Rewards.set(ctx.config,ctx.state,key,s.guide,action)) end
        end
        if tail.state=='received' or tail.state=='blocked' then
            reward_button('Correct reward acknowledgement','correct')
        else
            if not tail.active or tail.state=='unknown' and tail.proof=='manual_correction' then reward_button('Track unfinished reward (manual)','track') end
            reward_button('Confirm reward received (manual)','received')
            reward_button('Unable to claim / delivery failed','blocked')
        end
    end
    if s.manual_complete then
        if button(imgui,'Undo manual completion','steps_Undo manual completion_'..key) then save(ctx,Steps.mark_complete(ctx.config,key,false)) end
    elseif not s.live_complete or s.repeat_run then
        local label=s.repeat_run and 'Mark this run complete (manual)' or 'Mark quest complete (manual)'
        if button(imgui,label,'steps_complete_'..key) then save(ctx,Steps.mark_complete(ctx.config,key,true)) end
    end
    if s.guide and s.guide.repeatable and s.completed then
        if button(imgui,'Start another run','steps_Start another run_'..key) then save(ctx,Steps.start_repeat(ctx.config,ctx.state,key)) end
    end
    if Steps.has_undo(ctx.config,key) then
        if button(imgui,'Undo last progress change','steps_Undo last progress change_'..key) then save(ctx,Steps.undo(ctx.config,key)) end
    end
    if button(imgui,'Reset manual progress','steps_Reset manual progress_'..key) then M.pending_reset=key end
    if M.pending_reset==key then
        wrapped(imgui,amber,'Clear this quest\'s checked steps, manual completion and repeat-run mode? Pins and live journal flags are kept. Undo can restore this reset.')
        if button(imgui,'Confirm reset','steps_Confirm reset_'..key) then save(ctx,Steps.reset(ctx.config,key));M.pending_reset=nil end
        if button(imgui,'Cancel reset','steps_Cancel reset_'..key) then M.pending_reset=nil end
    end

end
local function sources(imgui,key,guide,level)
    section(imgui,'Sources & route notes')
    wrapped(imgui,muted,Steps.level_info(key,level,1,0).label)
    wrapped(imgui,muted,Steps.level_info(key,level,0,0).label)
    if guide.level_note then wrapped(imgui,muted,guide.level_note) end
    local source=guide.source or {}
    wrapped(imgui,muted,'Guide confidence: '..tostring(source.confidence or 'Unverified'))
    for _,field in ipairs({'checked','revision','page_revision','attribution','note','module_audit_status','url','original_url','license_url'}) do
        local value=source[field]
        if type(value)=='string' and value~='' then imgui.TextWrapped(field:gsub('_',' ')..': '..value) end
    end
    for _,url in ipairs(source.additional_urls or {}) do imgui.TextWrapped(url) end
    for _,check in ipairs(guide.cross_checks or {}) do
        if check.note then wrapped(imgui,muted,check.note) end
        if check.url and check.url~='' then imgui.TextWrapped(check.url) end
    end
    for _,map in ipairs(guide.maps or {}) do
        wrapped(imgui,accent,map.label)
        if map.source_note then wrapped(imgui,muted,map.source_note) end
        if map.url and map.url~='' then imgui.TextWrapped(map.url) end
        if map.page_url and map.page_url~='' then imgui.TextWrapped(map.page_url) end
    end
    for _,note in ipairs(guide.review_notes or {}) do
        review_note(imgui,note)
        if note.evidence and note.evidence~='' then imgui.TextWrapped(note.evidence) end
    end
end
local function detected(imgui,ctx,key)
    local pending=Detection.pending(ctx.config,key)
    if #pending==0 then return end
    section(imgui,'Detected suggestions')
    wrapped(imgui,amber,'Public-source mapping; confirm the observed step before applying it.')
    for _,row in ipairs(pending) do
        imgui.TextWrapped(row.step.title);wrapped(imgui,muted,row.rule.reason)
        if button(imgui,'Apply detected step','detect_'..key..'_'..row.step.id) then save(ctx,Detection.apply(ctx.config,key,row.step.id)) end
        if button(imgui,'Ignore suggestion','detect_ignore_'..key..'_'..row.step.id) then save(ctx,Detection.dismiss(ctx.config,key,row.step.id)) end
    end
end
local function step_list(imgui,ctx,key,s,view)
    local progress=Steps.record(ctx.config,key)
    local selected
    for _,step in ipairs(s.guide.steps or {}) do if step.id==view.step then selected=step end end
    if not selected then selected=s.next_step or s.guide.steps[1];view.step=selected and selected.id end
    wrapped(imgui,muted,'Select instructions; check a box only after that step is done. Checks are local, not the live journal.')
    local height=math.max(110,(imgui.GetTextLineHeight and imgui.GetTextLineHeight() or 16)*6)
    if imgui.BeginChild('QuestStepList###quest_step_list_'..key,{0,height},1,0) then
        for index,step in ipairs(s.guide.steps or {}) do
            local done={progress.done[step.id]==true}
            local trace_checked=done[1]
            if imgui.Checkbox('###step_'..key..'_'..step.id,done) then
                save(ctx,Steps.mark_step(ctx.config,key,step.id,done[1]));view.step=step.id;selected=step
            end
            require('quest_pipeline_trace').rendered(ctx.config,key,step.id,trace_checked and done[1])
            imgui.SameLine()
            local width=math.max(1,Theme.available_width(imgui))
            local full=index..'. '..step.title..(Steps.preparation_passed(ctx.config,key,step.id,progress) and ' (past preparation)' or
                Steps.route_passed(ctx.config,ctx.state,key,step.id,progress) and ' (route guidance skipped)' or '')
            local shown=Fit(imgui,full,math.max(1,width-4))
            imgui.PushStyleColor(0,view.step==step.id and accent or Theme.colors.text)
            if imgui.Selectable(shown..'###quest_step_select_'..key..'_'..step.id,view.step==step.id,0,{width,0}) then
                view.step=step.id;selected=step
            end
            imgui.PopStyleColor()
            if shown~=full then Help.tip(imgui,full) end
        end
    end
    imgui.EndChild()
    if selected then
        section(imgui,selected.title)
        if Steps.preparation_passed(ctx.config,key,selected.id,progress) then
            wrapped(imgui,muted,'Preparation already passed; existing progress kept.')
        elseif Steps.route_passed(ctx.config,ctx.state,key,selected.id,progress) then
            wrapped(imgui,muted,'Later quest progress confirmed. Route guidance skipped; this route is not checked.')
        end
        step_text(imgui,ctx,key,s.guide,selected,'steps')
        local evidence=progress.detected[selected.id]
        local rule=evidence and (Detection.events.by_id[evidence.rule_id] or require('wildcat_observer').by_id[evidence.rule_id])
        local historical=ctx.config.step_detection and ctx.config.step_detection.historical_steps
        historical=type(historical)=='table' and historical[key]
        historical=type(historical)=='table' and historical[selected.id]
        if rule then wrapped(imgui,muted,'Detected: '..rule.reason)
        elseif key=='128:20' and selected.id=='accept' and progress.done[selected.id] and require('rock_bottom_step_history').label(ctx.config,evidence,historical) then
            wrapped(imgui,muted,'Saved historical check retained; the retired journal rule does not verify that both picks were brought. No new step XP is awarded.')
        elseif key=='128:12' and selected.id=='accept' and progress.done[selected.id] and (evidence and evidence.rule_id=='honey-accept-legacy-retained' or type(historical)=='table' and historical.rule_id=='honey-accept-legacy-retained') then
            wrapped(imgui,muted,'Saved historical check retained; the retired journal rule does not verify the Qutiba visit. No new step XP is awarded.')
        elseif progress.done[selected.id] then wrapped(imgui,muted,'Checked manually; no detected evidence recorded for this step.') end
    end
end
function M.draw(imgui,ctx,key,options)
    Theme.select(ctx.config);options=options or {}
    if require('show_in_tree_ui').draw(imgui,ctx,'quest',key)then return end
    local view=M.state(ctx.config,key)
    local s=Steps.status(ctx.config,ctx.state,key)
    if later_reference(imgui,ctx,key,s) then
        if ctx.config.goals and ctx.config.goals[key] and button(imgui,'Unpin','quest_pin_'..key) then
            ctx.config.goals[key]=nil;ctx.save()
        end
        return
    end
    local belly=BellyRepeat.view(ctx.config,ctx.state,key)
    -- Compact primary actions. All destructive/progress corrections remain in Options.
    local action=action_row(imgui)
    if s.next_step and not s.completed and not Assist.helping(ctx.config,key) then
        if action((belly and 'Check first-time step' or 'Check step')..'###steps_check_'..key) then save(ctx,Steps.mark_step(ctx.config,key,s.next_step.id,true));view.step=nil end
    end
    local pinned=ctx.config.goals and ctx.config.goals[key]
    if action((pinned and 'Unpin' or 'Pin quest')..'###quest_pin_'..key) then
        ctx.config.goals=ctx.config.goals or {}
        if pinned then ctx.config.goals[key]=nil
        else
            local p,id=key:match('^(%d+):(%d+)$')
            ctx.config.goals[key]=require('quest_items').goal(key) or {port=tonumber(p),id=tonumber(id),label=require('catalog')[key],requirements={}}
        end
        ctx.save()
    end
    if ctx.share_quest and action('Share###quest_share_'..key) then ctx.share_quest(key) end
    if action('Options###quest_options_'..key) then view.panel=view.panel=='Options' and 'Overview' or 'Options' end
    s=Steps.status(ctx.config,ctx.state,key)
    local timer=s.next_step and Wait.for_step(ctx.config,'quest',key,s.next_step.id)
    local timer_rule=s.next_step and Wait.rule('quest',key,s.next_step.id)
    if timer or timer_rule then
        if action('Timer###quest_timer_'..key) then view.timer=not view.timer end
        if timer and not view.timer then wrapped(imgui,amber,timer.label)
        elseif timer_rule and timer_rule.note and not view.timer then wrapped(imgui,amber,timer_rule.note) end
    end
    if view.timer and s.next_step and (timer or timer_rule) then wait_panel(imgui,ctx,key,s.next_step.id) end
    if Assist.helping(ctx.config,key) then
        if view.panel=='Options' then
            ShareUI.actions(imgui,ctx,key,'steps_',true)
            if options.settings then options.settings() end
            M.categories(imgui,ctx,key,true)
        else M.helper(imgui,ctx,key) end
        return
    end
    -- One selected detail surface, rather than an independent accordion per topic.
    local navigation=action_row(imgui)
    for _,panel in ipairs({'Overview','Steps','Rewards'}) do
        local selected=panel==view.panel
        if selected then imgui.PushStyleColor(0,accent) end
        if navigation(panel..'###quest_panel_'..key..'_'..panel) then view.panel=panel end
        if selected then imgui.PopStyleColor() end
    end
    wrapped(imgui,muted,s.label..' | '..s.done..'/'..s.total..' Steps Checked')
    if view.panel=='Overview' then require('story_fight_history_ui').draw(imgui,ctx,key) end
    if s.total>0 then imgui.ProgressBar(s.done/s.total,{-1,8},'') end
    if button(imgui,'Reference / unverified','quest_help_'..key) then view.panel='Help' end
    Help.tip(imgui,'Help: full sources, level estimates and all cautions. Manual checks and detected evidence are separate from the live journal.')
    if s.repeat_run then wrapped(imgui,amber,'This repeat run is manual. The lifetime journal flag does not confirm this delivery.')
    elseif s.live_complete then wrapped(imgui,green,(s.saved_complete and 'Completed (saved journal).' or 'Completed (live journal).')..' Manual controls cannot change the game journal.')
    elseif s.manual_complete then wrapped(imgui,amber,'Completed (manual only). The live journal has not confirmed completion.') end
    if Assist.visible(ctx.config,ctx.state,key) then wrapped(imgui,accent,'Shared quest: hides overridden until completion.') end
    local guide=s.guide;local level=Steps.level(AshitaCore)
    if view.panel=='Help' then
        Notes.disclosure(imgui,ctx,'quest:'..key..':help:sources','Sources / route research',function()
            sources(imgui,key,guide or Steps.levels[key] or {},level)
        end)
        Notes.group(imgui,ctx,'quest:'..key..':help:prerequisites','Original prerequisites',guide and guide.prerequisites,muted)
        Notes.group(imgui,ctx,'quest:'..key..':help:cautions','Full guide cautions',guide and guide.warnings,amber,Steps.warning_text)
        imgui.TextWrapped(Journal.reference_notice)
        if options.help then options.help() end
        return
    end
    if view.panel=='Options' then
        section(imgui,'Quest options')
        progress_controls(imgui,ctx,key,s)
        if Assist.can_help(ctx.config,ctx.state,key) and button(imgui,'Help someone with this quest','help_start_'..key) then
            if Assist.start(ctx.config,ctx.state,key,'help') then
                ctx.config.goals=ctx.config.goals or {};local p,id=key:match('^(%d+):(%d+)$')
                ctx.config.goals[key]=ctx.config.goals[key] or require('quest_items').goal(key) or {port=tonumber(p),id=tonumber(id),label=require('catalog')[key],requirements={}}
                ctx.save()
            end
        end
        if Assist.visible(ctx.config,ctx.state,key) and button(imgui,'End shared visibility override','share_stop_'..key) then save(ctx,Assist.finish(ctx.config,key)) end
        ShareUI.actions(imgui,ctx,key,'steps_',true)
        if options.settings then options.settings() end
        section(imgui,'Category visibility');M.categories(imgui,ctx,key,true)
        -- Custom clocks remain available for unmapped waits, away from the main route.
        if s.next_step and not timer and not timer_rule then wait_panel(imgui,ctx,key,s.next_step.id) end
        return
    end
    if view.panel=='Rewards' then
        if guide and guide.reward_summary then wrapped(imgui,accent,'Estimated reward: '..guide.reward_summary) end
        Journal.draw(imgui,ctx,key,true);return
    end
    if view.panel=='Steps' and guide then
        if belly then
            belly_guidance(imgui,belly)
            section(imgui,BellyRepeat.checklist)
        end
        offering_controls(imgui,ctx,key);step_list(imgui,ctx,key,s,view)
        guide_notes(imgui,ctx,key,guide,'steps')
        detected(imgui,ctx,key);return
    end
    if not guide then
        wrapped(imgui,muted,'No ordered walkthrough mapped. Reference NPCs and item relationships are not a step-by-step route.')
        local data=Steps.levels[key] or {}
        for _,basis in ipairs({1,0}) do local info=Steps.level_info(key,level,basis,0);if info.value then wrapped(imgui,muted,info.label) end end
        if options.requirements then options.requirements() end
        return
    end
    if key=='128:5' and not s.completed then offering_controls(imgui,ctx,key)end
    if belly then
        belly_guidance(imgui,belly)
        section(imgui,BellyRepeat.checklist)
    end
    if s.next_step and not s.completed then
        section(imgui,(belly and 'First-time step ' or 'Next step ')..s.next_index..' of '..s.total..': '..s.next_step.title)
        step_text(imgui,ctx,key,guide,s.next_step,'overview',true)
    elseif s.reward_tail and s.reward_tail.active then wrapped(imgui,amber,s.reward_tail.note)
    elseif s.completed then
        local result=key=='104:75' and 'Quest complete. 60 is the current Phoenix Inventory limit.' or 'Quest complete. Use Steps to review the route.'
        wrapped(imgui,green,result)
    else wrapped(imgui,amber,'All mapped steps checked. Confirm the quest outcome before marking complete in Options.') end
    section(imgui,belly and 'First-time checklist requirements' or 'Before you go')
    if options.requirements then options.requirements() end
    local blockers=Steps.blockers(ctx.config,ctx.state,key,ctx.counts,level)
    for _,blocker in ipairs(blockers) do
        local prefix,body=blocker:match('^(Confirm: )(.*)$')
        wrapped(imgui,amber,prefix and prefix..Presentation.text(body) or blocker)
    end
    -- Keep requirements accessible on completed quests too, for repeat/help planning.
    if s.completed then Notes.list(imgui,guide.prerequisites,amber,Presentation.text) end
    for _,travel in ipairs(Steps.travel_requirements(ctx.config,ctx.state,key,ctx.counts)) do
        if ctx.open_tracker_row and button(imgui,'Open Kazham unlock / key farms','quest_travel_'..key..'_'..travel.unlock) then ctx.open_tracker_row({kind='travel',key=travel.unlock}) end
    end
    if Steps.fame_requirement(ctx.config,ctx.state,key) and ctx.open_fame and button(imgui,'Open fame readings / checkers','steps_fame_'..key) then ctx.open_fame() end
    guide_notes(imgui,ctx,key,guide,'overview')
    local reviews={}
    for _,note in ipairs(guide.review_notes or {}) do
        local current=false;for _,id in ipairs(note.step_ids or {}) do if s.next_step and id==s.next_step.id then current=true end end
        if note.status=='open' and not current and not help_only_review[note.id] then reviews[#reviews+1]=note end
    end
    if #reviews>0 then
        Notes.disclosure(imgui,ctx,'quest:'..key..':overview:checks','Open route checks ('..#reviews..')',function()
            for index,note in ipairs(reviews) do if index>1 then imgui.Spacing() end;review_note(imgui,note) end
        end)
    end
    detected(imgui,ctx,key)
    if #(guide.related_quests or {})>0 then
        section(imgui,'Related quests')
        for _,related in ipairs(guide.related_quests) do
            local linked=Steps.status(ctx.config,ctx.state,related.key)
            wrapped(imgui,accent,related.relation..': '..related.name)
            wrapped(imgui,muted,linked.label..(linked.guide and ' | walkthrough available' or ' | walkthrough not mapped'))
            if related.note then imgui.TextWrapped(related.note) end
            if ctx.open_quest and button(imgui,'Open '..related.name,'linked_'..key..'_'..related.key) then ctx.open_quest(related.key) end
        end
    end
end
return M
