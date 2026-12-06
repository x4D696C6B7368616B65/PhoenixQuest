local U=require('rank_unlocks');local R=require('mog_rank');local T=require('theme')
local M={section={0},views=setmetatable({},{__mode='k'})}
function M.open(ctx,section,key)
    local ui=require('ui');local owner=ctx.config.mog_rank and ctx.config.mog_rank.owner
    local s={owner=owner,mode={1},origin={tab=ui.tab,task_view=ui.task_view}}
    M.views[ctx.config]=s;M.section[1]=section or 0
    if key then require('activity_ranks_ui').selected_key=key end
    ui.tab='Themes'
end
function M.sync(ctx,ui)
    local s=M.views[ctx.config]
    if s and (ui.tab~='Themes' or s.owner~=(ctx.config.mog_rank and ctx.config.mog_rank.owner))then s.origin=nil end
end
function M.draw(i,ctx)
    local owner=ctx.config.mog_rank and ctx.config.mog_rank.owner
    local s=M.views[ctx.config]
    if not s or s.owner~=owner then s={owner=owner,mode={0}};M.views[ctx.config]=s end
    local width=i.GetContentRegionAvail();width=type(width)=='number' and width or width.x or width[1]
    if i.SetNextItemWidth then i.SetNextItemWidth(math.max(1,width))end
    i.Combo('##reward_view',s.mode,'Hall of Mastery\0Titles & themes\0Activity progress\0\0')
    if s.mode[1]==0 then require('reward_mastery_ui').draw(i,ctx);return end
    if s.origin and s.origin.tab=='Tasks' and i.SmallButton('Back##themes_origin')then
        local ui=require('ui');ui.tab=s.origin.tab;ui.task_view=s.origin.task_view;s.origin=nil;return
    end
    if s.origin then require('ui_help').tip(i,'Return to '..s.origin.task_view)end
    if s.mode[1]==2 then require('activity_goals_ui').browser(i,ctx);return end
    i.TextWrapped('Rank and activity highlight colors')
    if not R.ensure(ctx.config).effects[1]then i.TextWrapped('Rank highlights are off')end
    local rows=U.rows(ctx.config,true);local changed=false
    if #rows>0 then
        i.TextColored(T.colors.accent,'RECENT UNLOCKS')
        local open=i.BeginChild('Recent unlocks##themes',{0,120},1,0)
        if open then
        for _,entry in ipairs(rows)do
            local r=entry.row
            i.TextWrapped(r.name..' | '..(r.title and r.theme and 'Title + theme' or r.title and 'Title' or 'Theme'))
            -- Only an actual hover marks this reward read; rendering alone is silent.
            if type(i.IsItemHovered)=='function' and i.IsItemHovered() and (type(i.IsItemVisible)~='function' or i.IsItemVisible())then
                if U.viewed(ctx.config,entry.id)then changed=true end
            end
        end
        end
        i.EndChild()
    else i.TextWrapped('No unread unlocks.')end
    if changed then ctx.save()end
    i.Separator()
    if i.SetNextItemWidth then i.SetNextItemWidth(math.max(1,width))end
    i.Combo('##browse_themes',M.section,'Activity titles and themes\0PhoenixQuest rank colors\0TeleTaxi colors\0\0')
    if M.section[1]==0 then require('activity_ranks_ui').draw(i,ctx)
    elseif M.section[1]==2 then require('tele_taxi_ui').colors(i,ctx)
    else
        local p=R.ensure(ctx.config);local earned=R.reward_tier(ctx.config)
        local active=not(p.activities and p.activities.active) and not(p.taxi and p.taxi.theme and p.taxi.theme[1])
        if require('rank_color_actions').draw(i,R.reward_tier(ctx.config)>0 and 'Follow rank color' or 'Use default colors','rank_auto',active and p.theme[1]==0)then R.set_theme(ctx.config,0);ctx.save()end
        for index,tier in ipairs(R.tiers)do
            local unlocked=index<=earned
            if unlocked then i.TextColored(tier.color,tier.name) end
            if unlocked then if require('rank_color_actions').draw(i,'Use color','unlock_rank_'..index,active and p.theme[1]==index)then R.set_theme(ctx.config,index);ctx.save()end end
        end
    end
end
return M
