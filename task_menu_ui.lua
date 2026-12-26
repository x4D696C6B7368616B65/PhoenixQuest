-- Category selection is UI navigation only; task routes and commands remain unchanged.
local Theme=require('theme')
local Help=require('ui_help')
local M={}
local accents={{.94,.72,.31,1},{.48,.71,1,1},{.39,.82,.72,1},{.76,.61,.94,1},{.96,.59,.69,1}}
local captions={'Everyday','Combat','Travel','Crafting','Social'}
M.groups={
    {key='everyday',name='Everyday',views={'Money & trade','Shopping','Mog House','Mog life','Seasonal'}},
    {key='combat',name='Combat & progression',views={'Progress','Gear','Battle Atlas','Battle Momentum','PhoenixQuest rank','Activity ranks','XP rings','Party parse','NM journal','Monster journal'}},
    {key='daily',name='Daily & travel',views={'Daily / weekly','Travel','TeleTaxi','Fame'}},
    {key='crafting',name='Crafting & collecting',views={'Skills & gathering','Gardening','Treasures & relics'}},
    {key='social',name='Social & companions',views={'Chat ranks','Shared quests','Chocobos','Pets & chocobos'}},
}
M.by_key={};M.by_view={}
for index,group in ipairs(M.groups) do
    group.color=accents[index];group.caption=captions[index]
    M.by_key[group.key]=group
    for _,view in ipairs(group.views) do M.by_view[view]=group.key end
end
function M.label(view) return view=='Battle Atlas' and 'Progression Atlas' or view=='Seasonal' and 'Seasonal events' or view=='Travel' and 'Routes & Unlocks' or view=='Battle Momentum' and 'Monster Slayer' or view=='Pets & chocobos' and 'Pets' or view=='Shared quests' and 'Quest & recipe sharing' or view end
function M.valid(key) return M.by_key[key] and key or 'everyday' end
-- Legacy callers may still request the menu. Navigation now remains visible.
function M.back(ui)
    ui.task_group=M.by_view[ui.task_view] or M.valid(ui.task_group)
    ui.task_menu=false
end
function M.sync(ui,config)
    ui.task_view=M.by_view[ui.task_view] and ui.task_view or 'Progress'
    if ui.task_nav_owner~=config or ui.task_nav_view~=ui.task_view then
        ui.task_group=M.by_view[ui.task_view]
        if ui.task_nav_owner~=config then ui.task_pages={} end
        ui.task_nav_owner=config;ui.task_nav_view=ui.task_view;ui.task_nav_reveal=true
    end
    ui.task_group=M.valid(ui.task_group);ui.task_menu=false
end
function M.choose(ui,view)
    if not M.by_view[view] then return end
    if ui.task_view~=view then ui.gear_return=nil;ui.gear_scroll_top=nil end
    ui.task_view=view;ui.task_group=M.by_view[view];ui.task_nav_view=view;ui.task_menu=false;ui.task_nav_reveal=true
end
local descriptions={
                    ['Battle Atlas']='Mission stories, quest trees, BCNM, KSNM, ENM, Assault and Nyzul in one place.',
                    ['Battle Momentum']='Defeat tracked monsters.',
                    Travel='Travel unlocks, shortcuts and Wildcat NPCs.',
                    Gear='Leveling gear, AF milestones and pinned goals.',
                    Progress='Job Tree, job levels, combat skills and searchable progression goals.', ['Daily / weekly']='Checklists, ENM pickups and cooldowns.',
                    Shopping='Missing items for your pinned plans.', Chocobos='Care, breeding, direct interactions, Petting Zoo and rentals.',
                    Seasonal='Seasonal event routes and reward checklists.',
                    ['XP rings']='Charges, recharge guards and reminders.',
                    Fame='Last NPC-reported fame levels and checker locations.',
                    ['Shared quests']='Share quests, missions and recipes; control invitations.',
                    ['PhoenixQuest rank']='Level 1-75, merits, daily combos and rank colors.',
                    ['Activity ranks']='Combat and job-level titles, ranks and themes.',
                    ['Money & trade']='Gil flow, confirmed deals and commerce titles.',
                    ['Party parse']='Observed party damage and qualified podiums.',
                    ['Chat ranks']='Your chat action counts, titles and colors.',
                    ['Pets & chocobos']='Pet actions, companions, titles and themes.',
                    ['Mog House']='Mog Safe upgrades, bed timers and furnishing effects.',
                    ['Mog life']='Everyday interactions and linkshell loyalty.',
                    ['NM journal']='Claims, victories, observed drops and Hunter boosts.',
                    ['Monster journal']='Recorded defeats by monster name and family.',
                    ['Treasures & relics']='Item collections and the Blue Magic learned-spell archive.',
                    ['Skills & gathering']='Craft and fishing skills, promotions, digging and gathering.',
                    TeleTaxi='Passengers, taxi rank, short combos and travel XP.',
                    Gardening='Pots, care timers and gardening XP.',
                }

