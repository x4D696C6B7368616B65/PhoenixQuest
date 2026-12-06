-- Bounded possession-defined checkpoints only. Never a trade, pickup or capacity claim.
-- Reads the host's owner-bound main-Inventory snapshot; never scans inventory slots.
local D=require('step_detection')
local J=require('detector')
local Packet=require('packet_event')
local M={entries={
 -- Own accepted/incomplete plus exact current main-Inventory fork, never event/item-grant inference.
 {key='80:107',port=80,id=107,step='step1',items={1545},quantity=1,legacy_group=17},
 {key='88:25',port=88,id=25,step='obtain',items={637}},
 {key='80:61',port=80,id=61,step='obtain',items={930}},
 {key='104:27',port=104,id=27,step='materials',items={848,652,826,788}},
 {key='104:28',port=104,id=28,step='materials',items={851,653,827,798}},
 {key='104:29',port=104,id=29,step='materials',items={855,745,828,797}},
 {key='104:30',port=104,id=30,step='materials',items={931,654,829,808}},
 {key='80:8',port=80,id=8,step='step2',items={4370},quantity=5,legacy_group=2},
 {key='80:15',port=80,id=15,step='step2',items={852},quantity=3,legacy_group=2},
 {key='80:31',port=80,id=31,step='step2',items={861},quantity=3,legacy_group=2},
 {key='80:77',port=80,id=77,step='step2',items={768},quantity=4,legacy_group=2},
 {key='80:79',port=80,id=79,step='step2',items={1018},quantity=2,legacy_group=2},
 {key='80:81',port=80,id=81,step='step2',items={1019},quantity=3,legacy_group=2},
 {key='104:74',port=104,id=74,step='materials',items={1634,1635,1636,1637},legacy_group=3},
 {key='104:75',port=104,id=75,step='materials',items={1738,1739,1740,1741},legacy_group=3},
 {key='104:93',port=104,id=93,step='materials',items={2530,655,830,812},legacy_group=3},
 {key='104:94',port=104,id=94,step='materials',items={2529,2536,2537,813},legacy_group=3},
 {key='104:123',port=104,id=123,step='materials',items={747,2538,2704,2743},legacy_group=3},
 {key='104:124',port=104,id=124,step='materials',items={1711,1459,2705,2744},legacy_group=3},
 {key='80:5',port=80,id=5,step='skins',items={505},quantity=3,legacy_group=4},
 {key='80:69',port=80,id=69,step='step2',items={856},quantity=3,legacy_group=4},
 {key='80:62',port=80,id=62,step='step2',items={533},quantity=1,legacy_group=4},
 {key='80:80',port=80,id=80,step='step2',items={4527},quantity=1,legacy_group=4},
 {key='88:58',port=88,id=58,step='axe',retired=true,items={16681},legacy_group=5},
 {key='88:58',port=88,id=58,step='sword',retired=true,items={16940},legacy_group=5},
 {key='80:84',port=80,id=84,step='step2',retired=true,items={1103},legacy_group=5},
 {key='80:87',port=80,id=87,step='step3',retired=true,items={1096},legacy_group=5},
 {key='88:9',port=88,id=9,step='collar',items={13096},legacy_group=6},
 {key='88:57',port=88,id=57,step='cherry',items={4445},legacy_group=6},
 {key='88:64',port=88,id=64,step='star',retired=true,items={1192},legacy_group=6},
 {key='96:38',port=96,id=38,step='box',items={580},legacy_group=7},
 {key='96:4',port=96,id=4,step='answer-sheets',items={544},legacy_group=7},
 {key='120:135',port=120,id=135,step='scroll',items={1210},legacy_group=8},
 {key='128:15',port=128,id=15,step='ingredients',items={5455,5453,5136,5456,5454},legacy_group=9},
 {key='128:66',port=128,id=66,step='ingredients',items={5455,5453,5136,5456,5454},legacy_group=9},
 {key='128:46',port=128,id=46,step='medal',items={2461},legacy_group=9},
 {key='128:13',port=128,id=13,step='scale',items={2146},legacy_group=9},
 {key='128:45',port=128,id=45,step='arrow',items={2462},legacy_group=9},
 {key='88:59',port=88,id=59,step='blood',items={1114},legacy_group=10},
 {key='80:71',port=80,id=71,step='step4',items={530},legacy_group=10},
 {key='80:72',port=80,id=72,step='step2',items={535},legacy_group=10},
 {key='96:71',port=96,id=71,step='step11',retired=true,items={1091},legacy_group=10},
 {key='88:78',port=88,id=78,step='step3',retired=true,items={1661},legacy_group=11},
 {key='88:79',port=88,id=79,step='step3',retired=true,items={1727},legacy_group=11},
 {key='96:75',port=96,id=75,step='step1',retired=true,items={1125},legacy_group=11},
 {key='112:1',port=112,id=1,step='ingredients',items={4359,912},legacy_group=12},
 {key='112:17',port=112,id=17,step='step4',items={4501},legacy_group=12},
 -- Existing Jeuno rows explicitly allow already-held items; no hunt is required.
 {key='104:0',port=104,id=0,step='meat',items={4377},quantity=1,legacy_group=13},
 {key='104:14',port=104,id=14,step='hairpin',items={12507},quantity=1,legacy_group=13},
 {key='104:22',port=104,id=22,step='lanolin',items={531},quantity=1,legacy_group=13},
 {key='104:23',port=104,id=23,step='white-rock',items={776},quantity=1,legacy_group=13},
 {key='104:24',port=104,id=24,step='degen',items={16522},quantity=1,legacy_group=13},
 {key='104:25',port=104,id=25,step='sword',items={16631},quantity=1,legacy_group=13},
 -- Possession-only preparation, independently reviewed full objectives.
 {key='104:9',port=104,id=9,step='lens',items={557},quantity=1,legacy_group=14},
 {key='104:26',port=104,id=26,step='mask',items={554},quantity=1,legacy_group=14},
 {key='104:31',port=104,id=31,step='obtain',items={495},quantity=1,legacy_group=14},
 {key='104:32',port=104,id=32,step='obtain',items={494},quantity=1,legacy_group=14},
 {key='104:69',port=104,id=69,step='collect_diamond',items={1666},quantity=1,legacy_group=14},
 {key='96:74',port=96,id=74,step='step2',items={13315},quantity=1,legacy_group=14},
 -- Exact possession preparation only; both WHM items must coexist in one snapshot.
 {key='128:47',port=128,id=47,step='hair',items={2463},quantity=1,legacy_group=15},
 {key='128:90',port=128,id=90,step='collect_wing',items={2163},quantity=1,legacy_group=15},
 {key='80:88',port=80,id=88,step='step2',items={1097,12995},quantity=1,legacy_group=15},
 -- Exact gift preparation for accepted first-clear quests; no trade is inferred.
 {key='80:58',port=80,id=58,step='prepare',items={958},quantity=1,legacy_group=16},
 {key='88:50',port=88,id=50,step='prepare',items={957},quantity=1,legacy_group=16},
 {key='96:65',port=96,id=65,step='prepare',items={956},quantity=1,legacy_group=16},
 {key='104:43',port=104,id=43,step='prepare',items={771},quantity=1,legacy_group=16},
 -- New checklist IDs; group 18 has no legacy history to restore. Current possession only.
 {key='96:32',port=96,id=32,step='materials',items={880,928},quantities={[880]=2},legacy_group=18},
 {key='96:33',port=96,id=33,step='materials',items={17316,940},quantities={[17316]=2},legacy_group=18},
 {key='128:94',port=128,id=94,step='sutlac',items={5577},quantity=1,legacy_group=18},
}}
for _,q in ipairs(M.entries)do
 q.rule={id='inventory-possession-'..q.port..'-'..q.id..'-'..q.step,key=q.key,steps={q.step},no_xp=true,
  reason=q.legacy_group==17 and 'Current own accepted and explicitly incomplete journal plus the Mini Tuning Fork of Ice in main Inventory. This confirms the current compound checkpoint, not initial issuance, current job, travel, trade, combat or rewards.' or (q.legacy_group==5 or q.legacy_group==10) and 'This item was observed in your main Inventory while the first-clear quest was active. This proves ownership only, not a personal NM kill, prior trade, prerequisite, reward or continuing ownership after consumption.' or q.legacy_group==9 and 'The exact named materials were observed in your main Inventory while this first-clear quest was active. This confirms possession only, not prerequisite conversations, personal pickup, successful trades or rewards.' or q.legacy_group==7 and 'The named item was observed in your main Inventory while this first-clear quest was active. Ownership does not prove hidden quest variables such as Prog0, personal pickup, a successful trade or a reward.' or q.legacy_group==11 and 'The exact named item was observed in your main Inventory while this first-clear quest was active. This proves possession only, not personal Steal, fishing, an NM kill, weather colors, a successful trade or rewards.' or q.legacy_group==12 and 'The exact named ingredients or fish were observed in your main Inventory while this first-clear quest was active. This proves preparation only, not fishing, cooking success, ring recovery, trades or rewards.' or 'The exact named quantity is currently in your main Inventory while this first-clear quest is active. Trade, personal pickup, rewards and Inventory capacity are not inferred.'}
 -- Retired entries stay in the migration census; they never register or observe.
 -- Full guide objectives require more than ownership. Preserve existing history.
 if not q.retired then assert(D.register(q.rule),'Invalid inventory possession checkpoint') end
