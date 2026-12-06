local T=require('travel')
local Theme=require('theme')
local G=require('quest_steps')
local Help=require('ui_help')
local N=require('travel_nearby')
local Reminders=require('travel_suggestions')
local CQ=require('conquest')
local List=require('list_browser_ui')
local M={search={''},config=nil,focus=nil}
local cats={'All travel','Core travel','Whitegate','Outposts','Gate crystals','Runic portals','Spells'}
local function text(imgui,color,value) imgui.PushStyleColor(0,color);imgui.TextWrapped(tostring(value));imgui.PopStyleColor() end
local function width(value)
    if type(value)=='number' then return value end
    local ok,x=pcall(function()return value.x or value[1]end)
    return ok and x or nil
end
-- Long explicit actions stay fully readable at narrow widths and larger fonts.
local function button(imgui,label)
    local shown=label:match('^(.-)##') or label
    if type(imgui.CalcTextSize)=='function' and type(imgui.GetContentRegionAvail)=='function' then
        local available=width(imgui.GetContentRegionAvail());local padding=14
        if type(imgui.GetStyle)=='function' then
            local ok,value=pcall(function()return width(imgui.GetStyle().FramePadding)end)
            if ok and type(value)=='number' then padding=value end
        end
        if available and width(imgui.CalcTextSize(shown))+padding*2>available then
            shown=table.concat(require('tracker_layout').lines(shown,math.max(1,available-padding*2),function(v)return width(imgui.CalcTextSize(v))end),'\n')
        end
    end
    return imgui.Button(shown..'###'..label)
end
local function control_label(imgui,label,id)
    Help.fit(imgui,label)
    if type(imgui.CalcTextSize)=='function' and type(imgui.GetContentRegionAvail)=='function' and type(imgui.SetNextItemWidth)=='function' then
        local available=width(imgui.GetContentRegionAvail())
        if available and width(imgui.CalcTextSize(label))+82>available then
            text(imgui,Theme.colors.muted,label);imgui.SetNextItemWidth(-1)
            return '###'..id
        end
    end
    return label..'###'..id
end
local function opportunity_list(imgui,ctx)
    local c=Theme.colors;local p=T.ensure(ctx.config)
    local rows=N.opportunities(ctx.config,ctx.state,ctx.counts,os.time(),true)
    text(imgui,c.muted,'Missing or unverified unlocks in this zone, city or mapped region. Up to '..p.auto_limit[1]..' actionable entries automatically lead MogJournal; no pin required.')
    for _,r in ipairs(rows) do
        local opened=imgui.CollapsingHeader((r.muted and '[MUTED] ' or r.dismissed and '[DISMISSED] ' or r.blocked and '[CHECK] ' or '[NEARBY] ')..r.title..'##neartravel_'..r.key)
        if opened then
            text(imgui,c.accent,r.title);text(imgui,c.text,r.objective);text(imgui,c.muted,r.location);text(imgui,c.muted,r.progress)
            if r.detail then Help.tip(imgui,r.detail) end
            if r.detail and imgui.CollapsingHeader('Help##neartravel_help_'..r.key) then text(imgui,c.muted,r.detail) end
            if r.hint then text(imgui,c.optional,r.hint) end
            if imgui.Button('Open unlock##neartravel_open_'..r.key) then p.panel[1]=2;M.search={T.by_id[r.key].name};M.focus=r.key;ctx.save() end
            if r.quest_key and imgui.Button('Open quest steps##neartravel_quest_'..r.key) then ctx.open_quest(r.quest_key) end
            require('travel_suggestions_ui').draw(imgui,ctx,r,true)
        end
        if not opened then
            text(imgui,r.blocked and c.muted or c.accent,r.objective)
            if r.step_id and r.location then text(imgui,c.muted,r.location) end
        end
    end
    if #rows==0 then text(imgui,c.muted,T.live.zone and 'No missing or unverified unlocks mapped nearby. Nearby services lists travel you can use.' or 'Waiting for your character and current zone. No location is guessed.') end
