-- A separate objective overlay. Checkoffs save local notes; titles open details.
local imgui=require('imgui')
local T=require('tracker')
local Theme=require('theme')
local Classic=require('classic_window')
local XI=require('ffxi_window_skin')
local Layout=require('tracker_layout')
local Pages=require('tracker_pages')
local Order=require('journal_order')
local GridText=require('grid_text_ui')
local Help=require('ui_help')
local Vendors=require('vendors')
local CQ=require('conquest')
local ItemCategories=require('item_categories')
local Completion=require('tracker_completion')
local Model=require('tracker_frame_model')
local GameMenu=require('game_menu_focus')
local CraftVisual=require('craft_visual_ui')
local BellyRepeat=require('belly_repeat_guidance')
local M={config=nil,apply_position=true,last_move=0,position_dirty=false,drag=nil}
local gold={1,.81,.43,1}
local function text(color,s)
    imgui.PushStyleColor(0,color);imgui.TextWrapped(s);imgui.PopStyleColor()
    return type(imgui.IsItemClicked)=='function' and imgui.IsItemClicked(0)
end
local function component(v,key,index)
    if type(v)=='number' then return v end
    local ok,n=pcall(function()return v[key] or v[index] end)
    return ok and type(n)=='number' and n or nil
end
local function aligned(color,s,p,compact,grids)
    if type(imgui.CalcTextSize)~='function' or type(imgui.GetCursorPosX)~='function' or type(imgui.SetCursorPosX)~='function' then return text(color,s) end
    local left=imgui.GetCursorPosX()
    local width=component(imgui.GetContentRegionAvail(),'x',1)
    local function measure(value) return component(imgui.CalcTextSize(value),'x',1) or 0 end
    if not width or width<=0 or measure('M')<=0 then return text(color,s) end
    local clicked=false
    local draw_text=imgui.TextUnformatted or imgui.Text
    imgui.PushStyleColor(0,color)
    local lines=compact and {Layout.single_line(s,width,measure)} or Layout.lines(s,width,measure)
    local parts=grids and GridText.project(s,lines)
    for n,line in ipairs(lines) do
        imgui.SetCursorPosX(left+(p.alignment[1]==1 and math.max(0,width-measure(line)) or 0))
        if parts then
            if GridText.line(imgui,parts[n],Theme.colors.accent,measure)then clicked=true end
        else
            draw_text(line)
            if type(imgui.IsItemClicked)=='function' and imgui.IsItemClicked(0) then clicked=true end
        end
    end
    imgui.PopStyleColor()
    return clicked
end
local function point(fn)
    if type(fn)~='function' then return end
    local ok,a,b=pcall(fn)
    if not ok then return end
    local x,y
    if type(a)=='number' then x,y=a,b else x,y=component(a,'x',1),component(a,'y',2) end
    if type(x)=='number' and type(y)=='number' and x==x and y==y and math.abs(x)<100000 and math.abs(y)<100000 then return x,y end
end
local function shift_down()
    if type(imgui.GetIO)~='function' then return false end
    local ok,shift=pcall(function()return imgui.GetIO().KeyShift end)
    return ok and shift==true
end
local function remember(p,x,y)
    x=math.max(0,math.min(16000,math.floor(x)));y=math.max(0,math.min(16000,math.floor(y)))
    if x~=p.x[1] or y~=p.y[1] then
        p.x[1]=x;p.y[1]=y;p.positioned=true;M.last_move=os.time();M.position_dirty=true
    end
end
local function drag(ctx,p,shift)
    if not shift or type(imgui.IsMouseDown)~='function' or not imgui.IsMouseDown(0) then M.drag=nil;return end
    if type(imgui.SetWindowPos)~='function' then return end
    local x,y=point(imgui.GetMousePos)
    if not x then return end
    if not M.drag and type(imgui.IsMouseClicked)=='function' and imgui.IsMouseClicked(0)
        and type(imgui.IsWindowHovered)=='function' and imgui.IsWindowHovered() then
        local wx,wy=point(imgui.GetWindowPos)
        if wx then M.drag={mouse_x=x,mouse_y=y,x=wx,y=wy} end
    end
    if M.drag then
        remember(p,M.drag.x+x-M.drag.mouse_x,M.drag.y+y-M.drag.mouse_y)
        imgui.SetWindowPos({p.x[1],p.y[1]})
    end
