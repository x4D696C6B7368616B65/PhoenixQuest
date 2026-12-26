-- Phoenix Quest GUI. Theme changes are scoped to this addon window.
local imgui=require('imgui')
local D=require('detector')
local I=require('inventory')
local Q=require('quest_items')
local RF=require('recipe_filter')
local P=require('preferences')
local CQ=require('conquest')
local ingredient_sources=require('ingredient_sources')
local Food=require('food')
local Garden=require('gardening')
local Nearby=require('nearby')
local Planner=require('planner')
local Journal=require('journal')
local Steps=require('quest_steps')
local StepsUI=require('quest_steps_ui')
local ShareUI=require('quest_share_ui')
local Assist=require('quest_assist')
local Goals=require('progress_goals')
local GoalsUI=require('progress_goals_ui')
local Gear=require('gear')
local GearUI=require('gear_ui')
local Progression=require('progression')
local ProgressionUI=require('progression_ui')
local ItemUI=require('item_catalog_ui')
local ItemCategories=require('item_categories')
local CraftBrowser=require('craft_browser')
local CraftVisual=require('craft_visual_ui')
local InventoryUseBrowser=require('inventory_use_browser')
local RecipeDetailUI=require('recipe_detail_ui')
local ListBrowserUI=require('list_browser_ui')
local QuestListMetadata=require('quest_list_metadata')
local QuestBrowserCache=require('quest_browser_cache')
local RecipeListMetadata=require('recipe_list_metadata')
local Travel=require('travel')
local TravelUI=require('travel_ui')
local Shopping=require('shopping')
local Profit=require('profit')
local Vendors=require('vendors')
local Theme=require('theme')
local Classic=require('classic_window')
local Navigation=require('navigation')
local Missions=require('missions')
local MissionsUI=require('missions_ui')
local StepDetection=require('step_detection')
local ChocobosUI=require('chocobos_ui')
local TrackerUI=require('tracker_ui')
local Garrison=require('garrison')
local Seasonal=require('seasonal')
local SeasonalUI=require('seasonal_ui')
local Help=require('ui_help')
local M={tab='Quests',search={''},region={0},filter={2},page=1,selected=nil,apply_size=true,item={0},qty={1},use_selected=nil,use_page=1,use_search={''},pin_page=1,level_edit={0}}
local accent,muted,green,amber=Theme.colors.accent,Theme.colors.muted,Theme.colors.green,Theme.colors.amber
-- Scoped selectable styling: name color and hover/selection background make
-- interactive rows distinct without changing other addons' ImGui theme.
-- Numeric child flags are required by the current Ashita binding.
-- Do not infer the native signature from Lua enum globals: they may be absent.
local function begin_list(id,height)
    return imgui.BeginChild(id,{0,height},1,0) -- Borders=1; window flags=0.
end
local function quest_link(label,selected,color)
    imgui.PushStyleColor(0,color or (selected and accent or Theme.colors.text))
    local clicked=imgui.Selectable(label,selected)
    imgui.PopStyleColor()
    return clicked
end
local function wrapped(color,text)
    imgui.PushStyleColor(0,color)
    Help.literal(imgui,tostring(text),true)
    imgui.PopStyleColor()