-- All dimensions use the current font. No game state, feature filters or saved
-- character preferences are changed by layout. Both navigation levels wrap;
-- every task choice remains visible without paging or horizontal scrolling.
function M.font(imgui)
    local n=type(imgui.GetFontSize)=='function' and imgui.GetFontSize() or 14
    return type(n)=='number' and n==n and n>0 and n<200 and n or 14
end
function M.region(imgui,fallback_width,fallback_height)
    if type(imgui.GetContentRegionAvail)=='function' then
        local ok,v,y=pcall(imgui.GetContentRegionAvail)
        if ok then
            local good,x,h=pcall(function()
                if type(v)=='number' then return v,y end
                return v.x or v[1],v.y or v[2]
            end)
            if good and type(x)=='number' and x==x and x>0 then
                return math.min(10000,x),type(h)=='number' and h==h and math.max(1,h) or (fallback_height or 400)
            end
        end
    end
    return math.max(1,fallback_width or 400),math.max(1,fallback_height or 400)
end
local function measure(imgui,text)
    if type(imgui.CalcTextSize)=='function' then
        local ok,v=pcall(imgui.CalcTextSize,text)
        if ok then
            local good,x=pcall(function()return type(v)=='number' and v or v.x or v[1] end)
            if good and type(x)=='number' and x==x and x>=0 then return x end
        end
    end
    return #text*M.font(imgui)*.6
