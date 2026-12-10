-- Read-only Phoenix receipts. Automatic runs retain manual fallback and overrides.
local M={open={false},pool={},seen={},live=nil,page=0}
local R=require('mog_rank');local P=require('packet_event');local u=require('mastery').u
-- Event 32001 carries a per-zone index, not the canonical battlefield ID.
-- Source: Phoenix live, scripts/globals/battlefield.lua onBattlefieldWin and
-- scripts/battlefields/{Horlais_Peak/under_observation,Waughroon_Shrine/worms_turn}.lua;
-- src/map/packets/s2c/0x034_eventnum.{h,cpp} defines the numbered scene.
-- Identity is the zone AND per-zone index; shared orb/index pairs are real.
local wins={
 ['under observation']={zone=139,index=12,orb=1131},
 ['shooting fish']={zone=139,index=9,orb=1551},
 ["the worm's turn"]={zone=144,index=1,orb=1131},
 ['royal jelly']={zone=144,index=13,orb=1131},
 ['up in arms']={zone=144,index=15,orb=1130},
 ['crustacean conundrum']={zone=144,index=10,orb=1551},
 ['steamed sprouts']={zone=146,index=1,orb=1131},
 ['charming trio']={zone=146,index=9,orb=1551},
 ['petrifying pair']={zone=140,index=3,orb=1552},
}
wins['double dragonian']={zone=139,index=15,orb=1175}
wins['hostile herbivores']={zone=139,index=4,orb=1177}
wins['tails of woe']={zone=139,index=1,orb=1131}
wins['eye of the tiger']={zone=139,index=13,orb=1177}
wins['wings of fury']={zone=140,index=2,orb=1551}
wins['operation desert swarm']={zone=144,index=17,orb=1178}
wins['treasure and tribulations']={zone=146,index=4,orb=1177}
wins['wild wild whiskers']={zone=146,index=14,orb=1130}
wins['let sleeping dogs die']={zone=206,index=10,orb=1552,repeat_after=30}
wins['undying promise']={zone=206,index=12,orb=1131,repeat_after=4}
wins['factory rejects']={zone=206,index=13,orb=1131}
local by_entry={}
for _,g in ipairs(require('bcnm_fight_guides').guides)do
 local r=wins[g.name:lower()]
 if r then
  r.name=g.name;r.mobs={}
  for _,p in ipairs(g.mobs)do r.mobs[p:match('[^/]+$'):lower():gsub('[^%w]','')]=true end
  if g.name=='Undying Promise'then r.mobs.ghulibeaban=true end
  by_entry[r.zone]=by_entry[r.zone] or {}
  assert(not by_entry[r.zone][r.index],'duplicate battlefield entry')
  by_entry[r.zone][r.index]=r
 end
end
-- Horlais' public entity data: three Under Observation arena groups.
local uo_crates={[17346675]=true,[17346679]=true,[17346683]=true}
local uo_mobs={}
for _,first in ipairs({17346672,17346676,17346680})do
 uo_mobs[first]='Sobbing Eyes';uo_mobs[first+1]='Compound Eyes';uo_mobs[first+2]='Compound Eyes'
end
local common={entry=7610,wear=7548,cleanup=7582,timeout=7237}
local venues={[139]=common,[144]=common,[146]=common,[206]={entry=7609,wear=7548,cleanup=7582,timeout=7237},[140]={entry=7765,wear=475,cleanup=509,timeout=164}}
local loss_window=15
local exchange={
 [1]={id=1551,name='Cloudy Orb',seals=20},[2]={id=1552,name='Sky Orb',seals=30},
 [3]={id=1131,name='Star Orb',seals=40},[4]={id=1177,name='Comet Orb',seals=50},
 [5]={id=1130,name='Moon Orb',seals=60},[6]={id=1175,name='Clotho Orb',seals=30,kindred=true},
 [7]={id=1178,name='Lachesis Orb',seals=30,kindred=true},
}
local orb_names,messages,seal_type={},{},{}
for _,o in pairs(exchange)do
 orb_names[o.id]=o.name
 o.currency=o.kindred and 'Kindred’s Seals' or 'Beastmen’s Seals'
 seal_type[o.name:lower()]=o.currency
