-- Versioned catalog references in ordinary private tells. No remote commands or progress.
local Catalog=require('catalog')
local D=require('detector')
local Q=require('quest_items')
local Packet=require('packet_event')
local Targets=require('share_targets')
local Style=require('share_style')
local Audio=require('invite_sound')
local M={limit=20,targets=Targets}
local function integer(v,lo,hi)return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
local function name(v)return type(v)=='string' and #v>=3 and #v<=15 and v:match('^[A-Za-z]+$')~=nil end
local function valid_key(key)
    if type(key)~='string' or #key>9 then return end
    local p,id=key:match('^(%d+):(%d+)$');p,id=tonumber(p),tonumber(id)
    if p and id and key==p..':'..id and D.valid(p,id) and Catalog[key] then return p,id end
end
function M.ensure(c)
    if type(c.quest_shares)~='table' then c.quest_shares={} end
    local p=c.quest_shares
    if type(p.enabled)~='table' or type(p.enabled[1])~='boolean' then p.enabled={true} end
    for _,key in ipairs({'themes','send_theme','card_glow'})do
        if type(p[key])~='table' or type(p[key][1])~='boolean'then p[key]={true}end
    end
    if not Style.selections[p.title] and not Style.codes[p.title]then p.title='auto';p.title_rank=nil end
    if not Style.codes[p.title] and p.title~='taxi'then p.title_rank=nil end
    if not Style.themes[p.palette] and not Style.codes[p.palette]then p.palette='auto';p.palette_rank=nil end
    if not Style.codes[p.palette] and p.palette~='rank' and p.palette~='taxi'then p.palette_rank=nil end
    if type(p.pending)~='table' then p.pending={} end
    if type(p.recent)~='table' then p.recent={} end
    if type(p.types)~='table' then p.types={} end
    for _,kind in ipairs(Targets.types)do
        if type(p.types[kind])~='table' or type(p.types[kind][1])~='boolean' then p.types[kind]={true} end
    end
    if type(p.blocked)~='table' then p.blocked={} end
    if type(p.blocked_senders)~='table'then p.blocked_senders={}end
    if type(p.recipes)~='table' then p.recipes={} end
    Audio.ensure(c)
    return p
end
function M.bind(c,owner)
    if not c.quest_shares or c.quest_shares.owner~=owner then Audio.stop();require('quest_assist').unbind(c)end
    local p=M.ensure(c)
    if M.local_test and (M.local_test.config~=c or M.local_test.owner~=owner)then M.local_test=nil end
    if type(owner)=='string' and owner~='' and p.owner~=owner then
        p.owner=owner;p.pending={};p.recent={};p.last_sent=nil;p.sessions={};p.mission_sessions={};p.recipes={};p.blocked_senders={}
    end
    Audio.ensure(c)
end
function M.clear_test()
    local had=M.local_test~=nil;M.local_test=nil;return had
end
function M.test_records(c)
    local t=M.local_test
    if t and t.config==c and t.owner==M.ensure(c).owner then return t.records or {t.record}end
    return {}
end
function M.dismiss_test(id)
    local t=M.local_test;if not t then return false end
    local records=t.records or {t.record};local changed=false
    for n=#records,1,-1 do
        local r=records[n]
        if (r.test_group or r.id)==id then table.remove(records,n);changed=true end
    end
    if #records==0 then M.local_test=nil else t.records=records;t.record=records[1]end
    return changed
end
function M.test_record(c)
    local t=M.local_test
    if t and t.config==c and t.owner==M.ensure(c).owner then return t.record end
end
function M.encode(key,anchor,style,sound,card)
    local r=Targets.get(key)
    if not r then return end
    local body=r.payload;local version=r.version
    if anchor~=nil then
        local a=Targets.anchor(key,anchor);if not a then return end
        body=body..':S:'..a.step..(a.route and (':P:'..a.route) or '');version=2
    end
    if style~=nil then
        local value=Style.encode(style);if not value then return end
        body=body..':V:'..value;version=3
    end
    if sound~=nil then
        if not Audio.valid(sound)then return end
        body=body..':A:'..sound;version=style and 4 or 5
    end
    if style and style.pair then version=sound and 7 or 6 end
    if card~=nil then return end -- Collectible attachments are no longer sent.
    local token='[[PhoenixQuest:'..version..':'..r.code..':'..body..']]'
    if #token<=128 then return token end