end
local function services(imgui,ctx,all)
    local c=Theme.colors
    text(imgui,c.muted,'READY means the checked unlock/level conditions are met. NPC presence, tickets, money, timers and Besieged conditions still apply.')
    local count=0
    for _,entry in ipairs(N.service_rows(ctx.config,ctx.state,ctx.counts,os.time(),all)) do
        local r=entry.service
        if (r.name..' '..r.destination..' '..r.where):lower():find(M.search[1]:lower(),1,true) then
            count=count+1
            if imgui.CollapsingHeader('['..entry.status..'] '..r.name..'##travel_service_'..r.id) then
                text(imgui,c.accent,r.name);text(imgui,c.text,'TO: '..r.destination)
                text(imgui,c.muted,entry.label..' | '..entry.location)
                text(imgui,c.text,entry.note)
                if r.cost and entry.note~=r.cost then text(imgui,c.muted,r.cost) end
                if r.kind=='outpost' then
                    for _,npc in ipairs(T.routes.teleporters) do if npc.nation==T.live.nation then text(imgui,c.muted,'HOME NPC: '..npc.name..' | '..T.routes.zone_names[npc.zone]..' ('..npc.where..')') end end
                    text(imgui,c.muted,'Register through a supply run while your nation owns the region. Once registered, ownership changes the fee; it does not require another run. Gil only on Phoenix; CP payment is disabled.')
                end
                if r.unlock and imgui.Button('Open unlock / prerequisites##service_unlock_'..r.id) then T.ensure(ctx.config).panel[1]=2;M.search={T.by_id[r.unlock].name};M.focus=r.unlock;ctx.save() end
            end
            text(imgui,entry.status=='READY' and c.green or c.muted,entry.label..' | '..r.destination)
        end
    end
    if count==0 then text(imgui,c.muted,'No matching services in the selected scope. Choose All services to browse destinations.') end
end
local function expeditionary(imgui,ctx)
    local c=Theme.colors
    text(imgui,c.accent,'EXPEDITIONARY FORCE | 13 DESTINATIONS')
    text(imgui,c.text,'Every signup participant must be rank 3+, a citizen of the guard\'s nation, in the same party and guard zone, and at or above the destination\'s minimum level. Party size follows Conquest standing: 1st = 6, 2nd = 5, 3rd = 4.')
    text(imgui,c.muted,'The destination zone must have been visited. Your nation and its active ally must not own the target. Each participant speaks to an eligible home-city gate guard, signs up, then selects the EF warp. Depart before zoning removes the signup badge. An EF warp does not complete a supply run or permanently register an OP.')
    text(imgui,c.muted,'EF dispatch is separate from ordinary OP warps. While the treant event blocks normal OP service, check your gate guard\'s EF dispatch menu.')
    if T.live.nation~=nil then
        text(imgui,c.accent,'YOUR GATE GUARDS | '..CQ.nations[T.live.nation+1])
        for _,g in ipairs(T.routes.guards) do if g.nation==T.live.nation then text(imgui,c.muted,g.name..' | '..T.routes.zone_names[g.zone]..' | '..g.where) end end
    end
    for _,r in ipairs(T.routes.expeditionary) do
        local status,note=N.ef_status(ctx.config,r,os.time())
        if imgui.CollapsingHeader('['..status..'] '..r.name..'##travel_ef_'..r.id) then
            text(imgui,c.accent,r.name);text(imgui,c.text,'WARP TO: '..r.destination)
            text(imgui,c.text,note)
            local visited=T.ensure(ctx.config).visited[tostring(r.zone)]
            text(imgui,c.muted,visited and 'Destination visit observed by this addon.' or 'Prior visit not recorded here; the guard checks your actual visit history.')
            text(imgui,c.muted,'The return glyph goes back to the departure gate. Battle level restriction is applied when engaging the EF banner, not a permanent change to your level. The signup party check is not proof the group can win the battle.')
        end
        text(imgui,c.muted,'Signup Lv '..r.minimum..' | Battle '..(r.cap==75 and 'uncapped' or ('cap '..r.cap)))
    end
