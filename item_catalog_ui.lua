local Catalog=require('item_catalog')
local Holds=require('item_catalog_holds')
local W=require('weapon_types')
local Theme=require('theme')
local Help=require('ui_help')
local SourceNotes=require('source_notes_ui')
local ListBrowserUI=require('list_browser_ui')
local Inventory=require('inventory')
local Categories=require('item_categories')
local M={search={''},kind={0},weapon={0},sort={0},source_filter={0},page=1,source_page=1,selected=nil}
local function text(imgui,color,s) imgui.PushStyleColor(0,color);Help.literal(imgui,tostring(s),true);imgui.PopStyleColor() end
-- Shared, measured top controls for the catalog and inventory/recipe browser.
-- Local widget state is never reset by opening or closing the filter panel.
local function xvalue(v)
    if type(v)=='number' then return v end
    local ok,x=pcall(function()return v.x or v[1]end)
    return ok and type(x)=='number' and x or nil
end
local function metrics(imgui)
    local font=type(imgui.GetFontSize)=='function' and imgui.GetFontSize() or 14
    if type(font)~='number' or font<=0 then font=14 end
    local available=type(imgui.GetContentRegionAvail)=='function' and xvalue(imgui.GetContentRegionAvail()) or nil
    local style=type(imgui.GetStyle)=='function' and imgui.GetStyle() or nil
    local function metric(name,index,fallback)
        local ok,v=pcall(function()local v=style[name];return index==1 and xvalue(v) or (v.y or v[2])end)
        return ok and type(v)=='number' and v>=0 and v or fallback
    end
    return math.max(1,available or 400),font,metric('FramePadding',1,4),metric('FramePadding',2,3),metric('ItemSpacing',1,8)
end
local function measure(imgui,label,font)
    local n=type(imgui.CalcTextSize)=='function' and xvalue(imgui.CalcTextSize(label)) or nil
    return n or #label*font*.6
end
function M.accent_button(imgui,label,selected,size,index)
    local c=Theme.colors
    local accents={c.amber,c.accent,c.green,c.optional or c.accent}
    local color=type(index)=='table' and index or accents[((index or 2)-1)%4+1]
    local styled=type(color)=='table' and type(color[1])=='number' and type(imgui.PushStyleColor)=='function' and type(imgui.PopStyleColor)=='function'
    local vars=styled and type(imgui.PushStyleVar)=='function' and type(imgui.PopStyleVar)=='function'
    if styled then
        imgui.PushStyleColor(0,c.text)
        imgui.PushStyleColor(5,{color[1],color[2],color[3],selected and 1 or .48})
        imgui.PushStyleColor(21,{color[1]*(selected and .28 or .12),color[2]*(selected and .28 or .12),color[3]*(selected and .28 or .12),1})
        imgui.PushStyleColor(22,{color[1]*.36,color[2]*.36,color[3]*.36,1})
        imgui.PushStyleColor(23,{color[1]*.46,color[2]*.46,color[3]*.46,1})
    end
    if vars then imgui.PushStyleVar(12,5);imgui.PushStyleVar(13,1) end
    local hit=imgui.Button(label,size)
    if vars then imgui.PopStyleVar(2) end
    if styled then imgui.PopStyleColor(5) end
    return hit
