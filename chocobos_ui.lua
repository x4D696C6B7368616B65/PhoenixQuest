local C=require('chocobos')
local I=require('inventory')
local Recipes=require('recipes')
local Theme=require('theme')
local Fit=require('board_tile_ui').fit
local Tip=require('card_tooltip_ui')
local M={states=setmetatable({},{__mode='k'})}
-- Section choice is runtime navigation. Saved care view 0-3 keeps its old meaning.
function M.state(config)
    local owner=type(config.mog_rank)=='table' and config.mog_rank.owner or nil
    local state=M.states[config]
    if not state or state.owner~=owner then state={section={0},owner=owner};M.states[config]=state end
    local value=type(state.section)=='table' and state.section[1]
    if type(value)~='number' or value~=value or value%1~=0 or value<0 or value>2 then state.section={0} end
    if not C.data.step_ids[state.breeding_step] then state.breeding_step=C.data.steps[1].id end
    return state
end
local function text(imgui,color,s) imgui.PushStyleColor(0,color);imgui.TextWrapped(s);imgui.PopStyleColor() end
local function combo(imgui,label,value,choices,caption)
    if imgui.SetNextItemWidth then
        local size=caption and imgui.CalcTextSize and imgui.CalcTextSize(caption)
        local measured=type(size)=='number' and size or size and (size.x or size[1]) or 0
        local reserve=caption and measured+12 or 0
        imgui.SetNextItemWidth(math.max(1,Theme.available_width(imgui)-reserve))
    end
    -- ### preserves the original control ID while removing repeated captions.
    return imgui.Combo((caption or '')..'###'..label,value,choices)
end
local function save(ctx,changed) if changed then ctx.save() end end
local function edit(imgui,ctx,label,array,lo,hi)
    imgui.TextWrapped(label)
    if imgui.InputInt('##choco_'..label,array) then array[1]=math.max(lo,math.min(hi,math.floor(tonumber(array[1]) or lo)));ctx.save() end