end
local function integer(v,lo,hi)return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
local function capture(c,group)
 local field=group==1 and 'inventory_checkpoint_legacy' or group==2 and 'inventory_quantity_legacy' or group==3 and 'inventory_gobbie_legacy' or group==4 and 'inventory_starter_legacy' or group==5 and 'inventory_af_legacy' or group==6 and 'inventory_bastok_three_legacy' or group==7 and 'inventory_windurst_pair_legacy' or group==8 and 'inventory_damp_legacy' or group==9 and 'inventory_toau_five_legacy' or group==10 and 'inventory_city_af_four_legacy' or group==11 and 'inventory_rare_three_legacy' or 'inventory_coastal_pair_legacy'
 local e=D.ensure(c);local saved=e[field]
 if type(saved)=='table' and saved.version==1 then return saved end
 local who=type(c.mog_rank)=='table' and c.mog_rank.owner
 saved={version=1,owner=type(who)=='string' and who~='' and who or false,steps={}}
 local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
 for _,q in ipairs(M.entries)do if (q.legacy_group or 1)==group then local r=type(progress)=='table' and progress[q.key]
  if type(r)=='table' and type(r.done)=='table' and r.done[q.step]~=true and type(r.history)=='table'then
   for _,h in pairs(r.history)do if type(h)=='table' and type(h.done)=='table' and h.done[q.step]==true then saved.steps[group>=5 and q.key..':'..q.step or q.key]=true;break end end
  end
 end end
 e[field]=saved;return saved
