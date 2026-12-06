local T=require('trophies');local R=require('mog_rank');local Theme=require('theme')
local M={search={''},collected={false},category={0},page=1,page_size=20}
local function wrap(i,c,t)i.PushStyleColor(0,c);i.TextWrapped(t);i.PopStyleColor()end
function M.draw(i,ctx)
    local t=T.ensure(ctx.config)
    if i.Combo('Wing##trophy_wing',t.wing,'Treasures & relics\0Blue Magic\0\0')then require('task_activity_ui').clear();ctx.save()end
    if t.wing[1]==1 then require('blue_collection_ui').draw(i,ctx);return end
    require('treasure_holdings').draw(i,ctx)
    if require('trophy_wall_ui').gate(i,ctx,'treasures',M.selected)then require('task_activity_ui').clear();return end
    local color=R.ensure(ctx.config).effects[1] and require('activity_ranks').view(ctx.config,'collector').color or Theme.colors.text
    i.TextColored(color,'TREASURES & RELICS')
    wrap(i,color,require('activity_ranks').view(ctx.config,'collector').name)
    if i.SmallButton('Collection ranks & themes')then require('task_activity_ui').open(ctx,'collector') end
    wrap(i,Theme.colors.text,string.format('%d collection XP earned',t.points))
    wrap(i,Theme.colors.muted,string.format('%d initial pickups recorded',t.pickups))
    if t.earned_xp>0 then wrap(i,Theme.colors.muted,string.format('+%d observed NM drop bonus XP',t.earned_xp))end
    wrap(i,Theme.colors.muted,'Existing ownership counts.')
    wrap(i,Theme.colors.muted,'Collection credit is permanent.')
    require('activity_goals_ui').draw(i,ctx,'relic_completed_families')
    i.Spacing();i.Separator();i.Spacing()
    if i.InputText('Find item',M.search,100)then M.page=1 end
    if i.Combo('Category',M.category,table.concat(T.categories,'\0')..'\0\0')then M.page=1 end
    if i.Checkbox('Collected only',M.collected)then M.page=1 end
    local rows=T.browse(ctx.config,M.search[1],T.categories[M.category[1]+1],M.collected[1])
    local pages=math.max(1,math.ceil(#rows/M.page_size));M.page=math.max(1,math.min(M.page,pages))
    local first=#rows>0 and (M.page-1)*M.page_size+1 or 0
    wrap(i,Theme.colors.muted,string.format('Showing %d–%d of %d %s',first,math.min(#rows,M.page*M.page_size),#rows,#rows==1 and 'family' or 'families'))
    if pages>1 then
        local previous=M.page>1
        if previous and i.SmallButton('Previous##treasures')then M.page=M.page-1 end
        if previous then i.SameLine()end
        if M.page<pages and i.SmallButton('More treasures##treasures')then M.page=M.page+1 end
    end
    if #rows==0 then wrap(i,Theme.colors.muted,'No matching families. Clear the search or turn off Collected only to browse all treasures.')end
    local category
    for index=(M.page-1)*M.page_size+1,math.min(#rows,M.page*M.page_size)do
        local e=rows[index];local g=e.group;local f=t.families[g.key]
        if category~=g.category then category=g.category;i.Spacing();i.TextColored(color,category:upper())end
        i.PushStyleColor(0,e.collected and color or Theme.colors.muted)
        local expanded=i.CollapsingHeader((e.collected and '* ' or '')..g.name..'##trophy_family:'..g.key)
        i.PopStyleColor()
        if expanded then
            wrap(i,Theme.colors.text,string.format('%d / %d family collection XP credited',f and f.points or 0,g.points))
            if #g.items>1 then wrap(i,Theme.colors.muted,'Shared family: equivalent versions count once; upgrades pay the difference.')end
            for _,item in ipairs(g.items)do
                local d=item.data;local record=t.items[tostring(item.id)]
                wrap(i,record and color or Theme.colors.text,d.name..' | '..d.variant)
                if record then
                    wrap(i,Theme.colors.muted,'Initial pickup: 1 | Retained')
                    wrap(i,Theme.colors.muted,string.format('First recorded %s | %d XP milestone',os.date('%Y-%m-%d',record.first),d.points))
                    if record.hunt_earned then wrap(i,color,'* OBSERVED NM DROP BONUS EARNED *')end
                else wrap(i,Theme.colors.muted,string.format('Not recorded yet | %d XP milestone',d.points))end
                i.Spacing()
            end
        end
        i.Spacing();i.Separator();i.Spacing()
    end
    if i.CollapsingHeader('How collection credit works')then
        wrap(i,Theme.colors.text,'Your own bags confirm ownership, regardless of how you acquired the item. Katayama Ichimonji earns 300 collection XP even when owned before installing. Collected items stay recorded after selling, dropping or trading; reacquiring them never repeats XP.')
        wrap(i,Theme.colors.text,'Owning an item records its initial pickup once, including Rare/Ex items and ownership from before installation. That count stays after the item leaves your bags. The date is when the addon first recorded it. Different variants each retain their own pickup; family XP still counts once or pays only the upgrade difference.')
        wrap(i,Theme.colors.muted,'The separate observed NM drop bonus requires a personal loot award seen by the addon plus inventory confirmation. Ownership alone earns collection XP without inventing earlier kills or drops. No observed bonus is needed to complete a collection family.')
        wrap(i,Theme.colors.muted,'Collection snapshots count toward lifetime rank, outside activity totals and multipliers. No AH detection or purchase labels. Alt inventories do not count.')
    end
end
return M