end
for _,v in pairs(venues)do for _,m in pairs(v)do messages[m]=true end end
function M.zone_supported(z)return z==246 or venues[z]~=nil end
function M.fight_supported(name)return wins[name:lower()]~=nil end
-- Provenance: Phoenix onBattlefieldEnter/onBattlefieldTick in
-- scripts/globals/battlefield.lua, zone IDs.lua, the Shami NPC and npc_util,
-- and the native TALKNUMWORK packet constructor. This never sends a packet.
function M.wants(e)
 if e.id==0x032 or e.id==0x034 then
  local o=e.id==0x034 and 40 or 8
  if e.size~=(o==40 and 52 or 20) then return false end
  local scene=u(e.data,o+4,2)
  return M.shami~=nil or scene==322 or scene==32000 or scene==32001 or scene==32002
 end
 if e.id~=0x02A or e.size~=64 then return false end
 local id=u(e.data,26,2)-32768
 return messages[id] or M.shami~=nil and (id==6395 or id==6387)
end
local function fresh(p,ctx,now,window)
 return p and ctx and p.owner==ctx.owner and p.zone==ctx.zone and now>=p.at and now-p.at<=window
end
local function clean(s)return tostring(s or ''):gsub('[%c]',''):sub(1,80)end
function M.ensure(c)
 local p=R.ensure(c);if type(p.bcnm)~='table'then p.bcnm={runs={},orbs={},serial=0}end
 return p.bcnm