end
function M.wrap(imgui,text,width)
    width=math.max(1,width)
    local lines,current={},''
    for word in text:gmatch('%S+') do
        if current~='' and measure(imgui,current..' '..word)>width then lines[#lines+1]=current;current='' end
        while measure(imgui,word)>width and #word>1 do
            local cut=#word-1
            while cut>1 and measure(imgui,word:sub(1,cut))>width do cut=cut-1 end
            lines[#lines+1]=word:sub(1,cut);word=word:sub(cut+1)
        end
        current=current=='' and word or current..' '..word
    end
    if current~='' then lines[#lines+1]=current end
    return table.concat(lines,'\n'),math.max(1,#lines)
end
-- Pure measured plan, also used by the offline geometry audit and visual mock.
local function short_wrap(imgui,text,width)
    local wrapped,lines=M.wrap(imgui,text,width)
    if lines<=2 then return wrapped,lines end
    local first,second=wrapped:match('([^\n]+)\n([^\n]+)')
    while #second>0 and measure(imgui,second..'...')>width do second=second:sub(1,-2) end
    return first..'\n'..second..'...',2
end
function M.minimum_size(imgui,compact)
    -- Navigation adapts to the existing window; never force a larger window.
    return {0,0}
end
function M.layout(imgui,width,height,group)
    local font=M.font(imgui);local gap=6;local inner=math.max(1,width-8)
    local category_min=0
    for _,g in ipairs(M.groups)do category_min=math.max(category_min,math.ceil(measure(imgui,g.caption)+12))end
    local category_columns=math.max(1,math.min(#M.groups,math.floor((inner+gap)/(category_min+gap))))
    local category_width=math.max(1,math.floor((inner-(category_columns-1)*gap)/category_columns))
    local category_height=font+12;local category_labels={}
    for index,g in ipairs(M.groups)do
        local label,lines=M.wrap(imgui,g.caption,math.max(1,category_width-12))
        category_labels[index]=label;category_height=math.max(category_height,lines*font+12)
    end
    local category_rows=math.ceil(#M.groups/category_columns)
    local category_need=category_rows*category_height+(category_rows-1)*gap+8
    local columns=math.max(1,math.min(4,math.floor((inner+gap)/(math.max(118,font*8.3)+gap))))
    columns=math.min(columns,#group.views)
    if columns>2 and #group.views%columns==1 then columns=columns-1 end
    local tile_width=math.max(1,math.floor((inner-(columns-1)*gap)/columns))
    local tile_height=font+12;local tiles={}
    for index,view in ipairs(group.views)do
        local label,lines=M.wrap(imgui,M.label(view),math.max(1,tile_width-16))
        tiles[index]=label;tile_height=math.max(tile_height,lines*font+12)
    end
    local rows=math.ceil(#group.views/columns)
    local grid_view=rows*tile_height+(rows-1)*gap+8
    return {width=width,height=height,font=font,gap=gap,category_width=category_width,
        category_height=category_height,category_view=category_need,category_need=category_need,
        category_columns=category_columns,category_labels=category_labels,horizontal=false,
        columns=columns,tile_width=tile_width,tile_height=tile_height,tile_labels=tiles,
        grid_view=grid_view,grid_need=grid_view,rows=rows,capacity=#group.views,pages=1,
        navigation_height=category_need+grid_view+2*gap}
end
local function button(imgui,text,id,selected,size,color,category)
    local colors,vars=0,0
    local function push(slot,value)
        if type(imgui.PushStyleColor)=='function' and type(imgui.PopStyleColor)=='function' then
            imgui.PushStyleColor(slot,value);colors=colors+1
        end
    end
    if type(imgui.PushStyleVar)=='function' and type(imgui.PopStyleVar)=='function' then
        imgui.PushStyleVar(11,{category and 6 or 8,6});imgui.PushStyleVar(12,5);imgui.PushStyleVar(13,1);vars=3
    end
    push(0,selected and {1,1,1,1} or color)
    push(5,{color[1],color[2],color[3],selected and .95 or .28})
    local idle=category and {.075,.10,.145,1} or {color[1]*.12,color[2]*.12,color[3]*.12,1}
    push(21,selected and {color[1]*.28,color[2]*.28,color[3]*.28,1} or idle)
    local hover,active=not category and not selected and .28 or .36,not category and not selected and .36 or .48
    push(22,{color[1]*hover,color[2]*hover,color[3]*hover,1})
    push(23,{color[1]*active,color[2]*active,color[3]*active,1})
    local hit=imgui.Button(text..'###'..id,size)
    if colors>0 then imgui.PopStyleColor(colors) end
    if vars>0 then imgui.PopStyleVar(vars) end
    return hit
end
function M.draw(imgui,ctx,ui)
    M.sync(ui,ctx.config)
    local width,height=M.region(imgui,ctx.config.ui.width[1]-24,ctx.config.ui.height and ctx.config.ui.height[1] or 400)
    local plan=M.layout(imgui,width,height,M.by_key[ui.task_group])
    local size=width..':'..height..':'..plan.font
    if ui.task_nav_size~=size then ui.task_nav_reveal=true;ui.task_nav_size=size end
    local styled=type(imgui.PushStyleVar)=='function' and type(imgui.PopStyleVar)=='function'
    if styled then imgui.PushStyleVar(2,{4,4});imgui.PushStyleVar(14,{6,6}) end
    -- Ashita takes numeric child/window flags. Both strips are fully measured.
    local categories_visible=imgui.BeginChild('TaskCategories##persistent',{0,plan.category_view},0,24)~=false
    if categories_visible then
        for index,g in ipairs(M.groups) do
            if (index-1)%plan.category_columns~=0 then imgui.SameLine(0,plan.gap) end
            if button(imgui,plan.category_labels[index],'task_group_'..g.key,ui.task_group==g.key,
                {plan.category_width,plan.category_height},g.color,true) then ui.task_group=g.key end
            Help.tip(imgui,g.name)

        end
    end
    imgui.EndChild()
    -- A category click updates the child grid immediately, with no feature reset.
    local group=M.by_key[ui.task_group]
    plan=M.layout(imgui,width,height,group)
    -- Saved route and content state stay independent from browsing a category.
    -- No hidden pages: all children are submitted in responsive wrapped rows.
    local choices_visible=imgui.BeginChild('TaskChoices##'..group.key,{0,plan.grid_view},0,24)~=false
    if choices_visible then
        for slot=1,plan.capacity do
            local index=slot;local view=group.views[index]
            if (slot-1)%plan.columns~=0 then imgui.SameLine(0,plan.gap) end
            if view then
                if button(imgui,plan.tile_labels[index],'task_view_'..view,ui.task_view==view,
                    {plan.tile_width,plan.tile_height},group.color,false) then
                    if view=='Progress' and ui.task_view~=view then require('progression_ui').open_current(ctx.config) end
                    M.choose(ui,view)
                end
                Help.tip(imgui,M.label(view)..' | '..descriptions[view])
            else imgui.Dummy({plan.tile_width,plan.tile_height}) end
        end

    end
    imgui.EndChild()
    if styled then imgui.PopStyleVar(2) end
    if categories_visible and choices_visible then ui.task_nav_reveal=false end
    return plan
end
return M
