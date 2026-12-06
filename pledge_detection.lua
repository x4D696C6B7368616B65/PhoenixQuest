-- An Undying Pledge: exact later NPC scenes prove only their prior checkpoint.
-- Phoenix public ed41f351f63b24e015059c5a58f1c29eb3f198ac. No scene finishes,
-- battle inference, numeric KI decoding, reward claims, XP or repeat backfill.
local Packet=require('packet_event')
local Detection=require('step_detection')
local Journal=require('detector')
local M={rules={},npc=17809515,zone_id=252,port=120,quest=149}
local function add(id,event,step,reason,key,quest)
 local r={id=id,key=key or '120:149',steps=type(step)=='table' and step or {step},reason=reason,no_xp=true,event=event,quest=quest}
 assert(Detection.register(r),'Invalid/duplicate Pledge checkpoint rule')
 M.rules[id]=r;return r
end
M.events={
 [229]=add('pledge-exit-scene-confirmed',229,'exit_scene','Stray Cloud’s exact later reminder confirms the earlier Norg exit scene finished. It does not prove a battle or blade pickup.'),
 [227]=add('pledge-blade-confirmed',227,'blade','Stray Cloud’s exact reward offer requires your current Caliginous Blade. It does not prove personal battle credit or that the reward conversation finished.'),
}
-- Distinct exact actor/zone/quest routes; journal receipts stay separated by port.
local overnightBag=add('overnight-small-bag-confirmed',nil,'pickup','Kenapa-Keppa’s exact delivery or late-return offer requires the Small Bag. It does not prove a timely hand-in, this conversation finished, quest success or a reward.','96:15')
local faithLetter=add('faith-letter-receipt-confirmed',nil,'letter','The exact return offer requires Gantineux’s Letter. It does not prove an incense-burning action, this conversation finished or a reward.','96:64')
M.routes={
 [17752116]={zone=238,port=96,quest=46,events={
  [492]=add('sleeping-advice-finished-confirmed',492,'advice','Pechiru-Mashiru’s exact reminder requires Maabu-Sonbu’s earlier advice conversation to have finished. It does not prove a Remedy or peppers hand-in, this conversation finished or a reward.','96:46'),
  [496]=add('sleeping-teacher-finished-confirmed',496,'teacher','Pechiru-Mashiru’s exact later reminder requires the earlier teacher conversation to have finished. It does not prove successful item consumption, the Spoilsport title, this conversation finished or a reward.','96:46'),
 }},
 [17752156]={zone=238,port=96,quest=76,events={
  [777]=add('onions-merchant-request-confirmed',777,'merchant','Honoi-Gomoi’s exact reminder requires the earlier Star Spinel request conversation to have finished. It does not prove a spinel pickup or hand-in, necklace receipt, this conversation finished or a reward.','96:76'),
 }},
 [17752262]={zone=238,port=96,quest=64,events={
  [10020]=add('faith-incense-receipt-confirmed',10020,'accept','Gantineux’s exact reminder requires Spirit Incense. It does not prove a brazier visit, this conversation finished or a reward.','96:64'),
  [10022]=faithLetter,
 }},
 [17723566]={zone=231,port=96,quest=64,events={[680]=faithLetter}},
 [17232233]={zone=111,port=96,quest=63,events={
  [105]=add('golem-new-spell-confirmed',105,'spell','Torino-Samarino’s exact reminder requires Shantotto’s New Spell. It does not prove a door visit, this conversation finished or a reward.','96:63'),
 }},
 [17756186]={zone=239,port=96,quest=63,events={
  [342]=add('golem-door-scene-confirmed',342,'door','Shantotto’s exact final offer requires the earlier Cermet Door scene to have finished and removed the New Spell. It does not prove this conversation finished or Warp II was received.','96:63'),
 }},
 [17752110]={zone=238,port=96,quest=15,events={[346]=overnightBag,[348]=overnightBag}},
 [17752152]={zone=238,port=96,quest=20,events={
  [396]=add('early-bird-orn-request-confirmed',396,'orn','Orn’s exact later reminder requires his earlier notice conversation to have finished and the overdue notification to have been removed. It does not prove a beastcoin trade, book receipt, this conversation finished or a reward.','96:20'),
 }},
 [17731596]={zone=233,port=80,quest=85,events={
  [107]=add('enveloped-curilla-followup-confirmed',107,'step3','Curilla’s exact later blood reminder requires her earlier ghost and purification follow-up conversation to have finished. It does not prove velvet consumption, boot or blood possession, burial or a reward.','80:85'),
 }},
 [17461511]={zone=167,port=80,quest=68,events={
  [16]=add('sluice-dahlia-request-confirmed',16,'step2','Novalmauge’s exact later reminder requires his earlier Dahlia request conversation to have finished. It does not prove a flower trade, Neutralizer receipt or this conversation finished.','80:68'),
 }},
 [17739820]={zone=235,port=80,quest=74,events={
  [316]=add('loyalties-order-finished-confirmed',316,'step2','Michea’s exact later ingot request requires her order conversation to have finished and the Goldsmithing Order to have been removed. It does not prove ingot consumption or production started.','80:74'),
  [315]=add('loyalties-order-receipt-confirmed',315,'step1','Michea’s exact initial order scene requires the Goldsmithing Order key item. It does not prove this conversation finished or any ingot trade.','80:74'),
 }},
 [17719491]={zone=230,port=80,quest=74,events={
  [665]=add('loyalties-hearts-receipt-confirmed',665,'step4','Femitte’s exact later offer requires the Mythril Hearts key item. It does not prove ingot consumption, this conversation finished or a reward.','80:74'),
 }},
 [17793039]={zone=248,port=80,quest=108,events={
  [1106]=add('signed-pages-receipt-confirmed',1106,'step3','Abelard’s exact revelation scene requires his earlier diary request to have finished. It does not certify the separate chest-key objective, tapestry consumption or this conversation finished.','80:108'),
 }},
 [17719322]={zone=230,port=80,quest=108,events={
  [736]=add('signed-revelation-scene-confirmed',736,'step5','Sobane’s exact later offer requires Abelard’s earlier revelation scene to have finished. It does not prove tapestry consumption, this conversation finished or a reward.','80:108'),
 }},
 [17719492]={zone=230,port=80,quest=110,events={
  [725]=add('spice-rivernewort-receipt-confirmed',725,'step2','Rouva’s exact first-clear offer requires Rivernewort. It does not prove a personal pickup, this conversation finished, a repeat run or a reward.','80:110'),
 }},

 [17748015]={zone=237,port=88,quest=73,events={
  [804]=add('faded-kagetora-scene-confirmed',804,'step5','Ayame’s exact follow-up requires Kagetora’s earlier diary conversation to have finished, setting progress 2. It does not prove this conversation finished.','88:73'),
 }},
 [17747997]={zone=237,port=88,quest=73,events={
  [805]=add('faded-ayame-followup-confirmed',805,'step6','Alois’s exact later offer requires Ayame’s follow-up conversation to have finished, setting progress 3. It does not prove this conversation finished or Fukuro was received.','88:73'),
 }},

 [17743886]={zone=236,port=88,quest=3,events={
  [58]=add('hauteur-letter-receipt-confirmed',58,'letter','Powhatan’s exact later offer requires the Letter from Domien key item. It does not prove a personal pickup, this conversation finished, a later exchange or a reward was received.','88:3'),
 }},
 [17743902]={zone=236,port=88,quest=42,events={
  [181]=add('stars-letter-receipt-confirmed',181,'letter','Agapito’s exact later offer requires the Carrier Pigeon Letter key item. It does not prove a personal pickup, this conversation finished, a later exchange or a reward was received.','88:42'),
 }},
 [17748030]={zone=237,port=88,quest=33,events={
  [732]=add('smog-dirt-receipt-confirmed',732,'dirt','High Bear’s exact later offer requires the Corrupted Dirt key item. It does not prove a personal pickup, this conversation finished, a later exchange or a reward was received.','88:33'),
 }},
 [17735786]={zone=234,port=88,quest=49,events={
  [143]=add('altana-paint-receipt-confirmed',143,'paint','Virnage’s exact paint conversation requires the Bucket of Divine Paint key item. It does not prove a personal pickup, this conversation finished, a later exchange or a reward was received.','88:49'),
 }},

 [17735718]={zone=234,port=88,quest=7,events={
  [45]=add('eleventh-elki-report-confirmed',45,'report','Babenn’s exact later offer requires Elki’s earlier toolbox report conversation to have finished. It does not prove this conversation finished, the toolbox was removed or a reward was received.','88:7'),
 }},
 [17735703]={zone=234,port=88,quest=6,events={
  [44]=add('eleventh-toolbox-receipt-confirmed',44,'toolbox','Elki’s exact toolbox report scene requires the Old Toolbox key item. It does not prove a personal pickup, this conversation finished or a reward was received.','88:7',7),
  [42]=add('hearts-monument-offering-confirmed',42,'monument','Elki’s exact later offer requires the monument offering choice to have finished, removing the bouquet. It does not prove this conversation finished or a reward was received.','88:6'),
 }},
 [17735754]={zone=234,port=88,quest=37,events={
  [113]=add('groceries-read-note-delivery-confirmed',113,'deliver','Tami’s exact later trade offer requires Zelman’s read-note conversation to have finished. It does not prove this trade finished, Meat Jerky was consumed or a reward was received.','88:37'),
 }},
 [17752263]={zone=238,port=88,quest=57,events={
  [697]=add('dark-legacy-forge-letter-confirmed',697,'letter','Cochal-Monchal’s exact initial letter scene requires the earlier forge letter grant. It does not prove this conversation finished or the letter was delivered.','88:57'),
  [698]=add('dark-legacy-cochal-scene-confirmed',698,'cochal','Cochal-Monchal’s exact later reminder requires his earlier letter conversation to have finished. It does not prove a cherry hand-in, battle credit or formula pickup.','88:57'),
 }},
 [17735700]={zone=234,port=88,quest=22,events={
  [96]=add('signpost-painting-receipt-confirmed',96,'painting','Roh Latteh’s exact later offer requires the Painting of a Windmill key item. It does not prove this conversation finished, the painting was removed or a reward was received.','88:22'),
 }},
 [17743936]={zone=236,port=88,quest=26,events={
  [136]=add('usual-raibaht-acceptance-confirmed',136,'raibaht','Hilda’s exact later reward offer requires Raibaht’s earlier acceptance conversation to have finished. It does not prove this conversation finished, the invitation was removed or the reward was obtained.','88:27',27),
  [133]=add('cid-secret-hilda-request-confirmed',133,'hilda','Hilda’s exact later trade scene requires her earlier request conversation to have finished. It does not prove this trade finished, the letter was received or the reward was obtained.','88:26'),
 }},
 [16982364]={zone=50,port=128,quest=48,events={
  [924]=add('embers-first-mountain-scenes-confirmed',924,{'opening','footsteps','petals'},'Fari-Wari’s exact flower reminder requires both opening scenes and the first two Mount Zhayolm scenes to have finished. It does not prove a flower hand-in or reward.','128:48'),
  [919]=add('embers-flower-show-confirmed',919,'show','Fari-Wari’s exact later reminder requires the flower-show conversation and subsequent story scenes to have finished. It does not prove current flower possession, the final delivery or reward.','128:48'),
 }},
 [17809515]={zone=252,port=120,quest=149,events=M.events},

}
local function integer(v,a,b)return type(v)=='number' and v==v and v%1==0 and v>=a and v<=b end
local function u16(d,o)local a,b=d:byte(o+1,o+2);return a+b*256 end
local function u32(d,o)local a,b,c,f=d:byte(o+1,o+4);return a+b*256+c*65536+f*16777216 end
-- Retired composite trade/acquisition endpoints remain in old intent groups below.
-- Their saved checks/history/observations are never deleted; registration removal
-- makes old pending entries inert. Signed1106 retains only its true request step.
-- First-ever scene scopes: preserve concrete older unchecked/Undo intent once.
-- Absence or false alone is not a denial; require an earlier checked snapshot
-- or the exact saved character's step-credit ledger. Never create/clear checks.
local legacy_targets={{key='88:21',step='ring'},{key='88:6',step='monument'}}
local eleventh_targets={{key='88:7',step='toolbox'},{key='88:7',step='report'}}
local return_targets={{key='88:42',step='letter'},{key='88:33',step='dirt'},{key='88:49',step='paint'}}
local faded_targets={{key='88:73',step='step4'},{key='88:73',step='step5'},{key='88:73',step='step6'}}
local sandy_targets={{key='80:0',step='step2'},{key='80:7',step='step2'}}
local sandy_return_targets={{key='80:74',step='step1'},{key='80:74',step='step4'},{key='80:110',step='step2'}}
-- Older direct upgrades can precede the intervening acceptance scopes too.
local older_jump_targets={{key='80:108',step='step4'},{key='80:108',step='step5'},{key='88:22',step='painting'},{key='88:3',step='letter'},{key='80:68',step='step3'},{key='80:1',step='step2'},{key='80:1',step='step3'},{key='88:27',step='raibaht'},{key='88:26',step='hilda'},{key='88:27',step='truffle'}}
local request_targets={{key='80:74',step='step2'},{key='80:108',step='step3'},{key='80:68',step='step2'}}
local rdm_targets={{key='80:84',step='step3'},{key='80:85',step='step3'}}
local windy_targets={{key='96:15',step='pickup'},{key='96:20',step='orn'}}
local conversation_targets={{key='96:46',step='advice'},{key='96:46',step='teacher'},{key='96:76',step='merchant'}}
local spell_targets={{key='96:64',step='accept'},{key='96:64',step='letter'},{key='96:63',step='spell'},{key='96:63',step='door'}}
local thf_targets={{key='96:69',step='step5'},{key='96:70',step='step3'},{key='96:70',step='step7'}}
local function capture_legacy_intent(c,targets,group)
 local q=Detection.ensure(c);local saved=q[group]
 if type(saved)=='table' and saved.version==1 then return saved end
 local rank=type(c.mog_rank)=='table' and c.mog_rank
 local who=rank and type(rank.owner)=='string' and rank.owner~='' and rank.owner or false
 local prior=saved;saved={version=1,owner=who,steps={},previous=prior}
 local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
 for _,t in ipairs(targets)do
  local r=type(progress)=='table' and progress[t.key];local done=type(r)=='table' and type(r.done)=='table' and r.done[t.step]
  if who and type(r)=='table' and type(r.done)=='table' and (done==nil or done==false)then
   local checked=type(rank.steps)=='table' and rank.steps['quest:'..t.key..':'..t.step]==true
   for _,h in pairs(type(r.history)=='table' and r.history or {})do
    local e=type(h)=='table' and type(h.detected)=='table' and h.detected[t.step]
    local same=not(type(e)=='table' and type(e.owner)=='string' and e.owner~='' and e.owner~=who)
    if same and type(h)=='table' and type(h.done)=='table' and h.done[t.step]==true then checked=true;break end
   end
   if checked then saved.steps[t.key..':'..t.step]=true end
  end
 end
 q[group]=saved;return saved