end
function M.outgoing_style(c,now)
    local p=M.ensure(c)
    if p.send_theme[1] and c.mog_rank and c.mog_rank.owner==p.owner then
        local earned=Style.snapshot(c,p.title,now,p.palette,p.title_rank,p.palette_rank)
        local style=Style.outgoing(c,earned)
        return style,earned and not style and 'legacy_unstyled' or nil
    end
end
function M.outgoing(c,recipient,key,now)
    local style,reason=M.outgoing_style(c,now)
    return style,nil,reason
end
function M.anchor(c,state,key)
    local r=Targets.get(key);if not r or r.kind=='recipe' then return end
    local step,route
    if r.kind=='quest' then step=require('quest_assist').view(c,state,key).next_step
    else
        local model=require('mission_assist').helping(c,key) and require('mission_assist') or require('mission_steps')
        local v=model.view(c,key)
        if v and not v.needs_route then step=v.next_step;route=v.record.route end
    end
    if step then return Targets.anchor(key,{step=step.id,route=route}) end
end
function M.decode(text)
    if type(text)~='string' or #text>128 then return end
    local version,code,body=text:match('^%[%[PhoenixQuest:(%d+):([QMR]):([%w:_-]+)%]%]$')
    if not body then return end
    if version=='9'then
        local inner,value,number=body:match('^([1-7]):(.-):C:([%d_]+)$')
        local card=require('legacy_invitation_metadata').decode(number);if not inner or not card then return end
        local key,anchor,style,sound=M.decode('[[PhoenixQuest:'..inner..':'..code..':'..value..']]')
        if key and style and M.encode(key,anchor,style,sound)=='[[PhoenixQuest:'..inner..':'..code..':'..value..']]' then return key,anchor,style,sound end
        return
    end
    local style,sound
    if version=='4' or version=='5' or version=='7'then
        local value;body,value=body:match('^(.-):A:(%d+)$');sound=tonumber(value)
        if not body or not Audio.valid(sound) or tostring(sound)~=value then return end
    end
    if version=='3' or version=='4' or version=='6' or version=='7' then
        local value;body,value=body:match('^(.-):V:([%d_]+)$')
        style=Style.decode(value);if not body or not style then return end
    end
    local payload,step,route=body:match('^(.-):S:([%w_-]+):P:([%w_-]+)$')
    if not payload then payload,step=body:match('^(.-):S:([%w_-]+)$') end
    payload=payload or body
    local key=code=='R' and ('craft:'..payload) or payload
    local anchor=step and Targets.anchor(key,{step=step,route=route})
    if step and not anchor then return end
    if key and M.encode(key,anchor,style,sound)==text then return key,anchor,style,sound end
end
-- Transient visual rehearsal: use the real encoder/decoder, never chat or saved inboxes.
function M.test_invitation(c,state,key,now,recipient)
    local p=M.ensure(c);local sender=type(p.owner)=='string' and p.owner:match(':(.+)$')
    if not name(sender) or not integer(now,0,4102444800)then return false,'Wait until your character is loaded.'end
    local target=Targets.get(key);if not target then return false,'Choose a quest, mission or recipe first.'end
    local outgoing,edition,reason=M.outgoing(c,recipient,key,now)
    if p.send_theme[1] and not outgoing and Style.has_earned(c) and reason~='legacy_unstyled' then return false,'Choose an available invitation title and colors, or turn styling off.'end
    local token=M.encode(key,M.anchor(c,state,key),outgoing,Audio.outgoing(c),edition)
    local decoded,anchor,style,sound,card=M.decode(token)
    if not decoded then return false,'Could not build the test invitation.'end
    local r={id='local-test:'..sender:lower()..':'..key,sender=sender,key=decoded,kind=target.kind,
        received_at=now,anchor=anchor,style=style,sound=sound,card=card,local_test=true}
    M.local_test={config=c,owner=p.owner,record=r}
    local N=require('invite_notifications');N.hide(c,r.id);N.enqueue(c,r)
    return true,'Local test popup queued. Also available in Notifications. No tell sent.'