end
-- This batch has its own capture-once migration. Undo in older builds can
-- remove the only checked history snapshot, so every pre-existing unchecked
-- table record is conservative manual intent, including viewed/empty records.
-- Never-seen guides remain eligible. Do not broaden the older batch migrations.
local function capture_prep(c)
 local e=D.ensure(c);local saved=e.inventory_jeuno_prep_legacy
 if type(saved)=='table' and saved.version==1 then return saved end
 local who=type(c.mog_rank)=='table' and c.mog_rank.owner
 saved={version=1,owner=type(who)=='string' and who~='' and who or false,steps={},previous=saved}
 local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
 for _,q in ipairs(M.entries)do if q.legacy_group==13 then
  local r=type(progress)=='table' and progress[q.key]
  if type(r)=='table' and not(type(r.done)=='table' and r.done[q.step]==true)then saved.steps[q.key..':'..q.step]=true end
 end end
 -- Capture the original saved rank owner before any rank ownership rebind.
 -- Foreign/unknown corrections are retained but never reattributed.
 e.inventory_jeuno_prep_legacy=saved;return saved
end
local function restore_prep(c,owner,saved)
 if type(owner)~='string' or owner=='' or saved.owner~=owner or
  type(c.mog_rank)~='table' or c.mog_rank.owner~=owner or D.ensure(c).evidence_owner~=owner then return false end
 local changed=false;local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
 for _,q in ipairs(M.entries)do if q.legacy_group==13 then
  local r=type(progress)=='table' and progress[q.key]
  if type(saved.steps)=='table' and saved.steps[q.key..':'..q.step]==true and
   type(r)=='table' and not(type(r.done)=='table' and r.done[q.step]==true)then
   local overrides=D.ensure(c).manual_overrides[q.key]
   if type(overrides)~='table' or overrides[q.step]~=true then changed=D.suppress(c,q.key,q.step) or changed end
  end
 end end
 return changed