end
local function restore_legacy_intent(c,owner,saved,targets)
 if saved.owner~=owner or type(saved.steps)~='table' or type(c.mog_rank)~='table' or c.mog_rank.owner~=owner then return false end
 local q=Detection.ensure(c);local progress=type(c.quest_steps)=='table' and c.quest_steps.progress;local changed=false
 for _,t in ipairs(targets)do if saved.steps[t.key..':'..t.step]==true then
  local r=type(progress)=='table' and progress[t.key];local rows=type(q.manual_overrides)=='table' and q.manual_overrides[t.key]
  if type(r)=='table' and type(r.done)=='table' and r.done[t.step]~=true and not(type(rows)=='table' and rows[t.step]==true)then
   -- Add only denial metadata: do not rewrite persisted observations/history.
   if type(q.manual_overrides)~='table'then saved.previous_manual_overrides=q.manual_overrides;q.manual_overrides={} end
   if type(q.manual_overrides[t.key])~='table'then
    if q.manual_overrides[t.key]~=nil then saved.previous_manual_rows=saved.previous_manual_rows or {};saved.previous_manual_rows[t.key]=q.manual_overrides[t.key] end
    q.manual_overrides[t.key]={}
   end
   q.manual_overrides[t.key][t.step]=true;changed=true
  end
 end end
 return changed