end
function M.test_multiple(c,state,mode,key,now)
    key=mode=='mixed' and '88:25' or key or '88:25'
    local ok,message=M.test_invitation(c,state,key,now);if not ok then return ok,message end
    local first=M.test_record(c);local records={};local N=require('invite_notifications')
    N.hide(c,first.id)
    local keys=mode=='mixed' and {'88:25','windurst:5','craft:70531'} or {key,key,key,key,key}
    for n,k in ipairs(keys)do
        local token=M.encode(k,M.anchor(c,state,k),first.style,first.sound)
        local decoded,anchor,style,sound=M.decode(token)
        if not decoded then M.clear_test();return false,'Could not build test invitations.'end
        local sender=({'Amber','Beryl','Cinder','Dusk','Echo'})[n]
        records[n]={id='local-test:'..sender:lower()..':'..k,test_group='local-group:'..k,
            key=k,kind=Targets.get(k).kind,sender=sender,received_at=now,anchor=anchor,style=style,sound=sound,local_test=true}
    end
    M.local_test={config=c,owner=M.ensure(c).owner,record=records[1],records=records}
    for _,r in ipairs(records)do N.hide(c,r.test_group)end
    for _,r in ipairs(records)do N.enqueue(c,r)end
    return true,'Local tests queued. No tells sent; real invitations and progress are unchanged.'
end
function M.sender_blocked(c,sender)
    return name(sender) and M.ensure(c).blocked_senders[sender:lower()]==true or false
end
function M.allowed(c,key,sender)
    local p=M.ensure(c);local r=Targets.get(key)
    return r~=nil and p.enabled[1] and p.types[r.kind][1] and p.blocked[key]~=true and not M.sender_blocked(c,sender)
end
function M.prune(c)
    local p=M.ensure(c)
    for i=#p.pending,1,-1 do
        local r=p.pending[i]
        if type(r)~='table' or not M.allowed(c,r.key,r.sender) then table.remove(p.pending,i) end
    end
end
function M.set_blocked(c,key,value)
    if not Targets.get(key) or type(value)~='boolean' then return false end
    local p=M.ensure(c);if (p.blocked[key]==true)==value then return false end
    p.blocked[key]=value or nil;M.prune(c);Audio.guard(c);return true
end
function M.set_sender_blocked(c,sender,value)
    local p=M.ensure(c)
    if not name(sender) or type(value)~='boolean' or type(p.owner)~='string' or p.owner==''then return false end
    p.blocked_senders[sender:lower()]=value or nil;p.wall_block_revision=(p.wall_block_revision or 0)+1;M.prune(c);Audio.guard(c);return true
end
function M.recipe_visible(c,key)
    local p=M.ensure(c);local r=p.recipes[key]
    return type(r)=='table' and r.active==true and c.recipe_pins~=nil and c.recipe_pins[key]==true
end
function M.end_recipe(c,key)
    local r=M.ensure(c).recipes[key];if type(r)~='table' or not r.active then return false end
    r.active=false;return true
end
function M.command(recipient,key,anchor,style,sound,card)
    local payload=M.encode(key,anchor,style,sound,card)
    if not name(recipient) then return nil,'Enter a character name (3-15 letters).' end
    if not payload then return nil,'Choose a quest, mission or recipe from this version\'s catalog.' end
    recipient=recipient:sub(1,1):upper()..recipient:sub(2):lower()
    return '/tell '..recipient..' '..payload
