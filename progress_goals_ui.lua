-- Broader goal panels. Edits change saved notes only; no game input is sent.
-- Keep to the ImGui calls already used by the supported Ashita binding.
local Goals=require('progress_goals')
local RF=require('recipe_filter')
local Nearby=require('nearby')
local Jobs=require('jobs')
local Availability=require('phoenix_availability')
local M={edits={},guild_edit=nil,config=nil}
local Theme=require('theme')
local GuideNotes=require('guide_notes_ui')
local accent,muted,green,amber=Theme.colors.accent,Theme.colors.muted,Theme.colors.green,Theme.colors.amber
local craft_labels=table.concat(RF.crafts,'\0')..'\0\0'
local origin_labels={user_reported='User-reported',npc_reported='Ufanne total entered by you',server_event='Ufanne server-event observation'}

local function wrapped(imgui,color,text)
    imgui.PushStyleColor(0,color);imgui.TextWrapped(tostring(text));imgui.PopStyleColor()
end
local function save(ctx,changed) if changed then ctx.save() end end
local function amount(value)
    if type(value)~='number' then return 'Unknown' end
    local text=string.format('%.0f',value)
    local result,count=text,0
    repeat result,count=result:gsub('^(-?%d+)(%d%d%d)','%1,%2') until count==0
    return result
end
local function timestamp(value)
    if type(value)=='number' and value>=0 and value<math.huge then
        local ok,text=pcall(os.date,'!%Y-%m-%d %H:%M:%S UTC',value)
        if ok and text then return text end
    elseif type(value)=='string' and value~='' then return value end
    return 'Unknown'
end
local function valid_count(value,minimum)
    return type(value)=='number' and value==value and value<=2147483647 and value%1==0 and value>=minimum
end
local function notes(imgui,values,color)
    if type(values)=='string' then wrapped(imgui,color or muted,values)
    elseif type(values)=='table' then
        for _,value in ipairs(values) do
            if type(value)=='string' then wrapped(imgui,color or muted,value)
            elseif type(value)=='table' then notes(imgui,value.notes or value.text or value.title,color) end
        end
    end