end
-- Small, visible choices replace always-open filter dropdowns.
local function choice_row(ctx,id,labels,selected)
    if id=='quest_view' then return require('item_catalog_ui').controls(imgui,ctx,labels,selected,id,true) end
    local available=Theme.available_width(imgui,ctx.config.ui.width[1])
    local columns=math.min(#labels,available<330 and 3 or 4)
    if id=='quest_view' and available<400 then columns=2 end
    local width=math.floor((available-(columns-1)*6)/columns)
    local chosen
    for i,label in ipairs(labels) do
        if (i-1)%columns~=0 then imgui.SameLine() end
        if Theme.button(imgui,ctx.config,label..'##'..id,selected==i,{width,26}) then chosen=i end
    end
    return chosen
end
local function bag_suffix(counts,id)
    local text=I.location(counts,id)
    return text~='' and (' ['..text..']') or ''
end
local region_ids={0,0x50,0x58,0x60,0x68,0x70,0x78,0x80,0x88}
local region_labels='All regions\0San d\'Oria\0Bastok\0Windurst\0Jeuno\0Other\0Outlands\0Aht Urhgan\0Crystal War\0Abyssea\0Adoulin\0Coalition\0\0'
function M.ensure(c)
    Goals.ensure(c);Shopping.ensure(c);Profit.ensure(c);require('recipe_costs').ensure(c)
    Planner.ensure(c);Vendors.ensure(c);Steps.ensure(c);Seasonal.ensure(c)
    RF.ensure(c);P.ensure(c);CQ.ensure(c);Food.ensure(c);Garden.ensure(c)
    c.recipe_pins=c.recipe_pins or {}
    c.ui=c.ui or {}
    local defaults={opacity={0.96},width={440},height={520},rows={4},compact={true},sort_order={0},list_height={140},locked={false},notifications={true},item_alerts={true},show_crafts={true},craft_filter={0},use_filter={0},ready_recipes={false}}
    for k,v in pairs(defaults) do if c.ui[k]==nil then c.ui[k]=v end end
    require('recommendation_notifications').ensure(c)
    Theme.ensure(c)
    Classic.ensure(c.ui)
    Navigation.ensure(c)
    Missions.ensure(c)
    StepDetection.ensure(c)
    c.ui.quest_reward=c.ui.quest_reward or {0}
    c.ui.quest_repeat=c.ui.quest_repeat or {0}
    c.ui.quest_activity=c.ui.quest_activity or {0}
    c.ui.quest_zone=c.ui.quest_zone or {false}
    c.ui.material_filter=c.ui.material_filter or {c.ui.ready_recipes[1] and 1 or 0}
    if type(c.ui.skillups_only)~='table' or type(c.ui.skillups_only[1])~='boolean' then c.ui.skillups_only={false} end
    if type(c.ui.nearby_city)~='table' or type(c.ui.nearby_city[1])~='boolean' then c.ui.nearby_city={true} end
    if not c.ui.craft_selection_revision then c.ui.craft_filter={0};c.ui.craft_selection_revision=1 end
end
function M.reset(c)
    M.item_return=nil;M.gear_return=nil;M.gear_scroll_top=nil;M.task_nav_owner=nil;M.task_nav_view=nil;M.task_surface_owner=nil
    QuestBrowserCache.reset();M.quest_list_view={reset_scroll=true};M.quest_list_owner=nil
    InventoryUseBrowser.reset();M.use_sorted_rows=nil;M.use_sorted_mode=nil
    M.tab='Quests';M.selected=nil;M.quest_focus=false;M.page=1;M.search={''};M.region={0};M.filter={2};M.apply_size=true
    M.item={0};M.qty={1};M.error=nil;M.use_selected=nil;M.use_page=1;M.use_list_view=nil;M.use_search={''};M.pin_page=1
    M.level_edit={0};M.nearby_mode={false};M.task_view='Progress';StepsUI.reset();ShareUI.reset();GoalsUI.reset();Profit.reset()
    M.quest_filters=false;M.item_filters=false;M.use_focus=false;M.item_section='Ingredients';M.item_section_key=nil
    M.source_item=nil;M.source_key=nil;M.source_options=false;M.task_menu=false;M.open_crafting=false;M.recommendation_settings=nil
    MissionsUI.reset();ItemUI.reset();require('profit_ranking_ui').reset();M.item_mode='catalog';M.craft_panel={0};M.craft_scope={0}
    if c then Navigation.restore(c,M);ProgressionUI.open_current(c) end
end
local function controls(ctx,scope,key,compact)
    local mode=P.mode(ctx.config,scope,key)
    local suffix='##pref_'..scope..'_'..key
    local function action(label,id)
        if compact then return StepsUI.button(imgui,label,'pref_'..id..'_'..scope..'_'..key) end
        return imgui.Button(label..suffix)
    end
    if action(mode=='mute' and 'Unmute' or 'Mute alerts','mute') then
        if mode=='mute' then P.set(ctx.config,scope,key,nil) else P.set(ctx.config,scope,key,'mute') end;ctx.save()
    end
    if not compact then imgui.SameLine() end
    if action(mode=='hide' and 'Show again' or 'Hide','hide') then
        if mode=='hide' then P.set(ctx.config,scope,key,nil) else P.set(ctx.config,scope,key,'hide') end
        ctx.save()
    end
end
local function split(k) local p,id=k:match('^(%d+):(%d+)$');return tonumber(p),tonumber(id) end
local function status(ctx,key)
    local s=Assist.view(ctx.config,ctx.state,key)
    return s.label,s.helping and Theme.colors.helper or s.repeat_run and amber or s.live_complete and green or (s.manual_complete or s.active) and amber or muted
end
-- Include live unknown IDs as well as known catalog entries. Never hide data
-- merely because it lacks a name.
local function build_quest_rows(ctx,region,filter,query,level,zone)
    local keys={};for k in pairs(ctx.catalog) do keys[k]=true end
    for k in pairs(ctx.config.goals) do keys[k]=true end
    for _,kind in ipairs({'active','completed'}) do
        for p in pairs(ctx.state[kind]) do
            for _,id in ipairs(D.ids(ctx.state,kind,p)) do keys[p..':'..id]=true end
        end
    end
    local out={};query=query:lower()
    for k in pairs(keys) do
        local p,id=split(k)
        if D.valid(p,id) then
            local progress=Steps.status(ctx.config,ctx.state,k)
            local a,c=progress.active or progress.repeat_run,progress.journal_or_manual_complete
            local g=ctx.config.goals[k]
            local name=g and ctx.goal_name(g) or ctx.quest_name(p,id)
            local matches=filter==2 or (filter==0 and (Assist.helping(ctx.config,k) or a and not c)) or (filter==1 and c) or (filter==3 and g)
            local eligible=Assist.visible(ctx.config,ctx.state,k) or filter==1 or ((not ctx.config.quest_steps.guides_only[1] or Steps.guides[k])
                and (filter==3 or Steps.level_matches(ctx.config,k,level))
                and (not ctx.config.ui.quest_zone[1] or Journal.in_zone(Journal.data[k],zone) or Steps.in_zone(k,zone))
                and Steps.reference_matches(k,ctx.config.ui.quest_reward[1],ctx.config.ui.quest_repeat[1],ctx.config.ui.quest_activity[1]))
            if not Steps.hidden(ctx.config,ctx.state,k) and eligible and (region==0 or p==region) and matches and ((filter==2 and query=='') or (name..' '..(ctx.catalog[k] or '')..' '..D.logs[p].name..' '..Journal.search(Journal.data[k])..' '..Steps.search_text(k)):lower():find(query,1,true)) then
                out[#out+1]={key=k,port=p,id=id,name=name,level=Steps.level_info(k,level,ctx.config.quest_steps.level_basis[1],ctx.config.quest_steps.level_window[1])}
            end
        end
    end
    table.sort(out,function(a,b) if a.name==b.name then return a.key<b.key end return a.name<b.name end)
    return out
end
function M.rows(ctx,region,filter,query)
    local level=Steps.level(AshitaCore)
    local zone=filter~=1 and ctx.config.ui.quest_zone[1] and Nearby.zone(AshitaCore) or nil
    return QuestBrowserCache.rows(ctx,region,filter,query:lower(),level,zone,build_quest_rows)
end
local function requirements(ctx,g)
    local rows,ready,main_ready=I.requirements(g.requirements,ctx.counts,g.requirement_mode)
    if #rows==0 then wrapped(muted,'No item requirements configured');return end
    local def=Q.definitions[g.port..':'..g.id]
    if g.reference_only then wrapped(muted,'Reference item quantities; these may belong to separate steps or alternatives.')
    elseif def and def.set_label then
        local progress=Q.progress(def,ctx.counts)
        wrapped(Theme.material_color(progress.main_ready,progress.ready),string.format('%d / %d mannequin parts',progress.have,progress.total))
        wrapped(muted,progress.ready and I.ready_label(progress.ready,progress.main_ready) or 'Collect the missing parts')
        imgui.ProgressBar(progress.have/progress.total,{-1,8},'')
    else wrapped(Theme.material_color(main_ready,ready),I.ready_label(ready,main_ready)) end
    if g.requirement_mode=='any' then wrapped(muted,'Use any one listed alternative.') end
    for _,r in ipairs(rows) do
        local name=def and def.names[r.id] or ctx.item_name(r.id)
        local text=name..ItemCategories.suffix(r.id)..' | INV '..tostring(r.main_have or '?')..' / '..r.need
        if r.have~=r.main_have then text=text..' | owned '..tostring(r.have or '?') end
        if ctx.open_item and imgui.SmallButton then
            if imgui.SmallButton('i###quest_item_info_'..g.port..'_'..g.id..'_'..r.id) then ctx.open_item(r.id) end
            Help.tip(imgui,'Open '..name..' item details')
            imgui.SameLine()
        end
        wrapped(Theme.material_color(r.main_have and r.main_have>=r.need,(r.have or 0)>(r.main_have or 0)),text..bag_suffix(ctx.counts,r.id))
        if ctx.open_item and imgui.IsItemClicked and imgui.IsItemClicked(0) then ctx.open_item(r.id) end
        Help.tip(imgui,'Green: quantity in Inventory. Amber: move owned items from another bag. Gray: missing or unknown. Cached alt stock is separate; see Help.')
    end
end
local function details(ctx,row)
    if Steps.hidden(ctx.config,ctx.state,row.key) then return end
    imgui.Separator()
    wrapped(Assist.helping(ctx.config,row.key) and Theme.colors.helper or accent,Assist.title(ctx.config,row.key,row.name))
    local xp,difficulty=require('mog_rank').reward('quest',row.key)
    wrapped(muted,'PhoenixQuest: '..tostring(xp or '?')..' XP total | '..tostring(difficulty or 'Unrated'))
    require('quest_successors_ui').detail(imgui,ctx,row.key)
    StepsUI.draw(imgui,ctx,row.key,{
        requirements=function()
            local g=ctx.config.goals[row.key] or Q.goal(row.key)
            if g and next(g.requirements or {}) then requirements(ctx,g)
            elseif not Steps.guides[row.key] then
                local d=Q.definitions[row.key]
                if d and type(d.note)=='string' and d.note~='' then imgui.TextWrapped(d.note)
                elseif not Steps.guides[row.key] then imgui.TextWrapped('Pin this quest to track items. Automatic requirements are not mapped for this quest yet.') end
            end
        end,
        help=function()
            local d=Q.definitions[row.key]
            if d and type(d.note)=='string' then imgui.TextWrapped(d.note) end
            if d and d.relationship_only then requirements(ctx,{port=d.port,id=d.id,requirements=d.items,requirement_mode=d.mode,reference_only=true}) end
            for id in pairs(d and d.items or {}) do require('alt_inventory_ui').item(imgui,ctx,tonumber(id)) end
            imgui.TextWrapped('Shared inventory counts; items are not reserved between uses.')
        end,
        settings=function()
            controls(ctx,'uses',row.key,true)
            local d=Q.definitions[row.key]
            if d then
                for id in pairs(d.items or {}) do wrapped(muted,(d.names or {})[tonumber(id)] or ctx.item_name(tonumber(id)));controls(ctx,'items',tonumber(id),true) end
            end
            local g=ctx.config.goals[row.key]
            if not g then return end
            if StepsUI.button(imgui,'View pinned','quest_view_pinned_'..row.key) then StepsUI.reset();M.tab='Pinned' end
            wrapped(accent,'Edit item requirements')
            imgui.TextWrapped('Item ID');imgui.SetNextItemWidth(math.max(40,Theme.available_width(imgui)));imgui.InputInt('##quest_requirement_item',M.item)
            imgui.TextWrapped('Required quantity');imgui.SetNextItemWidth(math.max(40,Theme.available_width(imgui)));imgui.InputInt('##quest_requirement_qty',M.qty)
            wrapped(muted,'Quantity 0 removes an item.')
            wrapped(muted,g.requirement_mode=='any' and 'Mode: any one alternative.' or 'Mode: all listed items required.')
            if StepsUI.button(imgui,'Apply requirement','quest_requirement_apply_'..row.key) then
                local id,n=M.item[1],M.qty[1]
                if id and id%1==0 and id>0 and id<=65535 and n and n%1==0 and n>=0 and n<=99999 then
                    g.requirements=g.requirements or {};g.requirements[tostring(id)]=n>0 and n or nil
                    ctx.save();M.error=nil
                else M.error='Enter an item ID (1-65535) and quantity (0-99999).' end
            end
            if M.error then imgui.TextWrapped(M.error) end
        end,
    })
end
function M.sort_matches(matches,mode,config)
    if mode==0 and config and config.ui and config.ui.skillups_only and config.ui.skillups_only[1] then mode=3 end
    if mode==2 and config then
        local costs=require('recipe_costs');local values={}
        for _,row in ipairs(matches)do if row.definition.kind=='craft' then values[row]=costs.summary(config,row.definition) end end
        table.sort(matches,function(a,b)return costs.less(config,a,b,values)end);return
    end
    local levels={}
    if mode==3 and config then
        for _,row in ipairs(matches)do local cap,craft=require('recipe_filter').skillup_rank(row.definition,config);levels[row]={cap,craft}end
    end
    table.sort(matches,function(a,b)
        if mode==3 and config then
            local ac,an=levels[a][1],levels[a][2]
            local bc,bn=levels[b][1],levels[b][2]
            if ac~=bc then return ac~=nil and (bc==nil or ac>bc) end
            if ac and an~=bn then return an<bn end
        end
        if mode==1 and a.progress.main_ready~=b.progress.main_ready then return a.progress.main_ready end
        local an,bn=a.definition.name:lower(),b.definition.name:lower()
        if an==bn then return a.key<b.key end
        return an<bn
    end)
end
local function browse_all(ctx,region)
    M.nearby_mode[1]=false;M.selected=nil;M.quest_focus=false;M.filter[1]=2;M.region[1]=region or 0;M.search[1]='';M.page=1
    local u=ctx.config.ui
    u.quest_zone[1]=false;u.quest_reward[1]=0;u.quest_repeat[1]=0;u.quest_activity[1]=0
    ctx.config.quest_steps.guides_only[1]=false;ctx.config.quest_steps.level_filter[1]=0
    (ctx.save_navigation or ctx.save)()
end
-- Clearing already-clear extras is a no-op, even while Completed/Pinned keeps
-- the filter summary visible. Cosmetic changes use the existing bounded save
-- queue rather than serializing the entire character profile in a click frame.
function M.clear_extra_filters(ctx)
    local u,q=ctx.config.ui,ctx.config.quest_steps
    local changed=u.quest_zone[1] or u.quest_reward[1]~=0 or u.quest_repeat[1]~=0
        or u.quest_activity[1]~=0 or q.level_filter[1]~=0 or q.guides_only[1]
    local region_changed=M.region[1]~=0
    if not changed and not region_changed then return false end
    u.quest_zone[1]=false;u.quest_reward[1]=0;u.quest_repeat[1]=0;u.quest_activity[1]=0
    q.level_filter[1]=0;q.guides_only[1]=false;M.region[1]=0
    -- Completed ignores these extras; only a region change changes its list.
    if region_changed or M.filter[1]~=1 then M.page=1 end
    if changed then (ctx.save_navigation or ctx.save)() end
    return true
end
local function level_summary(key,level)
    local info=Steps.level_summary(key,level)
    wrapped(info.below_minimum and amber or muted,info.label)
    Help.tip(imgui,info.detail)
end
local function nearby(ctx)
    local zone=Nearby.zone(AshitaCore)
    Help.fit(imgui,'Search nearby')
    imgui.InputText('Search nearby',M.search,128)
    Help.tip(imgui,'Search mapped quest names, NPCs or areas. Ordinary quest-browser filters do not apply here. Hidden quests/categories still stay hidden; already-active quests appear under Active instead.')
    if imgui.Checkbox('Include connected areas',ctx.config.ui.nearby_city) then (ctx.save_navigation or ctx.save)() end
    Help.tip(imgui,'Include other areas of the same city and reviewed direct land connections. HERE means this zone; CITY means another city area; NEXT ZONE means one mapped zone connection away. Coverage is partial, without boats, airships or automatic travel. Zone labels identify the reported area, not NPC distance or availability inside a Mog House.')
    if not zone then wrapped(muted,'Waiting for current zone.');return end
    local log=Nearby.region(zone)
    if log then
        if imgui.Button('Browse this region') then
            for index,id in ipairs(region_ids) do if id==log then browse_all(ctx,index-1);return end end
        end
        Help.tip(imgui,'Browse every bundled quest in this quest-log region, including entries without mapped starts or walkthroughs. Clears ordinary filters; your explicit Hide choices remain in effect.')
    end
    local here,total=Nearby.coverage(zone,ctx.config.ui.nearby_city[1])
    wrapped(muted,string.format('%d mapped here | %d in selected area',here,total))
    Help.tip(imgui,'Mapped starts are reference locations, not guaranteed eligibility. CHECK means confirm prerequisites; LOG? means journal pending; REPEAT? means confirm another run. For Michea’s and Gwill’s follow-ups, Nearby checks the prerequisite journal and last Bastok fame reading from Flaco. Coverage is still partial.')
    local rows=Nearby.rows(ctx.state,zone,Q.definitions,M.search[1],function(key)return Steps.hidden(ctx.config,ctx.state,key) end,ctx.config.ui.nearby_city[1],ctx.config)
    local selected=nil
    local level=Steps.level(AshitaCore)
    if begin_list('NearbyQuestList',ctx.config.ui.list_height[1]) then
        for _,row in ipairs(rows) do
            if quest_link(row.name..' ['..row.label..']##nearby_'..row.key,M.selected==row.key) then M.selected=row.key;M.quest_focus=false end
            local start=row.start
            wrapped(muted,row.location_label..' | '..start.npc..' | '..start.area..(start.grid and (' ('..start.grid..')') or ''))
            level_summary(row.key,level)
        end
        if #rows==0 then wrapped(muted,'No matching starts. Clear the search or check Hidden / Muted in Settings. Active quests are under Active; location coverage is still partial.') end
    end
    imgui.EndChild()
    -- A fully scrolled-out child returns false from BeginChild. Resolve the
    -- selection outside that draw branch so the walkthrough keeps its height.
    for _,row in ipairs(rows) do if M.selected==row.key then selected=row;break end end
    if selected then
        wrapped(amber,selected.start.prerequisites)
        details(ctx,selected)
    end
end
local function browser(ctx)
    if imgui.Button('Visual Quest Tree##pq_quest_tree')then require('progression_atlas_hub').open(ctx.config,'quests')end
    if type(M.region)~='table' or type(M.region[1])~='number' then M.region={0} end
    if M.region[1]<0 or M.region[1]>=#region_ids then M.region[1]=0 end
    M.nearby_mode=M.nearby_mode or {false}
    local detected={}
    for _,row in ipairs(StepDetection.queue(ctx.config)) do
        if not Steps.hidden(ctx.config,ctx.state,row.key) then detected[#detected+1]=row end
    end
    if #detected>0 then
        wrapped(amber,'Step suggestions waiting: '..#detected..' quest(s)')
        if imgui.CollapsingHeader('Detected step suggestions') then
            for _,row in ipairs(detected) do
                if imgui.Button('Review '..row.name..'##detected_'..row.key) then
                    M.selected=row.key;M.quest_focus=true;M.nearby_mode[1]=false;StepsUI.reset()
                end
            end
        end
    end
    -- Explicit deep links get a reading area; list selection stays inline.
    if M.quest_focus and M.selected and not M.nearby_mode[1] then
        if imgui.Button('Back to quest list') then M.selected=nil;M.quest_focus=false;StepsUI.reset()
        else
            local p,id=split(M.selected)
            local g=ctx.config.goals[M.selected]
            local ok,err=pcall(details,ctx,{key=M.selected,port=p,id=id,name=g and ctx.goal_name(g) or ctx.quest_name(p,id)})
            if not ok then
                imgui.TextColored(Theme.colors.muted,'Quest details unavailable. The rest of PhoenixQuest remains active.')
                imgui.TextWrapped(tostring(err))
            end
            return
        end
    end
    local mode=M.nearby_mode[1] and 3 or M.filter[1]==0 and 2 or M.filter[1]==2 and 1 or M.filter[1]==1 and 4 or 0
    local picked=choice_row(ctx,'quest_view',{'All quests','Active','Nearby','Completed'},mode)
    if picked==1 then browse_all(ctx)
    elseif picked==2 then M.nearby_mode[1]=false;M.selected=nil;M.filter[1]=0;M.page=1
    elseif picked==3 then M.nearby_mode[1]=true;M.selected=nil
    elseif picked==4 then M.nearby_mode[1]=false;M.selected=nil;M.filter[1]=1;M.page=1 end
    if M.nearby_mode[1] then nearby(ctx);return end
    Help.fit(imgui,'Search quests')
    if imgui.InputText('Search quests',M.search,128) then M.page=1 end
    if imgui.Button((M.quest_filters and 'Close filters' or 'Filters')..'##quests') then M.quest_filters=not M.quest_filters end
    Help.tip(imgui,'Optional region, completed/pinned, reward and level filters. Existing choices stay active when this panel is closed. All quests clears them, while keeping explicit Hide choices.')
    if M.quest_filters then
        Help.fit(imgui,'Region')
        if imgui.Combo('Region',M.region,region_labels) then M.page=1 end
        Help.tip(imgui,'Quest-log region, independent of Conquest control or your current location.')
        Help.fit(imgui,'Show')
        if imgui.Combo('Show',M.filter,'Active\0Completed\0All catalog\0Pinned\0\0') then M.page=1 end
        if imgui.Checkbox('With walkthroughs',ctx.config.quest_steps.guides_only) then (ctx.save_navigation or ctx.save)() end
        if imgui.Checkbox('Current zone references',ctx.config.ui.quest_zone) then (ctx.save_navigation or ctx.save)() end
        Help.tip(imgui,'Quest activity mapped to this zone; this does not establish a starting location or eligibility.')
        for _,f in ipairs({
            {'Reward','quest_reward','Any reward\0Gil\0Fame\0Gil + fame\0Items / key items\0\0'},
            {'Repeatability','quest_repeat','Any\0Repeat path mapped\0Unknown\0One-time\0\0'},
            {'Activity','quest_activity','Any\0Item trades\0Dialogue / travel\0\0'},
        }) do
            Help.fit(imgui,f[1]);if imgui.Combo(f[1],ctx.config.ui[f[2]],f[3]) then M.page=1;(ctx.save_navigation or ctx.save)() end
            if f[2]=='quest_repeat' then Help.tip(imgui,'Repeatability comes from mapped references; Phoenix eligibility and repeat conditions may differ.') end
        end
        if StepsUI.filters(imgui,ctx) then M.page=1 end
    end
    local active_filters={}
    local u=ctx.config.ui
    if M.region[1]~=0 then local log=D.logs[region_ids[M.region[1]+1]];if log and log.name then active_filters[#active_filters+1]=log.name else M.region[1]=0 end end
    if M.filter[1]==1 then active_filters[#active_filters+1]='completed' elseif M.filter[1]==3 then active_filters[#active_filters+1]='pinned' end
    if ctx.config.quest_steps.guides_only[1] then active_filters[#active_filters+1]='walkthroughs' end
    if u.quest_zone[1] then active_filters[#active_filters+1]='zone' end
    if u.quest_reward[1]~=0 or u.quest_repeat[1]~=0 or u.quest_activity[1]~=0 then active_filters[#active_filters+1]='rewards / activity' end
    if ctx.config.quest_steps.level_filter[1]~=0 then active_filters[#active_filters+1]='level' end
    if M.filter[1]==1 then
        wrapped(muted,'Completion history | region, search and Hide choices apply.')
        Help.tip(imgui,'Level, zone, reward and walkthrough filters only apply to other views. They cannot remove completed history here.')
        local port=region_ids[M.region[1]+1] or 0
        local received,total=0,0
        for p in pairs(D.logs) do
            if port==0 or port==p then
                if ctx.state.completed[p] then received=received+1;total=total+#D.ids(ctx.state,'completed',p) end
            end
        end
        if received==0 then wrapped(amber,'Completion journal not received. Zone once with MogJournal loaded, then check /pq logs.')
        else wrapped(muted,total..' completed quest flags in '..received..' journal sections; hidden choices may reduce this list.') end
    end
    if #active_filters>0 then
        wrapped(amber,'Filters: '..table.concat(active_filters,', '))
        if imgui.Button('Clear extra filters##quests') then
            M.clear_extra_filters(ctx)
        end
    end
    local rows=M.rows(ctx,region_ids[M.region[1]+1] or 0,M.filter[1],M.search[1])
    local level=Steps.level(AshitaCore)
    imgui.TextColored(muted,string.format('%d quests | Alphabetical',#rows))
    -- Bound native ImGui submissions as well as metadata work. Paging uses
    -- ordinary buttons/selectables, so older Ashita bindings retain keyboard
    -- navigation without depending on an unavailable ListClipper/Nav API.
    local page_size=32
    local paged=M.filter[1]==2 and #rows>page_size
    local pages=paged and math.ceil(#rows/page_size) or 1
    local owner=ctx.config
    local owner_id=tostring(ctx.state.owner)..'|'..tostring(ctx.config.quest_shares and ctx.config.quest_shares.owner)..'|'..tostring(ctx.config.mog_rank and ctx.config.mog_rank.owner)
    if M.quest_list_owner~=owner or M.quest_list_owner_id~=owner_id then
        M.page=1;M.quest_list_view={reset_scroll=true};M.quest_list_owner=owner;M.quest_list_owner_id=owner_id
    end
    if M.filter[1]==2 then M.page=math.max(1,math.min(pages,M.page or 1)) end
    if paged then
        -- One measured row: direct page choice plus native previous/next buttons.
        -- The hidden Combo label cannot extend beyond the available width.
        local available=Theme.available_width(imgui,ctx.config.ui.width[1])
        local function width(value,fallback)
            if type(value)=='number' then return value end
            local ok,x=pcall(function() return value.x or value[1] end)
            return ok and type(x)=='number' and x or fallback
        end
        local padding,spacing=7,6
        if type(imgui.GetStyle)=='function' then
            local ok,style=pcall(imgui.GetStyle)
            if ok and style then
                local good,p,s=pcall(function() return style.FramePadding,style.ItemSpacing end)
                if good then padding=width(p,padding);spacing=width(s,spacing) end
            end
        end
        local arrow_width=math.max(width(imgui.CalcTextSize('<'),16),width(imgui.CalcTextSize('>'),16))+2*padding
        if imgui.Button('<##quest_page_previous',{arrow_width,0}) then M.page=math.max(1,M.page-1) end
        Help.tip(imgui,'Previous quest page')
        imgui.SameLine()
        if M.quest_page_count~=pages then
            local options={}
            for page=1,pages do options[#options+1]=string.format('Page %d / %d',page,pages) end
            M.quest_page_options=table.concat(options,'\0')..'\0\0';M.quest_page_count=pages
        end
        local jump={M.page-1}
        imgui.SetNextItemWidth(math.max(1,available-2*arrow_width-2*spacing))
        if imgui.Combo('##quest_page_jump',jump,M.quest_page_options) then M.page=math.max(1,math.min(pages,jump[1]+1)) end
        Help.tip(imgui,string.format('Quests %d-%d of %d. Choose any page directly. Search checks the entire catalog.',(M.page-1)*page_size+1,math.min(#rows,M.page*page_size),#rows))
        imgui.SameLine()
        if imgui.Button('>##quest_page_next',{arrow_width,0}) then M.page=math.min(pages,M.page+1) end
        Help.tip(imgui,'Next quest page')
    end
    local q=ctx.config.quest_steps
    local completed=M.filter[1]==1
    local list_key=table.concat({M.region[1],M.filter[1],M.search[1],tostring(not completed and q.guides_only[1]),completed and 0 or q.level_filter[1],q.level_basis[1],q.level_window[1],tostring(not completed and u.quest_zone[1]),completed and 0 or u.quest_reward[1],completed and 0 or u.quest_repeat[1],completed and 0 or u.quest_activity[1]},'|')
    M.quest_list_view=ListBrowserUI.sync(M.quest_list_view,M.page,list_key)
    ListBrowserUI.prepare(imgui,M.quest_list_view)
    local first=paged and (M.page-1)*page_size+1 or 1
    local last=paged and math.min(#rows,first+page_size-1) or #rows
    if begin_list('QuestList',ctx.config.ui.list_height[1]) then
    ListBrowserUI.scroll(imgui,M.quest_list_view)
    for index=first,last do
        local row=rows[index]
        -- Separate complete quest rows without changing their controls or colors.
        if index>first then imgui.Dummy({0,6}) end
        local pinned=ctx.config.goals[row.key] and '* ' or ''
        if quest_link(pinned..Assist.title(ctx.config,row.key,row.name)..'##quest_'..row.key,M.selected==row.key,Assist.helping(ctx.config,row.key) and Theme.colors.helper or nil) then M.selected=row.key;M.quest_focus=false end
        -- Every row in this bounded page remains in native ImGui navigation,
        -- but offscreen one-line metadata does not need to be built.
        -- A real layout item measures visibility independently of its title,
        -- including a metadata line whose title has scrolled above the child.
        local draw_metadata=true
        local all_catalog=M.filter and M.filter[1]==2
        if all_catalog and type(imgui.GetCursorPosY)=='function'
            and type(imgui.SetCursorPosY)=='function' and type(imgui.GetTextLineHeight)=='function'
            and type(imgui.IsItemVisible)=='function' then
            local y=imgui.GetCursorPosY()
            imgui.Dummy({0,imgui.GetTextLineHeight()})
            draw_metadata=imgui.IsItemVisible()
            if draw_metadata then imgui.SetCursorPosY(y) end
        end
        if draw_metadata then
            local info=Steps.level_summary(row.key,level)
            local label=(not all_catalog or not ctx.config.ui.compact[1]) and status(ctx,row.key) or nil
            QuestListMetadata.draw(imgui,Journal.data[row.key],info,Steps.guides[row.key],info.below_minimum and amber or muted,not ctx.config.ui.compact[1] and (D.logs[row.port].name..' | '..label) or nil)
        end
    end
    if #rows==0 then imgui.TextWrapped('No quests match. Try All catalog, clear quest / level filters, restore hidden categories in Settings, or zone to receive your journal.') end
    end
    imgui.EndChild()
    if M.selected then
        local p,id=split(M.selected)
        local g=ctx.config.goals[M.selected]
        details(ctx,{key=M.selected,port=p,id=id,name=g and ctx.goal_name(g) or ctx.quest_name(p,id)})
    end
end
local function ability_status(def)
    local owned=RF.ability(def)
    local name=def.key_item_name or ('Ability #'..tostring(def.key_item))
    if not def.key_item or def.key_item==0 then return end
    wrapped(owned==true and green or amber,name..(owned==true and ' | OK' or owned==false and ' | MISSING' or ' | ?'))
end
local function food_panel(ctx,def,key)
    if def.craft~='Cooking' and not Food.data[def.result_id] then return end
    if not imgui.CollapsingHeader('Food & drink effects##'..key,32) then return end
    wrapped(muted,'Food and drink effects | Phoenix source where available; references otherwise. Resting recovery is separate from Regen/Refresh. Percent bonuses depend on your stats and listed caps.')
    for _,output in ipairs(Food.groups(def)) do
        wrapped(accent,output.label..' | '..output.name)
        local value=Food.get(ctx.config,output.id)
        if value then
            wrapped(muted,Food.duration(value.duration)..' | '..value.origin)
            wrapped(muted,value.text~='' and value.text or 'Stats not entered')
            if value.note~='' then wrapped(amber,value.note) end
        else wrapped(muted,'Effects unmapped. Not every Cooking output is edible.') end
        if imgui.CollapsingHeader('Edit food stats##'..key..'_'..output.id) then
            local edit=Food.edit(ctx.config,output.id)
            if imgui.Checkbox('Use manual values##'..key..'_'..output.id,edit.enabled) then ctx.save() end
            if imgui.InputText('Stats##'..key..'_'..output.id,edit.text,512) then ctx.save() end
            if imgui.InputInt('Duration (seconds)##'..key..'_'..output.id,edit.duration) then
                edit.duration[1]=math.max(0,edit.duration[1]);ctx.save()
            end
            wrapped(muted,'0 duration = unknown. Changes apply to this output item in every recipe; HQ variants have separate values.')
            if imgui.Button('Reset food override##'..key..'_'..output.id) then ctx.config.food_overrides[tostring(output.id)]=nil;ctx.save() end
        end
    end
end
local function garden_panel(ctx,id,key)
    local d=Garden.get(ctx.config,id)
    if d then
        wrapped(d.only and amber or muted,d.only and 'GARDEN ONLY* | manually confirmed' or 'GARDEN | alternative source')
        wrapped(muted,'Seed: '..(d.seed~='' and d.seed or '?'))
        wrapped(muted,'Feed 1: '..(d.feed1~='' and d.feed1 or '?')..' | Feed 2: '..(d.feed2~='' and d.feed2 or '?'))
        wrapped(muted,'Yield: '..(d.yield~='' and d.yield or '?')..' / pot when this crop is harvested')
        if d.manual then wrapped(muted,'Manual Phoenix values; reset to restore reference.')
        else wrapped(amber,'Reference path and yield; harvest chance is not predicted. Phoenix settings may differ.') end
        wrapped(muted,'Feed when prompted. None = skip that feed; N/A = no second feed. Other harvests or failed plants can yield none of this crop.')
    end
    if imgui.CollapsingHeader('Edit gardening##'..key..'_'..id) then
        local e=Garden.edit(ctx.config,id)
        if imgui.Checkbox('Use manual gardening##'..key..'_'..id,e.enabled) then ctx.save() end
        if imgui.Checkbox('GARDEN ONLY (confirmed on Phoenix)##'..key..'_'..id,e.only) then ctx.save() end
        wrapped(muted,'Only applies with manual gardening enabled. Means production source; AH/player trades remain possible. No mapped vendor does not prove garden-only.')
        for _,f in ipairs({{'seed','Seed / cutting'},{'feed1','Feed 1'},{'feed2','Feed 2'},{'yield','Yield / pot'}}) do
            if imgui.InputText(f[2]..'##garden_'..key..'_'..id,e[f[1]],128) then ctx.save() end
        end
        if imgui.Button('Reset gardening##'..key..'_'..id) then ctx.config.gardening[tostring(id)]=nil;ctx.save() end
    end
end
local function source_panel(ctx,def,key,flat)
    if flat then
        local ids={};for id in pairs(def.items) do ids[#ids+1]=tonumber(id) end
        table.sort(ids,function(a,b)return (def.names[a] or tostring(a))<(def.names[b] or tostring(b))end)
        if M.source_key~=key then M.source_key=key;M.source_item=nil;M.source_options=false end
        local valid=false;for _,id in ipairs(ids) do if id==M.source_item then valid=true end end
        if not valid then M.source_item=ids[1] end
        for _,id in ipairs(ids) do
            if quest_link((def.names[id] or ctx.item_name(id))..ItemCategories.suffix(id)..Garden.badge(ctx.config,id).."##ingredient_"..key.."_"..id,M.source_item==id) then M.source_item=id;M.source_options=false end
        end
        imgui.Separator()
        local id=M.source_item;if not id then return end
        local sources=ingredient_sources[id]
        wrapped(ItemCategories.get(id) and amber or accent,(def.names[id] or ctx.item_name(id))..ItemCategories.suffix(id))
        local age=CQ.seen and math.max(0,math.floor((os.time()-CQ.seen)/60)) or nil
        wrapped(muted,CQ.fresh() and ('Conquest updated '..age..'m ago') or 'Conquest unknown / stale — open /rmap to refresh')
        if not sources then wrapped(muted,"No mapped vendor/farm source yet. Missing data does not mean garden-only.") end
        for index,source in ipairs(Vendors.expand(sources)) do
            local location=Vendors.location(source)
            if source.kind=="BUY" then
                local status,reason=CQ.vendor(source,ctx.config)
                wrapped(status=="AVAILABLE" and green or amber,"BUY | "..status.." | "..source.name)
                local ref=Vendors.data[source.name]
                Help.tip(imgui,reason.."\nHours: "..(ref and ref.hours or "Unknown").." | Holiday: "..(ref and ref.holiday or "Unknown")..(source.region and ("\nRequires "..CQ.regions[source.region].." controlled by "..CQ.nations[source.nation+1]) or "").."\nAVAILABLE checks Conquest conditions, not current shop stock or opening hours.")
                wrapped(muted,location)
                if source.location_note then Help.tip(imgui,source.location_note) end
                if def.kind=='craft' and source.stock_note then Help.tip(imgui,source.stock_note) end
                wrapped(muted,Vendors.price(ctx.config,id,source,def.items[tostring(id)] or 1))
                if M.source_options then
                    CQ.draw_region(imgui,ctx.config,source,key.."_"..id.."_"..index,ctx.save)
                    Vendors.draw(imgui,ctx,id,source,def.items[tostring(id)] or 1,key.."_"..id.."_"..index)
                end
            else wrapped(muted,source.kind.." | "..source.name.." | "..location) end
            imgui.Spacing()
        end
        local garden=Garden.get(ctx.config,id)
        if garden then
            wrapped(accent,"Gardening")
            wrapped(muted,garden.seed.." | Feed: "..garden.feed1.." / "..garden.feed2)
            Help.tip(imgui,"Yield: "..garden.yield.." / pot when this crop is harvested. Feed when prompted. None means skip; N/A means no second feed. Values may differ on Phoenix; this is not a live plant tracker.")
        end
        if imgui.Button((M.source_options and "Close source options" or "Prices / source options").."##"..key) then M.source_options=not M.source_options end
        Help.tip(imgui,"Save an observed vendor price, adjust Conquest overrides, or edit gardening notes. Hover vendor status for hours and requirements.")
        if M.source_options then garden_panel(ctx,id,key) end
        return
    end
    if not imgui.CollapsingHeader('Ingredient sources##'..key) then return end
    wrapped(muted,'Reference prices/schedules; PhoenixXI differences possible. AVAILABLE = conquest conditions met, not open now or in stock.')
    local age=CQ.seen and math.max(0,math.floor((os.time()-CQ.seen)/60)) or nil
    wrapped(muted,CQ.fresh() and ('Conquest snapshot '..age..'m ago') or 'Conquest ? / stale - open /rmap to refresh')
    local ranks={}
    for nation=0,2 do
        local label,origin=CQ.rank_label(ctx.config,nation)
        ranks[#ranks+1]=CQ.nations[nation+1]..' '..label..(origin=='Manual' and ' [M]' or '')
    end
    wrapped(muted,table.concat(ranks,' | '))
    local ids={};for id in pairs(def.items) do ids[#ids+1]=tonumber(id) end;table.sort(ids)
    for _,id in ipairs(ids) do
        if imgui.CollapsingHeader((def.names[id] or ctx.item_name(id))..ItemCategories.suffix(id)..Garden.badge(ctx.config,id)..'##source_'..key..'_'..id) then
            local sources=ingredient_sources[id]
            if not sources then wrapped(muted,'No mapped vendor/farm source yet. Check gardening below; missing data does not imply exclusivity.')
            else
                for source_index,source in ipairs(Vendors.expand(sources)) do
                    local location=Vendors.location(source)
                    if source.kind=='BUY' then
                        local status,reason=CQ.vendor(source,ctx.config)
                        wrapped(status=='AVAILABLE' and green or amber,'BUY | '..status..' | '..source.name)
                        wrapped(muted,location)
                        if source.location_note then Help.tip(imgui,source.location_note) end
                        if def.kind=='craft' and source.stock_note then Help.tip(imgui,source.stock_note) end
                        if source.region then wrapped(muted,'Requires '..CQ.regions[source.region]..' -> '..CQ.nations[source.nation+1]) end
                        if source.rank and source.rank<3 then wrapped(muted,CQ.nations[source.nation+1]..' rank <= '..source.rank..(source.citizen and ' | citizens only' or '')) end
                        wrapped(muted,reason)
                        CQ.draw_region(imgui,ctx.config,source,key..'_'..id..'_'..source_index,ctx.save)
                        Vendors.draw(imgui,ctx,id,source,def.items[tostring(id)] or 1,key..'_'..id..'_'..source_index)
                    else wrapped(muted,source.kind..' | '..source.name..' | '..location) end
                end
            end
            garden_panel(ctx,id,key)
        end
    end
end
local conquest_region={0}
local function conquest_settings(ctx)
    if not imgui.CollapsingHeader('Conquest / source conditions') then return end
    wrapped(muted,'Open /rmap to receive live conquest data. Passive detection only; snapshots expire after 30m or zoning. Manual overrides persist until reset.')
    for nation=0,2 do
        local label,origin=CQ.rank_label(ctx.config,nation)
        wrapped(muted,CQ.nations[nation+1]..' | rank '..label..' | '..origin)
        if imgui.Combo('Rank##nation_'..nation,ctx.config.conquest.ranks[tostring(nation)],'Auto\0First\0Second\0Third\0\0') then ctx.save() end
    end
    imgui.Combo('Region##conquest',conquest_region,table.concat(CQ.regions,'\0')..'\0\0')
    local region=conquest_region[1]+1
    local owner,origin=CQ.owner(ctx.config,region)
    local label=owner==nil and '?' or owner==-1 and 'Neutral' or owner==3 and 'Beastmen' or CQ.nations[owner+1]
    wrapped(muted,'Owner: '..label..' | '..origin)
    if imgui.Combo('Owner override',ctx.config.conquest.regions[tostring(region)],"Auto\0Neutral\0San d'Oria\0Bastok\0Windurst\0Beastmen\0\0") then ctx.save() end
    if imgui.Button('Reset conquest overrides') then
        for _,value in pairs(ctx.config.conquest.regions) do value[1]=0 end
        for _,value in pairs(ctx.config.conquest.ranks) do value[1]=0 end
        ctx.save()
    end
end
local function pinned_recipes(ctx)
    local keys={}
    for key in pairs(ctx.config.recipe_pins) do
        local def=Q.definitions[key]
        if def and def.kind=='craft' and (not P.hidden(ctx.config,'uses',key) or require('quest_share').recipe_visible(ctx.config,key)) then keys[#keys+1]=key end
    end
    table.sort(keys,function(a,b) return Q.definitions[a].name<Q.definitions[b].name end)
    if #keys==0 then return 0 end
    imgui.TextColored(accent,'RECIPES | '..#keys)
    for _,key in ipairs(keys) do
        local def=Q.definitions[key]
        local progress=Q.progress(def,ctx.counts)
        local hq=RF.hq(def,ctx.config)
        wrapped(accent,def.name)
        wrapped(muted,string.format('%s %d | %s',def.craft,def.cap,hq.summary))
        imgui.TextColored(Theme.material_color(progress.main_ready,progress.ready),ctx.counts and (progress.ready and (progress.main_batches..' ready / '..progress.batches..' owned synths | '..I.ready_label(progress.ready,progress.main_ready)) or (#progress.missing..' ingredient types short')) or 'Inventory ?')
        local skill_label,skill_detail,can_skill=RF.skillup(def,ctx.config)
        wrapped(can_skill and green or muted,skill_label..' | '..skill_detail)
        ability_status(def)
        if imgui.Button('Open recipe##'..key) then ctx.open_recipe(key) end
        imgui.SameLine()
        ShareUI.actions(imgui,ctx,key,'pinned_recipe_')
        if imgui.Button('Unpin recipe##'..key) then ctx.config.recipe_pins[key]=nil;require('quest_share').end_recipe(ctx.config,key);ctx.save() end
        imgui.Separator()
    end
    return #keys
end
local function pinned(ctx)
    local recipe_count=pinned_recipes(ctx)
    local bagging_count=require('ninja_tool_bundling_ui').pinned(imgui,ctx)
    local mission_count=0
    for _,r in ipairs(Missions.data.rows) do
        if ctx.config.mission_pins[r.key]==true then
            mission_count=mission_count+1
            if mission_count==1 then wrapped(accent,'MISSIONS') end
            local s=Missions.status(ctx.state,r.key)
            wrapped(accent,r.number..' '..r.name)
            wrapped(s.completed and green or s.skipped and Theme.colors.optional or muted,Missions.data.campaign_by_key[r.group].name..' | '..s.label)
            if imgui.Button('Open mission##'..r.key) then M.open_tracker_row(ctx,{kind='mission',key=r.key}) end
            require('show_in_tree_ui').draw(imgui,ctx,'mission',r.key)
            imgui.SameLine()
            if imgui.Button('Unpin mission##'..r.key) then require('missions').set_pinned(ctx.config,ctx.state,r.key,false);require('mission_assist').finish(ctx.config,r.key);ctx.save() end
            imgui.Separator()
        end
    end
    local rows=M.rows(ctx,0,3,'')
    if #rows==0 and recipe_count+mission_count+bagging_count>0 then return end
    if #rows==0 then imgui.TextWrapped('No visible pins. Pin from Quests, Missions or Items, clear quest / level filters, or restore hidden categories in Settings.');return end
    imgui.TextColored(muted,string.format('%d pinned | Alphabetical',#rows))
    if begin_list('PinnedList',ctx.config.ui.list_height[1]) then
    for _,r in ipairs(rows) do
        local label,color=status(ctx,r.key)
        imgui.TextColored(Assist.helping(ctx.config,r.key) and Theme.colors.helper or accent,Assist.title(ctx.config,r.key,r.name))
        imgui.TextColored(color,D.logs[r.port].name..' | '..label)
        StepsUI.summary(imgui,ctx,r.key)
        local _,ready,main_ready=I.requirements(ctx.config.goals[r.key].requirements,ctx.counts,ctx.config.goals[r.key].requirement_mode)
        if ctx.config.ui.compact[1] then imgui.TextColored(Theme.material_color(main_ready,ready),I.ready_label(ready,main_ready)) end
        if not ctx.config.ui.compact[1] or imgui.CollapsingHeader('Details / controls##'..r.key) then
        controls(ctx,'uses',r.key)
        requirements(ctx,ctx.config.goals[r.key])
        if imgui.Button('Edit##'..r.key) then StepsUI.reset();M.selected=r.key;M.quest_focus=true;M.nearby_mode={false};M.tab='Quests' end
        imgui.SameLine()
        if imgui.Button('Unpin##'..r.key) then ctx.config.goals[r.key]=nil;ctx.save() end
        StepsUI.draw(imgui,ctx,r.key)
        end
        imgui.Separator()
    end
    end
    imgui.EndChild()
end
local craft_choices=require('recommendation_notifications').crafts
local craft_menu=table.concat(craft_choices,'\0')..'\0\0'
local function craft_selection(ctx)
    local expanded=imgui.CollapsingHeader('Enabled crafts')
    Help.tip(imgui,'Choose any mix. Auto enables character skills above 0. Checking a craft saves an On/Off override. Recipe pins stay available.')
    if not expanded then return end
    if imgui.Button('All##crafts') then
        for _,name in ipairs(RF.crafts) do ctx.config.craft_enabled_mode[name][1]=1 end
        ctx.config.ui.craft_filter[1]=0;ctx.save()
    end
    imgui.SameLine()
    if imgui.Button('None##crafts') then
        for _,name in ipairs(RF.crafts) do ctx.config.craft_enabled_mode[name][1]=2 end
        ctx.config.ui.craft_filter[1]=0;ctx.save()
    end
    imgui.SameLine()
    if imgui.Button('Auto##crafts') then
        for _,name in ipairs(RF.crafts) do ctx.config.craft_enabled_mode[name][1]=0 end
        ctx.config.ui.craft_filter[1]=0;ctx.save()
    end
    RF.ensure(ctx.config)
    for _,name in ipairs(RF.crafts) do
        local auto=ctx.config.craft_enabled_mode[name][1]==0
        local label=name..' '..tostring(RF.live[name] or '?')..(auto and ' (auto)' or '')
        if imgui.Checkbox(label..'##enabled',ctx.config.craft_enabled[name]) then
            ctx.config.craft_enabled_mode[name][1]=ctx.config.craft_enabled[name][1] and 1 or 2
            ctx.config.ui.craft_filter[1]=0;ctx.save()
        end
    end
end
local function level_editor(ctx)
    imgui.Combo('Edit craft level',M.level_edit,table.concat(RF.crafts,'\0')..'\0\0')
    local name=RF.crafts[M.level_edit[1]+1]
    imgui.TextColored(muted,'Character '..name..': '..(RF.live[name]~=nil and tostring(RF.live[name]) or 'Awaiting character data'))
    if imgui.Checkbox('Override character level##'..name,ctx.config.craft_override[name]) then
        if ctx.config.craft_override[name][1] and ctx.config.craft_levels[name][1]<0 then ctx.config.craft_levels[name][1]=RF.live[name] or 0 end
        ctx.save()
    end
    if ctx.config.craft_override[name][1] then
        if imgui.InputInt('Manual '..name,ctx.config.craft_levels[name]) then
            ctx.config.craft_levels[name][1]=math.max(0,math.min(110,ctx.config.craft_levels[name][1]))
            ctx.save()
        end
    end
    if imgui.Checkbox('Advanced support for '..name..' (+8)',ctx.config.craft_support[name]) then ctx.save() end
    Help.tip(imgui,'Include primary-craft recipes up to 8 levels above your craft level instead of 5. Subcrafts use +5. This is a filter preference; active support is not detected in game.')
    if imgui.InputInt('HQ skill bonus##'..name,ctx.config.craft_hq_bonus[name]) then
        ctx.config.craft_hq_bonus[name][1]=math.max(0,math.min(30,ctx.config.craft_hq_bonus[name][1]));ctx.save()
    end
    Help.tip(imgui,'Manually enter active equipment/support skill not included in your displayed level. Not auto-detected. The recipe-filter support checkbox does not add an HQ bonus.')
    local skill,source=RF.effective(ctx.config,name)
    local gap=ctx.config.craft_support[name][1] and 8 or 5
    imgui.TextColored(amber,skill and string.format('%s level %d | recipe caps up to %d',source,skill,skill+gap) or 'Level unknown - recipes hidden')
    Help.tip(imgui,'Overrides are saved per craft. Turn off Override character level to use your character level again.')
end
local function dismissed(ctx)
    local expanded=imgui.CollapsingHeader('Hidden / Muted')
    Help.tip(imgui,'Mute keeps entries visible and stops alerts. Hide removes entries from the feed too. Restore clears either choice. Counts, pins and saved progress are kept.')
    if not expanded then return end
    local total=0
    for _,scope in ipairs({'uses','items'}) do
        local keys={};for key in pairs(ctx.config.dismissals[scope]) do keys[#keys+1]=key end
        table.sort(keys)
        for _,key in ipairs(keys) do
            total=total+1
            local def=Q.definitions[key]
            local label
            if scope=='items' then
                label=ctx.item_name(tonumber(key))
                for _,d in pairs(Q.definitions) do if d.names[tonumber(key)] then label=d.names[tonumber(key)];break end end
            else label=def and def.name or ctx.catalog[key] or key end
            imgui.TextColored(amber,label..' | '..P.mode(ctx.config,scope,key))
            if imgui.Button('Restore##'..scope..'_'..key) then P.set(ctx.config,scope,key,nil);ctx.save() end
        end
    end
    if total==0 then imgui.TextColored(muted,'Nothing hidden or muted.') end
end
function M.open_glow_test(config)
    M.ensure(config)
    config.visible[1]=true;M.tab='Settings'
    M.glow_test={config=config,state=require('npc_glow_test_ui').new()}
end
local function options(ctx)
    if M.glow_test and M.glow_test.config==ctx.config then
        if imgui.Button('Back to settings##pq_glow_test') then M.glow_test=nil
        else require('npc_glow_test_ui').draw(imgui,M.glow_test.state);return end
    end
    if imgui.Button('NPC Glow Preview##pq_glow_test') then M.open_glow_test(ctx.config);return end
    require('npc_model_glow').draw(imgui,ctx,AshitaCore)
    local u=ctx.config.ui
    imgui.TextColored(muted,'Hover a setting for help.')
    TrackerUI.settings(ctx)
    require('mog_rank_ui').settings(imgui,ctx)
    require('alt_inventory_ui').settings(imgui,ctx)
    imgui.TextColored(accent,'Appearance')
    Help.fit(imgui,'Theme')
    if imgui.Combo('Theme',u.theme,Theme.menu) then ctx.save() end
    Help.tip(imgui,'Choose the appearance for this character. Other addon windows keep their own theme. Your last tab, quest view, filters and selection are remembered; search text clears on reload.')
    if imgui.Checkbox('Compact layout',u.compact) then ctx.save() end
    Help.tip(imgui,'Use tighter spacing and fold less-used controls into sections. Quest objectives and route cautions stay visible.')
    Help.fit(imgui,'Menu background')
    if imgui.Combo('Menu background',Classic.ensure(u),Classic.menu) then ctx.save() end
    Help.tip(imgui,'Choose a solid classic XI-style background for the PhoenixQuest menu. Current restores your theme and opacity. MogJournal is separate.')
    if not Classic.get(u) then
        Help.fit(imgui,'Background opacity')
        if imgui.SliderFloat('Background opacity',u.opacity,0.25,1,'%.2f') then ctx.save() end
        Help.tip(imgui,'Change the PhoenixQuest menu background opacity.')
    end
    if imgui.Button('Reset appearance') then u.theme[1]=0;u.compact[1]=true;u.opacity[1]=.96;u.window_skin[1]=0;ctx.save() end
    Help.tip(imgui,'Restore the default theme, background, opacity and compact layout. Keeps quest progress and tracker preferences.')
    require('npc_marker_style').draw(imgui,ctx)
    if imgui.CollapsingHeader('Window size and position') then
    if imgui.Button('Fit compact window') then u.width={440};u.height={520};u.compact[1]=true;M.apply_size=true;ctx.save() end
    Help.tip(imgui,'Set the detail window to 440 by 520 pixels and enable compact layout.')
    Help.fit(imgui,'Width')
    if imgui.SliderInt('Width',u.width,360,1000) then M.apply_size=true;ctx.save() end
    Help.tip(imgui,'Width of the detail/configuration window in pixels.')
    Help.fit(imgui,'Height')
    if imgui.SliderInt('Height',u.height,300,1000) then M.apply_size=true;ctx.save() end
    Help.tip(imgui,'Height of the detail/configuration window in pixels. Long content scrolls inside it.')
    Help.fit(imgui,'List height')
    if imgui.SliderInt('List height',u.list_height,80,400) then ctx.save() end
    Help.tip(imgui,'Height of scrollable quest and item lists within the detail window.')
    if imgui.Checkbox('Lock position and size',u.locked) then ctx.save() end
    Help.tip(imgui,'Prevent moving or resizing the detail window. When unlocked, drag its title bar to move or an edge to resize. The tracker has a separate lock.')
    if imgui.Button('Reset window size') then u.width={440};u.height={520};u.locked={false};M.apply_size=true;ctx.save() end
    Help.tip(imgui,'Restore the 440 by 520 detail-window size and unlock it.')
    end
    if M.recommendation_settings then
        if type(imgui.SetNextItemOpen)=='function'then imgui.SetNextItemOpen(true)end
        M.recommendation_settings=nil
    end
    if imgui.CollapsingHeader('Notifications') then
    if imgui.Checkbox('Item-ready chat notifications',u.notifications) then ctx.save() end
    Help.tip(imgui,'Show chat alerts when watched item requirements become ready. Readiness does not confirm other quest prerequisites.')
    if imgui.Checkbox('Item-use chat alerts',u.item_alerts) then ctx.save() end
    Help.tip(imgui,'Short item-use alerts for new inventory gains after loading settles. At most 3 lines per 30 seconds; no catch-up spam. Hidden or muted entries do not alert. Full details remain in Items.')
    imgui.Spacing();require('quest_progress_notifications_ui').settings(imgui,ctx)
    imgui.Spacing();require('recommendation_notifications_ui').settings(imgui,ctx)
    end
    if imgui.CollapsingHeader('Quest step detection') then
        Help.fit(imgui,'Step detection')
        local detection=StepDetection.ensure(ctx.config)
        if imgui.Combo('Step detection',detection.mode,StepDetection.menu) then detection.mode_explicit=true;ctx.save() end
        Help.tip(imgui,'Automatic is the default; manual checkoffs remain available for missed or unmapped steps. Older unmarked Suggest settings move to Automatic once because older releases did not record whether Suggest was chosen. Choose Suggest here to keep review enabled. Changing mode does not replay old pending observations. A new validated owner-bound no-XP match can advance them in Automatic; otherwise use Apply or a manual check.\n\nOff disables all new observations. In either enabled mode, explicitly mapped quest acceptance/completion and independently verified prior-state proof advance only their proven steps without historical XP. Suggest leaves other intermediate evidence for you to apply; Automatic applies those mapped matches too. Undo is under Progress controls.\n\nOnly registered proof applies: quest-start popups, scene openings and unmapped journal bits do not infer hidden stages. Wildcat conversations use the separate option below. Other unmapped steps require manual checkoff.\n\nIgnored, dismissed or undone observations stay ignored after reload. Existing manual progress is preserved.')
        if imgui.Checkbox('Advance after Wildcat conversations',require('wildcat_observer').ensure(ctx.config).automatic) then ctx.save() end
        Help.tip(imgui,'On by default for all 80 mapped Wildcat NPCs. Uses your own badge-flash message plus the NPC identity, or an exact conversation finish and server response. Keeps manual checks. Previously finished conversations need a one-time manual check. Step detection Off also disables this. /pq wildcat shows recent detection details.')
    end
    if M.open_crafting and type(imgui.SetNextItemOpen)=='function' then imgui.SetNextItemOpen(true);M.open_crafting=false end
    if imgui.CollapsingHeader('Crafting preferences') then
    if imgui.Checkbox('Show crafting uses',u.show_crafts) then ctx.save() end
    Help.tip(imgui,'Include crafting recipes among inventory item uses. Choose which crafts to show below; saved recipe pins are retained.')
    craft_selection(ctx)
    if imgui.CollapsingHeader('Craft levels and support') then level_editor(ctx) end
    end
    dismissed(ctx)
    StepsUI.restore(imgui,ctx)
    conquest_settings(ctx)
    if imgui.CollapsingHeader('Diagnostics') then
        imgui.Text(ctx.summary())
        Help.tip(imgui,'Quest completion uses observed journal flags or a labeled manual record. Mapped checkpoints can be detected; other steps need manual checkoff. Recipe details use character craft levels when available, with manual overrides labeled. Inventory readiness counts materials, not every prerequisite. Item uses cover a limited catalog.')
        for _,p in ipairs(region_ids) do if p~=0 then
            imgui.Text(D.logs[p].name..': '..(ctx.state.active[p] and 'active received' or 'active waiting')..' / '..(ctx.state.completed[p] and 'completed received' or 'completed waiting'))
        end end
    end
end
local function use_summary(match)
    local d,p=match.definition,match.progress
    if d.event=='seasonal' then return 'Seasonal treat | availability not read' end
    if d.kind=='event' then return 'Event trigger owned | entry not checked' end
    if d.set_label then return string.format('%d / %d parts collected',p.have,p.total) end
    if d.relationship_only then return 'Related items | requirements incomplete' end
    if d.kind=='craft' then return string.format('%s %d | %d/%d ingredients | %d ready / %d owned synths',d.craft,d.cap,p.have,p.total,p.main_batches,p.batches) end
    if d.repeatable then return string.format('%d ready / %d owned turn-ins | %s',p.main_batches,p.batches,I.ready_label(p.ready,p.main_ready)) end
    return p.ready and I.ready_label(p.ready,p.main_ready) or 'More items needed'
end
-- A single return bookmark for explicit Inventory Uses actions, not global history.
local function remember_inventory_uses()
    M.inventory_use_return={key=M.use_selected,page=M.use_page,scroll=M.inventory_use_scroll or 0}
end
local function return_inventory_uses()
    local bookmark=M.inventory_use_return
    if not bookmark then return end
    M.tab='Items';M.item_mode='uses';M.use_focus=false
    M.use_selected=bookmark.key;M.use_page=bookmark.page
    M.inventory_use_restore_scroll=bookmark.scroll;M.inventory_use_return=nil
end
local function item_details(ctx,selected)
    local u=ctx.config.ui
    imgui.Separator()
    local d,p=selected.definition,selected.progress
    if d.kind~='craft' and d.kind~='event' then
        details(ctx,{key=selected.key,port=d.port,id=d.id,name=d.name})
        return
    end
    if M.item_section_key~=selected.key then M.item_section_key=selected.key;M.item_section='Ingredients' end
    if d.kind=='craft' then CraftVisual.prefix(imgui,d.result_id,d.name)end
    wrapped(accent,d.name)
    if u.compact[1] and d.kind~='craft' then wrapped(Theme.material_color(p.main_ready,p.ready),ctx.counts and use_summary(selected) or 'Inventory unknown') end
    if d.kind=='craft' and ctx.open_item and imgui.Button('Output item / other sources##recipe_output') then ctx.open_item(d.result_id) end
    if d.relationship_only and d.kind~='event' then wrapped(muted,d.note) end
    if d.kind~='craft' then controls(ctx,'uses',selected.key)
    else
        local is_pinned=ctx.config.recipe_pins[selected.key]
        if imgui.Button((is_pinned and 'Unpin recipe##' or 'Pin recipe##')..selected.key) then
            ctx.config.recipe_pins[selected.key]=not is_pinned or nil;if is_pinned then require('quest_share').end_recipe(ctx.config,selected.key)end;ctx.save()
        end
    end
    if d.kind=='craft' then
        ShareUI.actions(imgui,ctx,selected.key,'recipe_')
        if require('quest_share').recipe_visible(ctx.config,selected.key) then
            wrapped(muted,'Shared recipe: visible in MogJournal until unpinned. Uses your ingredients and planned batches.')
        end
        require('ninja_tool_bundling_ui').recipe(imgui,ctx,d,selected.key)
        local sections={'Ingredients','Vendors','Profit'}
        local selected_section=1;for i,name in ipairs(sections) do if name==M.item_section then selected_section=i end end
        local picked=choice_row(ctx,'recipe_section',sections,selected_section)
        if picked then M.item_section=sections[picked] end
        if M.item_section=='Vendors' then source_panel(ctx,d,selected.key,true);return end
        if M.item_section=='Profit' then Profit.draw(imgui,ctx,d,selected.key,true);return end
    end
    if d.event=='seasonal' then
        SeasonalUI.detail(imgui,ctx,selected.key)
        return -- Alternatives are not a HAVE / NEED shopping list.
    elseif d.kind=='event' then Garrison.draw(imgui,ctx,selected.key)
    elseif d.kind~='craft' then
        local label,color=status(ctx,selected.key)
        imgui.TextColored(color,D.logs[d.port].name..' | '..label)
        StepsUI.draw(imgui,ctx,selected.key)
    end
    if d.set_label then
        wrapped(muted,string.format('%d / %d distinct parts',p.have,p.total))
        imgui.ProgressBar(p.have/p.total,{-1,8},'')
        if p.ready then wrapped(Theme.material_color(p.main_ready,p.ready),I.ready_label(true,p.main_ready)..' | Complete remaining quest steps and turn-in.') end
    elseif d.kind=='craft' then
        RecipeDetailUI.overview(imgui,ctx,d,p)
        require('recipe_costs').details(imgui,ctx.config,d,selected.key)
        ability_status(d)
    end
    imgui.TextColored(muted,'HAVE / NEED')
    Help.tip(imgui,'Green: required quantity in Inventory. Amber: owned items need moving from another bag. Gray: missing or unknown. Bag locations follow each item.')
    local ids={};for id in pairs(d.items) do ids[#ids+1]=tonumber(id) end;table.sort(ids)
    local main=I.main(ctx.counts)
    for _,id in ipairs(ids) do
        local n=ctx.counts and (ctx.counts[id] or 0) or nil;local need=d.items[tostring(id)]
        local held=main and (main[id] or 0) or nil
        if d.kind=='craft' then CraftVisual.prefix(imgui,id,d.names[id])end
        wrapped(Theme.material_color(held and held>=need,(n or 0)>(held or 0)),string.format('%s / %d   %s',n and tostring(n) or '?',need,d.names[id])..bag_suffix(ctx.counts,id))
        ItemCategories.badge(imgui,id,amber)
        require('alt_inventory_ui').item(imgui,ctx,id)
        if ctx.open_item and imgui.SmallButton and imgui.SmallButton('Item details##ingredient_item_'..id) then ctx.open_item(id) end
        if d.kind=='craft' then
            local options=Vendors.options(ctx.config,id,Nearby.zone(AshitaCore))
            if #options>0 then
                local first=options[1]
                wrapped(muted,'BUY '..first.status..' | '..first.source.name..' | '..Vendors.location(first.source)..(#options>1 and (' | +'..(#options-1)..' sellers') or ''))
                if imgui.IsItemClicked and imgui.IsItemClicked(0) then
                    M.item_section='Vendors';M.source_key=selected.key;M.source_item=id;M.source_options=false
                end
                local hints={'Click for all vendors and prices. Status checks conditions; current shop stock is not read.'}
                for _,option in ipairs(options) do hints[#hints+1]=Vendors.hint(option) end
                Help.tip(imgui,table.concat(hints,'\n\n'))
            end
        end
        if not u.compact[1] and imgui.CollapsingHeader('Item alerts / visibility##'..id) then controls(ctx,'items',id) end
    end
    if d.kind=='craft' then
        RecipeDetailUI.outputs(imgui,ctx,d)
        food_panel(ctx,d,selected.key)
        if imgui.CollapsingHeader('Recipe alerts / visibility') then controls(ctx,'uses',selected.key) end
    end
    if u.compact[1] and imgui.CollapsingHeader('Item alerts / visibility') then
        for _,id in ipairs(ids) do
            imgui.TextColored(muted,d.names[id]..ItemCategories.suffix(id));controls(ctx,'items',id)
        end
    end
    if d.kind~='craft' then require('guide_notes_ui').group(imgui,ctx,'item:'..selected.key..':quest_notes','Quest notes',{d.note},muted) end
    if d.kind~='craft' and d.kind~='event' then
        if not ctx.config.goals[selected.key] then
            if imgui.Button('Pin quest##'..selected.key) then ctx.config.goals[selected.key]=Q.goal(selected.key);ctx.save() end
        elseif imgui.Button('View pinned##'..selected.key) then StepsUI.reset();M.tab='Pinned' end
    end
    if not u.compact[1] then imgui.Spacing();imgui.TextColored(muted,'Shared inventory counts; items are not reserved between uses.') end
end
local function item_view(ctx,crafting)
    M.craft_scope=M.craft_scope or {0}
    local u=ctx.config.ui
    if M.use_focus and M.use_selected then
        local def=Q.definitions[M.use_selected]
        if def and (not P.hidden(ctx.config,'uses',M.use_selected) or require('quest_share').recipe_visible(ctx.config,M.use_selected)) then
            if imgui.Button(crafting and 'Back to recipes' or 'Back to items') then M.use_focus=false
            else item_details(ctx,{key=M.use_selected,definition=def,progress=Q.progress(def,ctx.counts)});return end
        else M.use_focus=false end
    end
    local toolbar=require('item_catalog_ui')
    local active=(crafting and u.hq_output_filter[1]~=0) or u.craft_filter[1]~=0 or u.material_filter[1]~=0 or u.skillups_only[1] or u.skillup_subcrafts[1] or u.signable_only[1] or u.npc_ingredients[1]~=0 or u.sort_order[1]~=0 or (crafting and M.craft_scope[1]~=0)
    local changed;changed,M.item_filters=toolbar.search_controls(imgui,M.use_search,M.item_filters,'items',active)
    if changed then M.use_page=1 end
    if M.item_filters then
        if crafting then
            if toolbar.filter_field(imgui,'Recipe scope','craft_scope',M.craft_scope,'All recipes\0My skill range\0Inventory suggestions\0\0') then M.use_page=1 end
            Help.tip(imgui,M.craft_scope[1]==0 and 'All bundled recipes, including recipes outside your skill range. Upstream availability is unverified.' or 'Uses your enabled crafts and configured skill range.')
        end
        if crafting then
            if toolbar.filter_field(imgui,'HQ output','recipe_hq_output',u.hq_output_filter,'HQ output: Off\0Any better HQ\0Better HQ1\0Better HQ2\0Better HQ3\0\0') then M.use_page=1;(ctx.save_navigation or ctx.save)() end
            Help.tip(imgui,'Only HQ ranks your current craft levels and configured bonuses can roll, with more items or a different HQ item. HQ ranks are not chance tiers. Same-as-NQ and unknown outputs do not match. Missing known recipe abilities are excluded. Reference data, not a guaranteed result.')
        end
        if crafting or u.show_crafts[1] and u.use_filter[1]~=1 then
            if toolbar.filter_field(imgui,'Craft','items_craft',u.craft_filter,craft_menu) then M.use_page=1;(ctx.save_navigation or ctx.save)() end
            if imgui.Checkbox('Signable',u.signable_only) then M.use_page=1;(ctx.save_navigation or ctx.save)() end
            Help.tip(imgui,require('recipe_signature').help..' Includes recipes with at least one signable NQ or HQ output; see Outputs for the exact ranks. Unknown items are excluded. Other recipe filters still apply. Quest/event uses, pins and alerts are unchanged.')
            if imgui.Checkbox('Skill+',u.skillups_only) then M.use_page=1;(ctx.save_navigation or ctx.save)() end
            Help.tip(imgui,'Skill-ups for the recipe\'s primary craft by default. Craft selection filters primary recipes, not secondary requirements. All required levels must be known and within your selected +5/+8 range; this does not guarantee a skill gain. Material filters still apply. Quest/event entries, pins and MogJournal are unaffected.')
            if imgui.Checkbox('Include subcraft skill-ups',u.skillup_subcrafts) then M.use_page=1;(ctx.save_navigation or ctx.save)() end
            Help.tip(imgui,'Allow SKILL+ from any required subcraft within the selected recipe set. The label names the craft that can gain. Off: only the primary craft qualifies. Saved for both lists and filtered recipe suggestions.')
            if toolbar.filter_field(imgui,'NPC ingredients','items_npc',u.npc_ingredients,'Any source\0NPC routes (incl. conditional)\0Regular routes only\0\0') then M.use_page=1;(ctx.save_navigation or ctx.save)() end
            Help.tip(imgui,'Mapped NPC ingredient routes, excluding crystals. Regular means catalogued regular supply, not buyable now. Conditional includes conquest/access restrictions and uncertain guild stock. Missing sources are excluded, not assumed farm-only. Prices are separate estimates.')
            if toolbar.filter_field(imgui,'Materials','items_materials',u.material_filter,'Any match\0Ready (Inventory)\0Missing 1 ingredient\0Owned (Move items)\0\0') then u.ready_recipes[1]=u.material_filter[1]==1;M.use_page=1;(ctx.save_navigation or ctx.save)() end
        end
        if toolbar.filter_field(imgui,'Sort','items_sort',u.sort_order,(u.skillups_only[1] and 'Default (Skill level descending)' or 'Default (Name)')..'\0Ready first\0Est. cost / synth\0Skill level descending\0Name\0\0') then M.use_page=1;(ctx.save_navigation or ctx.save)() end
        local action=toolbar.controls(imgui,ctx,active and {'Preferences','Clear'} or {'Preferences'},0,'item_filter_actions')
        if action==1 then M.tab='Crafting';M.craft_panel={3}
        elseif action==2 then
            local changed=(crafting and u.hq_output_filter[1]~=0) or u.sort_order[1]~=0 or u.craft_filter[1]~=0 or u.material_filter[1]~=0 or u.ready_recipes[1] or u.skillups_only[1] or u.skillup_subcrafts[1] or u.signable_only[1] or u.npc_ingredients[1]~=0
            if changed then
                if crafting then u.hq_output_filter[1]=0 end
                u.craft_filter[1]=0;u.material_filter[1]=0;u.ready_recipes[1]=false;u.skillups_only[1]=false;u.skillup_subcrafts[1]=false;u.signable_only[1]=false;u.npc_ingredients[1]=0;u.sort_order[1]=0;M.use_page=1
                (ctx.save_navigation or ctx.save)()
            end
        end
    end
    local matches={}
    local craft=craft_choices[u.craft_filter[1]+1] or 'All crafts'
    local query=M.use_search[1]:lower()
    if crafting then
        matches=CraftBrowser.rows(ctx,M.craft_scope[1],craft,query)
    else
        matches=InventoryUseBrowser.rows(ctx,craft,query)
    end
    -- Both browsers return a stable array between input invalidations. Keep the
    -- exact existing comparator and re-sort on a fresh result or sort change.
    M.use_sorted_modes=M.use_sorted_modes or setmetatable({},{__mode='k'})
    if M.use_sorted_modes[matches]~=u.sort_order[1] then
        M.sort_matches(matches,u.sort_order[1],ctx.config)
        M.use_sorted_modes[matches]=u.sort_order[1]
    end
    ListBrowserUI.metadata(imgui,{tostring(#matches)..(crafting and ' recipes' or ' uses'),tostring(#matches)},muted,
        'Select a name for details. View opens the full page. Saved filters remain active when the Filters panel is closed.')
    if not ctx.counts and not crafting then imgui.TextColored(muted,'Waiting for inventory...');return end
    if ctx.counts and ctx.counts._unavailable and #ctx.counts._unavailable>0 then
        if imgui.CollapsingHeader('Some bags unread - known totals only') then wrapped(amber,table.concat(ctx.counts._unavailable,' ')) end
    end
    local pages=math.max(1,math.ceil(#matches/30));M.use_page=math.min(M.use_page,pages)
    if pages>1 then
        M.use_page=ListBrowserUI.pager(imgui,M.use_page,pages,'Previous recipes','Next recipes')
        wrapped(muted,'Page '..M.use_page..' / '..pages)
    end
    local list_key=table.concat({tostring(crafting),M.craft_scope[1],u.use_filter[1],tostring(u.show_crafts[1]),u.craft_filter[1],u.material_filter[1],tostring(u.skillups_only[1]),tostring(u.skillup_subcrafts[1]),tostring(u.signable_only[1]),u.npc_ingredients[1],crafting and u.hq_output_filter[1] or 0,u.sort_order[1],query},'|')
    M.use_list_view=ListBrowserUI.sync(M.use_list_view,M.use_page,list_key)
    if #matches==0 then imgui.TextWrapped(crafting and u.hq_output_filter[1]~=0 and 'No matching better HQ outputs. Check craft levels, bonuses, recipe abilities, or other filters.' or 'No matches. Check craft, Signable, skill-up and material filters, or craft levels and support range.');return end
    local selected
    for _,match in ipairs(matches) do if match.key==M.use_selected then selected=match end end
    if not selected then selected=matches[(M.use_page-1)*30+1];M.use_selected=selected.key end
    ListBrowserUI.prepare(imgui,M.use_list_view,not crafting and M.inventory_use_restore_scroll or nil)
    if begin_list('InventoryUses',u.list_height[1]) then
    if not crafting and M.inventory_use_restore_scroll~=nil then
        if not M.use_list_view.prepared and imgui.SetScrollY then imgui.SetScrollY(M.inventory_use_restore_scroll) end
        M.inventory_use_scroll=M.inventory_use_restore_scroll
        M.inventory_use_restore_scroll=nil;M.use_list_view.reset_scroll=false;M.use_list_view.prepared=false
    elseif ListBrowserUI.scroll(imgui,M.use_list_view) then
        if not crafting then M.inventory_use_scroll=0 end
    elseif not crafting and imgui.GetScrollY then M.inventory_use_scroll=imgui.GetScrollY() end
    for index=(M.use_page-1)*30+1,math.min(M.use_page*30,#matches) do
        ListBrowserUI.gap(imgui,index,(M.use_page-1)*30+1)
        local match=matches[index]
        local d=match.definition
        local tag=d.kind=='craft' and 'CRAFT' or d.kind=='event' and 'EVENT' or 'QUEST'
        local select_row=d.kind=='craft' and CraftVisual.select or ListBrowserUI.select
        if select_row(imgui,(ctx.config.recipe_pins[match.key] and '* ' or '')..d.name..'##use_'..match.key,M.use_selected==match.key,M.use_selected==match.key and accent or Theme.colors.text,d.result_id) then M.use_selected=match.key;M.use_focus=false;selected=match end
        if d.kind=='craft' then
            RecipeListMetadata.draw(imgui,match,ctx.config,ctx.counts,crafting)
        elseif d.kind=='event' then
            wrapped(muted,d.event=='seasonal' and Seasonal.availability(ctx.config) or Garrison.status(ctx.config,match.key,ctx.counts).summary)
        end
        if not u.compact[1] and d.kind~='craft' then imgui.TextColored(muted,tag..'  |  '..use_summary(match)) end
    end
    end
    imgui.EndChild()
    if not crafting then
        local action=ShareUI.action_row(imgui)
        local d=selected.definition
        if d.kind=='craft' then
            if action('View recipe##inventory_use_view') then remember_inventory_uses();ctx.open_recipe(selected.key) end
        elseif d.kind~='event' then
            if action('View quest##inventory_use_view') then remember_inventory_uses();ctx.open_quest(selected.key) end
        end
        local target=require('quest_share').targets.get(selected.key)
        if target and ctx.share_quest and action('Share '..target.kind..'##inventory_use_share') then
            remember_inventory_uses();ctx.share_quest(selected.key)
        end
        -- Keep copy/invitation settings, but show only one Share action here.
        local detail_ctx={};for key,value in pairs(ctx) do detail_ctx[key]=value end
        detail_ctx.share_quest=nil
        item_details(detail_ctx,selected)
    else item_details(ctx,selected) end
end
function M.draw(ctx)
    local theme_view=require('rank_unlocks_ui');if theme_view.sync then theme_view.sync(ctx,M)end
    M.ensure(ctx.config)
    require('task_activity_ui').sync(ctx,M)
    -- Leaving item details abandons their transient return route, not browser state.
    if M.item_return and (M.item_return.config~=ctx.config or M.item_return.owner~=(ctx.state and ctx.state.owner) or M.tab~='Items' or M.item_mode~='catalog') then
        M.item_return=nil;ItemUI.clear_history()
    end
    local navigation_before=Navigation.capture(M)
    local discovery_changed=false
    ctx.recipe_sources=function(def,key)source_panel(ctx,def,key)end
    ctx.open_stats_detail=function(view)
        local menu=require('task_menu_ui')
        if not menu.by_view[view] then return end
        menu.choose(M,view);M.tab='Tasks'
    end
    ctx.open_shopping=function()M.tab='Tasks';M.task_view='Shopping';M.task_menu=false end
    ctx.share_quest=function(key)ShareUI.open(key);M.tab='Notifications';M.task_menu=false end
    ctx.open_notifications=function(group)M.open_notifications(ctx,group)end
    ctx.notifications_open=ctx.config.visible[1] and M.tab=='Notifications'
    ctx.open_fame=function()M.tab='Tasks';M.task_view='Fame';M.task_menu=false end
    ctx.open_profit_ranking=function()M.tab='Crafting';M.craft_panel={7} end
    ctx.open_recipe=function(key)M.tab='Crafting';M.craft_panel={0};M.use_selected=key;M.use_focus=true;M.item_section='Ingredients';M.item_section_key=nil end
    ctx.open_item=function(id)
        local external=M.tab~='Items' or M.item_mode~='catalog'
        if not ItemUI.open(id,external) then return end
        if external then
            ItemUI.clear_history()
            M.item_return={tab=M.tab,item_mode=M.item_mode,config=ctx.config,owner=ctx.state and ctx.state.owner}
        end
        M.tab='Items';M.item_mode='catalog'
    end
    ctx.item_return_label=function()return M.item_return and ('Back to '..(M.item_return.tab=='Items' and 'item uses' or M.item_return.tab)) or nil end
    ctx.return_from_item=function()
        local origin=M.item_return
        if not origin then return false end
        M.item_return=nil;ItemUI.clear_history()
        M.tab=origin.tab;M.item_mode=origin.item_mode
        return true
    end
    ctx.open_progression=function(job,kind)
        if M.tab=='Tasks' and M.task_view=='Gear' and not M.task_menu then M.gear_return=ctx.config;M.gear_scroll_top=ctx.config else M.gear_return=nil end
        M.tab='Tasks';M.task_view='Progress';M.task_menu=false
        ProgressionUI.focus_goals(ctx.config)
        local p=Progression.ensure(ctx.config);p.kind[1]=kind or 0
        for i,j in ipairs(Progression.data.jobs) do if j==job then p.job[1]=i;break end end
    end
    ctx.open_item_uses=function(filter)
        local changed=false
        if filter~=nil and ctx.config.ui.use_filter[1]~=filter then
            ctx.config.ui.use_filter[1]=filter;M.use_page=1;changed=true
        end
        if filter==2 and not ctx.config.ui.show_crafts[1] then ctx.config.ui.show_crafts[1]=true;M.use_page=1;changed=true end
        M.item_mode='uses';M.use_focus=false
        if changed then (ctx.save_navigation or ctx.save)() end
    end
    ctx.open_quest=function(key)
        StepsUI.reset();M.selected=key;M.quest_focus=true;M.tab='Quests';M.filter={2};M.region={0};M.search={''};M.nearby_mode={false}
    end
    ctx.open_recommendation=function(row)
        ctx.config.visible[1]=true
        if row.definition.kind=='craft'then ctx.open_recipe(row.key)else ctx.open_quest(row.key)end
    end
    ctx.open_recommendations=function()
        ctx.config.visible[1]=true;M.tab='Items';M.item_mode='uses';M.use_focus=false;M.use_search={''}
    end
    ctx.open_recommendation_settings=function()
        ctx.config.visible[1]=true;M.tab='Settings';M.recommendation_settings=true
    end
    if not ctx.config.visible[1] then M.item_return=nil;ItemUI.clear_history();StepsUI.reset();return end
    local u=ctx.config.ui
    if M.apply_size then imgui.SetNextWindowSize({u.width[1],u.height[1]});M.apply_size=false end
    local skin=Classic.get(u)
    imgui.SetNextWindowBgAlpha(skin and 1 or u.opacity[1])
    local flags=u.locked[1] and 6 or 0 -- ImGuiWindowFlags_NoResize | NoMove
    if M.tab=='Tasks' then require('task_menu_ui').sync(M,ctx.config) end
    local greenhouse=M.tab=='Tasks' and M.task_view=='Gardening' and not M.task_menu
    local fixed_surface=greenhouse
    if fixed_surface or M.tab=='Tasks' then flags=flags+24 end -- NoScrollbar | NoScrollWithMouse; Tasks scrolls only in its children.
    if type(imgui.SetNextWindowSizeConstraints)=='function' then
        imgui.SetNextWindowSizeConstraints((M.tab=='Tasks' and require('task_menu_ui').minimum_size(imgui,u.compact[1]) or {0,0}),{100000,100000})
    end
    local visible=ctx.config.visible[1]
    local scope=Theme.push(imgui,ctx.config,nil,skin)
    if imgui.Begin('Phoenix Quest##phoenixquest',ctx.config.visible,flags) then
        Classic.draw(imgui,skin)
        if M.tab=='Tasks' and M.task_surface_owner~=ctx.config then
            if type(imgui.SetScrollY)=='function' then imgui.SetScrollY(0) end
            M.task_surface_owner=ctx.config -- entry only: never reset while paging or scrolling tasks
        end
        local available=Theme.available_width(imgui,u.width[1])
        local columns=available<600 and 3 or available<1050 and 5 or 10
        local width=math.floor((available-(columns-1)*6)/columns)
        for i,tab in ipairs({'Quests','Missions','Pinned','Items','Crafting','Tasks','Stats','Themes','Settings','Notifications'}) do
            if (i-1)%columns~=0 then imgui.SameLine() end
            local selected=M.tab==tab
            local label=tab
            if tab=='Themes' then
                label='Themes###pq_themes_tab'
            elseif tab=='Notifications' then
                local total,unread=require('invite_notifications').counts(ctx.config)
                label=(available<760 and 'Inbox' or 'Notifications')..(unread>0 and (' !'..unread) or total>0 and (' ('..total..')') or '')..'###pq_notifications_tab'
            end
            local button=tab=='Themes' and require('theme_tab_ui').button or Theme.button
            if button(imgui,ctx.config,label,selected,{width,u.compact[1] and 26 or 30}) then
                if tab=='Themes' and require('rank_unlocks').tab_seen(ctx.config)then discovery_changed=true end
                if M.tab~=tab then
                    StepsUI.reset()
                    if tab=='Tasks' and (M.task_view or 'Progress')=='Progress' then ProgressionUI.open_current(ctx.config) end
                end
                M.item_return=nil;ItemUI.clear_history()
                M.tab=tab
                if tab=='Notifications' then ShareUI.inbox() end
                if tab=='Tasks' then M.task_menu=false end
                if tab=='Items' then M.item_mode=M.item_mode or 'catalog' end
                if tab=='Crafting' then M.craft_panel={0};M.use_focus=false end
            end
        end
        local theme_view=require('rank_unlocks_ui');if theme_view.sync then theme_view.sync(ctx,M)end
        imgui.Spacing()
        if M.inventory_use_return and not (M.tab=='Items' and M.item_mode=='uses' and not M.use_focus) then
            if imgui.Button('Back to inventory uses##inventory_use_return') then return_inventory_uses() end
        end
        -- Keep navigation sticky whenever it fits. At truly tiny sizes, one
        -- shared vertical surface contains every wrapped choice and the body.
        local task_overflow,task_surface_visible,task_content_height=false,true,0
        if M.tab=='Tasks' then
            local menu=require('task_menu_ui')
            local tw,th=menu.region(imgui,u.width[1]-24,u.height[1])
            local plan=menu.layout(imgui,tw,th,menu.by_key[M.task_group or menu.by_view[M.task_view] or 'combat'])
            task_overflow=plan.navigation_height+math.max(120,4*plan.font)>th
            if task_overflow then
                task_content_height=math.max(120,math.min(320,th*.6))
                task_surface_visible=imgui.BeginChild('TaskSurface##overflow',{0,0},0,0)~=false
            end
        end
        if task_surface_visible then
        if M.tab=='Tasks' then
            if M.task_surface_owner~=ctx.config then
                if type(imgui.SetScrollY)=='function' then imgui.SetScrollY(0) end
                M.task_surface_owner=ctx.config
            end
            M.task_view=M.task_view or 'Progress'
            require('task_menu_ui').draw(imgui,ctx,M)
        end
        require('task_activity_ui').sync(ctx,M)
        greenhouse=M.tab=='Tasks' and M.task_view=='Gardening' and not M.task_menu
        fixed_surface=greenhouse
        -- Items keeps one fixed modebar outside either mode's scroll region.
        -- Switching modes changes only the content below it; state stays owned
        -- by each existing presenter, including its independent child scroll.
        if M.tab=='Items' then
            local picked=ItemUI.controls(imgui,ctx,{'Catalog','All uses','Quests','Crafts'},M.item_mode=='uses' and u.use_filter[1]+2 or 1,'inventory_mode')
            if picked then M.item_return=nil;ItemUI.clear_history() end
            if picked==1 then M.item_mode='catalog'
            elseif picked then ctx.open_item_uses(picked-2) end
            if imgui.Button('Suggestions##item_suggestions')then require('recommendation_notifications').open(ctx.config)end
        end
        -- Every task/mode keeps its own scroll position below navigation.
        local content_id='Content##phoenixquest_'..M.tab
        if M.tab=='Tasks' then content_id=content_id..'_'..M.task_view
        elseif M.tab=='Items' then content_id=content_id..'_'..(M.item_mode=='uses' and 'uses' or 'catalog') end
        if imgui.BeginChild(content_id,{0,task_content_height},0,fixed_surface and 24 or 0) then
        if M.gear_scroll_top==ctx.config and M.tab=='Tasks' and not M.task_menu and (M.task_view=='Gear' or M.task_view=='Progress') then
            if type(imgui.SetScrollY)=='function' then imgui.SetScrollY(0) end
            M.gear_scroll_top=nil
        end
        if fixed_surface and type(imgui.SetScrollY)=='function' then imgui.SetScrollY(0) end
        if M.tab=='Tasks' then
            if M.task_view=='Progress' and M.gear_return==ctx.config then
                if imgui.Button('Back to Gear##gear_return') then M.task_view='Gear';M.gear_return=nil;M.gear_scroll_top=ctx.config end
            end
            if M.task_view=='Battle Atlas' then
                imgui.TextWrapped('Explore mission stories, quest chains and battlefields from one Progression Atlas.')
                if imgui.Button('Open Progression Atlas##pq_atlas_task')then require('progression_atlas_hub').open(ctx.config,'battles')end
            elseif M.task_view=='Battle Momentum' then require('activity_ranks_ui').draw(imgui,ctx,'cycle')
            elseif M.task_view=='Travel' then TravelUI.draw(imgui,ctx)
            elseif M.task_view=='Gear' then GearUI.draw(imgui,ctx)
            elseif M.task_view=='Daily / weekly' then Planner.draw(imgui,ctx)
            elseif M.task_view=='Shopping' then Shopping.draw(imgui,ctx)
            elseif M.task_view=='Chocobos' then ChocobosUI.draw(imgui,ctx)
            elseif M.task_view=='Pets & chocobos' then require('social_journal_ui').pets(imgui,ctx)
            elseif M.task_view=='Money & trade' then require('commerce_ui').draw(imgui,ctx)
            elseif M.task_view=='Party parse' then require('party_parse_ui').draw(imgui,ctx)
            elseif M.task_view=='Chat ranks' then require('social_journal_ui').chat(imgui,ctx)
            elseif M.task_view=='Seasonal' then SeasonalUI.draw(imgui,ctx)
            elseif M.task_view=='XP rings' then require('xp_rings_ui').draw(imgui,ctx)
            elseif M.task_view=='Shared quests' then ShareUI.draw(imgui,ctx)
            elseif M.task_view=='PhoenixQuest rank' then require('mog_rank_ui').draw(imgui,ctx)
            elseif M.task_view=='Mog House' then
                require('mog_house_progress_ui').draw(imgui,ctx,function(key) M.open_tracker_row(ctx,{kind='quest',key=key}) end)
            elseif M.task_view=='Mog life' then require('life_journal_ui').draw(imgui,ctx)
            elseif M.task_view=='Activity ranks' then require('activity_ranks_ui').draw(imgui,ctx,nil,'combat')
            elseif M.task_view=='NM journal' then require('nm_ui').draw(imgui,ctx)
            elseif M.task_view=='Monster journal' then require('monster_ui').draw(imgui,ctx)
            elseif M.task_view=='Treasures & relics' then require('trophy_ui').draw(imgui,ctx)
            elseif M.task_view=='Gardening' then require('garden_ui').draw(imgui,ctx)
            elseif M.task_view=='Skills & gathering' then require('mastery_ui').draw(imgui,ctx)
            elseif M.task_view=='TeleTaxi' then require('tele_taxi_ui').draw(imgui,ctx)
            elseif M.task_view=='Fame' then require('fame_ui').draw(imgui,ctx)
            else
                ctx.open_quest=function(key)
                    StepsUI.reset();M.selected=key;M.quest_focus=true;M.tab='Quests';M.filter={2};M.region={0};M.search={''};M.nearby_mode={false}
                end
                if ProgressionUI.draw(imgui,ctx)~=false then
                    imgui.Separator()
                    if imgui.CollapsingHeader('Job unlocks / longer goals##progression_legacy') then GoalsUI.draw(imgui,ctx) end
                end
            end
            require('task_activity_ui').draw(imgui,ctx,M)
        elseif M.tab=='Stats' then require('player_stats_ui').draw(imgui,ctx)
        elseif M.tab=='Themes' then require('rank_unlocks_ui').draw(imgui,ctx)
        elseif M.tab=='Notifications' then ShareUI.draw(imgui,ctx)
        elseif M.tab=='Missions' then MissionsUI.draw(imgui,ctx)
        elseif M.tab=='Pinned' then pinned(ctx)
        elseif M.tab=='Crafting' then
            M.craft_panel=M.craft_panel or {0}
            local chosen=require('item_catalog_ui').controls(imgui,ctx,{'Recipes','Guild','Shopping','Settings','History','Trophies','Ranks','Profits'},M.craft_panel[1]+1,'craft_panel')
            if chosen then M.craft_panel[1]=chosen-1 end
            if M.craft_panel[1]==1 then GoalsUI.draw_guild(imgui,ctx)
            elseif M.craft_panel[1]==2 then Shopping.draw(imgui,ctx)
            elseif M.craft_panel[1]==4 then require('craft_history_ui').history(imgui,ctx)
            elseif M.craft_panel[1]==5 then require('craft_history_ui').trophies(imgui,ctx)
            elseif M.craft_panel[1]==6 then require('activity_ranks_ui').draw(imgui,ctx,nil,'crafting')
            elseif M.craft_panel[1]==7 then require('profit_ranking_ui').draw(imgui,ctx)
            elseif M.craft_panel[1]==3 then
                craft_selection(ctx);level_editor(ctx)
            else item_view(ctx,true) end
        elseif M.tab=='Items' then
            if M.item_mode=='uses' then
                item_view(ctx,false)
            else ItemUI.draw(imgui,ctx,true) end
        elseif M.tab=='Settings' then options(ctx) else browser(ctx) end
        end
        imgui.EndChild()
        end
        if task_overflow then imgui.EndChild() end
    end
    imgui.End()
    Theme.pop(imgui,scope)
    require('task_activity_ui').sync(ctx,M)
    if M.tab~='Settings' or not ctx.config.visible[1] then M.glow_test=nil end
    if M.tab~='Tasks' then M.task_surface_owner=nil end
    if M.tab~='Tasks' or M.task_view~='Progress' or M.task_menu then M.gear_return=nil end
    if M.tab~='Items' or M.item_mode~='catalog' then M.item_return=nil;ItemUI.clear_history() end
    local navigation_changed=Navigation.persist(ctx.config,M,navigation_before)
    local visibility_changed=visible~=ctx.config.visible[1]
    if visibility_changed then M.item_return=nil;ItemUI.clear_history();StepsUI.reset()end
    if discovery_changed or visibility_changed then ctx.save()
    elseif navigation_changed then (ctx.save_navigation or ctx.save)() end
end
function M.open_notifications(ctx,group)
    M.gear_return=nil;M.gear_scroll_top=nil
    local before=Navigation.capture(M)
    ctx.config.visible[1]=true;M.tab='Notifications';M.task_menu=false;ShareUI.review(group)
    if group then require('invite_notifications').read(ctx.config,group.id)end
    Navigation.persist(ctx.config,M,before);ctx.save()
end
function M.open_fishing(ctx,zone)
    if not require('job_unlock_nearby').context(ctx)then return false end
    local planner=require('travel_planner')
    if zone~=nil and (type(zone)~='number' or zone%1~=0 or not planner.is_destination(zone))then return false end
    local before=Navigation.capture(M)
    ctx.config.visible[1]=true;M.tab='Tasks';M.task_menu=false
    M.gear_return=nil;M.gear_scroll_top=nil
    if zone then
        planner.ensure(ctx.config).destination=zone
        Travel.ensure(ctx.config).panel[1]=5
        local pui=require('travel_planner_ui');pui.search={''};pui.selected=nil;pui.cached=nil
        M.task_view='Travel'
    else M.task_view='Skills & gathering' end
    require('task_menu_ui').choose(M,M.task_view)
    Navigation.persist(ctx.config,M,before);(ctx.save_navigation or ctx.save)()
    return true
end
function M.open_tracker_row(ctx,row)
    M.gear_return=nil;M.gear_scroll_top=nil
    local before=Navigation.capture(M)
    ctx.config.visible[1]=true;M.task_menu=false
    if row.kind=='quest_share' then
        M.tab='Notifications';ShareUI.notification_view={0};ShareUI.inbox()
    elseif row.kind=='xp_ring' then
        M.tab='Tasks';M.task_view='XP rings'
    elseif row.kind=='travel' and row.quest_key and not row.open_travel then
        StepsUI.reset();M.selected=row.quest_key;M.quest_focus=true;M.tab='Quests';M.filter={2};M.region={0};M.search={''};M.nearby_mode={false}
    elseif row.kind=='travel' and Travel.by_id[row.key] then
        M.tab='Tasks';M.task_view='Travel';local p=Travel.ensure(ctx.config);p.category[1]=0;p.filter[1]=0;p.panel[1]=2
        TravelUI.config=ctx.config;TravelUI.owner=ctx.config.mog_rank and ctx.config.mog_rank.owner;TravelUI.search={Travel.by_id[row.key].name};TravelUI.focus=row.key
    elseif row.kind=='gear' and Gear.by_id[row.key] then
        M.tab='Tasks';M.task_view='Gear'
        local p=Gear.ensure(ctx.config);local r=Gear.by_id[row.key];local selected=Gear.data.jobs[p.job[1]+1];local found=false
        for _,j in ipairs(r.jobs) do if j==selected then found=true end end
        if not found then for i,j in ipairs(Gear.data.jobs) do if j==r.jobs[1] then p.job[1]=i-1;break end end end
        p.view[1]=0;p.slot[1]=0;p.range[1]=0;GearUI.config=ctx.config;GearUI.search={r.name};GearUI.focus=r.id
    elseif (row.kind=='spell' or row.kind=='pup') and Progression.by_id[row.key] then
        M.tab='Tasks';M.task_view='Progress';ProgressionUI.open(ctx.config,row.key,row.job)
    elseif row.kind=='mission' and Missions.data.by_key[row.key] then
        local p=Missions.ensure(ctx.config);p.selected=row.key;p.campaign=Missions.data.by_key[row.key].group;p.filter='all'
        MissionsUI.reset();M.tab='Missions'
    elseif row.kind=='quest' and row.key then
        StepsUI.reset();M.selected=row.key;M.quest_focus=true;M.tab='Quests';M.filter={2};M.region={0};M.search={''};M.nearby_mode={false}
    elseif row.kind=='craft' and Q.definitions[row.key] and Q.definitions[row.key].kind=='craft' then
        M.tab='Crafting';M.craft_panel={0};M.use_selected=row.key;M.use_focus=true
        M.item_section_key=row.key;M.item_section=row.source_item and 'Vendors' or 'Ingredients'
        M.source_key=row.key;M.source_item=row.source_item;M.source_options=false
    elseif row.kind=='seasonal' and Seasonal.by_key[row.key] then
        M.tab='Tasks';M.task_view='Seasonal';Seasonal.ensure(ctx.config).selected=row.key
    elseif row.kind=='event' and row.key then
        M.tab='Items';M.item_mode='uses';M.use_selected=row.key;M.use_focus=true;M.use_search={''};ctx.config.ui.use_filter={1}
    else
        M.tab='Tasks';M.task_view=row.kind=='progress' and 'Progress' or 'Daily / weekly'
        if row.kind=='progress' then ProgressionUI.focus_goals(ctx.config) end
        if row.kind=='enm' then require('recurring').ensure(ctx.config).selected[1]=row.enm_index;require('recurring_ui').open_requested=true end
    end
    Navigation.persist(ctx.config,M,before);ctx.save()
end
return M