end
function M.send(core,c,ctx,recipient,key,now,anchor,state)
    local style,card,reason=M.outgoing(c,recipient,key,now)
    if M.ensure(c).send_theme[1] and not style and Style.has_earned(c) and reason~='legacy_unstyled' then return false,'Choose an available invitation title and colors, or turn styling off.'end
    local sound=Audio.outgoing(c)
    local command,err=M.command(recipient,key,anchor,style,sound,card);if not command then return false,err end
    local p=M.ensure(c)
    if not ctx or type(ctx.owner)~='string' or ctx.owner~=p.owner or not integer(now,0,4102444800) then return false,'Wait until your character is loaded.' end
    local own=ctx.owner:match(':(.+)$')
    if own and own:lower()==recipient:lower() then return false,'Choose another character. Use Test invitation in the share composer for a local preview.' end
    if p.last_sent and now-p.last_sent<3 then return false,'Wait three seconds between shares.' end
    local ok,result=pcall(function()return core:GetChatManager():QueueCommand(1,command)end)
    if not ok or result==false then return false,'Could not queue the tell. Use the displayed /tell command.' end
    p.last_sent=now
    local current_style=style and (style.title==23 or style.theme==23 or style.pair and (style.pair.lead==23 or style.pair.echo==23))
    local newest=style and math.max(style.title,style.theme,style.pair and style.pair.lead or 0,style.pair and style.pair.echo or 0) or 0
    local version=newest>=42 and '0.44.57' or newest>=41 and '0.44.54' or newest>=31 and '0.44.53' or newest>=24 and '0.44.52' or current_style and '0.44.48' or sound==10 and '0.44.47' or sound==9 and '0.44.46' or (style and style.pair or sound and sound>=6) and '0.44.45' or sound==5 and '0.44.31' or sound and '0.44.27' or style and '0.44.21' or Targets.get(key).kind=='quest' and not anchor and '0.44.9' or '0.44.14'
    if Style.requires_update(style)then return true,'Private tell queued with exact new titles. Recipients need the legendary-title update; this sender setting does not verify their version. Delivery is not confirmed.'end
    if newest>48 then return true,'Private tell queued. Both players need this activity-title update; delivery is not confirmed.'end
    return true,('Private tell queued. The recipient needs PhoenixQuest v'..version..' or later; delivery is not confirmed.')
end
-- Phoenix 0x017: kind at 4, 15-byte sender at 8, message at 23 (zero-based).
function M.parse(e)
    e=Packet.read(e)
    if not e or e.id~=0x017 or e.injected or e.blocked then return end
    local s=e.data
    if type(s)~='string' or #s<28 or #s>176 or #s%4~=0 or (e.size and e.size~=#s) or (e.data_modified and e.data_modified~=s) then return end
    local h=s:byte(1)+s:byte(2)*256
    if h%512~=0x017 or math.floor(h/512)*4~=#s or s:byte(5)~=3 or s:byte(6)>1 then return end
    local raw=s:sub(9,23);local sender=raw:match('^([A-Za-z]+)%z*$')
    if not name(sender) then return end
    local payload=s:sub(24):match('^([^%z]+)%z*$')
    local key,anchor,style,sound,card=M.decode(payload);if not key then return end
    return {sender=sender,key=key,kind=Targets.get(key).kind,anchor=anchor,style=style,sound=sound,card=card}
