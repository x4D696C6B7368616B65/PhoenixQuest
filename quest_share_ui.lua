local Share=require('quest_share')
local Steps=require('quest_steps')
local Theme=require('theme')
local Style=require('share_style')
local StyleUI=require('share_style_ui')
local Audio=require('invite_sound')
local AudioUI=require('invite_sound_ui')
local N=require('invite_notifications')
local M={recipient={''},senders={},notification_view={0},panel='received'}
function M.reset()M.panel='received';M.notification_view={0};M.recipient={''};M.senders={};M.key=nil;M.notice=nil;M.copy_key=nil;M.copy_notice=nil;M.review_id=nil;M.focus_group=nil;M.test_notice=nil;M.scroll_to_top=nil;Share.clear_test();AudioUI.reset()end
function M.open(key)M.panel='send';M.notification_view={0};M.key=Share.encode(key) and key or nil;M.notice=nil;M.scroll_to_top=true end
local function text(imgui,color,s)
    imgui.PushStyleColor(0,color);imgui.TextWrapped(s);imgui.PopStyleColor()
end
-- Conservative button widths keep the action row inside narrow composers.
function M.action_row(imgui)
    local function width(value)return type(value)=='number' and value or value and (value.x or value[1])end
    local available=imgui.GetContentRegionAvail and width(imgui.GetContentRegionAvail())
    local used=0
    return function(label,selected)
        local measured=imgui.CalcTextSize and width(imgui.CalcTextSize(label:match('^(.-)##') or label))
        local size=measured and measured+32
        if available and size and used>0 and used+12+size<=available and imgui.SameLine then
            imgui.SameLine();used=used+12+size
        else used=size or 0 end
        local caption,dimensions=label,nil
        if available and size and size>available and imgui.GetFontSize then
            local visible=label:match('^(.-)##') or label
            caption=require('task_menu_ui').wrap(imgui,visible,math.max(1,available-32))..'###'..label
            dimensions={math.max(1,available),0};used=available
        end
        if selected then imgui.PushStyleColor(0,Theme.colors.accent) end
        local hit=imgui.Button(caption,dimensions)
        if selected then imgui.PopStyleColor() end
        return hit
    end
end
function M.copy(imgui,value)
    if not value then return 'Enter a character name first.' end
    local ok,result=pcall(function()return imgui.SetClipboardText(value)end)
    return ok and result~=false and 'Copied to clipboard.' or 'Clipboard unavailable here. Open Share and choose Send private tell; no manual typing of the tag is needed.'
end
function M.actions(imgui,ctx,key,suffix,secondary)
    local target=Share.targets.get(key);if not target then return end
    local style=Share.outgoing_style(ctx.config)
    if Share.ensure(ctx.config).send_theme[1] and not style and Style.has_earned(ctx.config) then return end
    local payload=Share.encode(key,Share.anchor(ctx.config,ctx.state,key),style,Audio.outgoing(ctx.config));if not payload then return end
    suffix=suffix or 'steps_'
    if not secondary and ctx.share_quest and imgui.Button('Share '..target.kind..'##'..suffix..key) then ctx.share_quest(key) end
    if imgui.Button(secondary and ('Copy###copy_share_'..suffix..key) or ('Copy share message##'..suffix..key)) then M.copy_key=key;M.copy_notice=M.copy(imgui,payload)end
    if M.copy_key==key and M.copy_notice then text(imgui,Theme.colors.muted,M.copy_notice)end
    local enabled={Share.ensure(ctx.config).blocked[key]~=true}
    if secondary then imgui.TextWrapped('Receive invitations for this '..target.kind) end
    if imgui.Checkbox(secondary and ('Allow###share_allow_'..suffix..key) or ('Receive invitations for this '..target.kind..'##share_allow_'..suffix..key),enabled) then
        if Share.set_blocked(ctx.config,key,not enabled[1])then ctx.save()end
    end