end
-- This later batch needs its own snapshot even when group 13 already migrated.
local function capture_extended_prep(c)
 local e=D.ensure(c);local saved=e.inventory_extended_prep_legacy
 if type(saved)=='table' and saved.version==1 then return saved end
 local who=type(c.mog_rank)=='table' and c.mog_rank.owner
 saved={version=1,owner=type(who)=='string' and who~='' and who or false,steps={},previous=saved}
 local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
 for _,q in ipairs(M.entries)do if q.legacy_group==14 then
  local r=type(progress)=='table' and progress[q.key]
  if type(r)=='table' and not(type(r.done)=='table' and r.done[q.step]==true)then saved.steps[q.key..':'..q.step]=true end
 end end
 -- Capture the original saved rank owner before any rank ownership rebind.
 -- Foreign/unknown corrections are retained but never reattributed.
 e.inventory_extended_prep_legacy=saved;return saved
end
local function restore_extended_prep(c,owner,saved)
 if type(owner)~='string' or owner=='' or saved.owner~=owner or
  type(c.mog_rank)~='table' or c.mog_rank.owner~=owner or D.ensure(c).evidence_owner~=owner then return false end
 local changed=false;local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
 for _,q in ipairs(M.entries)do if q.legacy_group==14 then
  local r=type(progress)=='table' and progress[q.key]
  if type(saved.steps)=='table' and saved.steps[q.key..':'..q.step]==true and
   type(r)=='table' and not(type(r.done)=='table' and r.done[q.step]==true)then
   local overrides=D.ensure(c).manual_overrides[q.key]
   if type(overrides)~='table' or overrides[q.step]~=true then changed=D.suppress(c,q.key,q.step) or changed end
  end
 end end
 return changed
end
-- Group 15 captures independently of all earlier Inventory migrations.
local function capture_three_prep(c)
 local e=D.ensure(c);local saved=e.inventory_three_prep_legacy
 if type(saved)=='table' and saved.version==1 then return saved end
 local who=type(c.mog_rank)=='table' and c.mog_rank.owner
 saved={version=1,owner=type(who)=='string' and who~='' and who or false,steps={},previous=saved}
 local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
 for _,q in ipairs(M.entries)do if q.legacy_group==15 then
  local r=type(progress)=='table' and progress[q.key]
  if type(r)=='table' and not(type(r.done)=='table' and r.done[q.step]==true)then saved.steps[q.key..':'..q.step]=true end
 end end
 -- Capture the original saved rank owner before any rank ownership rebind.
 -- Foreign/unknown corrections are retained but never reattributed.
 e.inventory_three_prep_legacy=saved;return saved
