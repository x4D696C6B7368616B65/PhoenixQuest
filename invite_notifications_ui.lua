local N=require('invite_notifications');local Share=require('quest_share')
local Style=require('share_style_ui');local Theme=require('theme')
local M={}
local function text(i,color,s)i.PushStyleColor(0,color);i.TextWrapped(s);i.PopStyleColor()end
local function heading(i,label,visible,id)
    local right=type(i.GetCursorPosX)=='function' and i.GetCursorPosX()+Theme.available_width(i,360)-20
    text(i,Theme.colors.muted,label);i.SameLine()
    if right and type(i.SetCursorPosX)=='function'then i.SetCursorPosX(right)end
    if (i.SmallButton or i.Button)('x##'..id)then visible[1]=false end
end
local function open(ctx,group)
    if group then N.hide(ctx.config,group.id)end
    if ctx.open_notifications then ctx.open_notifications(group)end
end
function M.settings(i,ctx)
    local p=N.ensure(ctx.config)
    if i.CollapsingHeader and not i.CollapsingHeader('Notification popups##invite_popups')then return end
    if i.Checkbox('Show invitation popups',p.popups)then if not p.popups[1]then N.hide(ctx.config)end;ctx.save()end
    if i.SliderInt and i.SliderInt('Popup seconds##invite_popups',p.seconds,3,60)then ctx.save()end
    if i.Checkbox('Show floating inbox marker',p.marker)then ctx.save()end
    i.TextWrapped('Default: 7 seconds. Full Ember Strings alerts stay for both plays. Hover pauses the timer. Later, closing or timing out keeps the invitation in Notifications until accepted or dismissed.')
end
function M.draw(i,ctx)
    local now=type(i.GetTime)=='function' and i.GetTime() or os.time()
    local group,clock,queued=N.current(ctx.config,now,type(i.GetTime)=='function' and i.GetTime or os.time)
    local total,unread=N.counts(ctx.config)
    local p=N.ensure(ctx.config)
    if not group and (total==0 or not p.marker[1] or ctx.notifications_open)then return end
    local scope=Theme.push(i,ctx.config)
    i.PushStyleVar(2,{18,14});i.PushStyleVar(3,14);i.PushStyleVar(4,group and 0 or 1)
    i.PushStyleVar(12,6);i.PushStyleVar(14,{8,7})
    i.SetNextWindowSize({group and 360 or 230,0})
    if i.SetNextWindowPos then i.SetNextWindowPos({32,80},4)end
    i.SetNextWindowBgAlpha(.96)
    local visible={true};local hovered=false
    -- Independent of MogJournal input settings. Content-sized and movable.
    local flags=1+2+32+64+4096+8192
    local title=group and 'PhoenixQuest invitation###pq_invite_popup' or 'PhoenixQuest inbox###pq_invite_marker'
    if i.Begin(title,visible,flags)then
        if group then
            local r=group.records[1];local target=Share.targets.get(r.key)
            local card=Style.begin_card(i,ctx.config,r.style,{window=true,width=360})
            heading(i,target.kind:upper()..' INVITATION'..(r.local_test and ' | TEST' or ''),visible,'pq_invite_close')
            Style.heading(i,ctx.config,r.style,target.title,true)
            text(i,Theme.colors.text,'From '..r.sender..(#group.records>1 and (' + '..(#group.records-1)..' others') or ''))
            Style.identity(i,ctx.config,r.style)
            i.Spacing();i.Separator();i.Spacing()
            local anchor=r.anchor and Share.targets.anchor(r.key,r.anchor)
            if anchor then text(i,Theme.colors.muted,'Step '..anchor.index..' | '..anchor.title);i.Spacing()end
            local styled=Style.buttons(i,ctx.config,r.style)
            if i.Button('Review##pq_invite_popup')then open(ctx,group)end
            i.SameLine()
            if i.Button('Dismiss##pq_invite_popup')then if N.dismiss(ctx.config,group)then ctx.save()end end
            i.SameLine()
            if i.Button('Later##pq_invite_popup')then N.hide(ctx.config,group.id)end
            if styled then i.PopStyleColor(3)end
            hovered=type(i.IsWindowHovered)=='function' and i.IsWindowHovered() or false
            if hovered and type(i.IsMouseClicked)=='function' and i.IsMouseClicked(0)then require('invite_sound').cancel(ctx.config,group.id)end
            text(i,Theme.colors.muted,(hovered and 'Paused' or (math.max(0,math.ceil(clock.remaining))..'s'))
                ..(queued>0 and (' | '..queued..' queued') or '')..' | Saved in inbox')
            Style.end_card(i,card)
        else
            heading(i,'NOTIFICATIONS',visible,'pq_invite_marker_close')
            if i.Button((unread>0 and ('[!] '..unread..' new | ') or '')..total..' pending##pq_invite_marker')then open(ctx)end
        end
    end
    i.End();i.PopStyleVar(5);Theme.pop(i,scope)
    if group then
        if not visible[1]then N.hide(ctx.config,group.id)else N.tick(ctx.config,type(i.GetTime)=='function' and i.GetTime() or os.time(),hovered)end
    elseif not visible[1]then p.marker[1]=false;ctx.save()end
    return group~=nil
end
return M
