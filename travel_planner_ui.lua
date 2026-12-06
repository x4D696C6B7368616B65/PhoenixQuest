local P=require('travel_planner')
local T=require('travel')
local Theme=require('theme')
local Help=require('ui_help')
local Present=require('travel_route_presenter')
local M={search={''},config=nil,cached=nil,selected=nil,owner=nil,state_owner=nil}
local function text(imgui,color,s)imgui.PushStyleColor(0,color);imgui.TextWrapped(s);imgui.PopStyleColor()end
local function name(z)return (P.catalog.records[z] or {}).name or T.routes.zone_names[z] or ('Zone '..tostring(z)) end
local function select(imgui,label,rows,value)
    local names,index={},-1
    for i,r in ipairs(rows) do names[i]=r.name;if r.id==value then index=i-1 end end
    if #rows==0 then return nil end
    local selected={index};Help.fit(imgui,label)
    if imgui.Combo(label..'##route_'..label,selected,table.concat(names,'\0')..'\0\0') then return rows[selected[1]+1].id end
end
local function route(imgui,r,index,conditional)
    local id=Present.identity(r)
    if Present.draw(imgui,r,index,conditional,M.selected==id) then
        if M.selected==id then M.selected=nil else M.selected=id end
    end
    if M.selected==id then Present.details(imgui,r)end
end
function M.draw(imgui,ctx)
    local c=Theme.colors;local p=P.ensure(ctx.config)
    local owner=ctx.config.mog_rank and ctx.config.mog_rank.owner
    local state_owner=ctx.state and ctx.state.owner
    if M.config~=ctx.config or M.owner~=owner or M.state_owner~=state_owner then M.config=ctx.config;M.owner=owner;M.state_owner=state_owner;M.search={''};M.cached=nil;M.selected=nil end
    local function save()ctx.save()end
    text(imgui,c.accent,'DESTINATION PLANNER')
    text(imgui,c.muted,'From: '..(T.live.zone and name(T.live.zone) or 'Waiting for current zone'))
    Help.fit(imgui,'Search');imgui.InputText('Search##route_search',M.search,80)
    local rows=P.destinations(M.search[1])
    local selected=select(imgui,'Destination',rows,p.destination)
    if selected and selected~=p.destination then p.destination=selected;M.selected=nil;save() end
    if M.search[1]~='' then
        if #rows==0 then text(imgui,c.amber,'No matching destinations. Selected: '..name(p.destination))
        elseif not selected then
            local visible=false;for _,r in ipairs(rows)do if r.id==p.destination then visible=true;break end end
            if not visible then text(imgui,c.muted,'Selected: '..name(p.destination))end
        end
        if imgui.Button('Clear search##route_clear') then M.search={''} end
    end
    -- Planner owns invalidation. Check live observations each frame; no stale UI timer.
    local plan=P.plan(ctx.config,ctx.state,ctx.counts,os.time());M.cached=plan
    -- Deduplicate locally without editing the planner's borrowed snapshot.
    local groups={{},{}};local present={}
    for g,list in ipairs({plan.ready or {},plan.conditional or {}})do
        for _,r in ipairs(list)do
            local id=Present.identity(r)
            if not present[id] then present[id]=true;groups[g][#groups[g]+1]=r end
        end
    end
    if M.selected and not present[M.selected]then M.selected=nil end
    if plan.message then Present.text(imgui,plan.message,c.amber)end
    if plan.search_note then Present.text(imgui,'Search limited; fastest route is not guaranteed.',c.amber);Help.tip(imgui,plan.search_note)end
    local firstReady=#groups[1]>0
    if firstReady then route(imgui,groups[1][1],1,false)
    elseif #groups[2]>0 then route(imgui,groups[2][1],1,true)end
    local otherCount=math.max(0,#groups[1]-1)+#groups[2]-(not firstReady and #groups[2]>0 and 1 or 0)
    if otherCount>0 and imgui.CollapsingHeader('Other routes ('..otherCount..')##route_alternatives') then
        for i=2,#groups[1]do route(imgui,groups[1][i],i,false)end
        for i=(firstReady and 1 or 2),#groups[2]do route(imgui,groups[2][i],i,true)end
    end
    text(imgui,c.muted,'Estimated zone arrival, not exact entry/NPC access. Tap a route for details.')
    if plan.boundary then Help.tip(imgui,plan.boundary)end
    if imgui.CollapsingHeader('Route options##route_options') then
        if imgui.Checkbox('Player-assisted routes##route_help',p.help) then save() end
        if imgui.Checkbox('Include unconfirmed routes##route_conditional',p.conditional) then save() end
        if imgui.Checkbox('Walking only##route_walkonly',p.walk_only) then save() end
        local hp,origin=P.homepoint(ctx.config)
        text(imgui,c.muted,'Home Point: '..(hp and name(hp) or 'Unknown'))
        Help.tip(imgui,origin..'. Live Home Point takes precedence; manual notes do not prove eligibility.')
        local hpRows=P.destinations('',true);table.insert(hpRows,1,{id=0,name='Unknown / use live read'})
        local hpchoice=select(imgui,'HP fallback',hpRows,p.homepoint)
        if hpchoice and hpchoice~=p.homepoint then p.homepoint=hpchoice;save() end
        Help.fit(imgui,'Land time %')
        if imgui.SliderInt('Land time %##route_scale',p.land_scale,50,200) then save() end
        Help.fit(imgui,'Ride minutes left')
        if imgui.SliderInt('Ride minutes left##route_ride',p.ride_left,0,30) then p.ride_zone=T.live.zone;save() end
        Help.tip(imgui,'Your note for an existing chocobo ride, only in the zone where set. 0 assumes on foot. New rentals use the current job\'s 15/30-minute limit.')
        if imgui.Button('Recalculate##route_refresh') then P.invalidate()end
        if imgui.CollapsingHeader('Timing and coverage##route_assumptions') then
            text(imgui,c.muted,'Verified requirements first, then fastest found. Estimates overlap; aggro, doors and loading can add time. Ships allow up to one departure cycle; schedules are not read live.')
            text(imgui,c.muted,'Missing = observed unmet requirement. Needs confirmation = no proof yet. Notes never establish eligibility. No movement, spells or trades are performed.')
            local count=0;for _ in pairs(P.data.nodes)do count=count+1 end
            text(imgui,c.muted,'Catalog: '..#P.destinations('')..' zone references; reviewed route graph: '..count..' zones. Catalog entries do not verify access or live availability. Unmodeled destinations are labeled, not silently omitted.')
            text(imgui,c.muted,'Core roads and transport only, not every map, door or entry side. Runic corridors, random Shihu-Danhu landings and later-era Home Point networks are excluded.')
        end
    end
end
return M
