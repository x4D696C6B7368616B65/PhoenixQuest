-- Earned invitation cosmetics. Stable wire IDs remain owned by share_style.
local S=require('share_style')
local A=require('activity_ranks')
local R=require('mog_rank')
local T=require('tele_taxi')
local M={filter='all'}
local function add(rows,key,index,label,color)rows[#rows+1]={key=key,index=index,label=label,color=color}end
function M.choices(c,filter)
    local titles,colors,unsupported={},{},{}
    local rank=R.reward_tier(c)
    if (filter=='all' or filter=='rank') and rank>0 then
        add(titles,'rank',nil,R.tiers[rank].name..' (PhoenixQuest rank)')
        for i=1,R.reward_tier(c)do add(colors,'rank',i,R.tiers[i].name..' (PhoenixQuest)',R.tiers[i].color)end
    end
    if filter=='all' or filter=='taxi'then
        for i=1,T.reward_tier(c)do
            add(titles,'taxi',i,T.tiers[i].name..' (TeleTaxi)')
            add(colors,'taxi',i,T.tiers[i].name..' (TeleTaxi)',T.tiers[i].color)
        end
    end
    for _,key in ipairs(A.visible(c))do
        if filter=='all' or filter==key then
            local v=A.view(c,key);local d=A.data[key]
            for i=1,v.earned do
                local label=d.titles[i]..' ('..d.name..')'
                if S.codes[key]then
                    add(titles,key,i,label);add(colors,key,i,label,A.color(key,i))
                else unsupported[#unsupported+1]=label end
            end
        end
    end
    return titles,colors,unsupported
end
function M.color_name(s)
    if s.theme==0 then return R.tiers[s.palette].name..' (PhoenixQuest)'
    elseif s.theme==1 then return T.tiers[s.palette].name..' (TeleTaxi)'
    elseif s.theme==2 then return 'GM Sentinel'
    elseif s.theme==3 then return 'PhoenixQuest'
    elseif s.theme==22 then return S.view(s).combo.name..' (Combined)'
    else local d=A.data[S.tracks[s.theme]];return d.titles[s.palette]..' ('..d.name..')'end
end
local function text(i,color,value)i.PushStyleColor(0,color);i.TextWrapped(value);i.PopStyleColor()end
local function combo(i,ctx,p,field,rows,current)
    local labels,selected={}, {0}
    -- Always retain the current choice even if a category filter hides it.
    local current_label=current and (field=='title' and S.view(current).title or M.color_name(current)) or 'No earned style selected'
    labels[1]=current_label
    for n,row in ipairs(rows)do
        labels[n+1]=row.label
        if p[field]==row.key and p[field..'_rank']==row.index then selected[1]=n end
    end
    if i.Combo(field=='title' and 'Title##share_title' or 'Colors##share_palette',selected,table.concat(labels,'\0')..'\0\0') and selected[1]>0 then
        local row=rows[selected[1]];p[field]=row.key;p[field..'_rank']=row.index;ctx.save()
    end
end
-- Shared by invitation and player-card composition. The sender option is global,
-- but only relevant new styles (or an already enabled option) show this control.
function M.compatibility(i,ctx,style)
    if ctx.config.share_legendary_exact~=true and not S.requires_update(style)then return false end
    local exact={ctx.config.share_legendary_exact==true}
    if i.Checkbox('Exact new titles (updated recipients only)',exact)then ctx.config.share_legendary_exact=exact[1];ctx.save()end
    i.TextWrapped(exact[1] and 'Exact new titles: the recipient needs the legendary update. Preview shows the style sent.' or 'Compatibility mode: preview shows the earned older style sent. Your equipped title stays unchanged.')
    require('ui_help').tip(i,'Applies to player cards and quest invitations. This sender choice does not detect the recipient version.')
    return true
end
function M.draw(i,ctx,p)
    local filters={'all','rank','taxi'};local labels={'All earned cosmetics','PhoenixQuest rank','TeleTaxi'}
    for _,key in ipairs(A.visible(ctx.config))do filters[#filters+1]=key;labels[#labels+1]=A.data[key].name end
    local selected={0};for n,key in ipairs(filters)do if key==M.filter then selected[1]=n-1 end end
    M.filter=filters[selected[1]+1]
    if i.Combo('Category filter (optional)',selected,table.concat(labels,'\0')..'\0\0')then M.filter=filters[selected[1]+1] or 'all'end
    local titles,colors,unsupported=M.choices(ctx.config,M.filter)
    local function snapshot()return S.snapshot(ctx.config,p.title,nil,p.palette,p.title_rank,p.palette_rank)end
    if M.filter=='all'then
        for _,mode in ipairs({'auto','lead','echo','combo','both','all'})do
            local s=S.snapshot(ctx.config,mode,nil,p.palette,nil,p.palette_rank)
            if s then add(titles,mode,nil,({auto='Automatic',lead='Lead',echo='Echo',combo='Combined',both='Lead + Echo',all='Combined + both'})[mode]..': '..S.view(s).title)end
        end
        for _,mode in ipairs({'auto','lead','echo','combo'})do
            local s=S.snapshot(ctx.config,p.title,nil,mode,p.title_rank,nil)
            if s then add(colors,mode,nil,({auto='Current theme',lead='Primary title colors',echo='Secondary title colors',combo='Combined colors'})[mode]..': '..M.color_name(s),S.view(s).color)end
        end
    end
    combo(i,ctx,p,'title',titles,snapshot());combo(i,ctx,p,'palette',colors,snapshot())
    M.compatibility(i,ctx,snapshot())
    local s=S.outgoing(ctx.config,snapshot())
    if s then
        local v=S.view(S.decode(S.encode(s)))
        local color_name=M.color_name(s)
        if i.ColorButton then i.ColorButton('Outgoing style colors',v.color)if i.SameLine then i.SameLine()end end
        text(i,v.color,'Will share: '..v.title..' | '..color_name)
    else i.TextWrapped('Will share: plain invitation (no compatible earned style selected).')end
    if #unsupported>0 and i.CollapsingHeader and i.CollapsingHeader('Not yet supported in invitations ('..#unsupported..')')then
        for _,label in ipairs(unsupported)do
            if i.BeginDisabled then i.BeginDisabled()end
            i.TextWrapped(label)
            if i.EndDisabled and i.BeginDisabled then i.EndDisabled()end
            require('ui_help').tip(i,'Not yet supported in invitations')
        end
    end
end
return M
