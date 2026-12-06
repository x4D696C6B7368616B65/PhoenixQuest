local A=require('activity_ranks');local R=require('mog_rank');local Theme=require('theme')
local M={selected={0},scoped=setmetatable({},{__mode='k'})}
local combat={'cycle','nm','parse','joblevels'}
local function scoped_selection(c,scope)
    local owner=type(c.mog_rank)=='table' and c.mog_rank.owner or nil
    local states=M.scoped[c]
    if not states or states.owner~=owner then states={owner=owner};M.scoped[c]=states end
    if not states[scope] then states[scope]={} end
    return states[scope]
end
local function wrap(i,c,t)i.PushStyleColor(0,c);i.TextWrapped(t);i.PopStyleColor()end
local function forge(i,ctx,key,v,d)
    if not R.author(ctx.config)then return end
    i.Separator();wrap(i,Theme.colors.honor,'ASCENDANT FORGE')
    local index={math.max(1,v.index)}
    if i.SliderInt('Display activity rank##activity_rank_'..key,index,1,#d.titles)then if A.set_preview(ctx.config,key,index[1])then ctx.save()end end
    if i.Button('Use earned activity rank##activity_rank_'..key)then if A.set_preview(ctx.config,key,nil)then ctx.save()end end
end
local function detail(i,ctx,key)
    local d=A.data[key];local v=A.view(ctx.config,key);local p=R.ensure(ctx.config)
    -- Direct/focused routes must not reveal a hidden track's first reward.
    if d.hidden and v.earned==0 and not R.author(ctx.config)then
        wrap(i,Theme.colors.muted,'No activity rewards earned yet.');return
    end
    if v.earned==0 then
        wrap(i,Theme.colors.text,d.name..' | '..A.measure(key,v.count))
        wrap(i,Theme.colors.muted,v.remaining and A.measure(key,v.remaining)..' to next rank' or 'No title earned yet')
        require('ui_help').tip(i,key=='ryan' and 'Successful charms. Regular pet progression continues.' or d.note)
        if v.preview then i.TextColored(v.color,v.name..' [PREVIEW]')end
        if type(i.ProgressBar)=='function'then i.ProgressBar(v.fraction,{-1,12},'')end
        forge(i,ctx,key,v,d)
        return
    end
    local color=p.effects[1] and v.color or Theme.colors.text
    i.Spacing();i.Separator();i.Spacing()
    if p.effects[1] and require('rank_badge').draw(i,{index=A.badge_index(key,v.index),color=color,mode='rank',merits=0,glow=p.glow[1]},36)then i.SameLine()end
    i.TextColored(color,v.name..(v.preview and ' [PREVIEW]' or ''))
    wrap(i,Theme.colors.text,string.format('%s %s %d',d.name,key=='ryan' and 'form' or 'rank',v.earned))
    if type(i.ProgressBar)=='function'then i.PushStyleColor(45,color);i.ProgressBar(v.fraction,{-1,12},'');i.PopStyleColor()end
    wrap(i,Theme.colors.muted,A.measure(key,v.count)..' '..(key=='linkshell' and 'equipped' or key=='ryan' and 'successful charms' or key=='joblevels' and 'total verified job levels' or key=='signet' and 'guard applications' or key=='sanction' and 'Sanction services' or 'rank credits')..' | '..(v.remaining and A.measure(key,v.remaining)..(key=='ryan' and ' to next form' or ' to next rank') or 'Highest earned rank'))
    require('ui_help').tip(i,key=='ryan' and 'Successful charms. Regular pet progression continues.' or d.note)
    require('activity_xp_ui').row(i,ctx.config,key)
    if key=='trail_checks' or key=='trail_unique' or key=='dynamis_entries' or key=='dynamis_zones' then
        local trail=require('trail_markings').view(ctx.config,ctx.config.trail_markings and ctx.config.trail_markings.owner)
        local unique,zones=0,0
        for _,seen in pairs(trail.unique or {})do if seen then unique=unique+1 end end
        for _,seen in pairs(trail.entered or {})do if seen then zones=zones+1 end end
        wrap(i,Theme.colors.muted,string.format('Markings: %d checks | %d unique',trail.checks or 0,unique))
        wrap(i,Theme.colors.muted,string.format('Dynamis: %d confirmed entries | %d zones',trail.entries or 0,zones))
        wrap(i,Theme.colors.muted,'Hourglass status not verified.')
    end
    if require('travel_roles_data').tracks[key]then
        local t=require('travel_roles').ensure(ctx.config).tracks[key]
        wrap(i,Theme.colors.muted,t.casts..(key=='airships' and ' observed boardings' or ' successful casts')..' | '..t.passengers..' party passengers')
    end
    if key=='linkshell'then require('life_journal_ui').shells(i,ctx)
    elseif require('life_data').tracks[key]then wrap(i,Theme.colors.muted,require('life_journal').ensure(ctx.config).counts[key]..' lifetime interactions')end
    if key=='cycle'then
        local B=require('rank_boost');local b=B.active(ctx.config,os.time(),'Cyclebreaker')
        if b.factor>1 then wrap(i,color,string.format('Carried bonus +%.2f | %s remaining%s',b.factor-1,B.time(b.remaining),b.paused and ' | paused' or ''))end
        wrap(i,Theme.colors.muted,'Adds up to +0.50 to your strongest normal bonus, with a total x3.00 cap. Fixed progression stays fixed. Banked time pauses offline.')
    end
    if v.record.title_index and i.SmallButton('Follow highest earned title##activity_'..key)then v.record.title_index=nil;ctx.save()end
    i.Spacing()
    local a=A.ensure(ctx.config);local selected={(a.title_choice==key or a.title_echo==key) and v.record.show[1]}
    if i.Checkbox(v.name..'##activity_title_'..key,selected)then A.set_title(ctx.config,key,selected[1]);ctx.save()end
    require('ui_help').tip(i,'Show this title in MogJournal. Pick up to two; another choice replaces the second. Uncheck to remove. Colors stay independent.')
    local combo=A.combo(ctx.config)
    if combo then
        i.Spacing();wrap(i,Theme.colors.accent,'CONFLUENCE | '..combo.category)
        wrap(i,p.effects[1] and combo.color or Theme.colors.text,combo.name..(combo.preview and ' [PREVIEW]' or ''))
        wrap(i,Theme.colors.muted,combo.lead.name..' | '..combo.echo.name)
        wrap(i,Theme.colors.muted,'Combined tier '..combo.index)
        require('ui_help').tip(i,'Uses the lower of your two title tiers: tiers 5 and 2 combine at tier 2. Your individual titles keep their tiers. This changes only the combined name and colors, with no extra XP or boost.')
        local display={a.title_display-1}
        if i.Combo('Journal display##confluence',display,'Combined title only\0Both individual titles\0Combined + both titles\0\0')then a.title_display=display[1]+1;ctx.save()end
        if i.Button('Swap titles##confluence')then A.swap_titles(ctx.config);ctx.save()end
        if require('rank_color_actions').draw(i,'Use combined color','confluence_color',a.active=='combo')then A.set_theme(ctx.config,'combo',0);ctx.save()end
    elseif a.title_choice then wrap(i,Theme.colors.muted,A.view(ctx.config,a.title_choice).name..' | Choose another title to combine.')end
    if require('rank_color_actions').draw(i,'Follow selected title color','activity_theme_'..key,a.active==key and (v.record.palette or 0)==0)then A.set_theme(ctx.config,key,0);ctx.save()end
    require('ui_help').tip(i,'Automatic color follows your selected title tier, including a pinned lower earned tier.')
    if A.ensure(ctx.config).active then
        if require('rank_color_actions').draw(i,'Use PhoenixQuest rank colors','activity_return_rank',false)then R.set_theme(ctx.config,p.theme[1]);ctx.save()end
    end
    if not p.effects[1]then wrap(i,Theme.colors.muted,'Rank highlights are off')end
    if i.CollapsingHeader('Titles and theme unlocks##activity_unlocks_'..key)then
        for index,title in ipairs(d.titles)do
            if index<=v.earned then
            local unlocked=index<=v.earned
            wrap(i,unlocked and p.effects[1] and A.color(key,index) or Theme.colors.muted,string.format('%s | %s',A.measure(key,A.threshold(key,index)),title))
            if index<=v.earned and i.SmallButton and i.SmallButton('Use title##activity:'..key..':'..index)then A.set_title_rank(ctx.config,key,index);ctx.save()end
            if unlocked and require('rank_color_actions').draw(i,'Use color','activity:'..key..':'..index,a.active==key and v.record.palette==index)then A.set_theme(ctx.config,key,index);ctx.save()end
            i.Spacing()
            end
        end
    end
    forge(i,ctx,key,v,d)
end
local Layout=require('task_menu_ui')
local Craft=require('craft_cosmetics')
local History=require('craft_history')
local Eligibility=require('reward_eligibility')
local function title_row(i,ctx,key)
    i.PushID('activity_details:'..key)
    detail(i,ctx,key)
    i.PopID()
end
local function entry(c,key,unit,public)
    local d=A.data[key]
    local count=A.count(c,key)
    local earned=Eligibility.tier(d.thresholds,count)
    if not public and earned==0 then return end
    return {key=key,name=d.name,count=count,earned=earned,unit=unit}
end
local function ordered(a,b)
    local x,y=a.name:lower(),b.name:lower()
    return x==y and a.key<b.key or x<y
end
local function craft_groups(c,h)
    Craft.register(A,c)
    local groups={};local fallback={name='Other synthesis',rows={}}
    local by_name={}
    for _,craft in ipairs(Craft.order)do
        local group={name=craft,rows={entry(c,'synth_craft:'..craft,'successful synths',true)}}
        groups[#groups+1]=group;by_name[craft]=group
    end
    local cook=by_name.Cooking.rows
    cook[#cook+1]=entry(c,'synth_kitchen','failed synths',true)
    cook[#cook+1]=entry(c,'synth_sushi','successful synths',true)
    -- Iterate this owner's recipe output receipts, not all titles ever seen
    -- by the current client. Other characters' item tracks stay private.
    local products={}
    for id,record in pairs(h.items)do
        local key='synth_item:'..id
        if type(record)=='table' and A.data[key]then
            local row=entry(c,key,'successful synths')
            if row then
                local group=by_name[record.craft] or fallback
                products[group]=products[group] or {}
                products[group][#products[group]+1]=row
            end
        end
    end
    if products[fallback]then groups[#groups+1]=fallback end
    for _,group in ipairs(groups)do
        local rows=products[group] or {}
        table.sort(rows,ordered)
        for _,row in ipairs(rows)do group.rows[#group.rows+1]=row end
    end
    groups[#groups+1]={name='Overall craft skill',rows={entry(c,'craft','skill levels',true)}}
    return groups
end
local function overview(i,ctx,scope)
    local c=ctx.config;local state=scoped_selection(c,scope)
    local groups
    if scope=='crafting'then
        local h=History.ensure(c)
        wrap(i,Theme.colors.text,string.format('%d successful synths | %d failed synths | %d verified HQ',h.total.success,h.total.failed,h.total.hq))
        groups=craft_groups(c,h)
    else
        local units={cycle='tracked defeats',nm='bounty points',parse='parse points',joblevels='verified job levels'}
        local rows={}
        for _,key in ipairs(combat)do
            local row=entry(c,key,units[key],true)
            rows[#rows+1]=row
        end
        groups={{name='Combat & progression',rows=rows}}
    end
    wrap(i,Theme.colors.muted,'Select a ranked row for titles and colors.')
    local w=Layout.region(i,400)
    for _,g in ipairs(groups)do
        i.Spacing();wrap(i,Theme.colors.accent,g.name)
        for _,row in ipairs(g.rows)do
            local rank=row.earned>0 and ('Rank '..row.earned) or 'Unranked'
            local label=string.format('%s | %s %s | %s',row.name,A.measure(row.key,row.count),row.unit,rank)
            if row.earned==0 then
                -- Expose the count, not the identity of any locked rewards.
                wrap(i,Theme.colors.muted,label)
            else
                local shown=Layout.wrap(i,label,math.max(1,w-12))
                if i.Selectable(shown..'###activity_overview_'..row.key,state.expanded==row.key)then
                    if state.expanded==row.key then state.expanded=nil else state.expanded=row.key end
                end
                if state.expanded==row.key then title_row(i,ctx,row.key)end
            end
        end
    end
end
function M.draw(i,ctx,focus,scope)
    if focus then return detail(i,ctx,focus)end
    if scope=='crafting' or scope=='combat'then return overview(i,ctx,scope)end
    -- The central cosmetics chooser is still for picking a specific title,
    -- not for reading activity counts. Keep external rank deep links intact.
    local order=A.visible(ctx.config)
    table.sort(order,function(a,b)local x,y=A.data[a].name:lower(),A.data[b].name:lower();return x==y and a<b or x<y end)
    if #order==0 then
        wrap(i,Theme.colors.muted,'No activity rewards earned yet. Complete an activity to earn its first title and color.')
        return
    end
    if M.selected_key then
        M.selected[1]=0
        for n,key in ipairs(order)do if key==M.selected_key then M.selected[1]=n-1;break end end
    end
    local names={};for _,key in ipairs(order)do names[#names+1]=A.data[key].name end
    if M.selected[1]>=#order then M.selected[1]=0 end
    i.Combo('Activity',M.selected,table.concat(names,'\0')..'\0\0')
    M.selected_key=order[M.selected[1]+1]
    return detail(i,ctx,M.selected_key or order[1])
end
return M