end
function M.reset()M.config=nil;M.owner=nil;M.zone=nil;M.state=nil;M.tables=nil;M.detection=nil;M.mode=nil;M.mode_value=nil;M.journal={};M.last_time=nil end
M.reset()
function M.bind(c,owner)
 if type(c)~='table' or type(owner)~='string' or owner==''then M.reset();return false end
 local saved=capture_legacy_intent(c,legacy_targets,'scene_prior_intent_v1')
 local eleventh=capture_legacy_intent(c,eleventh_targets,'scene_eleventh_intent_v1')
 local returns=capture_legacy_intent(c,return_targets,'scene_return_items_intent_v1')
 local faded=capture_legacy_intent(c,faded_targets,'scene_faded_intent_v1')
 local sandy=capture_legacy_intent(c,sandy_targets,'scene_sandy_starter_intent_v1')
 local sandyItems=capture_legacy_intent(c,sandy_return_targets,'scene_sandy_return_intent_v1')
 local older=capture_legacy_intent(c,older_jump_targets,'scene_older_jump_intent_v1')
 local requests=capture_legacy_intent(c,request_targets,'scene_prior_requests_intent_v1')
 local rdm=capture_legacy_intent(c,rdm_targets,'scene_rdm_middle_intent_v1')
 local windy=capture_legacy_intent(c,windy_targets,'scene_windy_middle_intent_v1')
 local thf=capture_legacy_intent(c,thf_targets,'scene_thf_envelope_intent_v1')
 local spells=capture_legacy_intent(c,spell_targets,'scene_spell_middle_intent_v1')
 local conversations=capture_legacy_intent(c,conversation_targets,'scene_windy_conversations_intent_v1')
 if M.config~=c or M.owner~=owner then M.reset();M.config=c;M.owner=owner end
 local changed=Detection.bind(c,owner)
 local prior=restore_legacy_intent(c,owner,saved,legacy_targets)
 local added=restore_legacy_intent(c,owner,eleventh,eleventh_targets)
 local items=restore_legacy_intent(c,owner,returns,return_targets)
 local ninja=restore_legacy_intent(c,owner,faded,faded_targets)
 local starters=restore_legacy_intent(c,owner,sandy,sandy_targets)
 local more=restore_legacy_intent(c,owner,sandyItems,sandy_return_targets)
 local jumps=restore_legacy_intent(c,owner,older,older_jump_targets)
 local asked=restore_legacy_intent(c,owner,requests,request_targets)
 local red=restore_legacy_intent(c,owner,rdm,rdm_targets)
 local wind=restore_legacy_intent(c,owner,windy,windy_targets)
 local envelopes=restore_legacy_intent(c,owner,thf,thf_targets)
 local magic=restore_legacy_intent(c,owner,spells,spell_targets)
 local talked=restore_legacy_intent(c,owner,conversations,conversation_targets)
 return prior or added or items or ninja or starters or more or jumps or asked or red or wind or envelopes or magic or talked or changed