end
-- Only transient selection lives here. Reading a route never checks or saves it.
local function unlock_details(imgui,ctx,r,s)
    local c=Theme.colors;local p=T.ensure(ctx.config)
    text(imgui,c.accent,r.name)
    text(imgui,c.text,r.benefit)
    text(imgui,c.muted,'REQUIRES: '..r.requirements)
    text(imgui,c.muted,s.label..' | '..s.count..' / '..s.total..' checks')
    if r.key_items and not s.confirmed then
        text(imgui,c.accent,'KEY ROUTE | collect in any order, or use the gil alternative below')
        for _,item in ipairs(T.material_status(r,ctx.counts)) do
            text(imgui,item.held and item.held>0 and c.green or c.amber,item.name..': '..item.label..(item.location~='' and (' | '..item.location) or ''))
        end
        text(imgui,c.muted,'This character only. Keys are consumed at hand-in; the permanent pass decides whether access is unlocked.')
    end
    if r.route_to_norg and imgui.CollapsingHeader('Continue to Norg / Ninja##travel_norg_'..r.id) then
        text(imgui,c.text,r.route_to_norg)
        if ctx.open_quest and button(imgui,'Open Ninja walkthrough##travel_ninja') then ctx.open_quest('88:60') end
    end
    if r.kind=='outpost' then
        if s.confirmed then text(imgui,c.muted,'Supply run recorded complete for your current nation; no repeat run needed.')
        else local _,condition=N.supply(ctx.config,ctx.state,r,os.time());text(imgui,c.muted,condition) end
        local _,gate=N.op_gate(ctx.config);text(imgui,c.amber,gate)
        text(imgui,c.muted,'Warp minimum Lv '..r.warp_level..' | '..r.fee..' gil if owned by your nation, otherwise '..(r.fee*3)..' gil. Completed registration is saved by nation.')
        if s.access.origin:find('guard menu',1,true) and s.confirmed then text(imgui,c.muted,'Registration read from the Conquest guard. Speak to a supported home-city gate guard again to refresh it.')
        elseif T.live.nation~=nil and button(imgui,(s.confirmed and 'Clear supply-run record' or 'I completed this supply run')..'##travel_supply_'..r.id) then T.record_supply(ctx.config,r.id,not s.confirmed);ctx.save() end
    end
    if s.quest then
        text(imgui,c.muted,'Linked quest: '..s.quest.label)
        if G.guides[r.quest] then text(imgui,c.muted,'Walkthrough: '..s.quest.done..' / '..s.quest.total..' checks') end
        if button(imgui,'Open quest walkthrough##travel_open_'..r.id) then ctx.open_quest(r.quest) end
        if button(imgui,'Pin quest steps##travel_pinquest_'..r.id) then T.pin_quest(ctx.config,r.id);ctx.save() end
    end
    for _,key in ipairs(r.missions) do
        local row=require('missions').data.by_key[key]
        if row and ctx.open_tracker_row and button(imgui,'Mission: '..row.name..'##travel_mission_'..r.id..key) then ctx.open_tracker_row({kind='mission',key=key}) end
    end
    for _,step in ipairs(r.steps) do
        local checked={s.done[step.id]==true}
        if imgui.Checkbox('##travel_step_'..r.id..'_'..step.id,checked) then T.mark(ctx.config,r.id,step.id,checked[1]);ctx.save() end
        imgui.SameLine();text(imgui,checked[1] and c.muted or c.text,step.title)
        if step.zone then text(imgui,c.accent,G.location(step)) end
        if step.hint then text(imgui,c.muted,step.hint) end
        Help.tip(imgui,step.text)
        -- Instructions also remain available without hovering.
        if imgui.CollapsingHeader('How##travel_how_'..r.id..'_'..step.id) then text(imgui,c.muted,step.text) end
    end
    if button(imgui,(s.tracked and 'Unpin unlock' or 'Pin unlock')..'##travel_pin_'..r.id) then p.tracked[r.id]=not s.tracked or nil;ctx.save() end
    if r.kind~='outpost' and button(imgui,(p.confirmed[r.id] and 'Clear my unlock confirmation' or 'I verified this unlock in game')..'##travel_confirm_'..r.id) then p.confirmed[r.id]=not p.confirmed[r.id] or nil;ctx.save() end
    local _,muted=Reminders.status(ctx.config,ctx.state,r.id)
    if button(imgui,(muted and 'Unmute nearby suggestion' or 'Mute nearby suggestion')..'##travel_dismiss_'..r.id) then
        if Reminders.mute(ctx.config,ctx.state,r.id,not muted) then ctx.save() end
    end
    text(imgui,c.muted,'Key items, eligible quest rewards and observed Conquest guard menus can prove unlocks. Individual checkpoints and manual confirmations remain your notes. A missing supply parcel never proves a completed run.')
    if button(imgui,'Close unlock details##travel_close') then M.focus=nil end
