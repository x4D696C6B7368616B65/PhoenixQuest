local M={names={'Soft chime','Crystal call','Phoenix rise','Abyss bell'},hidden_name='Cinder oath',hidden_names={'Cinder oath','Void fracture','Eclipse toll','Custom clip','100 Years','Ember Strings'},cooldown=3}
local PCM=require('audio_pcm')
local function int(v,lo,hi)return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
local function name(v)return type(v)=='string' and #v>=3 and #v<=15 and v:match('^[A-Za-z]+$')~=nil end
function M.valid(id)return int(id,1,#M.names+#M.hidden_names)end
function M.label(id)return M.valid(id) and (M.names[id] or M.hidden_names[id-#M.names]) or 'Unknown tone'end
function M.can_send(c)
    local p=c.mog_rank;local shares=c.quest_shares
    return type(p)=='table' and p.author==true and type(shares)=='table' and p.owner==shares.owner and require('mog_rank').author(c)
end
-- Local tests require a fresh live character, not merely saved author settings.
function M.private_test_allowed(c,ctx)
    ctx=ctx or M.context
    if type(ctx)~='table' or ctx.config~=c or type(ctx.card_demo_context)~='function' or not M.can_send(c)then return false end
    local ok,v=pcall(ctx.card_demo_context)
    local owner=c.quest_shares and c.quest_shares.owner
    return ok and type(owner)=='string' and owner:match('^%d+:[A-Za-z]+$')~=nil
        and type(v)=='table' and v.owner==owner and int(v.zone,1,65535) and M.can_send(c)
end
function M.can_test(c,id,ctx)return id~=9 or M.private_test_allowed(c,ctx)end
function M.ensure(c)
    if type(c.quest_shares)~='table'then c.quest_shares={}end
    local shares=c.quest_shares
    if type(shares.audio)~='table'then shares.audio={}end
    local a=shares.audio
    if type(a.send_tone)~='table' or type(a.send_tone[1])~='boolean'then
        a.send_tone={not (type(a.request)=='table' and a.request[1]==false)}
    end
    if type(a.tone)~='table' or not M.valid(a.tone[1])then a.tone={type(a.sound)=='table' and M.valid(a.sound[1]) and a.sound[1] or 3}end
    a.allow_overrides=nil;a.stop_overrides=nil;a.trusted=nil;a.request=nil;a.sound=nil;a.policy=4
    if type(a.muted)~='table' or type(a.muted[1])~='boolean'then a.muted={false}end
    if type(a.volume)~='table' or not PCM.valid_volume(a.volume[1])then a.volume={PCM.default_volume}end
    if type(a.muted_senders)~='table'then a.muted_senders={}end
    if type(a.types)~='table'then a.types={}end
    for _,key in ipairs({'quest','mission','recipe'})do
        if type(a.types[key])~='table' or not int(a.types[key][1],0,#M.names)then a.types[key]={key=='mission' and 2 or 1}end
    end
    if a.owner~=shares.owner then
        if M.active and M.active.config==c then M.stop()end;a.owner=shares.owner;a.muted_senders={};a.send_tone={true};a.tone={3}
    end
    return a
end
function M.stop()
    local native=package.loaded.invite_sound_player
    if native and native.stop then
        local ok,stopped=pcall(native.stop)
        if not ok or not stopped then return false,'Could not stop the current sound.'end
    end
    M.active=nil
    return true,'Notification sound stopped.'
end
function M.set_volume(c,value)
    if not PCM.valid_volume(value)then return false,'Use /pq volume 0-100.'end
    M.ensure(c).volume[1]=value;M.stop()
    return true,'Notification volume: '..value..'%.'
end
function M.outgoing(c)
    if not M.can_send(c)then return end
    local a=M.ensure(c);return a.send_tone[1] and a.tone[1] or nil
end
function M.set_sender_muted(c,sender,value)
    local a=M.ensure(c)
    if not name(sender) or type(value)~='boolean' or type(a.owner)~='string' or a.owner==''then return false end
    a.muted_senders[sender:lower()]=value or nil
    if value and M.active and M.active.config==c and M.active.sender:lower()==sender:lower()then M.stop()end
    return true
end
function M.sender_muted(c,sender)
    return name(sender) and M.ensure(c).muted_senders[sender:lower()]==true or false
end
function M.choice(c,r)
    if type(r)~='table' then return 0,'Invalid invitation.'end
    local a=M.ensure(c);local selected=a.types[r.kind]
    if not selected then return 0,'Invalid invitation type.'end
    if require('quest_share').sender_blocked(c,r.sender)then return 0,'Sender invitations blocked.'end
    if M.sender_muted(c,r.sender)then return 0,'Sender invitation sounds muted.'end
    if a.muted[1] or selected[1]==0 then return 0,'Invitation sound muted.'end
    if M.valid(r.sound)then return r.sound,'Sender\'s invitation tone.'end
    return selected[1],'Your '..r.kind..' invitation sound.'
end
function M.play(c,id,now,repeat_once,incoming,short_only)
    if not M.valid(id) or not int(now,0,4102444800)then return false,'Choose an invitation sound.'end
    local private_test=not incoming and (id==9 or (id==10 and short_only~=true))
    if private_test and not M.private_test_allowed(c)then
        if id==9 then return false,'This local recording test is private.'end
        short_only=true;private_test=false -- Ordinary Ember previews remain the short public cue.
    end
    local audio=M.ensure(c);local volume=audio.volume[1]
    if private_test and audio.muted[1]then return false,'Local recording tests are muted.'end
    if volume==0 then M.stop();return false,'Notification volume is 0%.'end
    M.guard(c)
    if incoming and M.active then return false,'A notification sound is already playing.'end
    local owner=c.quest_shares and c.quest_shares.owner
    local last=M.last
    if last and last.config==c and last.owner==owner and now>=last.at and now-last.at<M.cooldown then return false,'Wait three seconds between sounds.'end
    if not incoming and not M.cancel()then return false,'Could not stop the previous notification sound.'end
    M.last={config=c,owner=owner,at=now}
    local ok,result,message,details=pcall(M.player or require('invite_sound_player').play,id,volume,repeat_once,short_only)
    if not ok then return false,'Invitation audio could not play; the invitation is still available.'end
    if result==true and private_test then
        M.active={kind='private_audio_preview',config=c,owner=owner,sender='',volume=volume,
            expires=os.time()+math.ceil(details and details.duration or 8)+1}
        if not M.private_test_allowed(c)then M.stop();return false,'Local test permission changed.'end
    end
    return result==true,message or (result and 'Played invitation sound.' or 'Invitation audio could not play.'),details
end
-- Pending intent is session-only. Saved invitation records can never resurrect audio.
function M.queue_audio(c,r)
    local owner=c.quest_shares and c.quest_shares.owner
    local p=M.pending_audio
    if not p or p.config~=c or p.owner~=owner then p={config=c,owner=owner,records={}};M.pending_audio=p end
    p.records[r]=true
end
function M.queued(c,r)
    local p=M.pending_audio
    return p and p.config==c and c.quest_shares and p.owner==c.quest_shares.owner and p.records[r]==true or false
end
function M.clear_pending(c,id)
    local p=M.pending_audio
    if not p or (c and p.config~=c)then return end
    if not id then M.pending_audio=nil;return end
    for r in pairs(p.records)do if r.key==id then p.records[r]=nil end end
end
function M.notify(c,r,now)
    local Share=require('quest_share')
    if not r or r.local_test or not Share.allowed(c,r.key,r.sender)then return false,'Invitation not eligible for sound.'end
    for _,old in ipairs(Share.pending(c))do
        if old.key==r.key and old.sounded then return false,'Invitation already announced.'end
    end
    local id,reason=M.choice(c,r);if id==0 then return false,reason end
    if id==10 and require('invite_notifications').ensure(c).popups[1]then M.queue_audio(c,r);return true,'Ember Strings audio queued with notification.'end
    local played,message,details=M.play(c,id,now,id==10,true);if played then
        r.sounded=true
        if id==10 then M.active={config=c,owner=c.quest_shares.owner,id=r.key,sender=r.sender,record=r,popup=false,expires=os.time()+math.ceil(details and details.duration or 8)+1}end
    end
    return played,message
end
-- Only the visible alert owns repeat playback. There is never a replay timer.
function M.cancel(c,id)
    local a=M.active
    if a and (not c or a.config==c) and (not id or a.id==id)then return M.stop()end
    return true
end
function M.guard(c)
    local a=M.active;if not a then return end
    if a.kind=='private_audio_preview' then
        if a.config~=c or not c.quest_shares or a.owner~=c.quest_shares.owner or not M.private_test_allowed(c)
            or M.ensure(c).muted[1] or M.ensure(c).volume[1]~=a.volume or os.time()>=a.expires then M.stop()end
        return
    end
    if a.kind=='remote_round_audio' or a.kind=='card_turn' or a.kind=='card_turn_preview' then M.stop();return end
    if a.kind=='audio_sequence_test' then require('audio_sequence_test').guard(c);return end
    if a.expires and os.time()>=a.expires then M.stop();return end
    if a.config~=c or not c.quest_shares or a.owner~=c.quest_shares.owner then M.stop();return end
    local id=M.choice(c,a.record)
    if id~=10 or not require('quest_share').allowed(c,a.record.key,a.sender) or M.ensure(c).volume[1]==0
        or (a.popup and not require('invite_notifications').ensure(c).popups[1])then M.stop()end
end
function M.start_alert(c,group)
    M.guard(c)
    for _,r in ipairs(group.records)do
        if M.queued(c,r)then
            M.clear_pending(c,r.key)
            local id=M.choice(c,r)
            if id~=10 or not require('quest_share').allowed(c,r.key,r.sender)then return end
            local played,_,details=M.play(c,10,os.time(),true,true)
            if played then
                r.sounded=true
                M.active={config=c,owner=c.quest_shares.owner,id=group.id,sender=r.sender,record=r,popup=true,expires=os.time()+math.ceil(details and details.duration or 8)+1}
                return details and details.duration
            end
            return
        end
    end
end
function M.test(c,r,now)
    local id,reason=M.choice(c,r);if id==0 then return false,reason end
    return M.play(c,id,now)
end
return M
