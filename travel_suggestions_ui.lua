-- Shared reminder controls for automatic MogJournal and nearby-travel rows.
local T=require('travel')
local N=require('travel_nearby')
local R=require('travel_suggestions')
local Help=require('ui_help')
local M={}
local function width(value)
    if type(value)=='number' then return value end
    local ok,n=pcall(function()return value.x or value[1]end);return ok and n or 0
end
function M.draw(imgui,ctx,row,interactive,show_travel)
    if not row or not row.automatic or row.completed_hold or not R.ensure(ctx.config,ctx.state) then return end
    local dismissed,muted=R.status(ctx.config,ctx.state,row.key)
    local used=0
    local available=imgui.GetContentRegionAvail and width(imgui.GetContentRegionAvail()) or 0
    local style=imgui.GetStyle and imgui.GetStyle()
    local padding=style and width(style.FramePadding) or 7
    local spacing=style and width(style.ItemSpacing) or 8
    local function action(label,op,tip,run)
        -- Keep full labels clickable at the smallest tracker width / large fonts.
        local needed=imgui.CalcTextSize and width(imgui.CalcTextSize(label))+padding*2 or available
        if needed>available and op=='pin' then
            label=label:match('^%S+');needed=width(imgui.CalcTextSize(label))+padding*2
        end
        if used>0 and used+spacing+needed<=available then imgui.SameLine();used=used+spacing
        else used=0 end
        used=used+needed
        local button=imgui.SmallButton or imgui.Button
        if button(label..'##suggestion_'..op..':'..row.id) and interactive~=false then run() end
        Help.tip(imgui,tip)
    end
    if not row.blocked then
        action(dismissed and 'Restore' or 'Dismiss','dismiss','Dismiss this suggestion for this eligible visit. It can return when you leave and come back. Pins and progress are kept.',function()
            local changed=dismissed and R.restore(ctx.config,ctx.state,row.key) or N.dismiss(ctx.config,ctx.state,row.key,ctx.counts,os.time())
            if changed then ctx.save() end
        end)
    end
    action(muted and 'Unmute' or 'Mute','mute','Mute this entry for this character until you unmute it in Travel. Pins and progress are kept.',function()
        if R.mute(ctx.config,ctx.state,row.key,not muted) then ctx.save() end
    end)
    local pinned=row.quest_key and ctx.config.goals and ctx.config.goals[row.quest_key] or not row.quest_key and T.ensure(ctx.config).tracked[row.key]
    action((pinned and 'Unpin' or 'Pin')..(row.quest_key and ' quest' or ' unlock'),'pin','Pin is separate from nearby suggestions. Unpinning does not dismiss or mute a suggestion.',function()
        if row.quest_key then
            if pinned then ctx.config.goals[row.quest_key]=nil;ctx.save()
            elseif T.pin_quest(ctx.config,row.key) then ctx.save() end
        else T.ensure(ctx.config).tracked[row.key]=not pinned or nil;ctx.save() end
    end)
    if show_travel~=false and row.quest_key and ctx.open_tracker_row then
        action('Travel','travel','Open the related travel unlock. Click the title to open the quest itself.',function()
            ctx.open_tracker_row({kind='travel',key=row.key,quest_key=row.quest_key,open_travel=true})
        end)
    end
end
return M