end
local function restore_three_prep(c,owner,saved)
 if type(owner)~='string' or owner=='' or saved.owner~=owner or
  type(c.mog_rank)~='table' or c.mog_rank.owner~=owner or D.ensure(c).evidence_owner~=owner then return false end
 local changed=false;local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
 for _,q in ipairs(M.entries)do if q.legacy_group==15 then
  local r=type(progress)=='table' and progress[q.key]
  if type(saved.steps)=='table' and saved.steps[q.key..':'..q.step]==true and
   type(r)=='table' and not(type(r.done)=='table' and r.done[q.step]==true)then
   local overrides=D.ensure(c).manual_overrides[q.key]
   if type(overrides)~='table' or overrides[q.step]~=true then changed=D.suppress(c,q.key,q.step) or changed end
  end
 end end
 return changed
end
-- Group 16 captures independently of all earlier Inventory migrations.
local function capture_gift_prep(c)
 local e=D.ensure(c);local saved=e.inventory_gift_prep_legacy
 if type(saved)=='table' and saved.version==1 then return saved end
 local who=type(c.mog_rank)=='table' and c.mog_rank.owner
 saved={version=1,owner=type(who)=='string' and who~='' and who or false,steps={},previous=saved}
 local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
 for _,q in ipairs(M.entries)do if q.legacy_group==16 then
  local r=type(progress)=='table' and progress[q.key]
  if type(r)=='table' and not(type(r.done)=='table' and r.done[q.step]==true)then saved.steps[q.key..':'..q.step]=true end
 end end
 -- Capture the original saved rank owner before any rank ownership rebind.
 -- Foreign/unknown corrections are retained but never reattributed.
 e.inventory_gift_prep_legacy=saved;return saved
end
local function restore_gift_prep(c,owner,saved)
 if type(owner)~='string' or owner=='' or saved.owner~=owner or
  type(c.mog_rank)~='table' or c.mog_rank.owner~=owner or D.ensure(c).evidence_owner~=owner then return false end
 local changed=false;local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
 for _,q in ipairs(M.entries)do if q.legacy_group==16 then
  local r=type(progress)=='table' and progress[q.key]
  if type(saved.steps)=='table' and saved.steps[q.key..':'..q.step]==true and
   type(r)=='table' and not(type(r.done)=='table' and r.done[q.step]==true)then
   local overrides=D.ensure(c).manual_overrides[q.key]
   if type(overrides)~='table' or overrides[q.step]~=true then changed=D.suppress(c,q.key,q.step) or changed end
  end
 end end
 return changed
end
local session={}
function M.reset()session={};M.config=nil;M.owner=nil;M.zone=nil;M.last_time=nil;M.live={};M.held={};M.post_baseline_counts={};M.serial=0;M.evaluated=nil end
M.reset()
local function restore(c,owner,saved,group)
 if saved.owner~=owner or type(saved.steps)~='table' or type(c.mog_rank)~='table' or c.mog_rank.owner~=owner then return false end
 local changed=false
 for _,q in ipairs(M.entries)do if (q.legacy_group or 1)==group and saved.steps[group>=5 and q.key..':'..q.step or q.key] then
  local r=require('quest_steps').record(c,q.key);local overrides=D.ensure(c).manual_overrides[q.key]
  if r.done[q.step]~=true and not(type(overrides)=='table' and overrides[q.step])then changed=D.suppress(c,q.key,q.step) or changed end
 end end
 return changed
