-- A short upgrade checklist. The quest guides own trade and wait instructions.
local H=require('mog_house_progress')
local D=require('detector')
local Theme=require('theme')
local M={}
local selected,config,owner,bed_sample
local function journal_status(ctx,quest_id)
    local state=ctx.state
    if not ctx.recommendation_ready or not state or not state.owner or state.bound_config~=ctx.config then return end
    local completed=D.flag(state,'completed',0x70,quest_id)
    if completed then return 'Complete',Theme.colors.green end
    if completed==false and not (state.saved and state.saved[0x70])
        and D.flag(state,'active',0x70,quest_id) then return 'In progress',Theme.colors.accent end
end

local function observe(ctx,now)
    local live=ctx.garden_context
    if not live or live.owner~=owner or not ctx.recommendation_ready then bed_sample=nil;return end
    local cached=bed_sample
    if cached and cached.at==now and cached.zone==live.zone and cached.counts==ctx.counts then return cached.rows end
    local rows=H.beds(ctx)
    bed_sample={at=now,zone=live.zone,counts=ctx.counts,rows=rows}
    return rows
end
local function show_time(i,label,value)
    i.TextWrapped(label..': '..(H.valid_time(value) and os.date('%b %d, %H:%M',value) or 'not recorded'))
end
local function notes(i,ctx,r,suffix)
    local now=os.time()
    local observed=observe(ctx,now)
    local bed=observed and observed[r.bed]
    if bed and bed.placed>0 then i.TextWrapped('Bed: placed on floor 1')
    elseif bed and bed.second>0 then i.TextWrapped('Bed: floor 2 observed; check floor 1 in Layout')
    elseif bed and not bed.unknown then i.TextWrapped('Bed: not seen on floor 1')
    else i.TextWrapped('Bed placement: check Layout') end
    local live=ctx.garden_context
    if not ctx.recommendation_ready or not live or not owner or live.owner~=owner or ctx.state.bound_config~=config then
        i.TextWrapped('Notes unavailable until your character loads.')
        return
    end
    local state=ctx.state
    local n=H.note(config,r.key)
    show_time(i,'Placement',n and n.placed)
    show_time(i,'Trade',n and n.handover)
    local function change(action)
        if ctx.config==config and ctx.state==state and state.owner==owner
            and H.edit(ctx,r.key,action,nil,now)then
            bed_sample=nil
            ctx.save()
        else i.TextWrapped('Character unavailable; no note was saved.') end
    end
    if i.Button('Record placement'..suffix)then change('placed')end
    i.SameLine()
    if i.Button('Record trade'..suffix)then change('handover')end
    if n and (H.valid_time(n.placed) or H.valid_time(n.handover)) then
        if i.Button('Clear notes'..suffix)then change('clear')end
        if n.undo then i.SameLine() end
    end
    if n and n.undo and i.Button('Undo last change'..suffix)then change('undo')end
end

function M.draw(i,ctx,open_quest)
    local current=ctx.state and ctx.state.owner
    if config~=ctx.config or owner~=current then
        config,owner,selected,bed_sample=ctx.config,current,nil,nil
    end
    i.TextWrapped('Mog Safe upgrades')
    i.TextColored(Theme.colors.muted,'Home-nation fame. Unlock in order.')
    for index,r in ipairs(H.rows)do
        i.Separator()
        i.TextWrapped(index..'. '..r.name)
        local suffix='##mh_'..r.key
        local status,color=journal_status(ctx,r.quest_id)
        i.TextWrapped(r.bed_name..'  |  Fame '..r.fame)
        if status then i.TextColored(color,status) end
        if open_quest then
            if i.Button('Quest guide'..suffix)then open_quest(r.key);return end
            i.SameLine()
        end
        if i.Button((selected==r.key and 'Hide notes' or 'Placement notes')..suffix)then
            selected=selected~=r.key and r.key or nil
            bed_sample=nil
        end
        if selected==r.key then notes(i,ctx,r,suffix)end
    end
end
return M