end
local function preview(imgui,ctx,key)
    local r=Share.targets.get(key)
    if r.kind=='quest' then require('quest_steps_ui').preview(imgui,ctx,key);return end
    text(imgui,Theme.colors.accent,r.kind=='mission' and 'Mission preview' or 'Recipe preview')
    if r.kind=='mission' then
        local guide=require('mission_guides')[key]
        if not guide then imgui.TextWrapped('Walkthrough not mapped.');return end
        for i,step in ipairs(guide.steps or {})do
            imgui.TextWrapped(i..'. '..step.title..(step.route and (' | Route: '..step.route) or ''))
            if step.zone then text(imgui,Theme.colors.muted,step.zone)end
            imgui.TextWrapped(step.text)
        end
    else
        local recipe=require('recipes')[key]
        imgui.TextWrapped(recipe.craft..' '..recipe.cap..' | Yield: '..recipe.yield_count..' per normal synth')
        local ids={};for id in pairs(recipe.items)do ids[#ids+1]=tonumber(id)end;table.sort(ids)
        for _,id in ipairs(ids)do imgui.TextWrapped(recipe.items[tostring(id)]..' x '..(recipe.names[id] or tostring(id)))end
    end
end
-- Opening the inbox preserves an unsent composer; explicit review keeps its existing semantics.
function M.inbox() M.panel='received' end
function M.review(group)
    M.panel='received'
    if group then M.notification_view={0}end
    M.key=nil;M.review_id=group and group.records[1].id or nil;M.focus_group=group and group.id or nil
    if group then M.senders[group.id]=M.review_id end
end
function M.draw(imgui,ctx)
    M.notification_view=M.notification_view or {0}
    M.notification_view={0}
    M.panel=M.panel=='send' and 'send' or 'received'
    text(imgui,Theme.colors.accent,'Quest & recipe sharing')
    local nav=M.action_row(imgui)
    if nav('Send##share_panel',M.panel=='send') and M.panel~='send' then M.panel='send';M.notification_view[1]=0;M.scroll_to_top=true end
    if nav('Received##share_panel',M.panel=='received')then M.panel='received' end
    require('ui_help').tip(imgui,'Share quests, missions and recipes. Review pending invitations in Received.')
    if M.scroll_to_top then
        if imgui.SetScrollY then imgui.SetScrollY(0) end
        M.scroll_to_top=nil
    end
    local p=Share.ensure(ctx.config)
    local total,unread=N.counts(ctx.config)
    if M.panel=='received' then
        text(imgui,Theme.colors.muted,total..' pending | '..unread..' new')
        if unread>0 and M.action_row(imgui)('Mark all read##invite_notifications')then if N.read(ctx.config)then ctx.save()end end
    end
    if M.panel=='send' then
    text(imgui,Theme.colors.accent,'Send')
    if M.key then
        local target=Share.targets.get(M.key);local anchor=Share.anchor(ctx.config,ctx.state,M.key)
        text(imgui,Theme.colors.accent,'Share '..target.kind..': '..target.title)
        imgui.TextWrapped('Character name')
        imgui.InputText('##quest_share',M.recipient,16)
        local send_clicked=M.action_row(imgui)('Send private tell##quest_share')
        if M.notice then imgui.TextWrapped(M.notice)end
        imgui.Separator()
        text(imgui,Theme.colors.accent,'Invitation appearance & sound')
        if imgui.Checkbox('Send my rank, title & theme',p.send_theme)then ctx.save()end
        require('ui_help').tip(imgui,'Include your rank, title and colors. Turn off to send a plain invitation. Both players need compatible addon builds.')
        AudioUI.sender(imgui,ctx)
        if p.send_theme[1] and imgui.Combo then
            require('invitation_style_picker').draw(imgui,ctx,p)
        end
        local style,edition=Share.outgoing(ctx.config,M.recipient[1],M.key);local sound=Audio.outgoing(ctx.config)
        local payload=(not p.send_theme[1] or style or not Style.has_earned(ctx.config)) and Share.encode(M.key,anchor,style,sound,edition) or nil
        local card=StyleUI.begin_card(imgui,ctx.config,style)
        StyleUI.heading(imgui,ctx.config,style,'Invitation preview',card)
        StyleUI.identity(imgui,ctx.config,style)
        if style then text(imgui,Theme.colors.muted,'Your selected title and colors are captured when sent.')end
        StyleUI.end_card(imgui,card)
        if anchor then text(imgui,Theme.colors.accent,'Helper starts at your step '..anchor.index..': '..anchor.title)end
        if not payload then
            text(imgui,Theme.colors.muted,p.send_theme[1] and not style and 'Choose an earned title and color, or turn styling off.' or 'This invitation cannot fit. Choose a single title and color, or turn styling off.')
        end
        local command=payload and Share.command(M.recipient[1],M.key,anchor,style,sound,edition)
        if send_clicked then
            if ctx.send_quest then local _,message=ctx.send_quest(M.recipient[1],M.key);M.notice=message
            else M.notice=command and 'Use the copied /tell command in game.' or 'Enter a character name first.' end
        end
        local action=M.action_row(imgui)
        if action('Copy message##quest_share') then M.notice=M.copy(imgui,payload) end
        if action('Copy /tell command##quest_share') then M.notice=M.copy(imgui,command) end
        if action('Test invitation##quest_share')then
            local ok,message=Share.test_invitation(ctx.config,ctx.state,M.key,os.time(),M.recipient[1])
            M.notice=message;M.test_notice=ok and 'Local test only: no tell sent and no progress or XP changes.' or nil
            if ok then M.review_id=nil;M.panel='received' end
        end
        if M.action_row(imgui)('Close share composer')then M.key=nil;M.notice=nil end
    else text(imgui,Theme.colors.muted,'Open a quest, mission or recipe and choose Share. Received keeps pending invitations.')end
    return
    end
    -- Receive settings stay separate from the outgoing composer.
    if not imgui.CollapsingHeader or imgui.CollapsingHeader('Sharing options##share_options')then
    require('invite_notifications_ui').settings(imgui,ctx)
    if imgui.CollapsingHeader and imgui.CollapsingHeader('Item recommendations##recommendation_settings')then
        require('recommendation_notifications_ui').settings(imgui,ctx)
    end
    if not imgui.CollapsingHeader or imgui.CollapsingHeader('Local invitation tests##invite_tests')then
        text(imgui,Theme.colors.muted,'No tells, saved invitations or progress changes. Same-entry tests use the open composer entry, or Mean Machine.')
        for _,test in ipairs({{'Test 5 inviters (same entry)','same'},{'Test quest + mission + recipe','mixed'}})do
            if M.action_row(imgui)(test[1]..'##invite_tests')then
                local _,message=Share.test_multiple(ctx.config,ctx.state,test[2],M.key,os.time());M.test_notice=message
            end
        end
        if Share.test_record(ctx.config) and M.action_row(imgui)('Clear local tests##invite_tests')then Share.clear_test();M.test_notice=nil end
    end
    if not imgui.CollapsingHeader or imgui.CollapsingHeader('Invitation controls##share_settings')then
    if imgui.Checkbox('Receive private invitations and cards',p.enabled) then Share.prune(ctx.config);ctx.save()end
    for _,kind in ipairs(Share.targets.types)do
        if imgui.Checkbox('Receive '..kind..' invitations##share_type_'..kind,p.types[kind])then Share.prune(ctx.config);ctx.save()end
    end
    text(imgui,Theme.colors.muted,'All switches must allow an invite. Turning one off removes matching pending invites; accepted journal entries stay. Individual controls are on each entry and invitation.')
    local blocked={};for key,value in pairs(p.blocked)do if value==true and Share.targets.get(key)then blocked[#blocked+1]=key end end;table.sort(blocked)
    if #blocked>0 and (not imgui.CollapsingHeader or imgui.CollapsingHeader('Blocked invitations ('..#blocked..')##share_blocks'))then
        for _,key in ipairs(blocked)do
            local r=Share.targets.get(key);imgui.TextWrapped(r.kind..': '..r.title)
            if M.action_row(imgui)('Allow invitations again##share_unblock_'..key)then Share.set_blocked(ctx.config,key,false);ctx.save()end
        end
    end
    if imgui.Checkbox('Show sender themes',p.themes)then ctx.save()end
    if imgui.Checkbox('Invitation card border / glow',p.card_glow)then ctx.save()end
    end
    AudioUI.settings(imgui,ctx)
    AudioUI.controls(imgui,ctx)
    end
    imgui.Separator();text(imgui,Theme.colors.accent,'Received invitations')
    if M.test_notice then text(imgui,Theme.colors.muted,M.test_notice)end
    local pending=Share.groups(ctx.config)
    if #pending==0 then imgui.TextWrapped('No pending invitations.')end
    imgui.TextWrapped('Accept adds the entry to MogJournal. Your own quest track is used unless you explicitly help after journal-confirmed completion. Helper checklists are separate and can start at the shared step. Your own completion and steps stay unchanged.')
    for _,group in ipairs(pending)do
        if M.focus_group==group.id and imgui.SetScrollHereY then imgui.SetScrollHereY(0);M.focus_group=nil end
        local selected={0};local labels={}
        for index,record in ipairs(group.records)do
            if record.id==M.senders[group.id]then selected[1]=index-1 end
            local a=record.anchor and Share.targets.anchor(record.key,record.anchor)
            labels[index]=record.sender..(a and (' | Step '..a.index..(a.route and ' | '..a.route or '')) or '')
        end
        if #group.records>1 then
            text(imgui,Theme.colors.muted,#group.records..' invitations for this entry. Choose whose step and theme to review.')
            if imgui.Combo and imgui.Combo('Inviter##share_group_'..group.id,selected,table.concat(labels,'\0')..'\0\0')then
                M.senders[group.id]=group.records[selected[1]+1].id;M.review_id=nil
            end
        end
        local r=group.records[selected[1]+1]
        local target=Share.targets.get(r.key)
        if imgui.Spacing then imgui.Spacing()end
        local card=StyleUI.begin_card(imgui,ctx.config,r.style)
        StyleUI.heading(imgui,ctx.config,r.style,(r.local_test and 'LOCAL TEST | ' or '')..target.kind..': '..target.title,card)
        text(imgui,Theme.colors.muted,'From '..r.sender..' | '..os.date('%Y-%m-%d %H:%M',r.received_at))
        StyleUI.identity(imgui,ctx.config,r.style)
        AudioUI.card(imgui,ctx,r)
        local status=target.kind=='quest' and Steps.status(ctx.config,ctx.state,r.key)
            or target.kind=='mission' and require('missions').status(ctx.state,r.key) or {label='Recipe / ingredient plan'}
        imgui.TextWrapped('Your status: '..status.label)
        local anchor=r.anchor and Share.targets.anchor(r.key,r.anchor)
        if anchor then text(imgui,Theme.colors.accent,r.sender..' shared step '..anchor.index..': '..anchor.title..' (at send time)')end
        local can_help=target.kind=='quest' and require('quest_assist').can_help(ctx.config,ctx.state,r.key)
            or target.kind=='mission' and status.completed
        if can_help and not r.local_test then
            text(imgui,Theme.colors.helper,anchor and (target.kind=='quest' and 'Browse from this helper step. No steps are prechecked; your own progress stays unchanged.' or 'Help from this step; earlier helper steps are prechecked. Your own progress stays unchanged.') or 'No sender step supplied. Help starts with a fresh checklist.')
            local helper=target.kind=='quest' and require('quest_assist') or require('mission_assist')
            if helper.helping(ctx.config,r.key)then text(imgui,Theme.colors.muted,'Your existing helper checklist will be kept.')end
        end
        if not r.local_test and target.kind=='quest' and Steps.hidden(ctx.config,ctx.state,r.key) then imgui.TextWrapped('Accepting temporarily overrides individual and category hides for this quest.')end
        local styled=StyleUI.buttons(imgui,ctx.config,r.style)
        if M.action_row(imgui)('Review '..target.kind..'##share_'..r.id)then
            M.review_id=M.review_id~=r.id and r.id or nil
            if N.read(ctx.config,group.id)then ctx.save()end
        end
        if M.review_id==r.id then preview(imgui,ctx,r.key)end
        if r.local_test then
            if M.action_row(imgui)('Test accept (no progress)##share_'..r.id)then
                Share.dismiss_test(group.id);M.review_id=nil;M.notice=nil;M.test_notice='Test accepted. No progress, pins or XP changed.'
            end
            if M.action_row(imgui)('Dismiss test##share_'..r.id)then Share.dismiss_test(group.id);M.review_id=nil;M.notice=nil;M.test_notice=nil end
        else
        if M.action_row(imgui)((can_help and 'Accept & help' or 'Accept / pin '..target.kind)..'##share_'..r.id)then
            local ok,key,kind=Share.accept(ctx.config,r.id,ctx.state,can_help and 'help' or target.kind)
            if ok then
                M.review_id=nil;ctx.save()
                if kind=='quest' and ctx.open_quest then ctx.open_quest(key)
                elseif ctx.open_tracker_row then ctx.open_tracker_row({kind=kind=='recipe' and 'craft' or kind,key=key})end
            end
        end
        if M.action_row(imgui)((#group.records>1 and 'Dismiss all ('..#group.records..')' or 'Dismiss')..'##share_'..r.id)then
            if Share.dismiss_entry(ctx.config,r.key)then M.review_id=nil;ctx.save()end
        end
        if M.action_row(imgui)('Block invitations for this '..target.kind..'##share_block_'..r.id)then
            if Share.set_blocked(ctx.config,r.key,true)then M.review_id=nil;ctx.save()end
        end
        end
        if styled then imgui.PopStyleColor(3)end
        StyleUI.end_card(imgui,card)
    end
end
return M
