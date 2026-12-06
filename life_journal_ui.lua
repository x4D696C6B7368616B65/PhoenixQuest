local J=require('life_journal');local D=J.data;local A=require('activity_ranks');local Theme=require('theme')
local M={}
local function wrap(i,c,s)i.PushStyleColor(0,c);i.TextWrapped(s);i.PopStyleColor()end
function M.open_activity(ctx,key)
    local u=require('ui');require('rank_unlocks_ui').open(ctx,0,key)
    u.task_menu=false
    ctx.config.ui.navigation=require('navigation').capture(u);ctx.save()
end
function M.shells(i,ctx)
    local g=J.ensure(ctx.config);local keys={};for key in pairs(g.shells)do keys[#keys+1]=key end
    table.sort(keys,function(a,b)return g.shells[a].name==g.shells[b].name and a<b or g.shells[a].name<g.shells[b].name end)
    if #keys==0 then wrap(i,Theme.colors.muted,'Equip a linkshell to record membership and start its timer.')end
    for _,key in ipairs(keys)do
        local row=g.shells[key];local active=J.owner==require('mog_rank').ensure(ctx.config).owner and J.live[key]
        i.Spacing()
        wrap(i,active and Theme.colors.accent or Theme.colors.text,row.name..(g.selected==key and ' | SELECTED' or ''))
        wrap(i,Theme.colors.muted,D.time(row.seconds)..' equipped | '..(active and 'Counting now' or 'Paused'))
        wrap(i,Theme.colors.muted,(active and 'Current role: ' or 'Last observed role: ')..(D.roles[row.role] or 'Unknown'))
        local roles={};for _,role in ipairs({3,2,1})do if row.roles and row.roles[tostring(role)]then roles[#roles+1]=D.roles[role]end end
        if i.CollapsingHeader('Role history##shell_'..key)then wrap(i,Theme.colors.muted,'Observed roles: '..table.concat(roles,', '))end
        if g.selected~=key and i.SmallButton('Use for loyalty rank##shell_'..key)then g.selected=key;ctx.save()end
    end
    wrap(i,Theme.colors.muted,'Timers pause when unequipped, offline or unavailable. Switching shells keeps their history.')
end
function M.draw(i,ctx)
    local g=J.ensure(ctx.config)
    wrap(i,Theme.colors.text,g.xp..' lifetime XP | Daily interaction cap: 50 XP')
    wrap(i,Theme.colors.muted,'Interactions and rank credits are separate. Membership XP pays once per character.')
    if i.Checkbox('Track everyday interactions',g.enabled)then if not g.enabled[1]then J.pause(false)end;ctx.save()end
    for _,key in ipairs(D.order)do if key~='linkshell' and key~='chocobo_pet' and key~='rental_denied'then
        local d=D.tracks[key];local v=A.view(ctx.config,key)
        i.Separator()
        wrap(i,require('mog_rank').ensure(ctx.config).effects[1] and v.color or Theme.colors.text,d.name..' | '..v.name)
        wrap(i,Theme.colors.text,tostring(g.counts[key])..' interactions | '..g.credits[key]..' rank credits')
        if key=='npc_talk'then wrap(i,Theme.colors.muted,require('npc_interactions').unique_count(ctx.config)..' distinct townfolk observed')end
        require('activity_xp_ui').row(i,ctx.config,key)
        if i.SmallButton('Titles and themes##life_'..key)then require('task_activity_ui').open(ctx,key)end
    end end
    i.Spacing();i.Separator();i.Spacing();wrap(i,Theme.colors.accent,'GUILD SHOPS')
    wrap(i,Theme.colors.text,'Shop closed: '..g.counts.guild_closed..' confirmed interactions')
    wrap(i,Theme.colors.text,'Can I speak to the manager? '..g.counts.guild_colleague..' different colleagues tried')
    wrap(i,Theme.colors.muted,'Every confirmed closed-shop click counts, including repeats and holidays. Each new colleague at the same guild counts once per bounded visit. Counters only; no XP or rank credit. New observations only.')
    if i.CollapsingHeader('Closed guild shop counting')then
        wrap(i,Theme.colors.muted,'An explicit closed/holiday reply must follow your verified guild-vendor interaction within 5 seconds. Automatic shutdowns, targeting, schedules, chat and ordinary shops do not count. Unresolved overlapping clicks are ambiguous and ignored until 5 seconds have passed without another attempt; confirmed click/reply repeats have no cooldown.')
        wrap(i,Theme.colors.muted,'Colleague visits reset after 60 seconds without a refusal, 5 minutes total, moving beyond 30 yalms of the first vendor, another interaction, an open shop, or unavailable identity/position. Zoning, reload and character changes also reset the visit. Missing position does not block the normal counter.')
    end
    i.Spacing();i.Separator();i.Spacing();wrap(i,Theme.colors.accent,'SIGNET')
    wrap(i,Theme.colors.muted,'Guard applications and refreshes. Signet staves are not counted.')
    require('activity_goals_ui').draw(i,ctx,'signet')
    if A.available(ctx.config,'signet') and i.SmallButton('Titles and themes##life_signet')then require('task_activity_ui').open(ctx,'signet')end
    i.Spacing();i.Separator();i.Spacing();wrap(i,Theme.colors.accent,'SANCTION')
    wrap(i,Theme.colors.muted,'Confirmed guard services and refreshes, not current buff status.')
    require('activity_goals_ui').draw(i,ctx,'sanction')
    if A.available(ctx.config,'sanction') and i.SmallButton('Titles and themes##life_sanction')then require('task_activity_ui').open(ctx,'sanction')end
    i.Spacing();i.Separator();i.Spacing();wrap(i,Theme.colors.accent,'LINKSHELL LOYALTY')
    M.shells(i,ctx)
    if i.SmallButton('Loyalty titles and themes')then require('task_activity_ui').open(ctx,'linkshell')end
    if i.CollapsingHeader('Membership achievements')then
    local any=false
    for _,b in ipairs(D.badges)do if g.achievements[b[1]]then
        any=true;wrap(i,Theme.colors.accent,b[2]..' | '..({member='Equip a shell',sackholder='Equip a pearlsack',leader='Equip a leader shell'})[b[1]]..' | '..b[3]..' XP')
    end end
    if not any then wrap(i,Theme.colors.muted,'No membership achievements earned yet.')end
    end
    if i.CollapsingHeader('Mog life help')then
        if D.tracks.npc_talk then wrap(i,Theme.colors.muted,D.tracks.npc_talk.note)end
        local x=require('activity_xp').ensure(ctx.config)
        wrap(i,Theme.colors.muted,tostring(x.legacy.life or 0)..' earlier XP has no per-activity attribution. New path totals start with this update.')
        wrap(i,Theme.colors.muted,'Delivery Send and Receive rank new confirmed box openings separately. Combined history is retained. Send and Receive each earn +1, up to 10/day, within the shared 50/day life allowance.')
        wrap(i,Theme.colors.muted,'Career Carousel: confirmed main/subjob identity changes, at most one rank credit per minute. Earn +1, up to 10/day within the shared life allowance. Login, reload and zone baselines do not count.')
    end
    if i.CollapsingHeader('Recent interaction receipts')then
        for _,r in ipairs(g.recent)do wrap(i,Theme.colors.muted,(r.kind=='guild_closed' and ('Guild shop closed'..(r.holiday and ' (holiday)' or '')..(r.colleague and ' | New colleague +1' or '')) or D.tracks[r.kind] and D.tracks[r.kind].name or r.kind)..' | '..(r.credit and 'Rank +1' or 'Counter only')..' | XP +'..r.xp)end
    end
end
return M
