local T=require('tele_taxi');local R=require('mog_rank');local Theme=require('theme')
local M={}
local function text(imgui,color,s)imgui.PushStyleColor(0,color);imgui.TextWrapped(s);imgui.PopStyleColor()end
local Help=require('ui_help');local Fit=require('board_tile_ui').fit
local function x(v)
    if type(v)=='number'then return v end
    local ok,n=pcall(function()return v.x or v[1]end);return ok and n or 0
end
local function action(imgui,label)
    local name=label:match('^(.-)##')or label
    local width=type(imgui.GetContentRegionAvail)=='function'and x(imgui.GetContentRegionAvail())or 500
    local style=type(imgui.GetStyle)=='function'and imgui.GetStyle()
    local pad=style and x(style.FramePadding)or 8
    local shown=Fit(imgui,name,math.max(1,width-2*pad))
    local id=label:match('###(.*)')or label
    local hit=imgui.SmallButton(shown..'###'..id)
    if shown~=name then Help.tip(imgui,name)end
    return hit
end
function M.colors(imgui,ctx)
    local v=T.view(ctx.config);local p=v.record;local effects=R.ensure(ctx.config).effects[1]
    if v.earned==0 then text(imgui,Theme.colors.muted,'Complete your first TeleTaxi ride to earn a title and color.');return end
    local active=p.theme[1] and not(R.ensure(ctx.config).activities and R.ensure(ctx.config).activities.active)
    if require('rank_color_actions').draw(imgui,'Follow taxi color','taxi_auto',active and p.palette[1]==0)then T.set_theme(ctx.config,0);ctx.save()end
    for i,tier in ipairs(T.tiers)do
        local unlocked=i<=v.earned
        if unlocked then text(imgui,effects and tier.color or Theme.colors.muted,tier.count..' passengers | '..tier.name) end
        if unlocked then if require('rank_color_actions').draw(imgui,'Use color','taxi_color_'..i,active and p.palette[1]==i)then T.set_theme(ctx.config,i);ctx.save()end end
    end
end
M.views=setmetatable({},{__mode='k'})
function M.draw(imgui,ctx)
    local v=T.view(ctx.config);local p=v.record;local rank=R.ensure(ctx.config)
    local state=M.views[ctx.config]
    if not state or state.owner~=rank.owner then state={owner=rank.owner,roles=false,options=false};M.views[ctx.config]=state end
    local color=rank.effects[1]and v.color or Theme.colors.text
    text(imgui,color,'TELETAXI | '..v.name)
    text(imgui,Theme.colors.text,string.format('%d qualifying passengers | %d successful rides',p.credits,p.rides))
    text(imgui,Theme.colors.muted,string.format('%d group teleports | %d Warp II rides',p.teleports,p.warp2))
    local received=require('travel_roles')
    text(imgui,Theme.colors.text,string.format('Teleports received: %d | Warp II received: %d',
        received.count(ctx.config,'teleport_receiver'),received.count(ctx.config,'warp_receiver')))
    local item_total,item_rows=require('warp_item_uses').view(ctx.config)
    text(imgui,Theme.colors.text,'Warp items used: '..item_total)
    require('activity_goals_ui').draw(imgui,ctx,'taxi')
    require('ui_help').tip(imgui,'Successful party-target results. Each passenger qualifies once per 15 minutes.')
    local boost=require('rank_boost').active(ctx.config,os.time(),'TeleTaxi')
    if v.seconds>0 then text(imgui,color,string.format('Combo x%.2f | %ds',v.multiplier,v.seconds))end
    if boost.factor>1 then text(imgui,color,string.format('Carried bonus x%.2f | %s',boost.factor,require('rank_boost').time(boost.remaining)))end
    if boost.pending then text(imgui,Theme.colors.amber,'Signet duration unknown: 1-hour fallback. Open /rmap.')end
    if action(imgui,'Titles & themes##taxi')then require('rank_unlocks_ui').open(ctx,2)end
    if action(imgui,(state.roles and 'Destinations' or 'Spell roles')..'###taxi_panel')then state.roles=not state.roles end
    if action(imgui,'Chocobo rentals##taxi')then local ui=require('ui');ui.task_view='Chocobos';require('chocobos_ui').state(ctx.config).section[1]=2 end
    if state.roles then
        -- Fit only this embedded view; shared role/XP modules and their data stay unchanged.
        local nested=setmetatable({SmallButton=function(label)return action(imgui,label)end,
            TextColored=function(color,s)return text(imgui,color,s)end},{__index=imgui})
        require('travel_roles_ui').draw(nested,ctx,false,true)
        text(imgui,Theme.colors.accent,'Completed Warp item uses')
        for _,row in ipairs(item_rows)do
            if row.count>0 or row.name=='Scroll of Instant Warp' or row.name=='Warp Cudgel'then
                text(imgui,Theme.colors.text,row.name..' | '..row.count)
            end
        end
        text(imgui,Theme.colors.muted,'Successful item activation, not a separate arrival check. No taxi credit or XP.')
    else
        local any=false
        for _,id in ipairs({122,123,124,121,120,139,262})do local count=p.destinations[tostring(id)]or 0
            if count>0 then any=true;text(imgui,Theme.colors.text,T.spells[id]..' | '..count)end
        end
        if not any then text(imgui,Theme.colors.muted,'No destinations recorded')end
    end
    if action(imgui,'Options & help##taxi')then state.options=not state.options end
    if state.options then
        if imgui.Checkbox('##taxi_show',p.show)then ctx.save()end
        imgui.SameLine();imgui.TextWrapped('Show TeleTaxi rank in MogJournal')
        require('ui_help').tip(imgui,'Choose rank highlight colors from Titles & themes. This switch only controls the journal title.')
        text(imgui,Theme.colors.text,'+10 XP per qualifying passenger. Each qualifying ride extends a 3-minute combo, up to x2.5. The same passenger gives XP and rank credit once per 15 minutes, across every destination; repeats do not extend the combo.')
        text(imgui,Theme.colors.text,'Carry time by chain rides: 1 = 10 min, 2 = 30 min, 3-4 = 1 hour, 5-7 = half Signet, 8+ = full Signet duration. Chain expiry stops building; your earned bonus stays available for quest, mission, helping and event XP.')
        text(imgui,Theme.colors.muted,'Signet duration uses your character rank and nation Conquest standing. Open /rmap if unknown; unresolved long tiers use one hour until known. Earned carry time pauses offline. Daily counters reset at midnight JST without deleting banked time. Strongest bonus wins, capped at x2.5; timers never add together.')
        text(imgui,Theme.colors.muted,'Teleport service must start in a mapped town. Crag-to-crag hops earn no taxi XP, rank credit, rides or combo time. You must cast Teleport on yourself and at least one other successful party target. Warp II counts another player from town or the field. Warping yourself back does not advance the taxi combo. Missing crystals, failed targets and casts by others never count as your taxi service.')
        text(imgui,Theme.colors.muted,'Counts use successful spell results, not party size or a separate arrival acknowledgement. All rides remain in totals; only qualifying passengers advance taxi rank. No historical trips can be recovered. Successful supported spell travel on yourself also gives 5 XP, regardless of caster.')
    end
end
return M
