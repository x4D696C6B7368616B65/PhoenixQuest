-- Phoenix Assault Atlas: factual catalog and own-character passive receipts.
-- Source pin 197a6cf3092fa21bb08c41b8a24c1358b875bed0:
-- scripts/enum/assault.lua, globals/assault/{data,container,npc_handler,loot}.lua,
-- modules/phoenix/lua/quests/assault_limits.lua, scripts/assaults/*, sql/instance_list.sql,
-- scripts/globals/appraisal.lua and each assault zone IDs.lua.
-- Public Phoenix guide: https://wiki.phoenix-xi.com/Assault (PSC-only launch scope).
-- A completed quest-log bitmap records historical successful Rytaal reports, not
-- wins per run, the party, or proof of today's attempt.
local M={}
local Packet=require('packet_event')
local Party=require('battle_atlas_party')
local areas={
 {name='Leujaoam Sanctum',npc='Yahsra (Whitegate L-10)',armband='Nareema (Caedarva Mire K-9)',zone=69,
  names={'Leujaoam Cleansing','Orichalcum Survey','Escort Professor Chanoix','Shanarha Grass Conservation','Counting Sheep','Supplies Recovery','Azure Experiments','Imperial Code','Red Versus Blue','Bloody Rondo'},
  shops={'Stoic Earring — 3,000 AP','Unfettered Ring — 5,000 AP','Tempered Chain — 8,000 AP','Potent Belt — 10,000 AP','Miraculous Cape — 10,000 AP','Yigit Bulawa — 10,000 AP','Imperial Bhuj — 15,000 AP','Pahluwan Patas — 15,000 AP','Amir Kolluks — 15,000 AP','Pahluwan Qalansuwa — 20,000 AP','Yigit Seraweels — 20,000 AP'}},
 {name='Mamool Ja Training Grounds',npc='Isdebaaq (Whitegate L-10)',armband='Daswil (Bhaflau Thickets staging point)',zone=66,
  names={'Imperial Agent Rescue','Preemptive Strike','Sagelord Elimination','Breaking Morale','The Double Agent','Imperial Treasure Retrieval','Blitzkrieg','Marids in the Mist','Azure Ailments','The Susanoo Shuffle'},
  shops={'Antivenom Earring — 3,000 AP','Ebullient Ring — 5,000 AP','Enlightened Chain — 8,000 AP','Spectral Belt — 10,000 AP','Bullseye Cape — 10,000 AP','Storm Tulwar — 15,000 AP','Imperial Neza — 15,000 AP','Storm Tabar — 15,000 AP','Yigit Gages — 20,000 AP','Amir Boots — 20,000 AP','Pahluwan Seraweels — 20,000 AP'}},
 {name='Lebros Cavern',npc='Famad (Whitegate L-10)',armband='Waudeen (Mount Zhayolm staging point)',zone=63,
  names={'Excavation Duty','Lebros Supplies','Troll Fugitives','Evade and Escape','Siegemaster Assassination','Apkallu Breeding','Wamoura Farm Raid','Egg Conservation','Operation Black Pearl','Better Than One'},
  shops={'Insomnia Earring — 3,000 AP','Hale Ring — 5,000 AP','Chivalrous Chain — 8,000 AP','Precise Belt — 10,000 AP','Intensifying Cape — 10,000 AP','Imperial Pole — 15,000 AP','Doombringer — 15,000 AP','Sayosamonji — 15,000 AP','Pahluwan Dastanas — 20,000 AP','Yigit Crackows — 20,000 AP','Amir Korazin — 20,000 AP'}},
 {name='Periqia',npc='Lageegee (Whitegate L-9)',armband='Nahshib (Caedarva Mire I-9)',zone=56,
  names={'Seagull Grounded','Requiem','Saving Private Ryaaf','Shooting Down the Baron','Building Bridges','Stop the Bloodshed','Defuse the Threat','Operation Snake Eyes','Wake the Puppet','The Price Is Right'},
  shops={'Vision Earring — 3,000 AP','Unyielding Ring — 5,000 AP','Fortified Chain — 8,000 AP','Resolute Belt — 10,000 AP','Bushido Cape — 10,000 AP','Khanjar — 15,000 AP','Hotarumaru — 15,000 AP','Imperial Gun — 15,000 AP','Amir Puggaree — 20,000 AP','Pahluwan Crackows — 20,000 AP','Yigit Gomlek — 20,000 AP'}},
 {name='Ilrusi Atoll',npc='Bhoy Yhupplo (Whitegate L-9)',armband='Meyaada (Arrapago Reef staging point)',zone=55,
  names={'Golden Salvage','Lamia No.13','Extermination','Demolition Duty','Searat Salvation','Apkallu Seizure','Lost and Found','Deserter','Desperately Seeking Cephalopods',"Bellerophon\'s Bliss"},
  shops={'Velocity Earring — 3,000 AP','Garrulous Ring — 5,000 AP','Grandiose Chain — 8,000 AP','Hurling Belt — 10,000 AP','Invigorating Cape — 10,000 AP','Imperial Kaman — 15,000 AP','Storm Zaghnal — 15,000 AP','Storm Fife — 15,000 AP','Yigit Turban — 20,000 AP','Amir Dirs — 20,000 AP','Pahluwan Khazagand — 20,000 AP'}},
}
local ranks={'Private Second Class','Private First Class','Superior Private','Lance Corporal','Corporal','Sergeant','Sergeant Major','Chief Sergeant','Second Lieutenant','First Lieutenant'}
local known={
 [1]={level=50,points=1000,instance=6900,objective='Clear the 15 Leujaoam Worms; then use the release rune.',drops={"??? Ring (70%); possible Archer’s Ring or Imperial Ring","??? Box (30%)","Remedy; Hi-Potion +3 (chance)"}},
 [11]={level=60,points=1100,instance=6600,objective='Free agent Brujeel from the selected cell; clear the blocking gate and find the correct hatch.',drops={'??? Ring (70%); possible Ether Ring or Storm Ring','??? Box (30%)','Hi-Potion +2; Hi-Potion Tank (50%)'}},
 [21]={level=50,points=1100,instance=6300,objective='Break all five Brittle Rocks.',drops={'??? Earring (70%); possible Reraise Earring or Storm Loop','??? Box (30%)','Remedy (90% and 20% separate groups); Hi-Potion +3 (40% and 20% groups)'}},
 [31]={level=70,points=1100,instance=5601,objective='Escort Excaliace to the holding area (F-11); protect him and maintain escort proximity.',drops={'??? Gloves (45%); possible Storm Manopolas, Bronze Mittens +1, Leather Gloves, Cotton Gloves or Cuffs','??? Box (30%)','??? Sword (13%); possible Gust Claymore, Uchigatana +1 or Kosetsusamonji','??? Polearm (12%); Spark Spear','Hi-Potion +3; Hi-Potion Tank (33%); Hi-Reraiser (17%); Hi-Ether Tank (12%)'}},
 [32]={level=70,points=1000,instance=5602,objective='Clear the 18 qualifying undead (excluding wyvern pets). Implementation exists but Phoenix caps missions at PSC.',drops={'??? Box (40%)','??? Gloves (20%)','??? Polearm (20%)','??? Axe (20%)','Hi-Potion +3 (50%); Hi-Ether Tank (10%); Hi-Reraiser (50%)'}},
 [41]={level=60,points=1100,instance=5500,objective='Find and open the chest with the golden figurehead; decoy chests and hostile fish may complicate the search.',drops={'??? Earring (70%); possible Heims Earring or Storm Earring','??? Box (30%); possible Willow Fishing Rod or Little Worm','Remedy; Hi-Potion +3 (chance)'}},
}
local catalog={}
for a,area in ipairs(areas)do
 for rank,name in ipairs(area.names)do
  local id=(a-1)*10+rank
  catalog[id]={id=id,name=name,area=area,rank=rank,source=known[id]}
 end
end
catalog[51]={id=51,name='Nyzul Isle Investigation',separate=true}
catalog[52]={id=52,name='Nyzul Isle Uncharted Area Survey',separate=true,post_era=true}
M.catalog=catalog
local function int(v,a,b)return type(v)=='number' and v==v and v%1==0 and v>=a and v<=b end
local function valid_owner(o)
 if type(o)~='string'then return false end
 local id,n=o:match('^(%d+):([%a]+)$')
 return id and int(tonumber(id),1,4294967295) and tostring(tonumber(id))==id and #n<=32
end
local function same_owner(c,state,o)
 return type(c)=='table' and type(state)=='table' and state.bound_config==c and state.owner==o and valid_owner(o)
end
local function u16(s,o)local a,b=s:byte(o+1,o+2);return a+b*256 end
local function u32(s,o)local a,b,d,e=s:byte(o+1,o+4);return a+b*256+d*65536+e*16777216 end
local function to_hex(s)return (s:gsub('.',function(c)return string.format('%02x',c:byte())end))end
local function from_hex(s)
 if type(s)~='string' or #s~=32 or s:find('[^0-9a-f]')then return end
 return (s:gsub('..',function(v)return string.char(tonumber(v,16))end))
end
local function bit(mask,id)return type(mask)=='string' and #mask==16 and math.floor(mask:byte(math.floor(id/8)+1)/2^(id%8))%2==1 or false end
local sessions=setmetatable({},{__mode='k'})
-- Admission generations belong to the decoder state/seen table, not an overlay
-- session; clearing transient UI state cannot resurrect an already accepted packet.
local admitted=setmetatable({},{__mode='k'})
function M.reset(c)if c then sessions[c]=nil else sessions=setmetatable({},{__mode='k'})end end
function M.zone_changed(c)
 local s=sessions[c];if s then s.current=nil;s.current_seen=nil;s.active=nil;s.zone_serial=(s.zone_serial or 0)+1;s.terminal=nil;s.last_entry=nil;s.last_win=nil end
end
local function live(c,state,o)
 if not same_owner(c,state,o) then return end
 local s=sessions[c]
 if not s or s.owner~=o or s.state~=state then s={owner=o,state=state,zone_serial=0};sessions[c]=s end
 return s
end
-- Save only exact owner-bound receipts. Do not initialize storage while browsing.
local function own_record(c,o,create)
 if not valid_owner(o)then return end
 local p=c.assault_atlas
 if p==nil and create then p={schema=1,owners={}};c.assault_atlas=p end
 if type(p)~='table' or p.schema~=1 or type(p.owners)~='table' then return end
 local r=p.owners[o]
 if r==nil and create then r={owner=o,runs={}};p.owners[o]=r end
 if type(r)~='table' or r.owner~=o or type(r.runs)~='table' or #r.runs>1000 then return end
 return r
end
-- Host calls ONLY after its existing journal admission/identity checks and
-- actual detector ingestion succeeded. The original detector stores only the
-- quest half; cross-check its exact accepted half + fresh generation here.
function M.journal(c,state,event,o,now)
 if not same_owner(c,state,o) or not int(now,0,4102444800)then return false end
 local e=Packet.read(event)
 if not e or e.id~=0x056 or e.size~=40 then return false end
 local port=u16(e.data,36);if port~=0x80 and port~=0xC0 then return false end
 local s=live(c,state,o);if not s then return false end
 local seen=state.seen and state.seen[port]
 if not int(seen,1,2147483647) then return false end
 local lane=port==0x80 and state.active or state.completed
 if type(lane)~='table' or lane[0x80]~=e.data:sub(5,20) or port==0xC0 and (state.saved or {})[0x80] then return false end
 local receipt=admitted[state]
 if not receipt or receipt.seen~=state.seen or receipt.owner~=o then
  receipt={seen=state.seen,owner=o,ports={}};admitted[state]=receipt
 end
 if receipt.ports[port] and seen<=receipt.ports[port] then return false end
 receipt.ports[port]=seen
 if port==0x80 then
  local id=u32(e.data,20)
  if not int(id,0,127)then return false end
  if s.current~=id then
   if s.active and s.active.mission_id~=id then s.active=nil end
   s.terminal=nil
  end
  s.current=id;s.current_seen=seen;s.current_at=now
  return false -- transient active status only
 end
 s.complete_seen=seen;s.complete=e.data:sub(21,36);s.complete_at=now
 local r=own_record(c,o,true);if not r then return false end
 local hex=to_hex(s.complete)
 if r.completed==hex then return false end
 r.completed=hex;r.completed_at=now
 return true
end
-- The six source implementations have exact unique zone+start message IDs.
-- No broad English chat parsing or generic points-gain inference.
local message_by_zone={}
for id,k in pairs(known)do
 local area=catalog[id].area;local z=area.zone
 local m=message_by_zone[z]
 if not m then
  local offset=z==63 and 7366 or 7467
  m={offset=offset,start={},points=z==63 and 7431 or 7532,failed=z==63 and 7428 or 7529}
  message_by_zone[z]=m
 end
 m.start[m.offset+id]=id
end
function M.wants(event)
 if not event or event.id~=0x02A or event.size~=64 then return false end
 local e=Packet.read(event);if not e or e.size~=64 then return false end
 local msg=u16(e.data,26)-32768
 for _,m in pairs(message_by_zone)do if m.start[msg] or msg==m.points or msg==m.failed then return true end end
 return false
end
local function receipt(e,ctx)
 if type(ctx)~='table' or not valid_owner(ctx.owner) or not int(ctx.zone,1,511)
  or not int(ctx.self_id,1,4294967295)or not int(ctx.self_index,1,4095)
  or tonumber(ctx.owner:match('^(%d+):'))~=ctx.self_id then return end
 local raw=e.data
 if u32(raw,4)~=ctx.self_id or u16(raw,24)~=ctx.self_index or raw:sub(29)~=string.rep('\0',36)then return end
 return u16(raw,26)-32768,u32(raw,8),u32(raw,12),u32(raw,16),u32(raw,20)
end
local function possible_points(base,p)
 for n=1,6 do
  local points=base-base*math.max((n-3)*0.1,0)
  for leader=0,1 do for first=0,1 do
   if p==math.floor(points*(leader==1 and 1.1 or 1)*(first==1 and 1.5 or 1))then return true end
  end end
 end
 return false
end
local function duplicate_record(r,mission,now,msg,p,started)
 for i=#r.runs,math.max(1,#r.runs-8),-1 do
  local x=r.runs[i]
  if type(x)=='table' and x.mission_id==mission and int(x.finished,0,4102444800)
    and now>=x.finished and now-x.finished<=90 and x.receipt_message==msg and x.points==p
    and (started==nil or started<=x.finished)then return true end
 end
 return false
end
function M.incoming(c,state,event,ctx,now)
 if type(ctx)~='table' or not same_owner(c,state,ctx.owner) or not int(now,0,4102444800)then return false end
 local e=Packet.read(event);if not e or e.id~=0x02A or e.size~=64 then return false end
 local rules=message_by_zone[ctx.zone];if not rules then return false end
 local msg,a,b,d,f=receipt(e,ctx);if not msg then return false end
 local s=live(c,state,ctx.owner);if not s then return false end
 local id=rules.start[msg]
 if id then
  if a~=id or b~=0 or d~=0 or f~=0 or (s.current~=nil and s.current~=id) then return false end
  if s.last_entry and s.last_entry.zone==ctx.zone and s.last_entry.mission==id and now>=s.last_entry.at and now-s.last_entry.at<=5 then return false end
  if s.active and s.active.mission_id==id and s.active.zone==ctx.zone and now>=s.active.started and now-s.active.started<=1800 then return false end
  s.last_entry={zone=ctx.zone,mission=id,at=now};s.terminal=nil
  local run={owner=ctx.owner,zone=ctx.zone,mission_id=id,name=catalog[id].name,source='observed entry',started=now,entry_observed_at=now,drops={}}
  Party.capture(run,ctx,'entry',now)
  if not same_owner(c,state,ctx.owner) or sessions[c]~=s then return false end
  s.active=run
  return false -- no saved result until a matching terminal receipt
 end
 local run=s.active
 if run and (run.owner~=ctx.owner or run.zone~=ctx.zone or now<run.started or now-run.started>1900)then s.active=nil;run=nil end
 -- An AP award can be retained after an addon reload if the current own
 -- Assault journal freshly identifies this exact zone. No entry is invented.
 id=run and run.mission_id or s.current
 local info=id and known[id]
 if not info or catalog[id].area.zone~=ctx.zone or s.current~=nil and s.current~=id then return false end
 if s.terminal then return false end
 local result
 if msg==rules.points and b==0 and d==0 and f==0 and possible_points(info.points,a)then result='win'
 elseif msg==rules.failed and a==10 and b==10 and d==0 and f==0 and run then result='loss'
 else return false end
 local r=own_record(c,ctx.owner,true);if not r or #r.runs>=1000 then return false end
 if duplicate_record(r,id,now,msg,result=='win' and a or nil,run and run.started) then return false end
 if not run then
  if result~='win' or not s.current_seen then return false end
  run={owner=ctx.owner,zone=ctx.zone,mission_id=id,name=catalog[id].name,source='observed victory only',drops={}}
 end
 run.observed=true;run.result=result;run.result_source=result=='win' and 'Rune of Release AP award' or 'mission failed message'
 run.finished=now;run.receipt_message=msg
 if result=='win'then run.points=a;run.win_observed_at=now;Party.capture(run,ctx,'victory',now)end
 if run.started then run.elapsed=now-run.started end
 if not same_owner(c,state,ctx.owner) or sessions[c]~=s then return false end
 r.runs[#r.runs+1]=run;s.active=nil;s.terminal=true
 return true
end
local function owner_for(ctx)
 local c=ctx and ctx.config
 local s=ctx and ctx.state
 local o=s and s.owner
 if same_owner(c,s,o) then return c,o,sessions[c] and sessions[c].owner==o and sessions[c].state==s and sessions[c] or nil end
end
function M.rows(ctx)
 local c,o,s=owner_for(ctx)
 local r=c and own_record(c,o,false)
 local mask=s and s.complete or r and from_hex(r.completed)
 local groups={}
 if r then for _,run in ipairs(r.runs)do
  if type(run)=='table' and run.owner==o and catalog[run.mission_id] and run.observed==true and
    (run.result=='win' or run.result=='loss') and int(run.finished,0,4102444800)then
   local t=groups[run.mission_id] or {};groups[run.mission_id]=t;t[#t+1]=run
  end
 end end
 local out={}
 for id=1,52 do
  local item=catalog[id];local source=item.source
  local row={id='assault:'..id,mission_id=id,name=item.name,group='assault',drops={},runs=groups[id] or {},
    cost='1 ID tag each + 50 Imperial Standing from opener',players='One party, max 6; live minimum unverified'}
  local status
  if mask then row.journal_cleared=bit(mask,id);status=row.journal_cleared and 'Historical clear recorded (total wins unknown)' or 'No reported clear in journal'
   if not (s and s.complete)then status=status..' — saved journal' end
  else status='Awaiting own Assault journal' end
  if s and s.current==id then status='Currently assigned — '..status end
  row.status=status
  local wins=0;for _,run in ipairs(row.runs)do if run.result=='win'then wins=wins+1 end end
  if #row.runs>0 then row.wins=wins;row.status=row.status..' | '..wins..' observed win(s)' end
  if item.separate then
   row.availability=item.post_era and 'Post-75 era; not an offered Phoenix PSC operation' or 'Separate Nyzul content — availability unverified'
   row.cost='Separate entry flow; not verified';row.level='Not verified';row.players='Not verified'
   row.detail='Assault log ID '..id..' exists, but ordinary Phoenix PSC counters do not offer this operation. No current deployment availability or rewards are asserted.'
  else
   row.area=item.area.name;row.rank=ranks[item.rank]
   row.availability=item.rank==1 and 'Offered on Phoenix — Private Second Class' or 'Locked on Phoenix — '..row.rank
   row.level=source and ('50+ entry; suggested '..source.level) or '50+ system minimum; mission not available'
   row.shop_rewards=item.rank==1 and item.area.shops or nil
   row.detail=item.area.name..' • '..row.rank..'. '
   if source then
    row.base_points=source.points;row.max_points=math.floor(source.points*1.1*1.5)
    row.drops=source.drops
    row.detail=row.detail..source.objective..' '
      ..'Base '..source.points..' AP; up to '..row.max_points..' with first-clear and leader bonuses. '
      ..'100 AP on entry is included in total; each member above 3 reduces base by 10%. '
   else row.detail=row.detail..'Published Phoenix only permits PSC. No usable instance reward table for this rank is verified. ' end
   if item.rank==1 then
    row.detail=row.detail..'Reach ToAU after Immortal Sentries, level 50+ on every entrant. Rytaal (Whitegate K-10) issues the tag; '..item.area.npc..' assigns orders. Opener buys armband from '..item.area.armband..'. Choose no cap/70/60/50, 30 minutes. '
    row.detail=row.detail..'Open lockbox before release; appraisal unavailable below suggested level. First clear +5 promotion points, repeats +1, then report to Rytaal. Area AP buys gear, not battle drops. Minimum party size is configurable (source default 1; era 3); no alliance.'
   elseif id~=32 then row.cost='Not currently available';row.players='Not currently available' end
  end
  out[#out+1]=row
 end
 return out
end
return M