end
local function menu(rows)
    local names={};for _,row in ipairs(rows)do names[#names+1]=row.name end
    return table.concat(names,'\0')..'\0\0'
end
local function crop(imgui,id)
    local r=C.data.crops[id]
    if r then
        imgui.TextWrapped('Grow: Wildgrass Seeds + '..r.feed..'. Public yield when this crop is selected: '..r.yield..'. Other outcomes can occur.')
        imgui.TextWrapped(C.data.ingredient_notes[2235])
        imgui.TextWrapped('One feed in this public table; inspect the pot and feed only when prompted. No harvest time is verified.')
    end
end
local function timers(imgui,ctx,q,now)
    local muted,amber=Theme.colors.muted,Theme.colors.amber
    local status=C.raising_status(ctx.config,now)
    if status and status.clock_error then text(imgui,amber,'Clock moved before the saved start. Correct the raising clock before using this forecast.')
    elseif status then
        imgui.TextWrapped('Estimated raising day '..status.day..' | '..status.stage)
        text(imgui,muted,'Next raising rollover: '..C.remaining(status.next_day,now))
        if imgui.CollapsingHeader('Raising milestones') then
            for _,m in ipairs(status.milestones) do
                imgui.TextWrapped('Day '..m.day..' - '..m.name..': '..(m.reached and 'forecast reached; check trainer' or C.remaining(m.due,now)))
            end
        end
    else text(imgui,muted,'Raising clock not set. Start it after the trainer accepts your egg, or enter your current raising day below.') end
    if imgui.Button('Egg accepted now##choco') then save(ctx,C.set_day(ctx.config,now,0,0)) end
    if imgui.CollapsingHeader('Set or correct raising clock') then
        edit(imgui,ctx,'Hours per raising day',q.day_hours,1,168)
        edit(imgui,ctx,'Reported raising day',q.day_input,0,999)
        edit(imgui,ctx,'Hours into that day',q.age_hours,0,q.day_hours[1]-1)
        text(imgui,muted,'Public default: 24 real hours. The egg starts at elapsed day 0. Use the trainer report to correct this estimate; older guides may number days differently.')
        if imgui.Button('Save raising clock##choco') then
            if q.age_hours[1]>=q.day_hours[1] then text(imgui,amber,'Hours into the day must be less than the day length.')
            else save(ctx,C.set_day(ctx.config,now,q.day_input[1],q.age_hours[1])) end
        end
        if imgui.Button('Clear raising clock##choco') then save(ctx,C.clear_raising(ctx.config)) end
    end
    imgui.Separator()
    imgui.TextWrapped('Breeding pickup')
    local b=q.timers.breeding
    if b then
        text(imgui,amber,C.remaining(b.due,now))
        text(imgui,muted,(b.method or 'Saved timer')..' | local estimate '..os.date('%Y-%m-%d %H:%M',b.due))
        if imgui.Button('Clear pickup timer##choco') then save(ctx,C.clear_timer(ctx.config,'breeding')) end
    else text(imgui,muted,'No pickup timer. Start only after finishing the date with Finbarr.') end
    if imgui.Button('Breeding trade finished now##choco') then save(ctx,C.start_timer(ctx.config,'breeding',now,0)) end
    if imgui.CollapsingHeader('Breeding timer settings') then
        if imgui.Combo('Pickup wait',q.breed_mode,'Next midnight JST\0Elapsed real hours\0\0') then ctx.save() end
        if q.breed_mode[1]==1 then edit(imgui,ctx,'Breeding wait hours',q.breed_hours,1,168) end
        edit(imgui,ctx,'Trade happened hours ago',q.breed_elapsed,0,720)
        if imgui.Button('Set pickup from earlier trade##choco') then save(ctx,C.start_timer(ctx.config,'breeding',now,q.breed_elapsed[1])) end
        text(imgui,muted,'Public source: next midnight JST (15:00 UTC), not a Vana\'diel day or a fixed 24-hour wait. Confirm live behaviour. Changing settings affects the next timer you set; existing deadlines stay fixed.')
    end
    imgui.Separator()
    imgui.TextWrapped('Care / food / plant check reminder')
    local care=q.timers.care
    if care then text(imgui,muted,care.due<=now and 'Reminder due - check your chocobo and plants' or C.remaining(care.due,now)) end
    edit(imgui,ctx,'Reminder interval hours',q.care_hours,1,168)
    if imgui.Button('Care check logged now##choco') then save(ctx,C.start_timer(ctx.config,'care',now,0)) end
    if care and imgui.Button('Clear care reminder##choco') then save(ctx,C.clear_timer(ctx.config,'care')) end
    text(imgui,muted,'Personal reminder only. Feeding, plant harvest and breeding readiness must be checked in game. No notification is sent while the addon is closed.')
end
local function breeding(imgui,ctx,q)
    local main=I.main(ctx.counts)
    local counts={}
    for index,r in ipairs(C.data.breeding_items)do
        counts[index]=({'M card','F card','Ticket'})[index]..' '..(main and tostring(main[r.id] or 0) or '?')..'/1'
    end
    imgui.TextWrapped(table.concat(counts,' | '))
    if imgui.IsItemHovered() then
        local tip=Tip.begin(imgui)
        imgui.TextWrapped('Inventory / required: one Chococard (M), one Chococard (F) and one VCS Honeymoon Ticket. Counts use your main Inventory only; ? means unavailable.')
        Tip.finish(imgui,tip)
    end
    if combo(imgui,'Honeymoon plan',q.plan,menu(C.data.plans),'Plan') then ctx.save() end
    local plan=C.data.plans[q.plan[1]+1]
    text(imgui,Theme.colors.amber,'Unverified effects')
    if imgui.IsItemHovered() then
        local tip=Tip.begin(imgui)
        imgui.TextWrapped(plan.name..': '..plan.effect)
        imgui.TextWrapped(plan.egg)
        imgui.TextWrapped('Plan effects are source references, not guaranteed traits. Sports/Hiking egg types are marked guesses in the source. Confirm the awarded egg description in game.')
        Tip.finish(imgui,tip)
    end
    local state=M.state(ctx.config)
    text(imgui,Theme.colors.muted,'Select a step for instructions. Check boxes manually after completing each step.')
    for index,s in ipairs(C.data.steps)do
        local done={q.done[s.id]==true}
        -- Checkboxes keep the original manual record/undo path. A title click
        -- changes only runtime focus, never a check, timer, saved view or XP.
        if imgui.Checkbox('##choco_step_'..s.id,done) then
            save(ctx,C.check_step(ctx.config,s.id,done[1]));state.breeding_step=s.id
        end
        imgui.SameLine()
        local width=math.max(1,Theme.available_width(imgui))
        local full=index..'. '..s.title
        local label=Fit(imgui,full,math.max(1,width-4))
        imgui.PushStyleColor(0,state.breeding_step==s.id and Theme.colors.accent or Theme.colors.text)
        if imgui.Selectable(label..'##choco_step_select_'..s.id,state.breeding_step==s.id,0,{width,0}) then state.breeding_step=s.id end
        imgui.PopStyleColor()
        if label~=full and imgui.IsItemHovered() then
            local tip=Tip.begin(imgui);imgui.TextWrapped(full);Tip.finish(imgui,tip)
        end
    end
    -- One always-open detail area replaces the seven full-width accordions.
    -- Keep the complete source instructions and material warnings visible here,
    -- including when a narrow row label must be shortened to fit the window.
    imgui.Separator()
    for index,s in ipairs(C.data.steps)do
        if state.breeding_step==s.id then
            text(imgui,Theme.colors.accent,'Step '..index..' of '..#C.data.steps..': '..s.title)
            imgui.TextWrapped(s.text)
            break
        end
    end
    if ctx.open_quest then
        local label='Open Chocobo on the Loose##choco'
        local visible=require('task_menu_ui').wrap(imgui,'Open Chocobo on the Loose',math.max(1,Theme.available_width(imgui)-32))
        if imgui.Button(visible..'###'..label,{math.max(1,Theme.available_width(imgui)),0}) then ctx.open_quest('104:92') end
    end
end
local function eggs(imgui,ctx,q)
    if imgui.Combo('Egg warmth',q.egg,menu(C.data.eggs)) then ctx.save() end
    local e=C.data.eggs[q.egg[1]+1]
    for _,s in ipairs(e.sources)do imgui.TextWrapped(s) end
    if e.note then text(imgui,Theme.colors.amber,e.note) end
    text(imgui,Theme.colors.muted,'Dabih stock depends on her shop progression in public code; current stock and price are not detected. Egg warmth does not guarantee colour. Breeding parent cards carry separate traits.')
    if ctx.open_quest and imgui.Button('Open egg quest##choco') then ctx.open_quest('104:92') end
    if imgui.CollapsingHeader('All five egg types') then
        for _,r in ipairs(C.data.eggs)do imgui.TextWrapped(r.name..' | item '..r.id);for _,s in ipairs(r.sources)do imgui.TextWrapped(s)end end
    end
end
local function feed(imgui,ctx,q)
    if imgui.Combo('Feed or medicine',q.food,menu(C.data.foods)) then ctx.save() end
    local f=C.data.foods[q.food[1]+1]
    imgui.TextWrapped(f.effect)
    if f.note then text(imgui,Theme.colors.amber,f.note) end
    if f.where then imgui.TextWrapped(f.where) end
    local main=I.main(ctx.counts)
    text(imgui,Theme.colors.muted,'Inventory: '..(main and tostring(main[f.id] or 0) or '?')..' | feed effects are public-source references, not live detection')
    crop(imgui,f.id)
    if f.hq then text(imgui,Theme.colors.amber,'HQ output: not guaranteed. Pinning this recipe plans ingredients for attempts, not a guaranteed quantity of this HQ food.') end
    for _,key in ipairs(f.recipes or {})do
        local r=Recipes[key]
        if r then
            imgui.Separator()
            imgui.TextWrapped(r.name..' | '..r.craft..' '..r.cap..' | NQ yield '..r.yield_count)
            local ids={};for id in pairs(r.items)do ids[#ids+1]=tonumber(id)end;table.sort(ids)
            for _,id in ipairs(ids)do
                imgui.TextWrapped((r.names[id] or ctx.item_name(id))..' x'..r.items[tostring(id)]..' | Inventory: '..(main and tostring(main[id] or 0) or '?'))
            end
            ctx.config.recipe_pins=ctx.config.recipe_pins or {}
            local pinned=ctx.config.recipe_pins[key]
            if imgui.Button((pinned and 'Unpin feed recipe' or 'Pin feed recipe')..'##choco_'..key) then ctx.config.recipe_pins[key]=not pinned or nil;ctx.save() end
            if ctx.open_shopping and imgui.Button('Open ingredient checklist##choco_'..key) then ctx.open_shopping() end
            if imgui.CollapsingHeader('Chocobo ingredient notes##'..key) then
                for _,id in ipairs(ids)do
                    if C.data.ingredient_notes[id] then imgui.TextWrapped(C.data.ingredient_notes[id]) end
                    if C.data.crops[id] then imgui.TextWrapped(r.names[id]);crop(imgui,id) end
                end
            end
            if ctx.recipe_sources then ctx.recipe_sources(r,'choco_'..key) end
        end
    end
    if not f.recipes and ctx.recipe_sources then
        ctx.recipe_sources({items={[tostring(f.id)]=1},names={[f.id]=f.name}},'choco_food_'..f.id)
    end
    text(imgui,Theme.colors.muted,'No food is fed automatically. Check appetite before food or medicine. Recipes include crystals; pinning adds ingredients to the shared Shopping view without reserving inventory.')
end
local function care(imgui,ctx)
    local q=C.ensure(ctx.config);local now=ctx.now or os.time()
    if imgui.CollapsingHeader('Chocobo stats | trainer report')then
        local g=require('pet_journal').ensure(ctx.config)
        if type(g.chocobo)~='table'then g.chocobo={}end
        text(imgui,Theme.colors.muted,'Copy the trainer report here. These stats are entered by you, not detected automatically.')
        for _,label in ipairs({'Name','Strength','Endurance','Discernment','Receptivity'})do
            if type(g.chocobo[label])~='table' or type(g.chocobo[label][1])~='string'then g.chocobo[label]={''}end
            if imgui.InputText(label..'##chocobo_stat',g.chocobo[label],48)then g.chocobo.updated=now;ctx.save()end
        end
        if g.chocobo.updated then text(imgui,Theme.colors.muted,'Recorded '..os.date('%Y-%m-%d %H:%M',g.chocobo.updated))end
    end
    if combo(imgui,'Care & breeding view',q.view,'Timers\0Breeding steps\0Egg sources\0Feed & ingredients\0\0') then require('task_activity_ui').clear();ctx.save() end
    if q.view[1]==0 then timers(imgui,ctx,q,now)
    elseif q.view[1]==1 then breeding(imgui,ctx,q)
    elseif q.view[1]==2 then eggs(imgui,ctx,q)
    else feed(imgui,ctx,q) end
    if imgui.CollapsingHeader('Notes and progress') then
        if imgui.InputText('Chocobo notes',q.notes,1000) then ctx.save() end
        if #q.history>0 and imgui.Button('Undo Chocobo change##choco') then save(ctx,C.undo(ctx.config)) end
        if imgui.Button('Reset Chocobo run##choco') then save(ctx,C.reset_run(ctx.config)) end
        text(imgui,Theme.colors.muted,'Reset clears these timers and breeding checks. Notes, preferences, recipe pins and quest checklists stay saved. Undo can restore the run.')
    end
    if imgui.CollapsingHeader('Chocobo reference checks') then
        for _,note in ipairs(C.data.notes)do text(imgui,Theme.colors.amber,note) end
    end
end
local function activity(imgui,ctx,key,label)
    local A=require('activity_ranks');local v=A.view(ctx.config,key)
    text(imgui,require('mog_rank').ensure(ctx.config).effects[1] and v.color or Theme.colors.text,label..' | '..v.name)
    if imgui.SmallButton('Titles and themes##choco_'..key)then require('task_activity_ui').open(ctx,key)end
end
local function interactions(imgui,ctx)
    local g=require('life_journal').ensure(ctx.config)
    activity(imgui,ctx,'chocobo_pet','Chocobo visits')
    text(imgui,Theme.colors.text,g.counts.chocobo_pet..' Chocobo interactions | '..g.credits.chocobo_pet..' rank credits')
    require('activity_xp_ui').row(imgui,ctx.config,'chocobo_pet',ctx.now)
    require('ui_help').tip(imgui,require('life_data').tracks.chocobo_pet.note)
    text(imgui,Theme.colors.muted,'Direct interaction tracking is '..(g.enabled[1] and 'enabled' or 'paused')..' with everyday interactions in Mog life.')
    imgui.Spacing();imgui.Separator();imgui.Spacing()
    activity(imgui,ctx,'petting_zoo','Petting Zoo')
    text(imgui,Theme.colors.text,'Chocobos met: '..require('chocobo_interactions').unique_count(ctx.config))
    text(imgui,Theme.colors.text,'Rental location birds: '..require('rental_collection').unique_count(ctx.config))
    text(imgui,Theme.colors.muted,'The first confirmed ride from each verified renter adds one location bird. Repeat rides keep normal rental progress. Collection adds no extra XP.')
    local companion_ctx=setmetatable({trophy_wall_scope='companions'},{__index=ctx})
    require('trophy_wall_ui').draw(imgui,companion_ctx,'chocobos')
end
local function rentals(imgui,ctx)
    -- Read the original taxi record; rendering never records a ride or awards XP.
    local R=require('mog_rank');local p=require('tele_taxi').ensure(ctx.config)
    local day=R.period(ctx.config,ctx.now or os.time())
    local today=p.rental_day==day.key and p.rental_combo or 0
    activity(imgui,ctx,'buyer','Chocobo rentals')
    text(imgui,Theme.colors.text,string.format('%d rentals recorded | %d today',p.rentals,today or 0))
    text(imgui,Theme.colors.muted,'10 XP per rental | Daily combo: 3 x1.1, 6 x1.2, 10 x1.5')
    text(imgui,Theme.colors.muted,'A mapped rental choice must be followed by mounting. Menu visits, whistle mounts and ordinary zone changes do not count.')
    if require('activity_ranks').available(ctx.config,'rental_denied')then
        local g=require('life_journal').ensure(ctx.config)
        imgui.Spacing();imgui.Separator();imgui.Spacing()
        activity(imgui,ctx,'rental_denied',require('life_data').tracks.rental_denied.name)
        text(imgui,Theme.colors.text,g.counts.rental_denied..' confirmed refusals | '..g.credits.rental_denied..' rank credits')
        require('activity_xp_ui').row(imgui,ctx.config,'rental_denied',ctx.now)
        text(imgui,Theme.colors.muted,require('life_data').tracks.rental_denied.note)
    end
end
function M.draw(imgui,ctx)
    local state=M.state(ctx.config)
    text(imgui,Theme.colors.accent,'Chocobos')
    if combo(imgui,'Chocobo section',state.section,'Care & breeding\0Interactions & Petting Zoo\0Rentals\0\0')then require('task_activity_ui').clear()end
    if state.section[1]==1 then interactions(imgui,ctx)
    elseif state.section[1]==2 then rentals(imgui,ctx)
    else care(imgui,ctx)end
end
return M
