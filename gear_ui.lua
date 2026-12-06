local G=require('gear')
local W=require('weapon_types')
local Theme=require('theme')
local Help=require('ui_help')
local M={search={''},level_edit={0},config=nil,job=nil,focus=nil,filters=false,help=false}
local function text(imgui,color,value) imgui.PushStyleColor(0,color);imgui.TextWrapped(tostring(value));imgui.PopStyleColor() end
local function write(ctx,on) if on then ctx.save() end end
local function badge(r)
    local c=Theme.colors
    if r.luxury then return c.amber end
    if r.priority=='notable' then return c.accent end
    if r.priority=='endgame' or r.priority=='luxury' then return c.amber end
    return c.muted
end
local job_notes={
    MNK='Prioritize fists, accuracy and Brown Belt. Keep Temple AF ability swaps. Bounding/Leaping Boots cannot be equipped by MNK.',
    SAM='Prioritize great katana damage and accuracy. Soboro is situational; keep Myochin Kabuto for Meditate. AF is not a full-time replacement for offensive gear.',
    PUP='Fund one automaton role, oils and the next head/frame before premium master gear. Keep the quest-reward Animator. Tasks > Progress has starter budgets and optional attachment upgrades.',
    BRD='Instruments are song-specific swaps. Keep older instruments with useful song bonuses; level alone does not rank them.',
    RNG='Budget for ammunition as well as weapons. Ranged accuracy and bow/gun/crossbow skill matter; keep bolt utility in mind.',
    COR='Rolls, ammunition and cards compete for your budget. Guns support different ranged/Quick Draw sets; the chart is not a roll or ammo checklist.',
    BST='Keep Charm/CHR gear separate from your fighting set. Do not melee in every Charm piece just because it has a higher level.',
    SMN='Perpetuation and avatar-specific effects matter more than weapon damage. Normal AF and AF+1 effects are different.',
    PLD='Keep shield and defensive armor current. Enmity, MP, damage reduction and weapon damage serve different tanking situations.',
    DRG='Plan for Drachen Armet healing-breath utility. Keep polearm damage current; do not rank headgear only by defense.',
    BLM='Buy essential spells first. Elemental staves and Moldavite Earring are major milestones; match casting gear to spell and resistance.',
    WHM='Essential spells come first. Separate curing, resting MP, enmity and recast sets; a higher-level wand is not always the upgrade.',
    RDM='Keep enfeebling, healing, nuking and resting sets separate. Warlock AF head/body remain useful specialist pieces.',
    BLU='Spell learning and blue-magic skill are major progression steps alongside swords. Keep Magus Jubbah for its casting skill.',
    NIN='Keep katana pairs and tools current. Separate TP, evasion, tanking and ninjutsu swaps; haste does not replace accuracy.',
    THF='Use appropriate TP and Sneak/Trick Attack gear. Keep utility swaps; Rogue\'s Armlets enhance Steal, not Treasure Hunter.',
    WAR='Keep your main weapon current. Great axe and dual-axe routes are alternatives; do not buy every entry in both paths.',
    DRK='Scythe and great-sword routes are alternatives. Prioritize hit rate and weapon damage, then specialist armor swaps.',
}
-- Fit controls to the current font/window; only share a row when buttons fit.
local function actions(imgui,items)
    local width=Theme.available_width(imgui,620)
    local used=0
    for _,item in ipairs(items) do
        local measured=type(imgui.CalcTextSize)=='function' and imgui.CalcTextSize(item.label) or nil
        local tw=type(measured)=='number' and measured or type(measured)=='table' and (measured.x or measured[1]) or #item.label*8
        local size=math.min(width,tw+24)
        if used>0 and used+8+size<=width then imgui.SameLine(0,8);used=used+8 else used=0 end
        if imgui.Button(item.label..'##'..item.id,{size,0}) then item.click() end
        if item.tip then Help.tip(imgui,item.tip) end
        used=used+size
    end