end
function M.bind(c,owner,qualified_capture)
 session={} -- A rebind interrupts an in-flight Inventory evaluation, even for the same owner.
 if type(c)~='table'then M.reset();return false end
 if qualified_capture==nil then qualified_capture=require('qualified_checkpoint_history').capture(c,owner) end
 local first,quantity,gobbie,starter,af,bastok,windurst,damp,toau,city,rare,coast=capture(c,1),capture(c,2),capture(c,3),capture(c,4),capture(c,5),capture(c,6),capture(c,7),capture(c,8),capture(c,9),capture(c,10),capture(c,11),capture(c,12)
 local prep=capture_prep(c)
 local extended_prep=capture_extended_prep(c)
 local three_prep=capture_three_prep(c)
 local gift_prep=capture_gift_prep(c)
 if M.config~=c or M.owner~=owner then M.reset();M.config=c;M.owner=owner end
 local changed=D.bind(c,owner)
 changed=D.preserve_qualified_checkpoint(c,owner,qualified_capture) or changed
 changed=restore(c,owner,first,1) or changed
 changed=restore(c,owner,quantity,2) or changed
 changed=restore(c,owner,gobbie,3) or changed
 changed=restore(c,owner,starter,4) or changed
 changed=restore(c,owner,af,5) or changed
 changed=restore(c,owner,bastok,6) or changed
 changed=restore(c,owner,windurst,7) or changed
 changed=restore(c,owner,damp,8) or changed
 changed=restore(c,owner,toau,9) or changed
 changed=restore(c,owner,city,10) or changed
 changed=restore(c,owner,rare,11) or changed
 changed=restore(c,owner,coast,12) or changed
 changed=restore_prep(c,owner,prep) or changed
 changed=restore_extended_prep(c,owner,extended_prep) or changed
 changed=restore_three_prep(c,owner,three_prep) or changed
 return restore_gift_prep(c,owner,gift_prep) or changed
end
local function native(core)
 local ok,r=pcall(function()
  local mem=core:GetMemoryManager();local p=mem:GetPlayer();local party=mem:GetParty()
  local name,id,zone=party:GetMemberName(0),party:GetMemberServerId(0),party:GetMemberZone(0)
  local zoning=p:GetIsZoning()
  if type(name)~='string' or name=='' or not integer(id,1,4294967295) or not integer(zone,1,511) or not integer(p:GetMainJobLevel(),1,99) or (zoning~=0 and zoning~=1)then return nil end
  return {owner=tostring(id)..':'..name,zone=zone,zoning=zoning,mem=mem}
 end)
 return ok and r or nil
end
local function bound(c,state,who)
 return who and type(state)=='table' and state.owner==who.owner and state.bound_config==c and type(c)=='table' and type(c.mog_rank)=='table' and c.mog_rank.owner==who.owner
end
-- Only already authenticated negative completion is carried; active is never carried.
function M.suspend(c,state,core,settings,now)
 local who=native(core)
 if not bound(c,state,who) or M.config~=c or M.owner~=who.owner or not integer(now,0,4102444800) or M.last_time and now<M.last_time or D.ensure(c).mode[1]==0 then M.reset();return false end
 local held={}
 for _,q in ipairs(M.entries)do
  local live=M.live[q.key] or {};local old=M.held[q.key]
  if J.flag(state,'completed',q.port,q.id)==false and not state.saved[q.port] and J.flag(state,'active',q.port,q.id)~=false and
    ((live.active==true and live.completed==false) or old and old.owner==who.owner and old.config==c)then held[q.key]={owner=who.owner,config=c}end
 end
 M.reset();M.config=c;M.owner=who.owner;M.held=held;M.last_time=now;return false
end
local function ready(c,state,core,ctx,now)
 local who=native(core)
 if not bound(c,state,who) or who.zoning~=0 or type(ctx)~='table' or ctx.owner~=who.owner or ctx.zone~=who.zone or not integer(now,0,4102444800)then M.reset();return nil end
 M.bind(c,who.owner)
 if M.last_time and now<M.last_time then M.reset();M.config=c;M.owner=who.owner
 elseif M.zone~=who.zone then M.suspend(c,state,core,nil,now)end
 M.config=c;M.owner=who.owner;M.zone=who.zone;M.last_time=now
 if D.ensure(c).mode[1]==0 then M.live={};M.held={};M.post_baseline_counts={};M.evaluated=nil;return nil end
 return who