end
local function shape(c,state,ctx,now)
 return type(c)=='table' and type(state)=='table' and type(ctx)=='table' and
  type(ctx.owner)=='string' and ctx.owner~='' and integer(ctx.zone,1,511) and
  state.owner==ctx.owner and state.bound_config==c and integer(now,0,4102444800) and
  type(state.active)=='table' and type(state.completed)=='table' and type(state.saved)=='table' and type(state.seen)=='table'
end
local function bound(c,state,ctx)
 local t=M.tables
 return M.config==c and M.owner==ctx.owner and M.zone==ctx.zone and M.state==state and t and
  t.active==state.active and t.completed==state.completed and t.saved==state.saved and t.seen==state.seen and
  state.owner==ctx.owner and state.bound_config==c and M.detection==c.step_detection and
  type(c.step_detection)=='table' and M.mode==c.step_detection.mode and type(M.mode)=='table' and M.mode[1]==M.mode_value
end
local function ready(c,state,core,ctx,now)
 if not shape(c,state,ctx,now)then M.reset();return false end
 M.bind(c,ctx.owner)
 if not bound(c,state,ctx) or M.last_time and now<M.last_time then
  M.reset();M.config=c;M.owner=ctx.owner;M.zone=ctx.zone;M.state=state
  M.tables={active=state.active,completed=state.completed,saved=state.saved,seen=state.seen}
  M.detection=Detection.ensure(c);M.mode=M.detection.mode;M.mode_value=M.mode[1]
 end
 M.last_time=now
 if Detection.ensure(c).mode[1]==0 then M.journal={};return false end
 local ok,valid=pcall(function()
  local mem=core:GetMemoryManager();local p=mem:GetPlayer();local party=mem:GetParty()
  local name,id,zone=party:GetMemberName(0),party:GetMemberServerId(0),party:GetMemberZone(0)
  return type(name)=='string' and integer(id,1,4294967295) and tostring(id)..':'..name==ctx.owner and zone==ctx.zone and
   p:GetIsZoning()==0 and integer(p:GetMainJobLevel(),1,99)
 end)
 if not ok or not valid or not bound(c,state,ctx) or Detection.ensure(c).mode[1]==0 then M.reset();return false end
 return true
