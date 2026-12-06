local N=require('recommendation_notifications');local Theme=require('theme');local P=require('preferences')
local M={}
local function text(i,color,s)i.PushStyleColor(0,color);i.TextWrapped(s);i.PopStyleColor()end
function M.settings(i,ctx)
    local p=N.ensure(ctx.config)
    if i.Checkbox('Quest recommendation popups',p.quest)then ctx.save()end
    if i.Checkbox('Recipe recommendation popups',p.recipe)then ctx.save()end
    if i.SliderInt then
        i.TextUnformatted('Duration')
        if i.SetNextItemWidth then i.SetNextItemWidth(-1)end
        if i.SliderInt('##recommendation_seconds',p.seconds,3,60)then ctx.save()end
        require('ui_help').tip(i,'Seconds to show each recommendation. Hover pauses dismissal.')
    end
    i.TextWrapped('Uses match your saved filters.')
    require('ui_help').tip(i,'Item uses follow your saved item-use, craft, skill and material filters. At most one batch every hour across both types, including after closing or timing out. Default: 7 seconds; hover pauses. More uses stay in Items.')
end
function M.draw(i,ctx,blocked)
    local now=os.time()
    local clock=type(i.GetTime)=='function' and i.GetTime() or now
    local current,changed=N.current(ctx,now,clock,blocked)
    if changed then ctx.save()end
    if not current then return false end
    local scope=Theme.push(i,ctx.config)
    i.PushStyleVar(2,{18,14});i.PushStyleVar(3,14);i.PushStyleVar(12,6);i.PushStyleVar(14,{8,7})
    i.SetNextWindowSize({360,0});if i.SetNextWindowPos then i.SetNextWindowPos({32,160},4)end
    i.SetNextWindowBgAlpha(.96)
    local visible={true};local hovered=false;local reviewed
    if i.Begin('PhoenixQuest item uses###pq_recommendations',visible,1+2+32+64+4096+8192)then
        text(i,Theme.colors.accent,'ITEM RECOMMENDATIONS')
        i.SameLine();if (i.SmallButton or i.Button)('x##pq_recommendations')then visible[1]=false end
        for n,row in ipairs(current.rows)do
            i.Spacing();i.Separator();i.Spacing()
            local have,why,label=N.describe(ctx,row)
            text(i,label=='RECIPE | SKILL-UP' and Theme.colors.accent or Theme.colors.muted,label)
            text(i,Theme.colors.text,row.definition.name)
            text(i,Theme.colors.accent,have);text(i,Theme.colors.muted,why)
            if i.Button('Review##recommend_'..row.key)then
                if ctx.open_recommendation then ctx.open_recommendation(row)end;reviewed=row.key
            end
            i.SameLine();if i.Button('Mute this use##recommend_'..row.key)then P.set(ctx.config,'uses',row.key,'mute');ctx.save()end
        end
        i.Spacing();i.Separator();i.Spacing()
        if i.Button('More uses##recommendations')then if ctx.open_recommendations then ctx.open_recommendations()end;visible[1]=false end
        i.SameLine();if i.Button('Later##recommendations')then visible[1]=false end
        i.SameLine();if i.Button('Options##recommendations')then if ctx.open_recommendation_settings then ctx.open_recommendation_settings()end;visible[1]=false end
        hovered=type(i.IsWindowHovered)=='function' and i.IsWindowHovered() or false
        local minutes=math.max(0,math.ceil((N.ensure(ctx.config).next_at-now)/60))
        local next_batch=minutes==0 and 'Next batch when eligible' or ('Next batch in %d min or later'):format(minutes)
        text(i,Theme.colors.muted,(hovered and 'Paused' or (math.max(0,math.ceil(current.remaining))..'s'))..' | '..next_batch)
    end
    i.End();i.PopStyleVar(4);Theme.pop(i,scope)
    if reviewed then N.dismiss(ctx.config,reviewed)end
    if not visible[1]then N.hide(ctx.config)else N.tick(ctx.config,clock,hovered)end
    return true
end
return M
