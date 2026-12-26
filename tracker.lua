-- Compact on-screen objective log; pinning is independent of browser filters.
local Steps=require('quest_steps')
local Assist=require('quest_assist')
local Wait=require('wait_timers')
local Goals=require('progress_goals')
local Jobs=require('jobs')
local ENM=require('recurring')
local Planner=require('planner')
local Catalog=require('catalog')
local Garrison=require('garrison')
local Seasonal=require('seasonal')
local Preferences=require('preferences')
local Q=require('quest_items')
local Shopping=require('shopping')
local Missions=require('missions')
local Gear=require('gear')
local Progression=require('progression')
local Travel=require('travel')
local TravelNearby=require('travel_nearby')
local Availability=require('phoenix_availability')
local JournalOrder=require('journal_order')
local Pages=require('tracker_pages')
local M={resize={min_width=260,max_width=600,min_height=180,max_height=760,initial_height=330}}
-- Keep action context out of rows: completion echoes deep-copy their display
-- data, and must not copy config/state or inherit a live repeat action.
local repeat_contexts=setmetatable({},{__mode='k'})
local function repeat_context(c,state,key,s)
    local r=c.quest_steps and c.quest_steps.progress and c.quest_steps.progress[key]
    return {config=c,state=state,key=key,owner=state and state.owner,bound=state and state.bound_config,
        pin=c.goals and c.goals[key],record=r,done=r and r.done,history=r and r.history,
        latest=r and r.history and r.history[#r.history],manual=s.manual_complete,run=s.repeat_run,
        live=s.live_complete,saved=s.saved_complete}
end
local function valid(v,lo,hi) return type(v)=='number' and v==v and v>=lo and v<=hi end
function M.ensure(c)
    c.tracker=c.tracker or {};local p=c.tracker
    for k,v in pairs({enabled=true,hide_game_menu=true,hide_cutscenes=true,solid_background=false,manual_size=false,locked=true,clickthrough=false,show_locations=true,show_progress=true,jobs=true,job_suggestions=true,progression_suggestions=true,signet_prep=true,warp_prep=true,travel=true,successors=true,enm=true,crafts=true,crafts_collapsed=false}) do
        if type(p[k])~='table' or type(p[k][1])~='boolean' then p[k]={v} end
    end
    for k,v in pairs({width={340,260,600},rows={5,1,12},opacity={0,0,1},alignment={1,0,1},x={32,0,16000},y={120,0,16000}}) do
        if type(p[k])~='table' or not valid(p[k][1],v[2],v[3]) then p[k]={v[1]} end
    end
    local sz=M.resize
    if type(p.manual_width)~='table' or not valid(p.manual_width[1],sz.min_width,sz.max_width) then p.manual_width={p.width[1]} end
    if type(p.manual_height)~='table' or not valid(p.manual_height[1],sz.min_height,sz.max_height) then p.manual_height={sz.initial_height} end
    if type(p.page_rows)~='table' then p.page_rows={Pages.default} end
    p.page_rows[1]=Pages.limit(p.page_rows[1])
    if p.alignment[1]~=0 and p.alignment[1]~=1 then p.alignment={1} end
    p.recipe_expanded=type(p.recipe_expanded)=='table' and p.recipe_expanded or {}
    p.focus=type(p.focus)=='string' and p.focus or '';return p
end
local function recipe_row(c,state,counts,key)
    local def=Q.definitions[key]
    local shared=require('quest_share').recipe_visible(c,key)
    if not def or def.kind~='craft' or Preferences.hidden(c,'uses',key) and not shared then return end
    -- Each recipe uses its planned batch count and the existing conservative bag
    -- accounting. Stock is shared, not reserved across separate recipe cards.
    local plan=Shopping.plan({recipe_pins={[key]=true},shopping={batches=c.shopping and c.shopping.batches or {}}},state,counts)
    local pin=plan.pins[1]
    if not pin then return end
    local objective=plan.main_ready and 'Materials ready in Inventory'
        or plan.all_owned and 'Move materials to Inventory'
        or not plan.inventory_known and 'Inventory unknown'
        or not plan.owned_complete and 'Some bags unread — known stock only'
        or ('Collect '..plan.missing_types..' missing ingredient type'..(plan.missing_types==1 and '' or 's'))
    return {id='recipe:'..key,key=key,kind='craft',shared=shared,title=def.name,objective=objective,
        progress=pin.batches..' planned synth'..(pin.batches==1 and '' or 's'),
        ingredients=plan.rows,materials_ready=plan.main_ready,materials_owned=plan.all_owned}
end
local job_by_goal={};for _,j in ipairs(Jobs.rows) do if j.goal then job_by_goal[j.goal]=j end end
local function quest_row(c,state,key,title,id)
    if Steps.hidden(c,state,key) then return nil end
    if not Availability.quest(key) then
        return {id=id or 'quest:'..key,key=key,kind='quest',title=title or Catalog[key] or key,
            objective=Availability.reason(),progress='Saved guide retained; unavailable content',unavailable=true}
    end
    local s=Assist.view(c,state,key)
    if s.completed then
        -- Only explicit personal pins get a repeat prompt. Completed one-offs
        -- and automatic/chain projections keep their existing visibility policy.
        if id or not (c.goals and c.goals[key]) or not (s.guide and s.guide.repeatable==true) then return nil end
        local row={id='quest:'..key,key=key,kind='quest',title=title or s.guide.name or Catalog[key] or key,
            objective='Completed — repeat available',progress=s.label,repeat_ready=true}
        repeat_contexts[row]=repeat_context(c,state,key,s)
        return row
    end
    local step=s.next_step
    -- Control-only fallback permits undo without changing the pending objective.
    local anchor=step or type(s.guide)=='table' and type(s.guide.steps)=='table' and s.guide.steps[#s.guide.steps]
    local hints={}
    for _,travel in ipairs(Steps.travel_requirements(c,state,key)) do hints[#hints+1]=travel.short or travel.text end
    local fame=Steps.fame_requirement(c,state,key)
    if fame then hints[#hints+1]=fame.short elseif step and step.hint then hints[#hints+1]=step.hint end
    return {id=id or 'quest:'..key,key=key,title=Assist.title(c,key,title or (s.guide and s.guide.name) or Catalog[key] or key),
        helping=s.helping,shared=Assist.visible(c,state,key),badge=s.helping and '* QUEST GUIDE *' or nil,
        objective=s.reward_tail and s.reward_tail.active and not s.helping and not step and (s.reward_tail.state=='blocked' and 'Reward blocked; review quest Options' or 'Verify reward receipt in quest Options') or step and step.title or s.helping and 'Open helper controls to finish' or (s.guide and 'Confirm the reward / completion' or 'Open quest details; steps not mapped yet'),
        location=Steps.location(step),step_id=anchor and anchor.id,hint=#hints>0 and table.concat(hints,' ') or nil,
        progress=step and Steps.checklist_label(s) or s.helping and (s.total>0 and 'All helper steps checked | Finish helping' or 'Guide not mapped | Finish helping') or
            s.repeat_run and require('quest_checklist_view').supported(key) and (Steps.checklist_label(s)..' | '..s.label) or s.label,kind='quest',
        note=s.reward_tail and s.reward_tail.active and not s.helping and ('Journal complete | '..s.reward_tail.label) or s.live_complete==nil and 'Journal pending' or nil}
end
-- The legacy sort establishes shared precedence and relative order. If direct
-- personal pins and passive suggestions compete, only reuse their existing
-- slots (and the active focus slot). Keep explicit order and other rows intact.
local function prefer_personal_pins(c,p,rows)
    local goals,missions=c.goals,c.mission_pins
    if #rows<2 or not (goals and next(goals) or missions and next(missions)) or JournalOrder.has_objective_order(c) then return end
    local tracked_travel=type(c.travel)=='table' and c.travel.tracked
    if type(tracked_travel)~='table'then tracked_travel=nil end
    local slots,pins,suggestions={},{},{}
    local focus,seen_suggestion,inverted
    for i,r in ipairs(rows) do
        if not r.helping and r.shared~=true and r.kind~='quest_share' and JournalOrder.section(r)~='crafting' then
            local pin=r.kind=='quest' and goals and goals[r.key] and r.id=='quest:'..r.key
                or r.kind=='mission' and missions and missions[r.key]==true and r.id=='mission:'..r.key
            local suggestion=not pin and (r.kind=='quest_successor' or r.automatic==true
                and not (r.kind=='travel' and tracked_travel and tracked_travel[r.key]==true))
            local focused=r.id==p.focus
            if pin or suggestion or focused then
                slots[#slots+1]=i
                if suggestion then seen_suggestion=true
                elseif pin and seen_suggestion then inverted=true end
                if focused then focus=r
                elseif pin then pins[#pins+1]=r
                else suggestions[#suggestions+1]=r end
            end
        end
    end
    if not inverted then return end
    local n=1
    if focus then rows[slots[n]]=focus;n=n+1 end
    for _,r in ipairs(pins)do rows[slots[n]]=r;n=n+1 end
    for _,r in ipairs(suggestions)do rows[slots[n]]=r;n=n+1 end
end
function M.rows(c,state,counts,now,ctx)
    local p=M.ensure(c);local rows,ids,quests={},{},{}
    local function add(r)
        if not r then return end
        -- Only an actual quest projection shares a card. A linked travel
        -- benefit after quest completion remains its own objective.
        local quest=(r.kind=='quest' or r.kind=='quest_successor' or r.kind=='job_unlock') and r.key or r.kind=='travel' and r.quest_key
        local identity
        if quest then
            local session=r.helping and Assist.session(c,quest)
            local context=r.helping and ('helper:'..tostring(session and session.invitation_id or '')..':'..tostring(session and session.sender or '')) or 'personal'
            identity=table.concat({tostring(state and state.owner or ''),'quest',quest,context},'|')
        end
        local prior=identity and quests[identity] or ids[r.id]
        if prior then
            -- Availability decorates the user's existing personal card without
            -- replacing its pin, checklist controls, focus or helper identity.
            if r.kind=='quest_successor' then prior.next_quest_suggestion=r;return end
            if r.job_suggestion then prior.job_nearby_suggestion=r;return end
            -- Prefer the explicit quest card over its travel projection, but
            -- carry the nearby reminder controls onto that one card.
            local suggestion=r.automatic and r.kind=='travel' and r or prior.nearby_suggestion
                or prior.automatic and prior.kind=='travel' and prior
            if r.kind=='quest' and prior.kind=='travel' then
                for i,v in ipairs(rows)do if v==prior then rows[i]=r;break end end
                ids[prior.id]=r;ids[r.id]=r;quests[identity]=r;prior=r
            end
            if suggestion and suggestion~=prior then prior.nearby_suggestion=suggestion end
            return
        end
        rows[#rows+1]=r;ids[r.id]=r
        if identity then quests[identity]=r end
    end
    add(require('quest_share').row(c))
    for key,g in pairs(c.goals or {})do if Assist.visible(c,state,key)then add(quest_row(c,state,key,g.label))end end
    add(require('town_prep').row(c,state,counts,now or os.time()))
    for _,r in ipairs(require('xp_rings').rows(c,counts,now or os.time()))do add(r)end
    if p.travel[1] then
        for index,r in ipairs(TravelNearby.auto_rows(c,state,counts,now)) do
            r.auto_order=index;add(r)
        end
    end
    for key,g in pairs(c.goals or {}) do add(quest_row(c,state,key,g.label)) end
    for _,r in ipairs(Missions.tracker_rows(c,state)) do add(r) end
    if p.jobs[1] then
        for _,g in ipairs(Goals.active_rows(c)) do
            local job=job_by_goal[g.id];local unlocked=job and Jobs.status(c,state,job.id).unlocked
            if not unlocked and Availability.goal(g.id) then
                if g.template.kind=='chain' then
                    local chain=Goals.chain_status(c,state,g.id);local step=chain.next_step
                    if step and not chain.completed then
                        local r=quest_row(c,state,step.quest_key,g.template.name,'goal:'..g.id)
                        if r and not Steps.guides[step.quest_key] then
                        r.objective=step.title;r.location=step.area
                        end
                        add(r)
                    end
                elseif g.template.kind=='counter' then
                    local s=Goals.counter_status(c,g.id,counts)
                    add({id='goal:'..g.id,kind='progress',title=g.template.name,
                        objective=s.completed and 'Target reached — confirm the rod reward' or (s.total and ((s.remaining or 0)..' carp still to deliver') or 'Check your personal delivered total with Ufanne'),
                        location=g.template.area..' | '..g.template.npc,progress=s.total and (s.total..' / '..s.target) or 'Delivered total unknown'})
                end
            end
        end
    end
    if p.enm[1] then
        for index,g in ipairs(ENM.groups) do
            local s=ENM.status(c,g.id,now)
            if s.tracked then
                local detail=s.held and 'Entry item held — plan the battlefield' or (s.remaining and s.remaining>0 and 'Wait before the next pickup check' or 'Check '..g.npc..' for '..g.key_name)
                add({id='enm:'..g.id,kind='enm',enm_index=index-1,title=g.name,objective=detail,
                    location=g.area..' | '..g.npc,progress=s.remaining and (s.remaining>0 and Planner.countdown(s.remaining) or 'Wait elapsed; check NPC') or 'Cooldown not recorded'})
            end
        end
    end
    local plan=Planner.ensure(c)
    for _,g in ipairs(Garrison.rows) do
        local s=Garrison.status(c,g.key,counts)
        if s.tracked and s.owned and s.owned>0 and not Preferences.hidden(c,'uses',g.key) then
            add({id=g.key,key=g.key,kind='event',title='Garrison: '..g.area,
                objective=s.held and (g.item_name..' in Inventory') or ('Move '..g.item_name..' to Inventory'),
                location=s.eligibility,progress=s.summary})
        end
    end
    for _,r in ipairs(Seasonal.tracker_rows(c,counts,Travel.live.zone,now)) do add(r) end
    if p.jobs[1] then
        for _,r in ipairs(Gear.tracker_rows(c,counts)) do add(r) end
        for _,r in ipairs(Progression.tracker_rows(c,counts,ctx)) do add(r) end
    end
    if p.travel[1] then for _,r in ipairs(Travel.tracker_rows(c,state,counts)) do if not (r.quest_key and Assist.visible(c,state,r.quest_key))then add(r)end end end
    for _,r in ipairs(Planner.rows(plan,now)) do
        if r.task.tracked and r.status=='TO DO' then add({id='task:'..r.task.id,task_key=r.task.id,kind='task',title=r.task.name,
            objective=r.task.note or 'Open your task checklist',progress=r.task.cadence=='weekly' and 'Weekly task' or 'Daily task'}) end
    end
    for key,pinned in pairs(c.recipe_pins or {}) do
        if pinned and (p.crafts[1] or require('quest_share').recipe_visible(c,key)) then add(recipe_row(c,state,counts,key)) end
    end
    if p.successors[1] then for _,r in ipairs(require('quest_successors').rows(c,state,counts))do add(r)end end
    if ctx and p.job_suggestions[1] then
        for index,r in ipairs(require('job_unlock_nearby').rows(ctx))do r.auto_order=100+index;add(r)end
    end
    if ctx and p.progression_suggestions[1] then
        for index,r in ipairs(require('progression_nudges').rows(ctx))do
            local duplicate=false
            for _,prior in ipairs(rows)do
                local quest=prior.quest_key or ((prior.kind=='quest' or prior.kind=='quest_successor' or prior.kind=='job_unlock') and prior.key)
                local mission=prior.mission_key or (prior.kind=='mission' and prior.key)
                if (r.quest_key and quest==r.quest_key) or (r.mission_key and mission==r.mission_key)then duplicate=true;break end
            end
            if not duplicate then r.auto_order=200+index;add(r)end
        end
    end
    if ctx and p.crafts[1] and p.progression_suggestions[1] then
        for _,r in ipairs(require('fishing_craft_guidance').rows(ctx))do
            local pinned
            for _,prior in ipairs(rows)do if prior.kind=='craft' and prior.key==r.key then pinned=prior;break end end
            if pinned then
                pinned.fishing_preparation=r
                pinned.progress=pinned.progress..' | Repair: '..r.objective
            else add(r)end
        end
    end
    if ctx and p.crafts[1] then for _,r in ipairs(require('fishing_routes').rows(ctx))do add(r)end end
    table.sort(rows,function(a,b)
        if (a.kind=='quest_share')~=(b.kind=='quest_share') then return a.kind=='quest_share' end
        if (a.shared==true)~=(b.shared==true) then return a.shared==true end
        local aa=a.nearby_suggestion or a.automatic and a
        local ba=b.nearby_suggestion or b.automatic and b
        if (not not aa)~=(not not ba) then return not not aa end
        if aa and ba then return aa.auto_order<ba.auto_order end
        if (a.id==p.focus)~=(b.id==p.focus) then return a.id==p.focus end
        if a.kind~=b.kind then local order={quest=1,quest_successor=1,job_unlock=1,mission=2,milestone=3,progress=3,enm=4,event=5,seasonal=6,task=7,craft=8,spell=9,gear=10,pup=11,travel=12};if order[a.kind]~=order[b.kind]then return order[a.kind]<order[b.kind]end end
        if a.title~=b.title then return a.title<b.title end
        return a.id<b.id
    end)
    prefer_personal_pins(c,p,rows)
    for _,r in ipairs(rows) do
        if r.item_id then
            local stock=require('alt_inventory').stock(counts,r.item_id,now)
            if stock.total>0 then
                local alt=stock.rows[1]
                r.alt_label='Alt: '..alt.name..' x'..alt.count..' | '..alt.age..(stock.ex and ' | EX' or '')..(#stock.rows>1 and (' | +'..(#stock.rows-1)..' chars') or '')
            end
        end
        local kind=r.kind=='travel' and r.quest_key and 'quest' or r.kind
        local key=r.quest_key or r.key
        local step=r.step_id
        if kind=='mission' then local v=require('mission_steps').view(c,key);step=v and v.next_step and (v.next_step.wait_step or v.next_step.id) end
        if kind=='task' then key=r.task_key;step='turnin' end
        if key and step and not r.helping then
            local st=Wait.for_step(c,kind,key,step,now)
            r.wait_label=st and (st.compact_label or st.label)
        end
    end
    return JournalOrder.apply(c,rows)
end
function M.focus(c,id)
    local p=M.ensure(c);if p.focus==id then return false end;p.focus=id;return true
end
function M.start_repeat(c,state,row)
    local prior=row and repeat_contexts[row]
    if not prior or not row.repeat_ready or row.completed_hold or row.kind~='quest'
        or prior.config~=c or prior.state~=state or prior.key~=row.key or not (c.goals and c.goals[row.key])
        or Steps.hidden(c,state,row.key) or not Availability.quest(row.key) or Assist.helping(c,row.key) then return false end
    local s=Steps.status(c,state,row.key)
    if not s.completed or not (s.guide and s.guide.repeatable==true) then return false end
    local current=repeat_context(c,state,row.key,s)
    -- A button rendered for another owner, pin, journal state or manual run
    -- must not reset the newly selected context. Re-render to act on that state.
    for _,field in ipairs({'owner','bound','pin','record','done','history','latest','manual','run','live','saved'}) do
        if prior[field]~=current[field] then return false end
    end
    if not state or state.bound_config~=c or type(state.owner)~='string' or state.owner==''
        or not c.mog_rank or c.mog_rank.owner~=state.owner then return false end
    return Steps.start_repeat(c,state,row.key)
end
function M.complete_step(c,state,row)
    if not row or row.completed_hold or not row.step_id then return false end
    if row.kind=='mission' then
        local assist=require('mission_assist')
        if row.helping and not assist.helping(c,row.key) then return false end
        local status=Missions.status(state,row.key)
        if not row.helping and status.completed and not status.current then return false end
        local model=row.helping and assist or require('mission_steps');local v=model.view(c,row.key)
        if not v or v.needs_route then return false end
        return model.mark(c,row.key,row.step_id,true)
    end
    if row.kind=='seasonal' then
        local r=Seasonal.record(c,row.key)
        if not r or r.steps[row.step_id] then return false end
        return Seasonal.mark_step(c,row.key,row.step_id,true)
    end
    local key=row.kind=='quest' and row.key or row.kind=='travel' and row.quest_key
    if key and Assist.helping(c,key) then return Assist.mark(c,key,row.step_id,true) end
    if not key or Steps.status(c,state,key).completed then return false end
    return Steps.mark_step(c,key,row.step_id,true)
end
function M.can_complete(row)
    return row~=nil and not row.completed_hold and row.step_id~=nil and (row.kind=='quest' or row.kind=='seasonal' or row.kind=='travel' and row.quest_key~=nil or row.kind=='mission')
end
return M