end
local function active(state,quest,port)
 if state.saved[port]then return false end
 for _,spec in ipairs({{'active',port,true},{'completed',port+64,false}})do
  local kind,section,expected=spec[1],spec[2],spec[3];local r=M.journal[section]
  local data=state[kind][port]
  if not r or r.generation~=state.seen[section] or r.data~=data or
   type(data)~='string' or #data~=(port==128 and 16 or 32) or Journal.flag(state,kind,port,quest)~=expected then return false end
 end
 return true
end
function M.incoming(c,state,event,core,ctx,now)
 local e=Packet.read(event);if not e then M.reset();return false end
 if e.id==0x00A or e.id==0x00B then M.reset();return false end
 if e.id~=0x056 and e.id~=0x032 and e.id~=0x034 then return false end
 local section,rule,route
 if e.id==0x056 then
  if e.size~=40 then M.reset();return false end
  section=u16(e.data,36);if section~=80 and section~=144 and section~=96 and section~=160 and section~=88 and section~=152 and section~=120 and section~=184 and section~=128 and section~=192 then return false end
 else
  local plain=e.id==0x032;local d=e.data;local o=plain and 8 or 40
  if e.size~=(plain and 20 or 52)then M.reset();return false end
  if u16(d,o+6)~=(plain and 0 or 8) or u16(d,o+10)~=0 then M.reset();return false end
  local npc=u32(d,4);route=M.routes[npc]
  if not route or u16(d,o)~=npc%4096 or u16(d,o+2)~=route.zone or u16(d,o+8)~=route.zone then return false end
  rule=route.events[u16(d,o+4)];if not rule then return false end
  if not plain then for n=0,7 do if u32(d,8+n*4)~=0 then M.reset();return false end end end
 end
 if not ready(c,state,core,ctx,now)then return false end
 if section then
  local kind=(section==80 or section==96 or section==88 or section==120 or section==128) and 'active' or 'completed';local port=kind=='active' and section or section-64;local snapshot=Journal.new()
  if not Journal.ingest(snapshot,e) or not integer(state.seen[section],1,4294967295) or state[kind][port]~=snapshot[kind][port]then M.reset();return false end
  M.journal[section]={generation=state.seen[section],data=snapshot[kind][port]}
  return false
 end
 if ctx.zone~=route.zone or not bound(c,state,ctx) or not active(state,rule.quest or route.quest,route.port)then return false end
 return Detection.observe(c,rule,now,ctx.owner)
end
return M