end
local function active(q,c,state)
 local live=M.live[q.key] or {};local held=M.held[q.key]
 return live.active==true and (live.completed==false or held and held.owner==M.owner and held.config==c) and
  J.flag(state,'active',q.port,q.id)==true and J.flag(state,'completed',q.port,q.id)==false and not state.saved[q.port]
end
function M.incoming(c,state,event,core,ctx,now)
 local e=Packet.read(event);if not e then M.reset();return false end
 if e.id==0x00A or e.id==0x00B then return M.suspend(c,state,core,nil,now)end
 if e.id~=0x056 then return false end
 if not ready(c,state,core,ctx,now)then return false end
 if e.size~=40 then M.reset();return false end
 local a,b=e.data:byte(37,38);local section=a+b*256;local port,kind
 if section==80 or section==88 or section==96 or section==104 or section==112 or section==120 or section==128 then port=section;kind='active'
 elseif section==144 or section==152 or section==160 or section==168 or section==176 or section==184 or section==192 then port=section-64;kind='completed'else return false end
 local fresh=J.new();if not J.ingest(fresh,e)then M.reset();return false end
 for _,q in ipairs(M.entries)do if q.port==port then
  M.live[q.key]=M.live[q.key] or {};local value=J.flag(fresh,kind,port,q.id);M.live[q.key][kind]=value
  if kind=='active' and value~=true or kind=='completed' and value~=false then
   M.held[q.key]=nil
   if q.legacy_group==18 then M.post_baseline_counts[q.key]=nil end
  end
 end end
 M.serial=M.serial+1;M.evaluated=nil;return false