end
function M.ingest(c,e,ctx,now)
    local p=M.ensure(c)
    if not p.enabled[1] or not ctx or type(ctx.owner)~='string' or ctx.owner~=p.owner or not integer(now,0,4102444800) then return false end
    local r=M.parse(e);if not r or not M.allowed(c,r.key,r.sender) then return false end
    local own=ctx.owner:match(':(.+)$')
    if own and own:lower()==r.sender:lower() then return false end
    local id=r.sender:lower()..':'..r.key;local count=0
    for _,old in ipairs(p.pending)do if old.id==id then return false end end
    for _,old in ipairs(p.recent)do
        if old.id==id and now-old.at<86400 then return false end
        if now-old.at<60 then count=count+1 end
    end
    if count>=5 or #p.pending>=M.limit then return false end
    r.id=id;r.received_at=now;p.pending[#p.pending+1]=r
    p.recent[#p.recent+1]={id=id,at=now}
    while #p.recent>100 do table.remove(p.recent,1)end
    return true,r
end
function M.pending(c)
    local p=M.ensure(c);local rows={}
    if type(p.owner)~='string' or p.owner=='' then return rows end
    for _,r in ipairs(p.pending)do
        if type(r)=='table' and name(r.sender) and M.allowed(c,r.key,r.sender) and (r.anchor==nil or Targets.anchor(r.key,r.anchor)) and r.id==r.sender:lower()..':'..r.key and integer(r.received_at,0,4102444800) then rows[#rows+1]=r end
    end
    return rows
end
function M.inbox(c)
    local rows=M.pending(c);local tests=M.test_records(c)
    for n=#tests,1,-1 do table.insert(rows,1,tests[n])end
    return rows
end
function M.groups(c)
    local rows,by_key={},{}
    for _,r in ipairs(M.inbox(c))do
        local key=r.local_test and (r.test_group or r.id) or r.key;local group=by_key[key]
        if not group then group={id=key,key=r.key,records={}};by_key[key]=group;rows[#rows+1]=group end
        group.records[#group.records+1]=r
    end
    return rows
end
function M.dismiss(c,id)
    local p=M.ensure(c)
    for i,r in ipairs(p.pending)do if r.id==id then Audio.cancel(c,r.key);Audio.clear_pending(c,r.key);table.remove(p.pending,i);return true end end
    return false
end
function M.dismiss_entry(c,key)
    Audio.cancel(c,key);Audio.clear_pending(c,key)
    local p=M.ensure(c);local changed=false
    for index=#p.pending,1,-1 do
        if p.pending[index].key==key then table.remove(p.pending,index);changed=true end
    end
    return changed
end
function M.accept(c,id,state,mode)
    for _,r in ipairs(M.pending(c))do if r.id==id then
        local target=Targets.get(r.key)
        if target.kind=='recipe' then
            c.recipe_pins=type(c.recipe_pins)=='table' and c.recipe_pins or {}
            c.recipe_pins[r.key]=true
            local recipes=M.ensure(c).recipes
            if type(recipes[r.key])~='table' or not recipes[r.key].active then recipes[r.key]={active=true,sender=r.sender}end
            local tracker=require('tracker').ensure(c)
            tracker.crafts_collapsed[1]=false;tracker.focus='recipe:'..r.key
        elseif target.kind=='mission' then
            if not require('mission_assist').start(c,state,r.key,mode or 'mission',r.sender,r.anchor) then return false end
            require('missions').set_pinned(c,state,r.key,true)
            require('tracker').ensure(c).focus='mission:'..r.key
        else
        if not require('quest_assist').start(c,state,r.key,mode or 'quest',r.sender,r.anchor,r.id) then return false end
        local p,q=valid_key(r.key);c.goals=c.goals or {}
        -- Visibility temporarily overrides hides; original preferences and progress stay saved.
        if not c.goals[r.key] then
            c.goals[r.key]=Q.goal(r.key) or {port=p,id=q,label=Catalog[r.key],requirements={}}
        end
        end
        M.dismiss_entry(c,r.key);return true,r.key,target.kind
    end end
    return false
end
function M.row(c)
    local pending=M.pending(c);local test=M.test_record(c);if #pending==0 and not test then return end
    local last=test or pending[#pending]
    return {id='quest-share-inbox',kind='quest_share',title=test and 'Test invitation' or 'Shared invitations ('..#M.groups(c)..')',
        objective=last.sender..': '..Targets.get(last.key).title,progress=test and 'LOCAL TEST | Open Notifications' or 'Open Notifications: /pq notifications',
        sender_style=Style.validate(last.style),automatic=true,auto_order=-1}
end
return M