end
function M.invalidate_model() Model.invalidate() end
function M.reset() require('journal_order_ui').reset();M.config=nil;M.pager={};M.turn=nil;M.scroll_pending=nil;M.apply_position=true;M.position_dirty=false;M.apply_size=true;M.size_mode=nil;M.size_dirty=false;M.drag=nil;require('tracker_steps').reset();require('immortal_route_choice_ui').reset_journal();Model.invalidate();Completion.reset() end
local function open(ctx,row)
    if row.kind=='town_prep' then return end
    if not row.completed_hold and not M.drag and not shift_down() and not T.ensure(ctx.config).clickthrough[1] then
        if row.kind=='fishing_route' then require('fishing_routes_ui').open(ctx,row)
        elseif row.kind=='fishing_prep' then require('fishing_craft_guidance_ui').open(ctx,row)
        elseif row.kind=='milestone' then require('progression_nudges_ui').open(ctx,row)
        elseif row.job_suggestion then require('job_unlock_nearby_ui').open(ctx,row)
        elseif row.kind=='quest_successor' then require('quest_successors_ui').open(ctx,row)
        elseif ctx.open_tracker_row then ctx.open_tracker_row(row)end
    end
end
local function craft_section(ctx,p,rows,shift,total)
    if total==0 then return end
    local interactive=not M.drag and not shift and not p.clickthrough[1]
    imgui.Spacing()
    if aligned(gold,(p.crafts_collapsed[1] and '[+] ' or '[-] ')..'CRAFTING ('..total..')',p) and interactive then
        p.crafts_collapsed[1]=not p.crafts_collapsed[1];ctx.save()
    end
    Help.tip(imgui,'Click to collapse or expand Crafting. Turn the category off in Settings > On-screen objective tracker. Recipe pins and planned batches are retained.')
    if p.crafts_collapsed[1] then return end
    for i=1,#rows do
        local r=rows[i]
        if r.kind=='fishing_prep' or r.kind=='fishing_route' then
            imgui.Spacing()
            if aligned(gold,r.title,p) and interactive then open(ctx,r)end
            aligned(Theme.colors.text,r.objective,p)
            aligned(Theme.colors.muted,r.progress,p)
            if r.kind=='fishing_route' then require('fishing_routes_ui').nudge(imgui,ctx,r,interactive)
            else require('fishing_craft_guidance_ui').nudge(imgui,ctx,r,interactive)end
        else
        local expanded=p.recipe_expanded[r.key]==true
        imgui.Spacing()
        local recipe=require('quest_items').definitions[r.key]
        if recipe then CraftVisual.prefix(imgui,recipe.result_id,r.title)end
        if aligned(gold,(expanded and '[-] ' or '[+] ')..r.title,p) and interactive then
            expanded=not expanded;p.recipe_expanded[r.key]=expanded;ctx.save()
        end
        Help.tip(imgui,'Click to show or hide ingredients. Green: enough in Inventory. Amber: owned materials need moving to Inventory. Gray: missing or unknown. Counts use your planned Shopping batches. Stock is shared between recipes, not reserved. This status counts materials. Recipe details use character craft levels when available, or your manual overrides; synthesis success is not guaranteed.')
        CraftVisual.materials(imgui,r.materials_ready,r.materials_owned)
        aligned(Theme.material_color(r.materials_ready,r.materials_owned,Theme.colors.text),r.objective,p)
        if p.show_progress[1] and aligned(Theme.colors.muted,r.progress..' | Open recipe',p) and interactive then open(ctx,r) end
        if r.fishing_preparation then require('fishing_craft_guidance_ui').nudge(imgui,ctx,r.fishing_preparation,interactive)end
        if expanded then
            for _,item in ipairs(r.ingredients) do
                local have=item.have~=nil and tostring(item.have) or '?'
                local detail
                if item.main_ready then detail='In Inventory'
                elseif item.missing==nil then detail='Missing amount unknown'
                elseif item.missing>0 then detail='Need '..item.missing
                else detail='Owned' end
                if item.move and item.move>0 then detail=detail..' | Move '..item.move..' to Inventory' end
                CraftVisual.prefix(imgui,item.id,item.name)
                if aligned(Theme.material_color(item.main_ready,item.move and item.move>0),(item.name or ('Item #'..item.id))..': '..have..' / '..item.need..' | '..detail,p) and interactive then
                    open(ctx,{kind='craft',key=r.key,source_item=item.id})
                end
                if item.alt_have and item.alt_have>0 then
                    if aligned(Theme.colors.accent,'Alt stock: '..item.alt_have..' | Open for bags / age',p) and interactive then open(ctx,{kind='craft',key=r.key,source_item=item.id}) end
                end
                local hints={'Click for ingredient vendors and sources.'}
                if item.locations~='' then hints[#hints+1]='Known bags: '..item.locations end
                for _,source in ipairs(Vendors.expand(item.references)) do
                    local condition=source.kind=='BUY' and (' | '..CQ.vendor(source,ctx.config)) or ''
                    hints[#hints+1]=source.kind..' | '..source.name..' | '..Vendors.location(source)..condition..(source.stock_note and (' | '..source.stock_note) or '')
                end
                if #item.references==0 then hints[#hints+1]='No vendor/farm source mapped.' end
                hints[#hints+1]='Vendor status checks Conquest conditions, not current opening hours or stock.'
                Help.tip(imgui,table.concat(hints,'\n'))
                if ItemCategories.get(item.id) then aligned(Theme.colors.amber,'['..ItemCategories.label..']',p) end
            end
            if aligned(Theme.colors.muted,'Open '..r.title..' details',p) and interactive then open(ctx,r) end
        end
    end
    end
end
-- Compact keeps its original auto height. Resizable stores a separate size
-- locally rather than relying on ImGui's shared ini.
local function finish_hidden(ctx)
    M.drag=nil;M.apply_size=true
    if M.position_dirty or M.size_dirty then
        M.position_dirty=false;M.size_dirty=false;ctx.save()
    end
end
local function keep_window_size(p,w,h)
    local sz=T.resize
    w=math.max(sz.min_width,math.min(sz.max_width,math.floor(w+.5)))
    h=math.max(sz.min_height,math.min(sz.max_height,math.floor(h+.5)))
    if w~=p.manual_width[1] or h~=p.manual_height[1] then
        p.manual_width[1]=w;p.manual_height[1]=h;M.size_dirty=true
    end
end
function M.draw(ctx)
    local p=T.ensure(ctx.config)
    if M.config~=ctx.config then M.reset();M.config=ctx.config end
    if not p.enabled[1] then
        Model.invalidate();Completion.reset();finish_hidden(ctx);return
    end
    local now=os.time();local clock=type(imgui.GetTime)=='function' and imgui.GetTime() or now
    if (p.hide_cutscenes[1] and GameMenu.scene(AshitaCore,ashita and ashita.memory,clock))
        or (p.hide_game_menu[1] and GameMenu.open(AshitaCore,ashita and ashita.memory)) then
        -- Skip only this overlay. Detectors, saves and other windows still run.
        finish_hidden(ctx);return
    end
    local rows,garden=Model.get(ctx,now,clock)
    local garden_view
    rows,garden_view=Completion.update(ctx,rows,garden,now,clock,true)
    local coach=require('waoud_answer_coach').view(ctx.config,ctx.state,AshitaCore,now)
    local garden_summary=garden_view and garden_view.summary
    local gs=ctx.config.mog_rank and ctx.config.mog_rank.garden
    if #rows==0 and not garden_summary and not coach then
        finish_hidden(ctx);return
    end -- no empty overlay over the game
    local cards,craft_count=Pages.cards(ctx.config,rows,garden_summary,p.crafts_collapsed[1],Order)
    local page=Pages.window(M.pager,cards,p.page_rows[1],M.turn)
    M.turn=nil
    if page.changed then M.scroll_pending=true end
    local shift=shift_down()
    local is_original=Classic.ensure(p,true)[1]==4
    local art=is_original and XI.prepare(p,clock)
    local skin=Classic.get(p,true)
    local scope=Theme.push(imgui,ctx.config,true,skin)
    if not skin then imgui.PushStyleVar(_G.ImGuiStyleVar_WindowBorderSize or 4,0) end
    local manual=p.manual_size[1]
    local width=manual and p.manual_width[1] or p.width[1]
    local sz=T.resize
    local native=manual and type(imgui.GetWindowSize)=='function' and type(imgui.SetNextWindowSizeConstraints)=='function'
    local applying=not native or M.apply_size or M.size_mode~=manual
    if native then imgui.SetNextWindowSizeConstraints({sz.min_width,sz.min_height},{sz.max_width,sz.max_height}) end
    if applying then imgui.SetNextWindowSize({width,manual and p.manual_height[1] or 0}) end
    M.apply_size=false;M.size_mode=manual
    if M.apply_position and type(imgui.SetNextWindowPos)=='function' then
        if not p.positioned and type(imgui.GetMainViewport)=='function' then
            local ok,x=pcall(function()return imgui.GetMainViewport():GetCenter().x end)
            if ok and type(x)=='number' and x>0 then p.x[1]=math.max(0,math.floor(x*2-width-32)) end
        end
        p.positioned=true
        imgui.SetNextWindowPos({p.x[1],p.y[1]});M.apply_position=false
    end
    local opacity=art and 0 or ((skin or is_original or p.solid_background[1]) and 1 or p.opacity[1])
    imgui.SetNextWindowBgAlpha(opacity)
    -- Parent does not scroll; the cards pane handles overflow in either mode.
    local flags=8+16+32+256+4096+8192+65536+131072
    if not manual then flags=flags+64 end
    local can_resize=native and not p.clickthrough[1] and not shift
    if not can_resize then flags=flags+2 end
    if opacity==0 then flags=flags+128 end -- NoBackground also removes the window border.
    if p.locked[1] then flags=flags+1 end
    if p.locked[1] or shift then flags=flags+4 end -- custom Shift drag must not also trigger native window movement.
    if p.clickthrough[1] and not shift then flags=flags+512 end
    local visible=p.enabled[1]
    if imgui.Begin('MogJournal##phoenixquest_tracker',p.enabled,flags) then
        -- Submit the art after Shift-drag positions the panel, before any text.
        drag(ctx,p,shift)
        if art then XI.draw(imgui,art) else Classic.draw(imgui,skin) end
        if native then
            local w,h=point(imgui.GetWindowSize)
            if w and h and w>0 and h>0 then
                width=w
                if can_resize and not applying then keep_window_size(p,w,h) end
            end
        end
        local Frame=require('rank_frame');local frame=Frame.begin(imgui,ctx.config,width)
        local Rank=require('mog_rank');local rank=Rank.view(ctx.config);local rp=Rank.ensure(ctx.config)
        local pulse=require('progress_celebration').effect(ctx.config,rank.color,nil,rank.multiplier)
        aligned(rp.effects[1] and (pulse and pulse.color or rank.color) or gold,'MogJournal',p)
        if pulse and pulse.event.title then aligned(pulse.color,pulse.event.title,p)end
        require('mog_rank_ui').header(imgui,ctx,function(color,text)return aligned(color,text,p)end)
        local interactive=not M.drag and not shift and not p.clickthrough[1]
        local button=imgui.SmallButton or imgui.Button
        local can_turn=page.pages>1 and interactive
        local disabled=not can_turn and type(imgui.BeginDisabled)=='function' and type(imgui.EndDisabled)=='function'
        if disabled then imgui.BeginDisabled() end
        if button('< Prev##mogjournal_page_back') and can_turn then M.page(-1) end
        imgui.SameLine();text(Theme.colors.muted,('%d / %d'):format(page.page,page.pages))
        imgui.SameLine()
        if button('Next >##mogjournal_page_next') and can_turn then M.page(1) end
        if disabled then imgui.EndDisabled() end
        Help.tip(imgui,'Cycle through journal cards. Click-through enabled? Use /pq mogjournal next or prev.')
        local line=type(imgui.GetTextLineHeightWithSpacing)=='function' and imgui.GetTextLineHeightWithSpacing()
        local _,screen=point(function()return imgui.GetIO().DisplaySize end)
        local scroll=M.scroll_pending
        if scroll and type(imgui.SetNextWindowScroll)=='function'then imgui.SetNextWindowScroll({0,0});scroll=false;M.scroll_pending=nil end
        imgui.PushStyleColor(_G.ImGuiCol_ChildBg or 3,{0,0,0,0}) -- Preserve the tracker background/opacity setting.
        local height=Pages.height(p.page_rows[1],line,screen)
        if manual and type(imgui.GetContentRegionAvail)=='function' then
            local avail=component(imgui.GetContentRegionAvail(),'y',2)
            local frame_height=type(imgui.GetFrameHeightWithSpacing)=='function' and imgui.GetFrameHeightWithSpacing() or 30
            if avail then height=math.max(1,math.floor(avail-(p.locked[1] and 0 or frame_height))) end
        end
        local child=imgui.BeginChild('##mogjournal_cards',{0,height},0,0)
        if child~=false then
        if scroll and type(imgui.SetScrollY)=='function'then imgui.SetScrollY(0);M.scroll_pending=nil end
        if coach then
            aligned(Theme.colors.accent,coach.title,p)
            aligned(Theme.colors.text,coach.answer,p)
            imgui.Spacing();imgui.Separator()
        end
        local function draw_row(r,separate,in_travel_group)
            if separate then imgui.Spacing();imgui.Separator() end
            imgui.Spacing()
            -- Wrapped titles retain the full text in narrow trackers; the full
            -- row link below opens the same detail view without changing steps.
            if r.badge then aligned(Theme.colors.honor,r.badge,p) end
            if r.kind=='quest_successor' or r.job_suggestion then aligned(Theme.colors.accent,r.label,p)end
            local sender=r.kind=='quest_share' and require('share_style_ui').view(ctx.config,r.sender_style)
            if aligned(r.completed_hold and Theme.colors.green or sender and sender.decorated and sender.color or r.helping and Theme.colors.helper or gold,(r.completed_hold and '[x] ' or '')..r.title,p,r.compact) then open(ctx,r) end
            if r.compact then Help.tip(imgui,r.title..'\n'..(r.detail or r.objective)..(r.location and ('\n'..r.location) or '')) end
            if sender then aligned(sender.color,sender.label,p)end
            if r.use_level then
                local use=r.use_level
                aligned(use.status=='met' and Theme.colors.green or use.status=='unmet' and Theme.colors.amber or Theme.colors.muted,use.label,p)
                Help.tip(imgui,use.tip)
            end
            if not in_travel_group and (r.nearby_suggestion or r.kind=='travel' and r.automatic) and not r.compact then aligned(Theme.colors.muted,'Suggested nearby',p) end
            local belly
            if r.kind=='quest' and r.id=='quest:'..BellyRepeat.key and not r.helping
                and not r.completed_hold and not r.unavailable and ctx.config.goals and ctx.config.goals[r.key] then
                belly=BellyRepeat.view(ctx.config,ctx.state,r.key)
                if belly then
                    aligned(Theme.colors.accent,belly.title,p)
                    aligned(Theme.colors.text,belly.action,p)
                    aligned(Theme.colors.muted,belly.rules,p)
                end
            end
            local browse=require('tracker_steps');local v=browse.view(ctx.config,ctx.state,r)
            if v then
                if belly then aligned(Theme.colors.muted,BellyRepeat.checklist,p) end
                local interactive=not M.drag and not shift and not p.clickthrough[1]
                local action
                imgui.PushStyleVar(11,{2,0})
                imgui.PushStyleColor(21,{0,0,0,0})
                local function control(label,op,enabled,tip)
                    if enabled then
                        local button=imgui.SmallButton or imgui.Button
                        if button(label..'##tracker_'..op..':'..r.id..':'..v.step.id) and interactive then action=op end
                    else text(Theme.colors.muted,label)end
                    Help.tip(imgui,tip)
                end
                control('[<]','back',v.index>1,'Browse the previous step without changing progress.')
                imgui.SameLine();control(v.checked and '[x]' or '[ ]','check',true,v.checked and 'Uncheck manually' or 'Check manually')
                imgui.SameLine();control('[>]','forward',v.index<#v.steps,'Browse the next step without changing progress.')
                imgui.PopStyleColor();imgui.PopStyleVar()
                imgui.SameLine();text(v.checked and Theme.colors.green or Theme.colors.muted,v.label)
                if action=='check'then if browse.toggle(r,v)then ctx.save()end
                elseif action then
                    browse.move(r,v,action=='back' and -1 or 1);v=browse.view(ctx.config,ctx.state,r)
                end
                local pending=browse.pending_detected(ctx.config,r,v)
                if pending then
                    local button=imgui.SmallButton or imgui.Button
                    local label='Apply detected'
                    if type(imgui.CalcTextSize)=='function' and type(imgui.GetContentRegionAvail)=='function' then
                        local width=component(imgui.GetContentRegionAvail(),'x',1)
                        local needed=component(imgui.CalcTextSize(label),'x',1)
                        if width and needed and needed+24>width then label='Apply step' end
                    end
                    if button(label..'##tracker_detect:'..r.id..':'..v.step.id..':'..pending.owner) and interactive then
                        if browse.apply_detected(ctx.config,ctx.state,r,v,pending)then ctx.save()end
                    end
                    Help.tip(imgui,'Apply detected step: '..pending.rule.reason)
                end
                r=browse.row(ctx.config,r,v)
            end
            r=require('immortal_route_choice_ui').journal_row(ctx,r)
            -- Only route instructions, never item/recipe/mission titles or IDs.
            local grids=r.kind=='quest' or r.kind=='mission' or r.kind=='quest_share' or r.kind=='travel'
                or r.kind=='quest_successor' or r.job_suggestion or r.kind=='seasonal'
            aligned(Theme.colors.text,r.objective,p,r.compact,grids)
            local drk_tally=browse.chaosbringer_label(ctx.config,ctx.state,r)
            if drk_tally then aligned(Theme.colors.accent,drk_tally,p,r.compact) end
            if r.compact or r.kind=='mission' and r.detail then Help.tip(imgui,r.detail or r.objective) end
            -- NPC/destination is part of a quest instruction, so it stays
            -- visible even when optional locations or status detail are hidden.
            local location=Layout.destination(r)
            if not r.compact and (p.show_locations[1] or r.step_id or r.job_suggestion or r.kind=='milestone' or r.kind=='xp_ring' or r.kind=='quest_successor') and location and location~='' then aligned(grids and Theme.colors.muted or Theme.colors.accent,location,p,false,grids) end
            if not r.compact and r.hint and r.hint~='' then aligned(Theme.colors.optional,r.hint,p,false,grids) end
            if r.alt_label then
                if aligned(Theme.colors.accent,r.alt_label,p) then open(ctx,r) end
                Help.tip(imgui,'Cached alt stock. Open the goal for bags and transfer restrictions; this does not complete your goal.')
            end
            if r.wait_label then
                if aligned(Theme.colors.amber,r.wait_label,p) then open(ctx,r) end
                Help.tip(imgui,'Wait estimate; check the NPC when elapsed. Click for clock controls.')
            end
            if r.kind=='town_prep' and not r.completed_hold then
                local button=imgui.SmallButton or imgui.Button
                if button('Dismiss##town_prep') and not M.drag and not shift and not p.clickthrough[1] then
                    if require('town_prep').dismiss(ctx.config,ctx.state,ctx.counts,os.time())then ctx.save()end
                end
                Help.tip(imgui,'Hide the checklist until you next leave town. You can turn either reminder off in Settings > On-screen objective tracker.')
            end
            local status=not r.compact and (p.show_progress[1] or r.kind=='milestone') and Layout.summary(r.progress) or ''
            if status~='' then
                aligned(r.skipped and Theme.colors.optional or r.helping and Theme.colors.helper or Theme.colors.muted,status,p)
                Help.tip(imgui,Layout.summary(r.progress)..(r.note and (' | '..r.note) or ''))
            end
            if r.repeat_ready and not r.completed_hold then
                local button=imgui.SmallButton or imgui.Button
                if button('Start another run##tracker_repeat:'..r.id) and not M.drag and not shift and not p.clickthrough[1] then
                    if T.start_repeat(ctx.config,ctx.state,r) then ctx.save() end
                end
                Help.tip(imgui,'Start a fresh manual checklist. Completed journal history is kept; Undo is in quest Options.')
            end
            require('immortal_route_choice_ui').draw_journal(imgui,ctx,r,not M.drag and not shift and not p.clickthrough[1])
            if not r.completed_hold and r.kind=='fishing_prep' then require('fishing_craft_guidance_ui').nudge(imgui,ctx,r,not M.drag and not shift and not p.clickthrough[1])end
            if not r.completed_hold and r.kind=='milestone' then require('progression_nudges_ui').draw(imgui,ctx,r,not M.drag and not shift and not p.clickthrough[1])end
            if not r.completed_hold and (r.job_suggestion or r.job_nearby_suggestion)then
                require('job_unlock_nearby_ui').draw(imgui,ctx,r.job_nearby_suggestion or r,not M.drag and not shift and not p.clickthrough[1],r.job_nearby_suggestion~=nil)
            end
            if not r.completed_hold and (r.kind=='quest_successor' or r.next_quest_suggestion) then
                require('quest_successors_ui').draw(imgui,ctx,r.next_quest_suggestion or r,not M.drag and not shift and not p.clickthrough[1],r.next_quest_suggestion~=nil)
            end
            if not r.completed_hold and (r.nearby_suggestion or r.kind=='travel' and r.automatic) then
                -- Suggestions keep reminder controls only; titles still open quest details.
                require('travel_suggestions_ui').draw(imgui,ctx,r.nearby_suggestion or r,not M.drag and not shift and not p.clickthrough[1],false)
            elseif r.kind=='travel' and r.quest_key and not r.completed_hold then
                local button=imgui.SmallButton or imgui.Button
                if button('Travel##tracker_travel:'..r.id) and not M.drag and not shift and not p.clickthrough[1] then
                    open(ctx,{kind='travel',key=r.key,quest_key=r.quest_key,open_travel=true})
                end
                Help.tip(imgui,'Open the related travel unlock. Click the title to open the quest itself.')
            end
        end
        local prior
        local i=1
        while i<=#page.shown do
            local entry=page.shown[i];local section=entry.section
            if i>1 and section~=prior then imgui.Spacing();imgui.Separator() end
            if section=='garden' then
                imgui.Spacing();aligned(Theme.colors.green,garden_summary,p)
                if imgui.SmallButton('Hide garden##mogjournal_garden') and interactive
                    and Garden.set_summary_visible(ctx.config,false) then
                    (ctx.save_navigation or ctx.save)()
                end
                Help.tip(imgui,'Hide this summary. Restore it in Garden settings; plant tracking and reminders stay on.')
            elseif section=='crafting' then
                local batch={}
                while i<=#page.shown and page.shown[i].section=='crafting' do
                    if page.shown[i].row then batch[#batch+1]=page.shown[i].row end
                    i=i+1
                end
                craft_section(ctx,p,batch,shift,craft_count)
                i=i-1
            else
                if prior~=section then
                    aligned(Theme.colors.muted,section=='travel' and 'TRAVEL UNLOCKS' or 'OBJECTIVES',p)
                end
                draw_row(entry.row,prior==section,section=='travel')
            end
            prior=section;i=i+1
        end
        Completion.observe(ctx,rows,now,page.visible)
        end
        imgui.EndChild();imgui.PopStyleColor()
        if not p.locked[1] then
            if imgui.Button('Lock position##tracker_lock') then p.locked[1]=true;ctx.save() end
            local x,y=point(imgui.GetWindowPos)
            if x and not shift then remember(p,x,y) end
        end
        Frame.draw(imgui,ctx.config,rank,frame)
    end
    imgui.End();if not skin then imgui.PopStyleVar() end;Theme.pop(imgui,scope)
    local changed=visible~=p.enabled[1]
    if M.position_dirty and not M.drag and (p.locked[1] or os.time()>M.last_move) then M.position_dirty=false;changed=true end
    if M.size_dirty and (not p.enabled[1] or type(imgui.IsMouseDown)~='function' or not imgui.IsMouseDown(0)) then
        M.size_dirty=false;changed=true
    end
    if changed then ctx.save() end
end
function M.page(direction,config)
    if config and M.config~=config then M.reset();M.config=config end
    if direction==-1 or direction==1 then M.turn=direction end
end
function M.settings(ctx)
    local expanded=imgui.CollapsingHeader('On-screen objective tracker')
    Help.tip(imgui,'An on-screen journal for pinned quests, missions, recipes and tracked goals, ENMs and tasks. Flip between pages without changing pins. Crafting can still collapse. Hold Shift and left-drag the journal to move it.')
    if not expanded then return end
    local p=T.ensure(ctx.config)
    if imgui.Checkbox('Hide MogJournal in game menus',p.hide_game_menu) then ctx.save() end
    Help.tip(imgui,'Temporarily hides the journal in native FFXI menus. Quest tracking continues. Chat, the macro palette, and quick combat lists do not hide it.')
    if imgui.Checkbox('Hide MogJournal during dialogue and cutscenes',p.hide_cutscenes) then ctx.save() end
    Help.tip(imgui,'Hide during game events and NPC dialogue; the journal returns after the scene. Tracking still runs.')
    Help.fit(imgui,'MogJournal background')
    local bg=Classic.ensure(p,true)
    if imgui.Combo('MogJournal background',bg,Classic.journal_menu) then ctx.save() end
    Help.tip(imgui,'Original FFXI uses the window art installed with the game. Current restores your existing solid or see-through settings.')
    if bg[1]==4 then
        if imgui.Combo('FFXI window type##mj_original',XI.ensure(p),XI.menu) then ctx.save() end
        Help.tip(imgui,'Follow the in-game Config > Windows > Shared > Window Type setting, or pick a specific design.')
        local status=XI.status()
        if status then Help.literal(imgui,status,true) end
    elseif not Classic.get(p,true) then
        if imgui.Checkbox('Solid MogJournal background',p.solid_background) then ctx.save() end
        Help.tip(imgui,'Make MogJournal fully opaque using the current theme color. Turning this off restores your previous opacity.')
        if not p.solid_background[1] then
            Help.fit(imgui,'MogJournal opacity')
            if imgui.SliderFloat('MogJournal opacity',p.opacity,0,1,'%.2f') then ctx.save() end
            Help.tip(imgui,'0 hides the panel background. Higher values make it more opaque. Rank border and glow are controlled separately.')
        end
    end
    for _,row in ipairs({
        {'Show objective tracker','enabled','Show the on-screen journal. Turning this off keeps your pins, progress and position. /pq tracker also toggles it.'},
        {'Lock tracker position','locked','Prevent ordinary dragging and hide the title bar. Hold Shift and left-drag to move even while locked. Unlocking also turns off click-through.'},
        {'Click through tracker','clickthrough','Let mouse clicks pass through the journal to the game underneath. Quest links cannot be clicked while this is on. Hold Shift and left-drag to move it; releasing Shift restores click-through.'},
        {'Show locations','show_locations','Show optional locations below other objectives. Quest, mission and seasonal step destinations always remain visible.'},
        {'Show step / timer detail','show_progress','Show checklist progress, journal status and remaining waits. These follow saved progress and observations.'},
        {'Include tracked progress goals','jobs','Show pinned gear, spells, songs, BLU learning, PUP parts, job unlocks and fishing progress. Direct quest pins remain separate.'},
        {'Suggest progression milestones','progression_suggestions','Show concise upcoming support-job and expansion progression reminders. Open the guide to check requirements.'},
        {'Suggest nearby job unlocks','job_suggestions','Show local job-unlock starters from level 29 (future goal). Level 30 is the start threshold; already-active quests and saved guides continue after deleveling. Requirements still need confirmation.'},
        {'Town reminder: Signet','signet_prep','Suggest Signet in supported cities when missing or within 90 minutes of expiry. In other nations, points to your own consulate.'},
        {'Town reminder: Instant Warp','warp_prep','Check for an Instant Warp scroll in Inventory before leaving town. No party required. Dismiss hides both reminders for this town visit.'},
        {'Include travel objectives','travel','Show nearby travel unlocks and your travel pins. Reorder sections and entries below. Configure proximity and reminder limits in Tasks > Travel.'},
        {'Suggest eligible next quests','successors','Show reviewed successors only when your own fresh journal and current start requirements are known. Suggestions never accept, check or pin quests.'},
        {'Include pinned recipes','crafts','Show the collapsible Crafting category. Reorder sections and entries below. Click its heading or recipe titles to expand/collapse. Turning this off preserves recipe pins, batches and expansion choices.'},
        {'Include selected ENMs','enm','Show ENM groups you selected for the tracker, with pickup guidance and recorded cooldowns. This does not determine entry eligibility.'}}) do
        if imgui.Checkbox(row[1],p[row[2]]) then
            if row[2]=='locked' and not p.locked[1] then p.clickthrough[1]=false end
            ctx.save()
        end
        Help.tip(imgui,row[3])
    end
    require('quest_successors_ui').settings(imgui,ctx)
    require('job_unlock_nearby_ui').settings(imgui,ctx)
    require('progression_nudges_ui').settings(imgui,ctx)
    Help.fit(imgui,'Text alignment')
    if imgui.Combo('Text alignment',p.alignment,'Left\0Right\0\0') then ctx.save() end
    Help.tip(imgui,'Align each line to the left or right edge. Words keep their normal reading order.')
    local sz=T.resize
    if imgui.Checkbox('Resizable MogJournal',p.manual_size) then M.apply_size=true;M.size_dirty=false;ctx.save() end
    Help.tip(imgui,'Off keeps Compact with automatic height. On lets you drag the bottom-right corner when click-through is off, or use the sliders below. Both modes keep their own size.')
    if p.manual_size[1] then
        Help.fit(imgui,'MogJournal width')
        local changed=imgui.SliderInt('MogJournal width',p.manual_width,sz.min_width,sz.max_width)
        Help.fit(imgui,'MogJournal height')
        if imgui.SliderInt('MogJournal height',p.manual_height,sz.min_height,sz.max_height) then changed=true end
        if changed then M.apply_size=true;M.size_dirty=false;ctx.save() end
    else
        local old_width=p.width[1]
        Help.fit(imgui,'Compact width')
        if imgui.SliderInt('Compact width',p.width,sz.min_width,sz.max_width) then
            if p.alignment[1]==1 and p.positioned then p.x[1]=math.max(0,p.x[1]+old_width-p.width[1]);M.apply_position=true end
            ctx.save()
        end
    end
    Help.fit(imgui,'Cards per page')
    if imgui.SliderInt('Cards per page',p.page_rows,1,Pages.max) then ctx.save() end
    Help.tip(imgui,'One limit for objectives, travel, crafting and garden. Prev / Next cycles through the rest. Long instructions scroll inside the card panel.')
    require('mog_rank_ui').edge_settings(imgui,ctx)
    Help.fit(imgui,'Tracker X')
    if imgui.InputInt('Tracker X',p.x) then p.x[1]=math.max(0,math.min(16000,p.x[1]));p.positioned=true;M.apply_position=true;ctx.save() end
    Help.tip(imgui,'Horizontal position in pixels from the left edge. You can also hold Shift and left-drag the journal.')
    Help.fit(imgui,'Tracker Y')
    if imgui.InputInt('Tracker Y',p.y) then p.y[1]=math.max(0,math.min(16000,p.y[1]));p.positioned=true;M.apply_position=true;ctx.save() end
    Help.tip(imgui,'Vertical position in pixels from the top edge. Saved for this character.')
    if imgui.Button('Move tracker to safe position') then p.x={32};p.y={120};p.positioned=true;p.locked={false};p.clickthrough={false};M.apply_position=true;ctx.save() end
    Help.tip(imgui,'Move to the upper-left area, unlock the title bar and turn off click-through. Use this if the journal is off-screen after a resolution change.')
    local rows=T.rows(ctx.config,ctx.state,ctx.counts,os.time(),ctx)
    require('journal_order_ui').draw(imgui,ctx,function()return T.rows(ctx.config,ctx.state,ctx.counts,os.time(),ctx)end)
    for _,row in ipairs(rows) do
        if imgui.Selectable((p.focus==row.id and '* ' or '')..row.title..'##tracker_focus_'..row.id,p.focus==row.id) then
            if T.focus(ctx.config,row.id) then ctx.save() end
            if M.pager then M.pager.focus=row.id end
        end
        Help.tip(imgui,'When suggestions would rank ahead of a personal quest or mission pin, shared objectives keep priority, then your focus and personal pins take priority over suggestions. Custom Journal section order or Travel/Objectives entry order takes precedence. Recipe focus is unchanged.')
    end
end
return M