end
function M.reset()M.pool={};M.seen={};M.live=nil;M.win_arm=nil;M.entry=nil;M.wear=nil;M.loss=nil;M.shami=nil;M.kill_seen={};M.crate_touch=nil end
local function archive(h,now,result,source)
 local a=h.active
 a.result=result;a.result_source=source
 a.finished=now;a.elapsed=math.max(0,(a.exit_observed_at or a.loss_observed_at or now)-a.started)
 h.runs[#h.runs+1]=a;h.active=nil;M.reset()
end
local function auto_archive(h,now)
 local a=h.active
 if a.win_observed_at then archive(h,now,'win','victory exit')
 elseif a.loss_observed_at then archive(h,now,'loss',a.loss_source or 'loss receipt and exit')
 else archive(h,now,'unknown',a.exit_observed_at and 'unclassified exit' or 'no terminal receipt') end
end
function M.tick(c,now)
 local p=c.mog_rank;local h=p and p.bcnm;local a=h and h.active
 if not a or a.source~='observed entry' or p.owner~=a.owner or now<a.started then return false end
 local terminal=a.exit_observed_at or a.loss_observed_at
 if not terminal then
  if now-a.started<=3600 then return false end
 elseif now-terminal<12 or (not a.win_observed_at and not a.loss_observed_at and now-terminal<=loss_window) then return false
 elseif now-terminal<330 then
  -- Stay open for final recipient receipts, even after the result scene.
  if a.win_observed_at and #a.drops==0 then return false end
  for _,d in ipairs(a.drops)do if d.recipient=='Unresolved'then return false end end
 end
 auto_archive(h,now);return true
end
local function current(c,ctx,now)
 local h=M.ensure(c);local a=h.active
 if not a then return end
 if not ctx or ctx.owner~=R.ensure(c).owner or ctx.owner~=a.owner or M.live~=a.id then return end
 if ctx.zone~=a.zone or now<a.started or now-a.started>3600 then return end
 return a
end
function M.command(c,args,ctx,now)
 local h=M.ensure(c);local op=args[2];now=now or os.time()
 if not ctx or ctx.owner~=R.ensure(c).owner then return {'BCNM: character not ready.'},false end
 if op=='start' then
  if #h.runs>=1000 then return {'Ledger has 1000 runs. Existing history preserved; export before adding more.'},false end
  if h.active then return {'Finish the active run first: /pq bcnm finish win|loss|unknown'},false end
  local name=clean(table.concat(args,' ',3));if name=='' then name='Under Observation' end
  if name:lower()=='uo'then name='Under Observation'end
  h.serial=h.serial+1;h.active={id=h.serial,name=name,started=now,zone=ctx.zone,owner=ctx.owner,drops={},result='unknown',source='manual'}
  M.live=h.serial;M.pool={};M.seen={};M.kill_seen={};M.open[1]=true
  local rule=wins[name:lower()];M.win_arm=rule and rule.zone==ctx.zone and h.active or nil
  if rule and fresh(M.entry,ctx,now,1800) and M.entry.index==rule.index then
   h.active.entry_observed_at=M.entry.at
   if M.entry.worn==rule.orb then h.active.orb_used=orb_names[rule.orb] end
  elseif fresh(M.entry,ctx,now,1800) then
   M.win_arm=nil -- a different observed entry must not bind to the manual label
  end
  M.entry=nil;M.wear=nil;M.loss=nil
  return {'BCNM started: '..name..'. Start inside the battlefield before opening the chest. Finish after loot distributes.'},true
 elseif op=='finish' then
  local r=args[3];local a=h.active
  if not a then return {'No active BCNM run.'},false end
  if r=='observed' and not (a.win_observed_at or a.loss_observed_at) then return {'No fight result observed. Finish win, loss or unknown manually.'},false end
  if r~='win' and r~='loss' and r~='unknown' and r~='observed'then return {'Usage: /pq bcnm finish win|loss|unknown|observed'},false end
  local observed=r=='observed'
  a.result=observed and (a.win_observed_at and 'win' or 'loss') or r
  a.result_source=observed and (a.win_observed_at and 'victory exit' or a.loss_source or 'loss receipt and exit') or 'manual'
  a.finished=now;a.elapsed=math.max(0,now-a.started)
  h.runs[#h.runs+1]=a;h.active=nil;M.reset()
  return {'Saved '..a.name..': '..a.result..(observed and ' (observed result).' or ' (user-confirmed).')},true
 elseif op=='orb' then
  local seals=tonumber(args[3]);local name=clean(table.concat(args,' ',4))
  if not seals or seals%1~=0 or seals<0 or seals>999 or name==''then return {'Usage: /pq bcnm orb <seals spent> <orb name> (manual exchange record)'},false end
  if #h.orbs>=1000 then return {'Orb ledger full; history preserved.'},false end
  h.orbs[#h.orbs+1]={at=now,seals=seals,name=name,currency=seal_type[name:lower()],source='manual'};return {'Recorded orb exchange: '..name..', '..seals..' seals (manual).'},true
 elseif op=='resume' then
  local a=h.active;if not a or a.owner~=ctx.owner or a.zone~=ctx.zone or now<a.started or now-a.started>3600 then return {'No recent same-zone run to resume. Finish unknown and start a new run.'},false end
  M.live=a.id;M.pool={};M.seen={};M.win_arm=nil;return {'Loot capture resumed. Loot missed while unloaded cannot be recovered.'},false
 else M.open[1]=true;return {'BCNM ledger opened. /pq bcnm start uo | finish win|loss|unknown|observed | orb <seals> <orb name> | resume'},false end
end
local function source_entity(ctx,id,index)
 return id>=16777216 and math.floor(id/4096)%4096==ctx.zone and id%4096==index
end
local function crate(ctx,a,id,index)
 if not source_entity(ctx,id,index) then return false end
 if a.name:lower()=='under observation'then return uo_crates[id]==true end
 local n=ctx.entity_name and ctx.entity_name(index,id)
 return type(n)=='string' and n:lower():gsub('[^%w]','')=='armourycrate'
end
function M.touch(c,event,ctx,now)
 local a=current(c,ctx,now)
 if not a or not a.entry_observed_at or a.exit_observed_at then return end
 local e=P.read(event);if not e or e.id~=0x01A or e.size~=28 then return end
 local s=e.data
 for o=10,26,2 do if u(s,o,2)~=0 then return end end
 local id,index=u(s,4,4),u(s,8,2)
 if crate(ctx,a,id,index)then M.crate_touch={id=id,run=a,at=now} end
end
local function mark_crate(a,id,now)
 if a.crate_id then return false end
 a.crate_id=id;a.crate_opened_at=now
 local t=M.crate_touch
 if t and t.id==id and t.run==a and now>=t.at and now-t.at<=5 then a.crate_self_interaction=true end
 return true
end
local function observe_open(e,a,ctx,now)
 local s=e.data
 if not a.entry_observed_at or e.size~=20 or s:sub(13,16)~='open' then return false end
 local id,index=u(s,4,4),u(s,16,2)
 if u(s,8,4)~=id or u(s,18,2)~=index or not crate(ctx,a,id,index) then return false end
 return mark_crate(a,id,now)
end
local function observe_kill(e,a,ctx,now)
 if not a.entry_observed_at or a.exit_observed_at or a.crate_opened_at or e.size~=28 then return false end
 local s=e.data
 if u(s,24,2)~=6 then return false end
 local actor,id,index=u(s,4,4),u(s,8,4),u(s,22,2)
 if not ctx.names or not ctx.names[actor] or not source_entity(ctx,id,index) then return false end
 local rule=wins[a.name:lower()];if not rule then return false end
 local name
 if rule.zone==139 and rule.index==12 then name=uo_mobs[id]
 else
  local n=ctx.entity_name and ctx.entity_name(index,id)
  if type(n)=='string' and rule.mobs[n:lower():gsub('[^%w]','')] then name=n end
 end
 if not name then return false end
 M.kill_seen=M.kill_seen or {}
 a.kills=a.kills or {}
 local last=M.kill_seen[id]
 if M.seen[s] or (a.kill_count or 0)>=100 or last and (not rule.repeat_after or now-last<rule.repeat_after) then return false end
 M.kill_seen[id]=now;M.seen[s]=true;a.kill_count=(a.kill_count or 0)+1
 a.kills[name]=(a.kills[name] or 0)+1
 return true
end
local function observe_exit(e,a,ctx,now)
 if M.win_arm~=a or a.exit_observed_at or a.win_observed_at then return false end
 local s=e.data;local numbered=e.id==0x034
 if e.size~=(numbered and 52 or 20) then return false end
 local o=numbered and 40 or 8
 local scene=u(s,o+4,2)
 if scene~=32001 and scene~=32002 and scene~=32000 then return false end
 -- Scene context and text table must be the active player's current zone.
 -- The scene actor can be an NPC; the packet is received by the local player.
 if u(s,4,4)==0 or u(s,o+2,2)~=a.zone or u(s,o+8,2)~=a.zone or u(s,o+10,2)~=0 then return false end
 if scene~=32001 then
  -- On entry, the server can emit its numbered scene around the entry receipt.
  if scene==32000 and a.source=='observed entry' then return false end
  if scene==32002 and (numbered or u(s,o+6,2)~=0) then return false end
  -- A plain 32002 is also used for kicks. Do not call it a loss without
  -- the associated local receipt, which may arrive after the exit scene.
  if scene==32002 then
   a.exit_observed_at=now
   if a.entry_observed_at and fresh(M.loss,ctx,now,loss_window) and M.loss.run==a then
    M.loss=nil;M.win_arm=nil
    a.loss_observed_at=a.loss_observed_at or now
    a.loss_source=a.loss_source or 'loss receipt and exit'
   end
   return true
  end
  M.win_arm=nil;M.loss=nil
  return false
 end
 if not numbered or u(s,o+6,2)~=8 or u(s,24,4)~=a.zone or u(s,32,4)~=0 or u(s,36,4)~=0 then return false end
 if M.last_win and M.last_win[a.owner]==s then return false end
 M.win_arm=nil
 if u(s,28,4)~=wins[a.name:lower()].index then return false end
 M.last_win={[a.owner]=s}
 a.win_observed_at=now;a.exit_observed_at=now
 -- Clear time is a record field, not this run's time. Keep treasure capture.
 return true
end
local function receipt(e,ctx)
 if e.size~=64 or not ctx.self_id or not ctx.self_index then return end
 local s=e.data
 if u(s,4,4)~=ctx.self_id or u(s,24,2)~=ctx.self_index or s:sub(29)~=string.rep('\0',36) then return end
 return u(s,26,2)-32768,u(s,8,4),u(s,12,4),u(s,16,4),u(s,20,4)
end
-- Shami's 322 menu selection is a request, not proof. Only the matching
-- fresh self 6395 single-item receipt from the successful giveItem path counts.
function M.outgoing(c,event,ctx,now)
 local p=M.shami
 if not p then return end
 local e=P.read(event)
 if not e or e.id~=0x05B or e.size~=20 or not fresh(p,ctx,now,120) or ctx.owner~=R.ensure(c).owner then M.shami=nil;return end
 local s=e.data
 local mode,option=u(s,14,2),u(s,8,4)
 if u(s,4,4)~=17784905 or u(s,12,2)~=73 or u(s,16,2)~=246 or u(s,18,2)~=322 then M.shami=nil;return end
 if mode==1 and not p.choice then return end
 if mode~=0 or not exchange[option] or p.orb and p.orb~=exchange[option] then M.shami=nil;return end
 if not p.choice then p.choice=now;p.orb=exchange[option] end
end
local function special(c,e,ctx,now)
 local msg,p0,p1,p2,p3=receipt(e,ctx)
 if not msg then return false end
 if ctx.zone==246 then
  local p=M.shami
  if not p or not fresh(p,ctx,now,135) or not p.choice or now<p.choice or now-p.choice>15
    or not p.orb or p0~=p.orb.id or p1~=0 or p2~=0 or p3~=0 or (msg~=6395 and msg~=6387) then return false end
  M.shami=nil
  if msg~=6395 or M.last_purchase and M.last_purchase.owner==ctx.owner and M.last_purchase.raw==e.data then return false end
  local h=M.ensure(c)
  if #h.orbs>=1000 then return false end
  h.orbs[#h.orbs+1]={at=now,seals=p.orb.seals,name=p.orb.name,currency=p.orb.currency,source='Shami grant'}
  M.last_purchase={owner=ctx.owner,raw=e.data}
  return true
 end
 local venue=venues[ctx.zone];if not venue then return false end
 if msg==venue.wear and p0==0 and p1==0 and p2==0 and orb_names[p3] then
  M.wear={owner=ctx.owner,zone=ctx.zone,at=now,item=p3}
 elseif msg==venue.entry and p0==0 and p2==0 and p3==0 then
  if M.last_entry and M.last_entry.owner==ctx.owner and M.last_entry.raw==e.data then return false end
  M.last_entry={owner=ctx.owner,raw=e.data}
  local worn=fresh(M.wear,ctx,now,5) and M.wear.item or nil
  M.wear=nil;M.loss=nil
  local rule=by_entry[ctx.zone] and by_entry[ctx.zone][p1]
  local h=M.ensure(c);local old=h.active;local replaced=false
  if old and (old.source=='observed entry' or old.exit_observed_at) then
   auto_archive(h,now);old=nil;replaced=true
  end
  if not rule then M.win_arm=nil;return old==nil and h.active==nil and replaced end
  if old then
   if old.owner~=ctx.owner or old.zone~=ctx.zone or old.name:lower()~=rule.name:lower() then
    M.win_arm=nil;return false -- keep an explicitly started manual log
   end
   old.entry_observed_at=now;M.win_arm=old
   if worn==rule.orb then old.orb_used=orb_names[worn] end
   return true
  end
  if #h.runs>=1000 then return false end
  h.serial=h.serial+1
  local a={id=h.serial,name=rule.name,started=now,entry_observed_at=now,zone=ctx.zone,owner=ctx.owner,
   drops={},kills={},result='unknown',source='observed entry'}
  if worn==rule.orb then a.orb_used=orb_names[worn] end
  h.active=a;M.live=a.id;M.win_arm=a;M.pool={};M.seen={};M.kill_seen={};M.crate_touch=nil
  return true
 elseif (msg==venue.cleanup or msg==venue.timeout) and p0==0 and p1==0 and p2==0 and p3==0 then
  M.entry=nil;M.wear=nil
  local a=current(c,ctx,now)
  if a and M.win_arm==a and a.entry_observed_at and not a.win_observed_at and not a.loss_observed_at
    and (not a.exit_observed_at or now>=a.exit_observed_at and now-a.exit_observed_at<=loss_window) then
   -- Phoenix sends the party-fallen message only from the LOST cleanup
   -- branch, not at first KO (when a group may still recover). An event can
   -- be absent if the client is already busy. Timeout alone stays pending.
   if msg==venue.cleanup or a.exit_observed_at then
    a.loss_observed_at=now
    a.loss_source=msg==venue.cleanup and 'party wipe cleanup' or 'loss receipt and exit'
    if a.exit_observed_at then M.win_arm=nil end
    M.loss=nil;return true
   end
   if M.loss and M.loss.run==a then return false end
   M.loss={owner=ctx.owner,zone=ctx.zone,at=now,run=a}
  end
 end
 return false
end
function M.incoming(c,event,ctx,now)
 now=now or os.time()
 if not ctx or ctx.owner~=R.ensure(c).owner then return false end
 local e=P.read(event);if not e then return false end
 if e.id==0x02A then return special(c,e,ctx,now) end
 if e.id==0x032 or e.id==0x034 then
  if ctx.zone==246 then
   M.shami=nil
   local s=e.data
   if e.id==0x034 and e.size==52 and u(s,4,4)==17784905 and u(s,40,2)==73
    and u(s,42,2)==246 and u(s,44,2)==322 and u(s,46,2)==8 and u(s,48,2)==246 and u(s,50,2)==0 then
    M.shami={owner=ctx.owner,zone=ctx.zone,at=now}
   end
   return false
  end
  local a=current(c,ctx,now)
  if a then return observe_exit(e,a,ctx,now) end
  -- A terminal exit without an active ledger invalidates the last entry.
  local o=e.id==0x034 and 40 or 8
  if e.size==(o==40 and 52 or 20) and u(e.data,o+2,2)==ctx.zone then
   local scene=u(e.data,o+4,2)
   if scene==32001 or scene==32002 then M.entry=nil;M.wear=nil end
  end
  return false
 end
 local a=current(c,ctx,now);if not a then return false end
 if e.id==0x029 then return observe_kill(e,a,ctx,now) end
 if e.id==0x038 then return observe_open(e,a,ctx,now) end
 if e.id~=0x0D2 and e.id~=0x0D3 then return false end
 local s=e.data;if type(s)~='string' or #s~=60 or e.size and e.size~=60 or e.data_modified and e.data_modified~=s then return false end
 local head=u(s,0,2);if head%512~=e.id or math.floor(head/512)*4~=60 then return false end
 local slot=s:byte(21);if slot>9 then return false end
 if e.id==0x0D2 then
  local item=u(s,16,2);local qty=u(s,4,4)
  if s:byte(22)~=0 then
   local prior=M.pool[slot];if prior and (prior.record.item~=item or prior.record.qty~=qty or u(prior.raw,24,4)~=u(s,24,4))then M.pool[slot]=nil end
   return false
  end
  local src,index=u(s,8,4),u(s,18,2)
  local from_crate=s:byte(23)==1 and a.entry_observed_at and crate(ctx,a,src,index)
  if a.source=='observed entry' and not from_crate then M.pool[slot]=nil;return false end
  if from_crate and a.crate_id and a.crate_id~=src then M.pool[slot]=nil;return false end
  if item==0 or qty<1 or qty>255 then M.pool[slot]=nil;return false end
  local old=M.pool[slot];if old and old.raw==s then return false end
  if #a.drops>=100 or M.seen[s]then return false end
  M.seen[s]=true
  if from_crate then mark_crate(a,src,now) end
  local d={item=item,qty=qty,at=now,recipient='Unresolved',evidence=from_crate and 'Armoury Crate' or 'live treasure pool'}
  a.drops[#a.drops+1]=d;M.pool[slot]={record=d,raw=s};return true
 end
 local judge=s:byte(22);if judge<1 or judge>3 then return false end
 local p=M.pool[slot];if not p or M.seen[s] then return false end
 local d=p.record;if now<d.at or now-d.at>300 then M.pool[slot]=nil;return false end
 -- Phoenix trophy resolution: LootPoint encodes -1 for a failed grant.
 -- The empty-recipient emitter uses WinError (2); retain enum 3 as a
 -- terminal unawarded shape if there is no recipient.
 local id,point=u(s,4,4),u(s,14,2)
 if u(s,8,4)~=0 or u(s,16,2)~=0 or u(s,18,2)~=0 then return false end
 if judge==1 and id>0 and point==0 then
  local winner=s:sub(23,38):match('^([A-Za-z]+)')
  d.recipient_id=id;d.recipient=ctx.names and ctx.names[id] or winner or ('Player ID '..id)
 elseif judge==2 and id>0 and point==65535 then
  d.recipient='Award failed'
 elseif (judge==2 or judge==3) and id==0 and point==0 then
  d.recipient='Not awarded'
 else return false end
 M.pool[slot]=nil;M.seen[s]=true
 return true
end
function M.context(core,settings,mode)
 local ctx=require('fame').context(core,settings);if not ctx then return end;ctx.names={}
 if mode=='receipt' then
  pcall(function()
   local mm=core:GetMemoryManager();local p=mm:GetParty()
   local id,index=p:GetMemberServerId(0),p:GetMemberTargetIndex(0)
   if type(index)=='number' and index>=1 and index<2048 and mm:GetEntity():GetServerId(index)==id then
    ctx.self_id=id;ctx.self_index=index
   end
  end)
  return ctx
 end
 if mode=='scene' then return ctx end
 ctx.entity_name=function(index,id)
  local ok,n=pcall(function()
   local e=core:GetMemoryManager():GetEntity()
   if e:GetServerId(index)==id then return e:GetName(index) end
  end)
  return ok and n or nil
 end
 if mode=='target' then return ctx end
 pcall(function()local p=core:GetMemoryManager():GetParty();for i=0,17 do local id=p:GetMemberServerId(i);local n=p:GetMemberName(i);if id and id>0 and type(n)=='string' and n~='' then ctx.names[id]=clean(n)end end end)
 return ctx
end
-- A rollup of finished receipts only. It does not infer a win from an item.
local memo=setmetatable({},{__mode='k'})
function M.by_fight(c)
 local h=M.ensure(c);local cached=memo[h.runs]
 if cached and cached.count==#h.runs and cached.last==h.runs[#h.runs] then return cached.rows end
 local rows,by_name={},{}
 for _,r in ipairs(h.runs)do
  if type(r)=='table'and type(r.name)=='string'and r.name~=''then
   local name=r.name:lower();local row=by_name[name]
   if not row then
    row={name=wins[name] and (wins[name].name or r.name) or r.name,win=0,loss=0,unknown=0,crate_units=0,items={}}
    by_name[name]=row;rows[#rows+1]=row
   end
   local result=r.result=='win' and 'win' or r.result=='loss' and 'loss' or 'unknown'
   row[result]=row[result]+1
   if type(r.drops)=='table'then
    for _,d in ipairs(r.drops)do
     if type(d)=='table'and d.evidence=='Armoury Crate'and type(d.item)=='number'and d.item>=1 and d.item<=65535 and d.item%1==0
      and type(d.qty)=='number'and d.qty>=1 and d.qty<=255 and d.qty%1==0 then
      row.crate_units=row.crate_units+d.qty;row.items[d.item]=(row.items[d.item] or 0)+d.qty
     end
    end
   end
  end
 end
 table.sort(rows,function(a,b)return a.name:lower()<b.name:lower()end)
 memo[h.runs]={count=#h.runs,last=h.runs[#h.runs],rows=rows}
 return rows
end
function M.lines(c,item_name)
 local h=M.ensure(c);local lines={};local w,l=0,0
 for _,r in ipairs(h.runs)do if r.result=='win'then w=w+1 elseif r.result=='loss'then l=l+1 end end
 lines[#lines+1]=string.format('%d recorded runs | %d wins | %d losses | %d unknown',#h.runs,w,l,#h.runs-w-l)
 if h.active then lines[#lines+1]='ACTIVE: '..h.active.name..(M.live==h.active.id and ' (capture armed; same zone only)' or ' (capture paused; /pq bcnm resume)')end
 local function show(r)
  local result=r.result
  if r==h.active and r.win_observed_at then result='win observed; awaiting finish'
  elseif r==h.active and r.loss_observed_at then result='loss observed; awaiting finish'
  elseif r.result_source=='victory exit' then result='win (observed victory exit)'
  elseif r.result_source=='loss receipt and exit' then result='loss (observed exit and loss message)' end
  if r.result_source=='party wipe cleanup' then result='loss (observed party wipe and ejection notice)' end
  local used=r.orb_used or (r.star_orb_used and 'Star Orb')
  if used then result=result..' | own '..used..' used' end
  lines[#lines+1]=string.format('#%d %s | %s | %s',r.id,r.name,result,os.date('%Y-%m-%d %H:%M',r.started))
  if r.crate_opened_at then lines[#lines+1]=r.crate_self_interaction and '  Own crate interaction matched to reward roll.' or '  Armoury Crate opening observed.' end
  if r.kill_count then lines[#lines+1]='  Confirmed party defeats observed: '..r.kill_count end
  for _,d in ipairs(r.drops)do lines[#lines+1]='  '..(item_name and item_name(d.item) or ('Item '..d.item))..' x'..d.qty..' -> '..d.recipient end
 end
 if h.active then show(h.active)end
 for i=math.max(0,#h.runs-M.page*20),math.max(1,#h.runs-M.page*20-19),-1 do show(h.runs[i])end
 lines[#lines+1]='Orb exchanges (latest 20):'
 for i=#h.orbs,math.max(1,#h.orbs-19),-1 do local o=h.orbs[i];lines[#lines+1]=o.name..' | '..o.seals..' '..(o.currency or seal_type[o.name:lower()] or 'seals (type unrecorded)')..' | '..os.date('%Y-%m-%d %H:%M',o.at)..(o.source=='Shami grant' and ' (observed Shami exchange)' or ' (manual)')end
 return lines
end
function M.draw(imgui,c,item_name,ctx,save)
 if not M.open[1]then return end
 if imgui.Begin('BCNM Run Ledger',M.open)then
  local function action(args)local lines,changed=M.command(c,args,ctx,os.time());M.notice=table.concat(lines,' ');if changed then save()end end
  local h=M.ensure(c)
  imgui.TextWrapped('Automatic recording is on for recognized fights. Just enter and play.')
  if M.notice then imgui.TextWrapped(M.notice)end
  imgui.Separator()
  imgui.TextWrapped('Results by BCNM')
  local rows=M.by_fight(c)
  if #rows==0 then imgui.TextWrapped('No completed runs recorded yet.')end
  for _,r in ipairs(rows)do
   imgui.TextWrapped(string.format('%s: %d wins | %d losses | %d unknown | %d crate items',r.name,r.win,r.loss,r.unknown,r.crate_units))
  end
  if imgui.CollapsingHeader('Crate loot by fight##bcnm_loot')then
   local any=false
   for _,r in ipairs(rows)do
    if r.crate_units>0 and imgui.CollapsingHeader(r.name..'##bcnm_loot_fight')then
     local ids={};for id in pairs(r.items)do ids[#ids+1]=id end;table.sort(ids)
     for _,id in ipairs(ids)do imgui.TextWrapped((item_name and item_name(id) or ('Item '..id))..' x'..r.items[id])end
    end
    if r.crate_units>0 then any=true end
   end
   if not any then imgui.TextWrapped('No verified crate items on completed runs yet.')end
   imgui.TextWrapped('Final recipients appear in the individual run when their awards were observed.')
  end
  require('bcnm_fight_guides').draw(imgui,M.fight_supported)
  if h.active and not current(c,ctx,os.time())then imgui.TextWrapped('Recording paused. See Manual fallback if you need to close this run.')end
  if imgui.CollapsingHeader('Manual fallback##bcnm_manual')then
   imgui.TextWrapped('Only for missed entries or results. Normal runs do not need these controls.')
   if not h.active then
    if ctx and imgui.Button('Start Under Observation')then action({'bcnm','start','uo'})end
    if ctx then
     imgui.SameLine();if imgui.Button("Start The Worm's Turn")then action({'bcnm','start',"The Worm's Turn"})end
    end
   else
    local a=h.active
    if (a.win_observed_at or a.loss_observed_at) and imgui.Button(a.win_observed_at and 'Finish: Observed Win' or 'Finish: Observed Loss')then
     action({'bcnm','finish','observed'})
    end
    if imgui.Button('Finish: Win')then action({'bcnm','finish','win'})end
    imgui.SameLine();if imgui.Button('Finish: Loss')then action({'bcnm','finish','loss'})end
    imgui.SameLine();if imgui.Button('Finish: Unknown')then action({'bcnm','finish','unknown'})end
   end
   imgui.TextWrapped('/pq bcnm start <fight name> | /pq bcnm finish win, loss, or unknown')
  end
  if imgui.Button('Newer runs')then M.page=math.max(0,M.page-1)end
  imgui.SameLine();if imgui.Button('Older runs')then M.page=math.min(math.max(0,math.floor((#M.ensure(c).runs-1)/20)),M.page+1)end
  for _,line in ipairs(M.lines(c,item_name))do imgui.TextWrapped(line)end

 end
 imgui.End()
end
return M
