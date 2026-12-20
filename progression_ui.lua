local LearningHelp=require('blue_learning_help')
local P=require('progression')
local G=require('gear')
local Theme=require('theme')
local Help=require('ui_help')
local M={config=nil,search={''},page=1,focus=nil,panel=1,hide_learned={false}}
local function owner(c)return type(c.mog_rank)=='table' and c.mog_rank.owner or nil end
function M.focus_goals(c,fresh_visit)
    M.panel=1;M.panel_config=c;M.panel_owner=owner(c)
    if fresh_visit then M.search={''};M.page=1;M.focus=nil end
end
local function text(imgui,color,s)imgui.PushStyleColor(0,color);imgui.TextWrapped(tostring(s));imgui.PopStyleColor()end
local function save(ctx,on)if on then ctx.save() end end
-- Generic entry starts a new visit. Job-specific links use open/their explicit
-- selector and are never reset by draw, so browsing remains stable.
function M.open_current(c)
    M.hide_learned={false}
    P.ensure(c).job[1]=0;M.config=c;M.owner=owner(c);M.search={''};M.page=1;M.focus=nil;M.focus_goals(c)
end
function M.open(c,id,job)
    M.hide_learned={false}
    local p=P.ensure(c);M.config=c;M.owner=owner(c);M.search={''};M.focus=id;M.page=1;p.kind[1]=0;p.view[1]=2;p.range[1]=1;M.focus_goals(c)
    for i,j in ipairs(P.data.jobs) do if j==job then p.job[1]=i;break end end
end
function M.open_tree(c,job)
    return require('job_tree_ui').open(c,job)