end
-- Match the quest list, clipping long names without changing their stable IDs.
local function unlock_title(imgui,name)
    if type(imgui.CalcTextSize)~='function' or type(imgui.GetContentRegionAvail)~='function' then return name end
    local available=width(imgui.GetContentRegionAvail());local measured=width(imgui.CalcTextSize(name))
    if not available or not measured or measured<=available then return name end
    local result=''
    for char in name:gmatch('[%z\1-\127\194-\244][\128-\191]*') do
        local candidate=result..char
        if width(imgui.CalcTextSize(candidate..'...'))>available then break end
        result=candidate
    end
    return result..'...'
end
local function unlock_metadata(imgui,r,s)
    local c=Theme.colors
    local status=s.confirmed and 'Unlocked' or s.access.value==false and 'Missing' or s.count==s.total and 'Verify unlock' or 'Check unlock'
    local short=s.confirmed and 'Unlocked' or s.access.value==false and 'Missing' or 'Verify'
    local checks=s.count..'/'..s.total;local pin=s.tracked and ' | Pinned' or ''
    local help=r.name..'\n'..r.category..' | '..s.label..'\n'..checks..' personal checks'..pin..'\n'..r.benefit..'\nREQUIRES: '..r.requirements
    local color=s.confirmed and c.green or (s.access.value==false or s.count==s.total) and c.amber or c.muted
    List.metadata(imgui,{
        r.category..' | '..status..' | '..checks..' checks'..pin,
        status..' | '..checks..' checks'..pin,
        short..' | '..checks..pin,
        short..' | '..checks,
        short,
        '?',
    },color,help)