end
-- Snapshot the plain Lua state before entering native Inventory getters. Compare
-- raw fields, including table identity, so the last guard cannot invoke __index
-- or __eq callbacks. Existing host settings table metatables remain supported.
local function watch(list,t)
 if type(t)~='table'then return end
 local copy={};local n=0
 for k,v in next,t do copy[k]=v;n=n+1 end
 local row={value=t,copy=copy,size=n,meta=getmetatable(t)}
 list[#list+1]=row;return row
end
local function same_value(a,b)
 return rawequal(a,b) or type(a)=='number' and type(b)=='number' and a~=a and b~=b
end
local function unchanged(list)
 for i=1,#list do
  local row=list[i];local t=row.value
  if not rawequal(getmetatable(t),row.meta)then return false end
  local n=0
  for k,v in next,t do
   if not same_value(v,rawget(row.copy,k))then return false end
   n=n+1
  end
  if n~=row.size then return false end
 end
 return true
end
function M.refresh(c,state,core,ctx,now,counts,generation)
 local who=ready(c,state,core,ctx,now);if not who then return false end
 local eligible={};for _,q in ipairs(M.entries)do if not q.retired and active(q,c,state)then eligible[#eligible+1]=q end end
 if #eligible==0 then M.evaluated=nil;return false end
 local stamp=type(counts)=='table' and counts._holdings_context
 if type(stamp)~='table' or stamp.owner~=who.owner or stamp.zone~=who.zone or type(counts._main)~='table' or not integer(generation,0,4294967295)then M.evaluated=nil;return false end
 -- For the new IDs only, fence off the first coherent sample after
 -- the live quest baseline. Do not reinterpret a cached Inventory table.
 local current={}
 for _,q in ipairs(eligible)do
  if q.legacy_group~=18 then current[#current+1]=q
  elseif not M.post_baseline_counts[q.key] then M.post_baseline_counts[q.key]=counts
  elseif not rawequal(M.post_baseline_counts[q.key],counts) then current[#current+1]=q end
 end
 if #current==0 then M.evaluated=nil;return false end
 eligible=current
 local evidence=D.ensure(c);local mode=evidence.mode[1];local prior=M.evaluated
 local ticket=session;local snapshot={};local inventory={};local observe=D.observe
 watch(snapshot,M);watch(snapshot,c);watch(snapshot,c.mog_rank)
 watch(snapshot,state);watch(snapshot,state.active);watch(snapshot,state.completed);watch(snapshot,state.saved);watch(snapshot,state.seen)
 watch(snapshot,ctx);watch(inventory,counts);watch(inventory,stamp)
 local holdings=watch(inventory,counts._main)
 watch(snapshot,M.live);watch(snapshot,M.held);watch(snapshot,M.post_baseline_counts);watch(snapshot,evidence);watch(snapshot,evidence.mode)
 watch(snapshot,evidence.observations);watch(snapshot,evidence.manual_overrides);watch(snapshot,evidence.historical_steps)
 local steps=rawget(c,'quest_steps');local progress=type(steps)=='table' and rawget(steps,'progress')
 local shares=rawget(c,'quest_shares');local shares_sessions=type(shares)=='table' and rawget(shares,'sessions')
 watch(snapshot,steps);watch(snapshot,progress);watch(snapshot,shares);watch(snapshot,shares_sessions)
 local proven={}
 for _,q in ipairs(eligible)do
  watch(snapshot,rawget(M.live,q.key));watch(snapshot,rawget(M.held,q.key))
  for _,field in ipairs({'observations','manual_overrides','historical_steps'})do
   local rows=rawget(evidence,field);local row=type(rows)=='table' and rawget(rows,q.key)
   watch(snapshot,row);watch(snapshot,type(row)=='table' and rawget(row,q.step))
  end
  local r=type(progress)=='table' and rawget(progress,q.key)
  watch(snapshot,r)
  if type(r)=='table'then watch(snapshot,rawget(r,'done'));watch(snapshot,rawget(r,'detected'))end
  watch(snapshot,type(shares_sessions)=='table' and rawget(shares_sessions,q.key))
  local sufficient=true
  for _,id in ipairs(q.items)do
   local count=rawget(holdings.copy,id)
   local minimum=q.quantities and q.quantities[id] or q.quantity or 1
   if not integer(count,minimum,10000000)then sufficient=false;break end
  end
  if sufficient then proven[#proven+1]=q.rule end
 end
 local cached=prior and rawequal(prior.counts,counts) and prior.generation==generation and prior.serial==M.serial and prior.mode==mode and prior.holdings and rawequal(prior.holdings.value,holdings.value) and unchanged({prior.holdings})
 local ok,valid=pcall(function()
  local inv=who.mem:GetInventory();return inv:GetContainerUpdateCounter()==generation
 end)
 local good,counter=pcall(function()return who.mem:GetInventory():GetContainerUpdateCounter()end)
 -- This identity read must be AFTER the last Inventory/counter call: those
 -- calls can dispatch a journal, settings, zoning or character-session change.
 local after=native(core)
 if not after or after.owner~=who.owner or after.zone~=who.zone or after.zoning~=0 or
  not rawequal(ticket,session) or not unchanged(snapshot)then
  -- Do not cache or stage interrupted proof. Restoring the old Lua values alone
  -- cannot revive it; a fresh authenticated journal receipt is required.
  M.reset();return false
 end
 -- Inventory churn alone does not revoke an unchanged journal receipt. Drop
 -- only this count evaluation; the next coherent host snapshot can retry.
 if not ok or not valid or not good or counter~=generation or not unchanged(inventory)then M.evaluated=nil;return false end
 -- No more native reads or dynamic eligibility lookups after the pure guards.
 if cached then return false end
 M.evaluated={counts=counts,generation=generation,serial=M.serial,mode=mode,holdings=holdings}
 local changed=false;for i=1,#proven do changed=observe(c,proven[i],now,who.owner) or changed end
 return changed
end
return M