end
function M.controls(imgui,ctx,labels,selected,id,preserve_ids)
    local available,font,px,py,gap=metrics(imgui)
    local preferred=0
    for _,label in ipairs(labels)do preferred=math.max(preferred,measure(imgui,label,font)+2*px)end
    preferred=math.min(preferred,math.max(90,font*7+2*px))
    local columns=math.max(1,math.min(#labels,math.floor((available+gap)/(preferred+gap))))
    local width=math.max(1,math.floor((available-(columns-1)*gap)/columns))
    local shown,height={},font+2*py
    for index,label in ipairs(labels)do
        local wrapped,lines=require('task_menu_ui').wrap(imgui,label,math.max(1,width-2*px))
        shown[index]=wrapped;height=math.max(height,lines*font+2*py)
    end
    local chosen
    for index,label in ipairs(labels)do
        if (index-1)%columns~=0 then imgui.SameLine(0,gap)end
        local token=preserve_ids and label..'##'..id or id..'_'..index
        local text=shown[index]..'###'..token
        local accent=id=='quest_view' and ({Theme.colors.accent,Theme.colors.amber,{.39,.82,.86,1},Theme.colors.green})[index] or index
        local hit=M.accent_button(imgui,text,selected==index,{width,height},accent)
        if hit then chosen=index end
        Help.tip(imgui,id=='craft_panel' and ({'Recipes / skill-ups','Guild points','Shopping','Crafting preferences','Synth history','Craft trophy room'})[index] or label)
    end
    return chosen
end
function M.search_controls(imgui,state,open,id,active)
    local available,font,px,py,gap=metrics(imgui)
    local label=(open and 'Close' or 'Filters')..(active and ' *' or '')
    local button_width=math.min(available,measure(imgui,label,font)+2*px)
    local together=available-button_width-gap>=math.max(40,font*2)
    if type(imgui.SetNextItemWidth)=='function' then imgui.SetNextItemWidth(together and available-button_width-gap or available)end
    local changed=imgui.InputText('##'..id..'_search',state,128)
    Help.tip(imgui,id=='catalog' and 'Search by name, type or item ID.' or 'Search by use, recipe or ingredient.')
    if together then imgui.SameLine(0,gap)end
    if M.accent_button(imgui,label..'###'..id..'_filters',open or active,{button_width,font+2*py},2)then open=not open end
    Help.tip(imgui,'Optional filters. Closing this panel keeps your search, filters and selected item.')
    return changed,open
end
function M.filter_field(imgui,label,id,state,choices)
    local available=metrics(imgui)
    if type(imgui.SetNextItemWidth)=='function' then imgui.SetNextItemWidth(available)end
    local changed=imgui.Combo('##'..id,state,choices)
    Help.tip(imgui,label)
    return changed
end
function M.reset() M.search={''};M.kind={0};M.weapon={0};M.sort={0};M.source_filter={0};M.page=1;M.source_page=1;M.selected=nil;M.focus=false;M.config=nil;M.cache_key=nil;M.cache_counts=nil;M.results=nil;M.list_view=nil;M.filters=false;M.owned_snapshot=nil;M.held_owned_snapshot=nil;M.owner=nil;M.explicit_open=nil;M.history={} end
-- Detail history is session-only; keep search/filter state in its owning presenter.
function M.clear_history() M.history={} end
function M.open(id,replace)
    id=tonumber(id)
    if not Catalog.get(id) then return false end
    M.history=M.history or {}
    if not replace and M.selected and M.selected~=id then
        M.history[#M.history+1]={selected=M.selected,focus=M.focus,source_filter=M.source_filter,source_page=M.source_page}
    end
    M.selected=id;M.focus=true;M.explicit_open=true;M.source_filter={0};M.source_page=1
    return true
end
function M.detail(imgui,ctx,id)
    local r=Catalog.get(id);if not r then return end
    local c=Theme.colors
    require('item_effects_ui').title(imgui,r.id,r.name..(r.luxury and ' | LUXURY' or '')..Categories.suffix(r.id)..' | #'..r.id,(r.luxury or r.relic_currency) and c.amber or c.accent)
    text(imgui,c.muted,r.kind..(r.rare and ' | Rare' or '')..(r.ex and ' | Exclusive' or '')..' | Stack '..r.stack)
    if r.level then
        text(imgui,c.text,'Lv '..r.level..' | '..W.label(r))
        text(imgui,c.muted,r.jobs or '')
        if r.level>75 or (r.ilevel or 0)>0 then text(imgui,c.amber,'Later-level reference; outside the level-75 progression charts.') end
    end
    if r.progression then
        local gear=require('gear');local goal=gear.by_id[tostring(r.id)]
        if goal then text(imgui,c.amber,'PROGRESSION: '..gear.priority_label(goal)) end

    end
    if r.luxury_note then text(imgui,c.amber,r.luxury_note) end
    if r.learn then text(imgui,c.text,'LEARN: '..r.learn) end
    require('item_effects_ui').effects(imgui,r.id,r)
    local n=ctx.counts and (ctx.counts[r.id] or 0)
    text(imgui,n and n>0 and c.green or c.muted,(n and ('Owned: '..n) or 'Ownership unknown')..' '..Inventory.location(ctx.counts,r.id))
    require('alt_inventory_ui').item(imgui,ctx,r.id)
    text(imgui,c.muted,'Source info')
    Help.tip(imgui,'Reference sources; availability and rates can vary. Vendor prices are estimates. Stats list selected modifiers.')
    if r.alternatives then
        imgui.Separator();text(imgui,c.accent,'SAME-STAT ALTERNATIVES')
        for _,other in ipairs(r.alternatives) do
            local alt=Catalog.get(other)
            if alt and Holds.visible(other,ctx.counts) then
                if imgui.Button(alt.name..'##item_alternative_'..other) then M.open(other);return end
                text(imgui,c.muted,(alt.ex and 'Rare/ex version' or 'Tradable version')..' | Same equip level, jobs and indexed gear stats. Separate item and ownership.')
                local routes={};for _,s in ipairs(Catalog.sources(other)) do
                    if s.kind~='Gear guide' and s.kind~='Market' then routes[#routes+1]=s.kind..': '..s.name..(s.zone~='' and ' | '..s.zone or '') end
                end
                for i=1,math.min(3,#routes) do text(imgui,c.text,routes[i]) end
                if #routes>3 then text(imgui,c.muted,'Open for all '..#routes..' acquisition references.') end
            end
        end
    end
    imgui.Separator();text(imgui,c.accent,'HOW TO GET IT')
    Help.fit(imgui,'Source type')
    if imgui.Combo('Source type##item_source',M.source_filter,'All sources\0Monsters / NMs\0BCNM / battlefield\0Quest\0Vendor\0Craft\0Market\0\0') then M.source_page=1 end
    local sources={};local mapped=0
    for _,s in ipairs(Catalog.sources(id)) do
        if s.kind~='Market' then mapped=mapped+1 end
        if Catalog.source_matches(s,M.source_filter[1]) then sources[#sources+1]=s end
    end
    if mapped==0 then text(imgui,c.amber,'Source not mapped. A missing entry does not mean this item has no other acquisition route.') end
    if #sources==0 then text(imgui,c.muted,'No mapped sources of this type.') end
    local pages=math.max(1,math.ceil(#sources/12));M.source_page=math.min(M.source_page,pages)
    if pages>1 then
        if imgui.Button('Previous sources') then M.source_page=math.max(1,M.source_page-1) end
        imgui.SameLine();if imgui.Button('More sources') then M.source_page=math.min(pages,M.source_page+1) end
        text(imgui,c.muted,'Sources '..M.source_page..' / '..pages..' | '..#sources..' references')
    end
    for i=(M.source_page-1)*12+1,math.min(M.source_page*12,#sources) do
        local s=sources[i]
        text(imgui,c.accent,s.kind..' | '..s.name)
        local detail=SourceNotes.compact(s.detail)
        local place=s.zone or ''
        if place~='' and detail~='' then text(imgui,c.muted,place..' | '..detail)
        elseif place~='' then text(imgui,c.muted,place)
        elseif detail~='' then text(imgui,c.muted,detail) end
        if s.quest and ctx.open_quest and imgui.Button('Open quest##item_quest_'..i) then ctx.open_quest(s.quest) end
        if s.recipe and ctx.open_recipe and imgui.Button('View recipe##item_recipe_'..i) then ctx.open_recipe(s.recipe) end
        imgui.Spacing()
    end
end
-- Owned membership depends on the full current inventory. Other modes only need
-- the bounded held-ID ownership exception; unrelated refreshes still skip search.
-- Inline quantities/locations read ctx.counts directly on every draw.
local function owned_changed(counts,previous)
    if not previous then return true end
    for id,n in pairs(counts or {})do
        if type(id)=='number' and type(n)=='number' and n>0 and not previous[id] then return true end
    end
    for id in pairs(previous)do if type(counts and counts[id])~='number' or counts[id]<=0 then return true end end
    return false
end
local function owned_snapshot(counts)
    local out={};for id,n in pairs(counts or {})do if type(id)=='number' and type(n)=='number' and n>0 then out[id]=true end end;return out
end
function M.draw(imgui,ctx,hosted)
    Theme.select(ctx.config)
    local owner=ctx.state and ctx.state.owner
    local boundary=M.config~=ctx.config or M.owner~=owner
    local explicit=M.explicit_open
    if M.config~=ctx.config then local selected,focus=M.selected,M.focus;M.reset();M.config=ctx.config;M.selected=selected;M.focus=focus end
    if boundary then M.clear_history() end
    -- An old catalog selection cannot reveal a held item after losing it or
    -- switching characters. Explicit inventory/requirement deep links still open.
    if M.selected and not explicit and (boundary or not M.focus) and not Holds.visible(M.selected,ctx.counts) then
        M.selected=nil;M.focus=false
    end
    M.owner=owner;M.explicit_open=nil
    if M.selected and M.focus then
        local origin_label=ctx.item_return_label
        if type(origin_label)=='function' then origin_label=origin_label() end
        local label=#(M.history or {})>0 and 'Back to previous item' or origin_label or 'Back to item search'
        -- Preserve the existing widget ID for mouse/controller bindings.
        local button=label=='Back to item search' and label or label..'###Back to item search'
        if imgui.Button(button) then
            local previous=table.remove(M.history or {})
            if previous then
                M.selected=previous.selected;M.focus=previous.focus;M.source_filter=previous.source_filter;M.source_page=previous.source_page
                M.explicit_open=true;return
            end
            M.selected=nil;M.focus=false
            if ctx.return_from_item and ctx.return_from_item() then return end
        else M.detail(imgui,ctx,M.selected);return end
    end
    local c=Theme.colors
    if not hosted then
        local chosen=M.controls(imgui,ctx,{'Catalog','All uses','Quests','Crafts'},1,'inventory_mode')
        if chosen and chosen>1 and ctx.open_item_uses then ctx.open_item_uses(chosen-2);return end
    end
    local changed;changed,M.filters=M.search_controls(imgui,M.search,M.filters,'catalog',M.kind[1]~=0 or M.weapon[1]~=0 or M.sort[1]~=0)
    if changed then M.page=1 end
    if M.filters then
        if M.filter_field(imgui,'Category','catalog_kind',M.kind,'All items\0Gear\0Spell scrolls\0Progression gear\0Owned items\0\0')then M.page=1 end
        if M.filter_field(imgui,'Weapon type','catalog_weapon',M.weapon,W.options)then M.page=1 end
        if M.filter_field(imgui,'Sort by','catalog_sort',M.sort,'Name (A-Z)\0Level (low to high)\0Level (high to low)\0\0')then M.page=1 end
    end
    local cache_key=M.search[1]..'|'..M.kind[1]..'|'..M.weapon[1]..'|'..M.sort[1]..'|'..Holds.revision
    if M.cache_key~=cache_key or (M.kind[1]==4 and owned_changed(ctx.counts,M.owned_snapshot))
        or Holds.owned_changed(ctx.counts,M.held_owned_snapshot) then
        M.results=Catalog.search(M.search[1],M.kind[1],ctx.counts,M.weapon[1],M.sort[1]);M.cache_key=cache_key
        M.owned_snapshot=M.kind[1]==4 and owned_snapshot(ctx.counts) or nil
        M.held_owned_snapshot=Holds.owned_snapshot(ctx.counts)
    end
    M.cache_counts=ctx.counts
    local rows=M.results;local pages=math.max(1,math.ceil(#rows/20));M.page=math.min(M.page,pages)
    M.page=ListBrowserUI.pager(imgui,M.page,pages,'Previous##catalog_prev','Next##catalog_next')
    ListBrowserUI.metadata(imgui,{#rows..' items | Page '..M.page..' / '..pages,#rows..' items'},c.muted,'Search without owning the item. Includes unverified and later-era database entries; source coverage is incomplete.')
    M.list_view=ListBrowserUI.sync(M.list_view,M.page,cache_key)
    local height=math.max(120,math.min(280,tonumber(ctx.config.ui and ctx.config.ui.list_height and ctx.config.ui.list_height[1]) or 220))
    ListBrowserUI.prepare(imgui,M.list_view)
    if imgui.BeginChild('ItemCatalogResults',{0,height},1,0) then
    ListBrowserUI.scroll(imgui,M.list_view)
    for i=(M.page-1)*20+1,math.min(M.page*20,#rows) do
        ListBrowserUI.gap(imgui,i,(M.page-1)*20+1)
        local r=rows[i]
        if r.luxury or r.relic_currency then imgui.PushStyleColor(0,c.amber) end
        if require('craft_visual_ui').select(imgui,r.name..(r.luxury and ' [LUXURY]' or '')..'##catalog_'..r.id,M.selected==r.id,(r.luxury or r.relic_currency) and c.amber or c.text,r.id,24) then
            if M.selected~=r.id then M.source_filter={0};M.source_page=1 end
            M.selected=r.id;M.focus=false
        end
        if r.luxury or r.relic_currency then imgui.PopStyleColor() end
        local metadata=(r.weapon_type or r.kind)..Categories.suffix(r.id)..(r.level and ' · Lv '..r.level or '')..(r.ex and ' · Ex' or '')..' · #'..r.id
        ListBrowserUI.metadata(imgui,{metadata,(r.weapon_type or r.kind)..(r.level and ' · Lv '..r.level or '')..' · #'..r.id,'#'..r.id..' · ...','...'},r.relic_currency and c.amber or c.muted,metadata..'\nPublic-data reference; era availability is unverified. Select the item for stats and acquisition details.')
    end
    end
    imgui.EndChild()
    -- Selection is a stable item ID, independent of result ordering and clipping.
    if M.selected then
        imgui.Separator()
        if imgui.SmallButton('Close item details##catalog_inline_close') then M.selected=nil
        else M.detail(imgui,ctx,M.selected) end
    end
end
return M