end
local function unlocks(imgui,ctx,p)
    local c=Theme.colors
    if imgui.Combo(control_label(imgui,'Category','travel_cat'),p.category,table.concat(cats,'\0')..'\0\0') then ctx.save() end
    if imgui.Combo(control_label(imgui,'Show','travel_filter'),p.filter,'All\0To do\0Pinned\0Unlocked\0\0') then ctx.save() end
    imgui.InputText(control_label(imgui,'Search','travel_search'),M.search,120)
    if button(imgui,'Reset filters##travel_reset') then p.category[1]=0;p.filter[1]=0;M.search={''};ctx.save() end
    local rows={};local selected
    local query=M.search[1]:lower()
    for _,r in ipairs(T.rows) do
        local s=T.status(ctx.config,ctx.state,r,ctx.counts)
        local show=(p.category[1]==0 or cats[p.category[1]+1]==r.category) and (query=='' or (r.name..' '..r.benefit..' '..r.requirements):lower():find(query,1,true))
        if p.filter[1]==1 and s.confirmed then show=false end
        if p.filter[1]==2 and not s.tracked then show=false end
        if p.filter[1]==3 and not s.confirmed then show=false end
        if show then rows[#rows+1]={row=r,status=s} end
    end
    M.list=List.sync(M.list,1,p.category[1]..'|'..p.filter[1]..'|'..query)
    List.prepare(imgui,M.list)
    local line=type(imgui.GetTextLineHeightWithSpacing)=='function' and imgui.GetTextLineHeightWithSpacing() or 20
    local preferred=ctx.config.ui and ctx.config.ui.list_height and ctx.config.ui.list_height[1] or 200
    local height=math.max(line*4+24,math.min(320,preferred))
    if imgui.BeginChild('TravelUnlockList',{0,height},1,0) then
        List.scroll(imgui,M.list)
        for index,entry in ipairs(rows) do
            local r,s=entry.row,entry.status
            List.gap(imgui,index,1)
            if List.select(imgui,unlock_title(imgui,r.name)..'###travel_'..r.id,M.focus==r.id,s.confirmed and c.green or c.accent) then M.focus=r.id end
            Help.tip(imgui,r.name..'\n'..r.benefit)
            unlock_metadata(imgui,r,s)
        end
        if #rows==0 then text(imgui,c.muted,'No matching unlocks. Reset the filters to show all.') end
    end
    imgui.EndChild()
    -- Resolve outside the visible-child branch so scrolling never drops details.
    for _,entry in ipairs(rows) do if entry.row.id==M.focus then selected=entry;break end end
    if selected then
        imgui.Separator();unlock_details(imgui,ctx,selected.row,selected.status)
    elseif #rows>0 then text(imgui,c.muted,'Select an unlock to read its route and checks.') end
end
function M.draw(imgui,ctx)
    Theme.select(ctx.config);local c=Theme.colors;local p=T.ensure(ctx.config)
    local owner=ctx.config.mog_rank and ctx.config.mog_rank.owner
    if M.config~=ctx.config or M.owner~=owner then M.config=ctx.config;M.owner=owner;M.search={''};M.focus=nil;M.list=nil end
    text(imgui,c.accent,'Routes & Unlocks')
    text(imgui,c.muted,(T.live.zone and ('You are in '..(T.routes.zone_names[T.live.zone] or ('zone '..T.live.zone))) or 'Current location unknown'))
    require('travel_stats_ui').draw(imgui,ctx)
    if imgui.Combo(control_label(imgui,'View','travel_panel'),p.panel,'Nearby unlocks\0Nearby services\0All unlocks\0Expeditionary Force\0All services\0Destination planner\0\0') then M.focus=nil;M.search={''};ctx.save() end
    if p.panel[1]~=5 and button(imgui,'Plan a destination##travel_plan') then p.panel[1]=5;ctx.save() end
    if imgui.CollapsingHeader('Nearby reminders and OP service status##travel_options') then
        if imgui.Checkbox('Automatic travel at top of MogJournal##travel_auto',p.automatic) then ctx.save() end
        if imgui.Checkbox('Include same city / mapped region##travel_region',p.region) then ctx.save() end
        Help.fit(imgui,'Automatic rows')
        if imgui.SliderInt('Automatic rows##travel_autolimit',p.auto_limit,1,6) then ctx.save() end
        Help.fit(imgui,'OP service')
        if imgui.Combo('OP service##travel_opgate',p.op_gate,'Unknown\0Blocked by treants (reported)\0Open (I verified)\0\0') then ctx.save() end
        text(imgui,c.muted,'OP service starts as blocked per your report. It is not a live world-event read. Mark Open after all 12 treants are defeated. This never clears completed supply runs.')
        local observed=T.live.nation~=nil and p.observed_outposts[tostring(T.live.nation)]
        if observed then text(imgui,c.muted,'Supply history read from '..tostring(observed.npc)..' on '..os.date('%Y-%m-%d %H:%M',observed.seen or 0)..'. Speak to a home-city gate guard again after new deliveries.')
        else text(imgui,c.muted,'Read supply history: speak normally to one of your nation\'s three home-city Conquest gate guards. Its menu supplies all 17 regional registration flags, including runs without a currently held parcel.') end
        text(imgui,c.muted,'Dismiss lasts for the current eligible visit. Mute lasts for this character until you unmute the entry. Quest and unlock pins stay separate.')
        if imgui.Button('Restore all nearby suggestions') and Reminders.restore_all(ctx.config,ctx.state) then ctx.save() end
    end
    if p.panel[1]==5 then require('travel_planner_ui').draw(imgui,ctx);return end
    if p.panel[1]==0 then opportunity_list(imgui,ctx);return end
    if p.panel[1]==3 then expeditionary(imgui,ctx);return end
    if p.panel[1]==1 or p.panel[1]==4 then Help.fit(imgui,'Find destination');imgui.InputText('Find destination##travel_service_search',M.search,120);services(imgui,ctx,p.panel[1]==4);return end
    unlocks(imgui,ctx,p)
end
return M