end
local function note_values(values,out)
    out=out or {}
    if type(values)=='string' then out[#out+1]=values
    elseif type(values)=='table' then
        for _,value in ipairs(values) do
            if type(value)=='string' then out[#out+1]=value
            elseif type(value)=='table' then note_values(value.notes or value.text or value.title,out) end
        end
    end
    return out
end
local function location(row)
    if type(row.location)=='string' then return row.location end
    local data=type(row.location)=='table' and row.location or row
    local parts={}
    if data.npc and data.npc~='' then parts[#parts+1]=data.npc end
    if data.area and data.area~='' then parts[#parts+1]=data.area end
    if data.grid and data.grid~='' then parts[#parts+1]='('..data.grid..')' end
    return table.concat(parts,' | ')
end
local function source(imgui,value)
    if type(value)=='table' and value.confidence then wrapped(imgui,muted,value.confidence) end
end
local function reference(imgui,template,id)
    if not imgui.CollapsingHeader('Goal reference / limits##progress_reference_'..id) then return end
    local where=location(template)
    if where~='' then wrapped(imgui,accent,where) end
    notes(imgui,template.location_note)
    notes(imgui,template.notes)
    notes(imgui,template.completion_note,amber)
    notes(imgui,template.unknowns,amber)
end
local function open_quest(imgui,ctx,key,label,id)
    if key and type(ctx.open_quest)=='function' and imgui.Button(label..'##progress_open_'..id) then ctx.open_quest(key) end
end
local function new_counter_edit(status)
    return {total={status.total==nil and -1 or status.total},delta={0},origin={status.origin=='npc_reported' and 1 or 0},error=nil}
end
local function refresh_counter(ctx,id)
    M.edits[id]=new_counter_edit(Goals.counter_status(ctx.config,id,ctx.counts))
end
local function counter_edit(imgui,ctx,id,status)
    if not imgui.CollapsingHeader('Edit delivered count##progress_count_edit_'..id) then return end
    local edit=M.edits[id]
    if not edit then edit=new_counter_edit(status);M.edits[id]=edit end
    wrapped(imgui,muted,'Enter individual fish, not stacks. Replace the total with your personal Ufanne count; never add her total to an earlier count.')
    wrapped(imgui,muted,'-1 means no total entered. Saving requires an explicit total of 0 or more.')
    imgui.InputInt('Exact total##progress_count_total_'..id,edit.total)
    imgui.Combo('Reported by##progress_count_origin_'..id,edit.origin,'You\0Ufanne (entered by you)\0\0')
    if imgui.Button('Save exact total##progress_count_save_'..id) then
        if valid_count(edit.total[1],0) then
            save(ctx,Goals.set_count(ctx.config,id,edit.total[1],edit.origin[1]==1 and 'npc_reported' or 'user_reported',os.time()))
            edit.error=nil
        else edit.error='Enter a whole, nonnegative personal total before saving.' end
    end
    if imgui.Button('Reload saved total##progress_count_reload_'..id) then refresh_counter(ctx,id);edit=M.edits[id] end
    wrapped(imgui,muted,'Drafts stay unchanged when a fresh count arrives. Reload before replacing a newer observation.')
    if status.total~=nil then
        imgui.InputInt('Fish just delivered##progress_count_delta_'..id,edit.delta)
        if imgui.Button('Add delivered fish (manual)##progress_count_add_'..id) then
            if valid_count(edit.delta[1],1) then
                local changed=Goals.add_count(ctx.config,id,edit.delta[1],os.time())
                save(ctx,changed)
                if changed then refresh_counter(ctx,id);edit=M.edits[id] else edit.error='The count was not changed. Check the amount and latest saved total.' end
            else edit.error='Enter a positive whole number of fish you actually handed in.' end
        end
    else wrapped(imgui,amber,'Establish your delivered total before adding a manual delivery.') end
    if edit.error then wrapped(imgui,amber,edit.error) end
end
local function counter(imgui,ctx,id,template)
    local status=Goals.counter_status(ctx.config,id,ctx.counts)
    wrapped(imgui,accent,'Personal delivered total: '..amount(status.total)..' / '..amount(status.target)..' fish')
    wrapped(imgui,muted,'Count source: '..(origin_labels[status.origin] or (status.origin and tostring(status.origin) or 'Unknown')))
    wrapped(imgui,muted,'Observed / entered: '..timestamp(status.observed_at))
    if status.total~=nil and type(status.target)=='number' and status.target>0 then
        imgui.ProgressBar(math.max(0,math.min(1,status.total/status.target)),{-1,14},amount(status.total)..' / '..amount(status.target)..' fish')
    end
    wrapped(imgui,status.completed and green or muted,'Remaining recorded target: '..amount(status.remaining)..' fish')
    if status.completed then wrapped(imgui,amber,'Recorded target reached. This does not confirm rod receipt or journal completion.') end
    wrapped(imgui,muted,'Currently owned: '..amount(status.owned)..' | Main Inventory: '..amount(status.main)..' fish')
    wrapped(imgui,muted,'Main Inventory toward remaining target: '..amount(status.deliverable)..' fish')
    wrapped(imgui,muted,'Owned fish are separate from fish delivered. Inventory changes never prove a trade; confirm quest eligibility with the NPC.')
    if status.server_total~=nil then
        wrapped(imgui,muted,'Latest Ufanne personal-count observation: '..amount(status.server_total)..' fish')
        wrapped(imgui,muted,'Observation time: '..timestamp(status.server_at))
    end
    wrapped(imgui,amber,'Ufanne server-event parsing is not verified in a live Phoenix session. Use her personal count, not either brother\'s competition total.')
    if status.total==nil and id=='lu_shang' then
        wrapped(imgui,amber,'This character\'s delivered total is unknown. Start at 0 only if you have never handed in any carp.')
        if imgui.Button('Start at 0 (none delivered)##progress_count_zero_'..id) then
            save(ctx,Goals.set_count(ctx.config,id,0,'user_reported',os.time()));refresh_counter(ctx,id)
        end
    end
    if (status.history_count or 0)>0 and imgui.Button('Undo last count change##progress_count_undo_'..id) then
        save(ctx,Goals.undo_count(ctx.config,id));refresh_counter(ctx,id)
    end
    counter_edit(imgui,ctx,id,Goals.counter_status(ctx.config,id,ctx.counts))
    if #(template.routes or {})>0 and imgui.CollapsingHeader('Delivery routes / count checker##progress_routes_'..id) then
        wrapped(imgui,accent,'Personal count checker: '..location(template))
        for index,route in ipairs(template.routes) do
            wrapped(imgui,muted,(route.title or 'Quest route')..' | '..location(route))
            open_quest(imgui,ctx,route.quest_key,'Open route quest',id..'_route_'..index)
        end
        wrapped(imgui,muted,'Both routes share one 10,000-fish target. Follow the brother whose quest you accepted.')
    end
    reference(imgui,template,id)
end
local function status_color(row)
    if not row.complete then return muted end
    return tostring(row.label or ''):lower():find('journal',1,true) and
        not tostring(row.label or ''):lower():find('manual',1,true) and green or amber
end
local function linked_status(imgui,ctx,rows,label,id)
    if #(rows or {})==0 or not imgui.CollapsingHeader(label..'##progress_links_'..id) then return end
    for index,row in ipairs(rows) do
        local row_id=tostring(row.id or row.key or row.quest_key or index)
        wrapped(imgui,status_color(row),(row.title or row.name or 'Linked quest')..' | '..tostring(row.label or 'Status unknown'))
        notes(imgui,row.notes,amber)
        local where=location(row);if where~='' then wrapped(imgui,muted,where) end
        open_quest(imgui,ctx,row.key or row.quest_key,'Open linked quest',id..'_link_'..row_id)
        source(imgui,row.source)
    end
end
local function chain(imgui,ctx,id,template)
    local status=Goals.chain_status(ctx.config,ctx.state,id)
    wrapped(imgui,accent,amount(status.done)..' / '..amount(status.total)..' linked quests recorded complete')
    if type(status.total)=='number' and status.total>0 then imgui.ProgressBar(math.max(0,math.min(1,status.done/status.total)),{-1,14},amount(status.done)..' / '..amount(status.total)) end
    if status.completion_label then wrapped(imgui,amber,status.completion_label) end
    wrapped(imgui,muted,'Read-only quest summary. Journal completion and manual confirmations keep their own labels. Edit manual progress in the quest walkthrough.')
    for _,prerequisite in ipairs(status.prerequisites or {}) do
        if not prerequisite.complete and not status.job_confirmation then wrapped(imgui,amber,'Check external prerequisite: '..tostring(prerequisite.title)..' | '..tostring(prerequisite.label or 'Status unknown')) end
    end
    if status.alternative_route and not status.alternative_route.complete then
        wrapped(imgui,amber,'Continue alternative route: '..tostring(status.alternative_route.title)..'. It is not an extra required step.')
    end
    if status.next_step and not status.completed then
        local step=status.next_step
        wrapped(imgui,accent,'Next reference quest: '..tostring(step.title or step.name or 'Unknown'))
        wrapped(imgui,status_color(step),tostring(step.label or 'Status unknown'))
        local where=location(step);if where~='' then wrapped(imgui,muted,where) end
        GuideNotes.group(imgui,ctx,'goal:'..id..':step:'..tostring(step.id or step.quest_key or step.key or 'next')..':notes',
            'Quest notes',note_values(step.notes),muted)
        notes(imgui,step.level_note,amber)
        notes(imgui,step.prerequisite_note,amber)
        if #(step.requires or {})>0 then
            local titles={}
            for _,required in ipairs(step.requires) do
                local title=tostring(required)
                for _,candidate in ipairs(status.steps or {}) do if candidate.id==required then title=candidate.title or title;break end end
                titles[#titles+1]=title
            end
            wrapped(imgui,amber,'Reference prerequisite: '..table.concat(titles,', ')..'. Check the quest status and NPC requirements.')
        end
        open_quest(imgui,ctx,step.quest_key or step.key,'Open next quest',id..'_next')
    elseif status.completed then
        wrapped(imgui,amber,template.completion_note or 'Recorded quest progress is complete. Confirm the unlock in-game.')
    end
    wrapped(imgui,muted,'This is a reference order, not an availability or safe-solo check.')
    linked_status(imgui,ctx,status.prerequisites,'External prerequisites',id..'_prerequisites')
    linked_status(imgui,ctx,status.alternatives,'Alternative route (not an extra step)',id..'_alternatives')
    if imgui.CollapsingHeader('All linked quest statuses##progress_chain_steps_'..id) then
        for index,step in ipairs(status.steps or {}) do
            local step_id=tostring(step.id or step.quest_key or index)
            wrapped(imgui,status_color(step),index..'. '..tostring(step.title)..' | '..tostring(step.label or 'Status unknown'))
            open_quest(imgui,ctx,step.quest_key or step.key,'Open quest walkthrough',id..'_step_'..step_id)
            if imgui.CollapsingHeader('Quest reference##progress_chain_source_'..id..'_'..step_id) then
                local where=location(step);if where~='' then wrapped(imgui,muted,where) end
                notes(imgui,step.notes);notes(imgui,step.level_note,amber);notes(imgui,step.prerequisite_note,amber)
                source(imgui,step.source)
            end
        end
    end
    reference(imgui,template,id)
end
local function tracked(imgui,ctx)
    if not imgui.CollapsingHeader('Tracked progress goals##progress_tracked') then return end
    local rows=Goals.active_rows(ctx.config)
    if #rows==0 then wrapped(imgui,muted,'No broader goals tracked yet. Choose a template below.');return end
    wrapped(imgui,muted,'Progress is saved per character. Stop tracking keeps recorded counts and quest progress.')
    for _,row in ipairs(rows) do
        local template=row.template
        if not Availability.goal(row.id) then wrapped(imgui,amber,Availability.reason()..' Saved progress is retained.') end
        if imgui.CollapsingHeader((template.name or row.id)..'##progress_goal_'..row.id) then
            if imgui.Button('Stop tracking (keep progress)##progress_stop_'..row.id) then save(ctx,Goals.track(ctx.config,row.id,false))
            elseif template.kind=='counter' then counter(imgui,ctx,row.id,template)
            else chain(imgui,ctx,row.id,template) end
        end
    end
end
local function jobs(imgui,ctx)
    if not imgui.CollapsingHeader('Job unlocks (18 live + 2 future)##progress_jobs') then return end
    wrapped(imgui,muted,'Phoenix supports 18 jobs through ToAU. DNC/SCH below are future references. Status uses the final unlock quest or your confirmation; the live job roster and combat skills are not read yet.')
    for _,row in ipairs(Jobs.rows) do
        local s=Jobs.status(ctx.config,ctx.state,row.id)
        if imgui.CollapsingHeader(row.abbr..' | '..row.name..' | '..(Availability.job(row.id) and s.label or ('Unavailable | '..s.label))..'##job_'..row.id) then
            if row.base then wrapped(imgui,muted,'Available from character creation; no unlock quest required.')
            else
                if not Availability.job(row.id) then wrapped(imgui,amber,Availability.reason()) end
                if Availability.job(row.id) and imgui.Button('Track unlock goal##job_track_'..row.id) then save(ctx,Goals.track(ctx.config,row.goal,true)) end
                open_quest(imgui,ctx,row.final_key,'Open unlock quest','job_'..row.id)
                notes(imgui,row.note);notes(imgui,row.review,amber)
                if s.note and s.source=='journal' and not s.note.unlocked then wrapped(imgui,amber,'Your older locked note conflicts with the completed journal quest. Confirm the job menu and clear the note if stale.') end
                if imgui.Button('I have this job##job_yes_'..row.id) then save(ctx,Jobs.confirm(ctx.config,row.id,true,os.time())) end
                imgui.SameLine()
                if imgui.Button('Still locked##job_no_'..row.id) then save(ctx,Jobs.confirm(ctx.config,row.id,false,os.time())) end
                if s.note and imgui.Button('Clear my job note##job_clear_'..row.id) then save(ctx,Jobs.confirm(ctx.config,row.id,nil)) end
                wrapped(imgui,muted,'These buttons save your note only; they do not change quest checks or the game.')
            end
        end
    end
end
local function templates(imgui,ctx)
    if not imgui.CollapsingHeader('Add goal templates##progress_templates') then return end
    local active={};for _,row in ipairs(Goals.active_rows(ctx.config)) do active[row.id]=true end
    local ids={};for id in pairs(Goals.templates) do if Availability.goal(id) then ids[#ids+1]=id end end
    table.sort(ids,function(a,b)return (Goals.templates[a].name or a)<(Goals.templates[b].name or b) end)
    for _,id in ipairs(ids) do
        local template=Goals.templates[id]
        if imgui.CollapsingHeader((template.name or id)..(active[id] and ' (tracked)' or '')..'##progress_template_'..id) then
            wrapped(imgui,muted,template.kind=='counter' and ('Personal counter | '..amount(template.target)..' '..tostring(template.unit or 'items')) or ('Quest chain | '..amount(template.target)..' linked quests'))
            if not active[id] and imgui.Button('Track this goal##progress_track_'..id) then save(ctx,Goals.track(ctx.config,id,true)) end
            notes(imgui,template.completion_note,amber)
            reference(imgui,template,'template_'..id)
        end
    end
end
local function new_guild_edit(ctx,craft)
    local status=Goals.guild_status(ctx.config,craft)
    local index=0
    for i,name in ipairs(RF.crafts) do if name==status.craft then index=i-1;break end end
    return {craft={index},rank={status.rank or ''},gp={status.gp==nil and -1 or status.gp},purchase={status.purchase or ''},cost={status.purchase_cost==nil and -1 or status.purchase_cost},error=nil}
end
local function guild(imgui,ctx)
    if not imgui.CollapsingHeader('Guild progress / next purchase##progress_guild') then return end
    if not M.guild_edit then M.guild_edit=new_guild_edit(ctx) end
    local edit=M.guild_edit
    if imgui.Combo('Craft##progress_guild_craft',edit.craft,craft_labels) then
        M.guild_edit=new_guild_edit(ctx,RF.crafts[edit.craft[1]+1]);edit=M.guild_edit
    end
    local craft=RF.crafts[edit.craft[1]+1]
    local status=Goals.guild_status(ctx.config,craft)
    wrapped(imgui,accent,craft..' | Current character skill: '..amount(status.live_skill))
    wrapped(imgui,muted,'Recipe-filter skill: '..amount(status.effective_skill)..' ('..tostring(status.skill_origin or 'Unknown')..')')
    wrapped(imgui,muted,'Saved rank: '..((status.rank and status.rank~='') and status.rank or 'Unknown')..' | Entered: '..timestamp(status.rank_at))
    wrapped(imgui,muted,'Saved guild points: '..amount(status.gp)..' | Entered: '..timestamp(status.gp_at))
    wrapped(imgui,muted,'Next purchase: '..((status.purchase and status.purchase~='') and status.purchase or 'Not set'))
    wrapped(imgui,muted,'Recorded cost: '..amount(status.purchase_cost)..' GP | Remaining: '..amount(status.remaining)..' GP')
    if status.remaining==0 then wrapped(imgui,amber,'Recorded GP covers this cost. Check guild rank, availability and current points before purchasing.') end
    wrapped(imgui,muted,'Rank, GP and purchase target are your notes for this craft. They are not inferred from skill or detected as live guild data.')
    if (status.history_count or 0)>0 and type(Goals.undo_guild)=='function' and imgui.Button('Undo guild note change##progress_guild_undo') then
        save(ctx,Goals.undo_guild(ctx.config,craft));M.guild_edit=new_guild_edit(ctx,craft);edit=M.guild_edit
    end
    if imgui.CollapsingHeader('Edit guild notes (manual)##progress_guild_edit') then
        wrapped(imgui,muted,'Use -1 to explicitly clear GP or cost to Unknown; 0 records a known zero. Empty rank clears that note; empty purchase clears its cost too. Switching crafts loads that craft\'s saved notes.')
        imgui.InputText('Rank note##progress_guild_rank',edit.rank,64)
        imgui.InputInt('Guild points##progress_guild_gp',edit.gp)
        imgui.InputText('Next purchase##progress_guild_purchase',edit.purchase,128)
        imgui.InputInt('Cost in GP##progress_guild_cost',edit.cost)
        if imgui.Button('Save guild notes##progress_guild_save') then
            if valid_count(edit.gp[1],-1) and valid_count(edit.cost[1],-1) then
                save(ctx,Goals.set_guild(ctx.config,{craft=craft,rank=edit.rank[1],gp=edit.gp[1],purchase=edit.purchase[1],purchase_cost=edit.cost[1]},os.time()));edit.error=nil
            else edit.error='Use whole numbers of 0 or more, or -1 to clear a value to Unknown.' end
        end
        if imgui.Button('Reload saved guild notes##progress_guild_reload') then M.guild_edit=new_guild_edit(ctx,craft);edit=M.guild_edit end
        if edit.error then wrapped(imgui,amber,edit.error) end
    end
end
local function opportunities(imgui,ctx)
    if not imgui.CollapsingHeader('Same-zone opportunities##progress_opportunities') then return end
    wrapped(imgui,muted,'Same zone only; reference locations, not NPC distance or proof of availability. Check prerequisites and dialogue yourself.')
    local zone=Nearby.zone(ctx.core or AshitaCore)
    if not zone then wrapped(imgui,amber,'Waiting for a fresh current-zone read.');return end
    local rows=Goals.opportunities(ctx.config,ctx.state,zone,ctx.counts)
    if #rows==0 then wrapped(imgui,muted,'No mapped goal opportunities in this zone. Coverage is limited.');return end
    for index,row in ipairs(rows) do
        local row_id=tostring(row.id or row.name or index)..'_'..tostring(row.key or row.quest_key or '')
        wrapped(imgui,accent,row.name or 'Goal reference')
        local where=location(row);if where~='' then wrapped(imgui,muted,where) end
        notes(imgui,row.text)
        open_quest(imgui,ctx,row.key or row.quest_key,'Open quest','opportunity_'..row_id)
        if imgui.CollapsingHeader('Location source##progress_opportunity_source_'..row_id) then source(imgui,row.source) end
    end
end
function M.draw_guild(imgui,ctx)
    Theme.select(ctx.config);Goals.ensure(ctx.config)
    if M.config~=ctx.config then M.reset();M.config=ctx.config end
    local rewards=require('guild_reward_goals_ui');local pane=rewards.state(ctx).pane
    if imgui.SetNextItemWidth then imgui.SetNextItemWidth(-1)end
    imgui.Combo('##guild_goal_view',pane,'Reward goals\0NPC readings / daily notes\0\0')
    if pane[1]==0 then rewards.draw(imgui,ctx);return end
    require('guild_points_ui').draw(imgui,ctx)
    guild(imgui,ctx)
    local planner=require('planner');local p=planner.ensure(ctx.config);local task=p.tasks.gp
    if task then
        local status=planner.status(p,task,os.time())
        wrapped(imgui,accent,'Daily GP reminder | '..status)
        wrapped(imgui,muted,'Talk to the guild-point NPC to refresh the readings above. This reminder is checked off manually.')
        if imgui.Button('GP turn-in done today') then planner.mark(p,'gp','done',os.time());ctx.save() end
    end
end
function M.reset() M.edits={};M.guild_edit=nil;M.config=nil end
function M.draw(imgui,ctx)
    Theme.select(ctx.config)
    if M.config~=ctx.config then M.reset();M.config=ctx.config end
    Goals.ensure(ctx.config)
    jobs(imgui,ctx)
    tracked(imgui,ctx)
    templates(imgui,ctx)
    guild(imgui,ctx)
    opportunities(imgui,ctx)
end
return M
