local Z=require('zone_visits');local A=require('activity_ranks');local Theme=require('theme')
local M={selected={0},keys={'zoning','zonevisitor','regionvisitor'}}
local labels={zoning='Travel arrivals',zonevisitor='Unique zones visited',regionvisitor='Known regions observed'}
function M.draw(i,ctx)
    local c=ctx.config;local owner=c.mog_rank and c.mog_rank.owner
    if M.config~=c or M.owner~=owner then M.config=c;M.owner=owner;M.selected={0} end
    i.TextColored(Theme.colors.accent,'TRAVEL PROGRESS')
    for _,key in ipairs(M.keys)do
        local v=A.view(c,key);local title=v.earned>0 and v.name or 'No title earned yet'
        i.TextWrapped(labels[key]..': '..v.count..' | '..title)
        if type(i.ProgressBar)=='function'then i.ProgressBar(v.fraction,{-1,5},'')end
    end
    require('activity_xp_ui').row(i,c,'zoning',os.time())
    local history=require('zone_history').status(c)
    local status=history.awaiting and (history.recorded and 'Saved history · awaiting sync' or 'Awaiting zone-history sync') or 'Zone history synced'
    i.TextWrapped(status)
    if i.IsItemHovered and i.IsItemHovered() and i.BeginTooltip then
        local tip=require('card_tooltip_ui');local scope=tip.begin(i)
        i.TextWrapped('History syncs after an ordinary login or zoning initialization. Historical discoveries count toward cosmetics; arrivals and XP are not backfilled.')
        i.TextWrapped('Regions use the pinned source map, not a verified deployment roster. Unknown mappings are preserved.')
        if history.recorded then i.TextWrapped('Stored flags: '..history.counts.raw..' | Excluded: '..history.counts.excluded..' | Unknown regions: '..history.counts.unknown_regions)end
        tip.finish(i,scope)
    end
    if i.CollapsingHeader('Travel titles & colors##zone_visits')then
        i.Combo('Track##zone_visit_track',M.selected,'Travel arrivals\0Zone visitor\0Known regions observed\0\0')
        local key=M.keys[M.selected[1]+1] or 'zoning'
        i.PushID('travel_activity:'..key)
        if A.available(c,key)then require('activity_ranks_ui').draw(i,ctx,key)
        else
            i.TextWrapped('No earned rewards yet.')
        end
        i.PopID()
    end
end
return M