end
function M.draw(imgui,ctx)
    local c=Theme.colors;local p=P.ensure(ctx.config)
    if M.config~=ctx.config or M.owner~=owner(ctx.config) then M.config=ctx.config;M.owner=owner(ctx.config);M.search={''};M.page=1;M.focus=nil;M.hide_learned={false} end
    if M.panel_config~=ctx.config or M.panel_owner~=owner(ctx.config)then M.focus_goals(ctx.config)end
    local chosen=require('item_catalog_ui').controls(imgui,ctx,{'Goals','Job Tree','Job levels','Combat skills'},({1,3,4,2})[M.panel],'progress_panel')
    if chosen==2 then M.open_tree(ctx.config)
    elseif chosen then M.panel=({1,1,2,3})[chosen] end
    if M.panel~=1 then
        require('mastery_ui').combat(imgui,ctx,M.panel==3)
        return false -- The host's legacy goal list belongs only to Goals.
    end
    text(imgui,c.accent,'JOB PROGRESSION')
    if imgui.Combo('Job##progression_job',p.job,'Current job\0'..table.concat(P.data.jobs,'\0')..'\0\0') then M.page=1;M.focus=nil;ctx.save() end
    if imgui.Combo('Goals##progression_kind',p.kind,'All progression\0Gear\0Songs\0Spells / ninjutsu / avatars\0BLU learning\0PUP parts\0\0') then M.page=1;M.focus=nil;ctx.save() end
    if imgui.Combo('Show##progression_view',p.view,'Missing / unconfirmed\0Key upgrades (no luxury)\0All goals\0Pinned\0Learned / owned / unlocked\0\0') then M.page=1;M.focus=nil;ctx.save() end
    if imgui.Combo('Levels##progression_range',p.range,'Now and next 10\0Full chart\0At my level\0Next 10\0\0') then M.page=1;M.focus=nil;ctx.save() end
    if imgui.InputText('Search##progression_search',M.search,100) then M.page=1;M.focus=nil end
    local selected_job=P.job(ctx.config,ctx.core or AshitaCore)
    local blue_category=selected_job=='BLU' and p.kind[1]==4
    if blue_category and imgui.Checkbox('Hide learned##progression_blue_hide_learned',M.hide_learned) then M.page=1;M.focus=nil end
    local rows,job,level=P.rows(ctx.config,ctx.counts,ctx.core or AshitaCore,M.search[1],{hide_learned=blue_category and M.hide_learned[1],context=ctx})
    if not job then text(imgui,c.muted,'Current job not received. Choose a job to browse its progression.');return end
    if blue_category and imgui.Combo('BLU view##progression_blue_layout',p.blue_layout,'By spell\0By area\0\0') then M.page=1;M.focus=nil;ctx.save() end
    text(imgui,c.accent,job..' | '..(level and ('Lv '..level) or 'Level not received - full chart')..' | '..#rows..' goals')
    if job~='BLU' then text(imgui,c.muted,'Key unlocks first; optional goals can be pinned to MogJournal.') end
    if job=='PUP' then
        text(imgui,c.amber,'First visit: finish Tateeya’s introduction in the Whitegate Automaton Workshop on PUP main. Then trade one attachment at a time to register it. Owning, registering and equipping are separate. Buy for one automaton role; attachments have no character-level equip requirement.')
        if imgui.CollapsingHeader('PUP starter budget##pup_budget') then
            text(imgui,c.text,'Melee / sustain starting point: Tension Spring + Stabilizer + Auto-Repair Kit = 14,820 gil in the published starter shop.')
            text(imgui,c.text,'For a casting / healing build: Mana Tank + Damage Gauge + Mana Booster = 24,790 gil. Add Loudspeaker for offensive magic; Scope is for ranged builds.')
            text(imgui,c.muted,'Suggested subsets, not complete loadouts. Keep gil for oils and your next head/frame. The full 16-part shop totals 118,920 gil; buying it all is unnecessary. Confirm shop prices in game.')
            text(imgui,c.muted,'STARTER = melee / sustain basics. ROLE = choose for your build. UPGRADE = add later. LUXURY = optional premium goal. Head/frame capacity and slots still apply. Keep your quest-reward Animator; master HQ gear can wait.')
        end
    end
    if job=='BLU' then text(imgui,c.muted,'BLU rows show casting levels and enemy-family references. Learning skill, suitable targets and access still matter.') end
    if blue_category then text(imgui,c.muted,'Lowest casting level first. Hide learned uses confirmed spellbook records, not personal notes. Other Show filters still apply.') end
    if job=='BLU' then LearningHelp.draw(imgui,c,'progression') end
    local trait_sample=job=='BLU' and require('blue_traits').sample(ctx) or nil
    if blue_category then require('blue_traits_ui').index(imgui,ctx,c,'progression',trait_sample) end
    local by_area=blue_category and p.blue_layout[1]==1
    if by_area and M.focus then
        -- Learning, unpinning or skipping can remove the focused row from the
        -- shared filters. Never strand the area visit without its Back action.
        local visible=false
        for _,e in ipairs(rows) do if e.item.id==M.focus then visible=true;break end end
        if not visible then M.focus=nil end
    end
    if by_area and not M.focus then
        M.focus=require('blue_learning_areas_ui').draw(imgui,ctx,rows)
        return
    end
    local pages=math.max(1,math.ceil(#rows/20));M.page=math.max(1,math.min(M.page,pages))
    if M.focus then for i,e in ipairs(rows) do if e.item.id==M.focus then M.page=math.ceil(i/20);break end end end
    if imgui.Button('Previous##progression_prev') then M.page=math.max(1,M.page-1);M.focus=nil end
    imgui.SameLine();if imgui.Button('Next##progression_next') then M.page=math.min(pages,M.page+1);M.focus=nil end
    text(imgui,c.muted,'Page '..M.page..' / '..pages)
    for i=(M.page-1)*20+1,math.min(M.page*20,#rows) do
        local e=rows[i];local r,s=e.item,e.status
        local luxury=r.luxury or r.priority=='luxury'
        local color=s.complete and c.green or luxury and c.amber or c.text
        local tag=r.priority=='key' and 'KEY UPGRADE' or 'OPTIONAL'
        if r.kind=='gear' and r.priority~='luxury' then tag=G.labels[r.priority] or r.priority end
        if r.kind=='pup' and r.budget_tier then tag=r.budget_tier=='luxury' and 'OPTIONAL' or r.budget_tier:upper() end
        if r.kind=='blue' then
            local tier=r.blu_tier or (r.priority=='key' and 'essential' or 'optional')
            tag=({essential='ESSENTIAL',role='ROLE',optional='OPTIONAL',luxury='LUXURY'})[tier] or 'OPTIONAL'
            if r.learn_difficulty=='hard' then tag=tag..' | HARD LEARN' end
        elseif luxury and r.kind~='gear' then tag=tag..' | LUXURY' end
        local label=(r.kind=='pup' and r.method=='attachment' and '' or ('Lv '..(e.level or '?')..'  '))..r.name
        imgui.PushStyleColor(0,color)
        local status=s.complete and '[DONE] ' or s.skipped and '[SKIP] ' or s.tracked and '[PIN] ' or ''
        local acquisition=r.kind=='gear' and luxury and '[LUXURY] ' or ''
        local expanded=imgui.CollapsingHeader(status..acquisition..label..'##progression_'..r.id)
        imgui.PopStyleColor()
        text(imgui,luxury and c.amber or c.muted,r.role..' | '..tag..(e.upcoming and ' | UPCOMING' or ''))
        if expanded or M.focus==r.id then
            text(imgui,s.complete and c.green or c.muted,s.label)
            require('alt_inventory_ui').item(imgui,ctx,r.item_id)
            if s.conflict then text(imgui,c.amber,'Your learned note conflicts with the received spellbook. The spellbook takes precedence.') end
            if r.why then text(imgui,c.text,r.why) end
            if r.luxury_note then text(imgui,c.amber,r.luxury_note) end
            text(imgui,c.text,r.kind=='blue' and require('blue_learning_sources').summary(r) or r.source)
            if r.kind=='blue' then require('blue_learning_sources_ui').draw(imgui,c,r,'progression') end
            if r.families then text(imgui,c.accent,'Enemy family references: '..(#r.families>0 and table.concat(r.families,', ') or 'Not mapped')) end
            if r.kind=='blue' then require('blue_traits_ui').spell(imgui,ctx,c,r,'progression',trait_sample) end
            if r.set_points then text(imgui,c.muted,'BLU set points: '..r.set_points..'. Learned and currently set are separate.') end
            if r.note and not (r.kind=='blue' and LearningHelp.is_generic_note(r.note)) then text(imgui,c.muted,r.note) end
            if r.alternative and r.alternative~='' then text(imgui,c.muted,'Alternative: '..r.alternative) end
            if r.item_id and ctx.open_item and imgui.Button('Item details / acquisition routes##progression_item_'..r.id) then ctx.open_item(r.item_id) end
            if imgui.Button((s.tracked and 'Unpin goal' or 'Pin to MogJournal')..'##progression_pin_'..r.id) then
                save(ctx,r.kind=='gear' and G.edit(ctx.config,r.gear_id,'track',job) or r.kind~='gear' and P.edit(ctx.config,r.id,'pin',job))
            end
            local manual=r.kind=='gear' and G.ensure(ctx.config).manual[r.gear_id] or s.manual
            if imgui.Button((manual and 'Clear personal note' or r.kind=='gear' and 'I own this (manual)' or r.kind=='pup' and 'Unlocked at NPC (manual)' or 'I learned this (manual)')..'##progression_note_'..r.id) then
                save(ctx,r.kind=='gear' and G.edit(ctx.config,r.gear_id,'own',job) or r.kind~='gear' and P.edit(ctx.config,r.id,'complete',job))
            end
            if imgui.Button((s.skipped and 'Undo skip' or 'Skip for '..job)..'##progression_skip_'..r.id) then
                save(ctx,r.kind=='gear' and G.edit(ctx.config,r.gear_id,'skip',job) or r.kind~='gear' and P.edit(ctx.config,r.id,'skip',job))
            end
            if M.focus==r.id and imgui.Button((by_area and 'Back to By area' or 'Close focused goal')..'##progression_close') then M.focus=nil end
        end
    end
    if #rows==0 then text(imgui,c.muted,'No matching goals. Try All goals / Full chart or a different category.') end
    text(imgui,c.muted,job=='BLU' and 'Spellbook status may be unconfirmed. Enemy references are not guaranteed learning locations.' or job=='PUP' and 'Shop availability and prices are not live-verified.' or 'Progression references may require PhoenixXI availability verification.')
end
return M