end
function M.draw(imgui,ctx)
    Theme.select(ctx.config)
    local c=Theme.colors;local p=G.ensure(ctx.config)
    if M.config~=ctx.config then M.config=ctx.config;M.search={''};M.job=nil;M.focus=nil;M.filters=false;M.help=false end
    local labels={};for i,j in ipairs(G.data.jobs) do if i<=18 or p.future[1] then labels[#labels+1]=j..(i>18 and ' (future)' or '') end end
    local job=G.data.jobs[p.job[1]+1]
    local level,origin=G.level(ctx.config,job,ctx.core or AshitaCore)
    local job_label='Job'..(level and (' | Lv '..level) or '')
    Help.fit(imgui,job_label)
    write(ctx,imgui.Combo(job_label..'##gear_job',p.job,table.concat(labels,'\0')..'\0\0'))
    Help.tip(imgui,level and ('Level from '..origin) or 'Job level not received. Set a level note in Filters / options.')
    job=G.data.jobs[p.job[1]+1]
    if M.job~=job then M.job=job;M.level_edit={p.levels[job] or 0} end
    level,origin=G.level(ctx.config,job,ctx.core or AshitaCore)
    if not G.available(job) then text(imgui,c.amber,'FUTURE / REFERENCE ONLY. Phoenix currently stops at ToAU; this job is not an available live progression path.') end
    Help.fit(imgui,'Show')
    write(ctx,imgui.Combo('Show##gear_view',p.view,'All milestones\0Notable upgrades\0Weapon path\0Artifact armor\0Tracked goals\0Owned gear\0\0'))
    Help.fit(imgui,'Levels')
    write(ctx,imgui.Combo('Levels##gear_range',p.range,'Full 1-75 chart\0Usable at my level\0Next 10 levels\0\0'))
    Help.fit(imgui,'Search')
    imgui.InputText('Search##gear_search',M.search,120)
    local secondary=p.slot[1]~=0 or p.weapon[1]~=0
    local buttons={
        {label=secondary and 'Filters *' or 'Filters',id='gear_filters',click=function()M.filters=not M.filters end},
        {label='Help',id='gear_help',click=function()M.help=not M.help end},
    }
    if G.available(job) and ctx.open_progression then buttons[#buttons+1]={label='Job goals',id='gear_progression',tip='Open '..job..' progression goals. Your gear chart filters stay saved.',click=function()ctx.open_progression(job,0)end} end
    actions(imgui,buttons)
    if M.filters then
        Help.fit(imgui,'Slots')
        write(ctx,imgui.Combo('Slots##gear_slot',p.slot,'All slots\0Weapons / shields\0Armor\0Accessories\0Long-term / luxury\0\0'))
        Help.fit(imgui,'Weapon type')
        write(ctx,imgui.Combo('Weapon type##gear_weapon',p.weapon,W.options))
        if imgui.Button('Reset filters##gear_reset') then p.view[1]=0;p.slot[1]=0;p.range[1]=0;p.weapon[1]=0;M.search={''};ctx.save() end
        if imgui.CollapsingHeader('Level / future##gear_options') then
            Help.fit(imgui,'Note')
            imgui.InputInt('Note##gear_level',M.level_edit)
            Help.tip(imgui,'Your job level note; 0 clears it. Character levels take precedence.')
            if imgui.Button('Save level##gear_save_level') then
                local v=M.level_edit[1]
                if type(v)=='number' and v==v and v%1==0 and v>=0 and v<=75 then p.levels[job]=v>0 and v or nil;ctx.save() end
            end
            text(imgui,c.muted,'Character job levels take precedence over saved notes, including jobs you are not playing. The current main-job level is a fallback. Equip level is not a safe solo level or proof of quest eligibility.')
            if imgui.Checkbox('DNC / SCH##gear_future',p.future) then G.ensure(ctx.config);ctx.save();return end
            Help.tip(imgui,'Include future DNC / SCH references. These jobs are not live Phoenix progression paths.')
        end
    end
    if M.help then
        text(imgui,c.accent,job..' gear guidance')
        text(imgui,c.muted,job_notes[job] or 'Future WotG reference. Check live release status before planning these items.')
        text(imgui,c.muted,'NOTABLE = useful upgrade. OPTIONAL = useful bridge. SAFE TO SKIP = small step. LUXURY = optional gil / camping commitment; can also be notable.')
        text(imgui,c.muted,'Job goals opens the broader progression checklist for this job. Expand a milestone for stats, sources and goal controls.')
    end
    if not level and p.range[1]~=0 then text(imgui,c.amber,'Job level not received: showing the full chart. Set a level note in Filters.') end
    local rows=G.rows(ctx.config,ctx.counts,{job=job,level=level,search=M.search[1]})
    text(imgui,c.muted,#rows..' milestones')
    local band
    for _,entry in ipairs(rows) do
        local r,s=entry.item,entry.status
        local b=r.level<=10 and '01-10' or r.level<=20 and '11-20' or r.level<=30 and '21-30' or r.level<=40 and '31-40' or r.level<=50 and '41-50' or r.level<=60 and '51-60' or '61-75'
        if b~=band then band=b;imgui.Separator();text(imgui,c.accent,'LEVEL '..b) end
        local mark=s.complete and '[OWNED] ' or s.skipped and '[SKIP] ' or s.tracked and '[GOAL] ' or ''
        local title=string.format('%02d  %s%s',r.level,mark,r.name)
        imgui.PushStyleColor(0,s.complete and c.green or s.skipped and c.muted or badge(r))
        local opened=imgui.CollapsingHeader(title..'##gear_'..r.id)
        imgui.PopStyleColor()
        Help.tip(imgui,W.label(r)..' | '..G.priority_label(r)..' | '..r.role..'\n'..r.why)
        text(imgui,badge(r),W.label(r)..' | '..G.priority_label(r)..' | '..r.role)
        if opened or M.focus==r.id then
            text(imgui,c.accent,r.name..' | Lv '..r.level)
            if r.weapon_type then text(imgui,c.text,'Weapon type: '..r.weapon_type) end
            if r.stats~='' then text(imgui,c.text,r.stats) end
            text(imgui,c.text,r.why)
            if r.luxury_note then text(imgui,c.amber,r.luxury_note) end
            text(imgui,c.muted,'GET: '..r.source)
            if ctx.open_item and imgui.Button('Item details / all sources##gear_item_'..r.id) then ctx.open_item(r.item_id) end
            if r['until']~='' then text(imgui,c.muted,'KEEP / REPLACE: '..r['until']) end
            if r.alternative~='' then text(imgui,c.muted,'ALTERNATIVE: '..r.alternative) end
            text(imgui,s.mode=='observed' and c.green or c.muted,s.label..(s.location~='' and (' | '..s.location) or ''))
            require('alt_inventory_ui').item(imgui,ctx,r.item_id)
            if G.available(job) and imgui.Button((s.tracked and 'Unpin gear goal' or 'Pin gear goal')..'##gear_pin_'..r.id) then write(ctx,G.edit(ctx.config,r.id,'track',job)) end
            if imgui.Button((G.ensure(ctx.config).manual[r.id] and 'Clear ownership note' or 'I own this (manual)')..'##gear_own_'..r.id) then write(ctx,G.edit(ctx.config,r.id,'own',job)) end
            if imgui.Button((s.skipped and 'Undo skip for '..job or 'Skip for '..job)..'##gear_skip_'..r.id) then write(ctx,G.edit(ctx.config,r.id,'skip',job)) end
            for _,link in ipairs(r.quests or {}) do
                if ctx.open_quest and imgui.Button('Quest: '..link.name..'##gear_quest_'..r.id..'_'..link.key) then ctx.open_quest(link.key) end
            end
            text(imgui,c.muted,'Ownership notes are shared across job charts. Skips apply to this job and unpin the goal. Pins stay saved after acquisition; owned goals leave the journal. Quest completion never proves you still own its reward.')
            if M.focus==r.id and imgui.Button('Close focused item##gear_close') then M.focus=nil end
        end
    end
    if #rows==0 then text(imgui,c.muted,'No matching milestones. Reset filters to show the full chart.') end
    imgui.Separator()
    text(imgui,c.muted,'Curated milestone chart, not every item or a guaranteed BiS solver. Rankings depend on role, hit rate, budget and party. Item metadata checked against public Phoenix data; live drops, stock and prices are not read.')
end
return M
