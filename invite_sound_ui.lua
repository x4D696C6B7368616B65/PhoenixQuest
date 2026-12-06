local Audio=require('invite_sound');local Theme=require('theme')
local M={name={''}}
local function text(i,s)i.PushStyleColor(0,Theme.colors.muted);i.TextWrapped(s);i.PopStyleColor()end
local menu='Mute\0'..table.concat(Audio.names,'\0')..'\0\0'
local tones=table.concat(Audio.names,'\0')..'\0'..table.concat(Audio.hidden_names,'\0')..'\0\0'
local function play(i,c,id,card_id)
    local _,message=Audio.play(c,id,os.time());M.notice=message;M.card_id=card_id
end
function M.reset()Audio.stop();M.name={''};M.notice=nil;M.card_id=nil;Audio.last=nil end
local function volume(i,ctx,suffix)
    local selected={Audio.ensure(ctx.config).volume[1]}
    i.TextWrapped('Notification volume (your device)')
    if i.SliderInt and i.SliderInt('##invite_volume_'..suffix,selected,0,100,'%d%%')then
        Audio.set_volume(ctx.config,selected[1]);ctx.save()
    end
    if i.Button('Stop sound##invite_stop_'..suffix)then local _,message=Audio.stop();M.notice=message;M.card_id=nil end
end
function M.settings(i,ctx)
    if i.CollapsingHeader and not i.CollapsingHeader('Invitation sounds##share_audio')then return end
    local a=Audio.ensure(ctx.config)
    if i.Checkbox('Mute invitation sounds',a.muted)then if a.muted[1]then Audio.stop()end;ctx.save()end
    volume(i,ctx,'settings')
    text(i,'0% silences previews too. Adjusting volume stops the current clip; the next play uses the new level. Game music: Main menu > Config > Gameplay.')
    for _,kind in ipairs({'quest','mission','recipe'})do
        i.TextWrapped(kind:sub(1,1):upper()..kind:sub(2)..' sound')
        if i.Combo and i.Combo('##invite_audio_'..kind,a.types[kind],menu)then if a.types[kind][1]==0 then Audio.guard(ctx.config)end;ctx.save()end
        if a.types[kind][1]>0 and i.Button('Preview '..kind..' sound##invite_audio')then play(i,ctx.config,a.types[kind][1])end
    end
    text(i,'Mute applies to every sender. Audible invitations may carry a sender-selected tone. Previews play locally; incoming sounds have a three-second cooldown.')
    if M.notice and not M.card_id then text(i,M.notice)end
end
function M.sender(i,ctx)
    if not Audio.private_test_allowed(ctx.config,ctx)then return end
    local a=Audio.ensure(ctx.config)
    if i.Checkbox('Send my invitation tone',a.send_tone)then ctx.save()end
    if not a.send_tone[1]then return end
    local selected={a.tone[1]-1}
    if i.Combo and i.Combo('##sender_invite_tone',selected,tones)then a.tone[1]=selected[1]+1;ctx.save()end
    if i.Button('Preview outgoing tone##invite_audio_sender')then play(i,ctx.config,a.tone[1])end
    require('ui_help').tip(i,'Preview uses your notification volume. The recipient controls their own volume and mute.')
    if i.Button('Stop sound##invite_stop_sender')then local _,message=Audio.stop();M.notice=message;M.card_id=nil end
    require('audio_sequence_test').controls(i,ctx)
    if a.tone[1]==8 then text(i,'Custom clip: phoenixquest/assets/audio/ui_08.wav (legacy sounds/custom_invite.wav also works). Both clients need the same 8- or 16-bit mono/stereo PCM WAV (up to 8 seconds). Missing clips use Cinder oath. The tell carries a sound ID, never audio files.')end
    if a.tone[1]==10 then text(i,'Ember Strings: this build includes the full 41.5-second recording. Preview plays it once. Incoming alerts play it twice unless stopped early. Older installs without the full recording play the short cue.')end
    if M.notice and not M.card_id then text(i,M.notice)end
end
function M.controls(i,ctx)
    if i.CollapsingHeader and not i.CollapsingHeader('Mute or block inviters##share_senders')then return end
    local Share=require('quest_share');local p=Share.ensure(ctx.config);local a=Audio.ensure(ctx.config)
    text(i,'Mute keeps invitations visible. Block removes this sender\'s pending invitations and stops new ones. Accepted journal entries stay.')
    if i.InputText then i.TextWrapped('Character name');i.InputText('##invite_sender_name',M.name,16)end
    for _,action in ipairs({'Mute','Block'})do
        if i.Button(action..' sender##share_sender_add')then
            local fn=action=='Mute' and Audio.set_sender_muted or Share.set_sender_blocked
            if fn(ctx.config,M.name[1],true)then ctx.save();M.notice=action=='Mute' and 'Sender sounds muted.' or 'Sender invitations blocked.'
            else M.notice='Enter a character name (3-15 letters) after your character loads.'end
            M.card_id=nil
        end
    end
    local names,seen={},{}
    for _,list in ipairs({a.muted_senders,p.blocked_senders})do for name,on in pairs(list)do
        if on==true and type(name)=='string' and #name>=3 and #name<=15 and name:match('^[a-z]+$') and not seen[name]then
            names[#names+1]=name;seen[name]=true
        end
    end end;table.sort(names)
    for _,name in ipairs(names)do
        local label=name:sub(1,1):upper()..name:sub(2)
        i.TextWrapped(label..(p.blocked_senders[name] and ' | Blocked' or ' | Muted'))
        if a.muted_senders[name] and i.Button('Unmute '..label..'##share_sender_mute')then Audio.set_sender_muted(ctx.config,name,false);ctx.save()end
        if p.blocked_senders[name] and i.Button('Unblock '..label..'##share_sender_block')then Share.set_sender_blocked(ctx.config,name,false);ctx.save()end
    end
    if #names==0 then text(i,'No muted or blocked senders.')end
    if M.notice and not M.card_id then text(i,M.notice)end
end
function M.card(i,ctx,r)
    if not r.local_test then
        if i.CollapsingHeader and not i.CollapsingHeader('Sender controls##audio_'..r.id)then return end
        if Audio.valid(r.sound) and Audio.can_test(ctx.config,r.sound,ctx)then text(i,'Invitation tone: '..Audio.label(r.sound))end
        local muted={Audio.sender_muted(ctx.config,r.sender)}
        if i.Checkbox('Mute '..r.sender..'##sound_mute_'..r.id,muted)then
            Audio.set_sender_muted(ctx.config,r.sender,muted[1]);ctx.save()
        end
        if i.Button('Block '..r.sender..'##sound_block_'..r.id)then
            require('quest_share').set_sender_blocked(ctx.config,r.sender,true);ctx.save()
        end
        text(i,'These controls apply to this sender across quests, missions and recipes.')
    elseif Audio.can_test(ctx.config,r.sound,ctx) and i.Button('Test received sound##invite_audio_'..r.id)then
        local _,message=Audio.test(ctx.config,r,os.time());M.notice=message;M.card_id=r.id
    end
    if (r.local_test or M.card_id==r.id) and M.notice then text(i,M.notice)end
end
return M
