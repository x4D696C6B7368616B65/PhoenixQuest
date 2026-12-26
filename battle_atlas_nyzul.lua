-- Normal Nyzul Investigation (1-100), pinned Phoenix 197a6cf.
-- settings/default/main.lua NYZUL_ENABLED=false; the Sage's offer checks it.
-- Public source is not deployment evidence. See globals/nyzul.lua,
-- nyzul/floor_generation.lua, Rune_of_Transfer_Start/Rune_of_Transfer,
-- instance 7704, IDs.lua, TALKNUMWORK2/TALKNUMWORK/EVENTNUM constructors.
local Packet=require('packet_event')
local Party=require('battle_atlas_party')
local M={zone=77,revision='197a6cf3092fa21bb08c41b8a24c1358b875bed0'}
local function int(x,a,b)return type(x)=='number'and x==x and x%1==0 and x>=a and x<=b end
local function u16(s,o)local a,b=s:byte(o+1,o+2);return a+b*256 end
local function u32(s,o)local a,b,c,d=s:byte(o+1,o+4);return a+b*256+c*65536+d*16777216 end
local function zeros(s,start)return s:sub(start)==string.rep('\0',#s-start+1)end
local costs={0,500,550,600,650,700,750,800,850,900,1000,1100,1200,1300,1400,1500,1600,1700,1800,1900}
local ordinary='Random objective: defeat all, one specified enemy, specified group or enemy leader; activate lamps (identity, simultaneous or ordered); occasional free floor; occasional gear restrictions.'
local bosses={[20]='Adamantoise, Behemoth or Fafnir',[40]='Adamantoise, Behemoth or Fafnir',
 [60]='Cerberus, Hydra or Khimaira',[80]='Cerberus, Hydra or Khimaira',[100]='Cerberus, Hydra or Khimaira'}
-- Era reference only: Gamer Escape Nyzul Isle Investigation, Nyzul Armor.
-- The pinned Phoenix boss mixin sets DropID(0) at all five boss floors.
local armor={[20]={'Askar Gambieras','Denali Gamashes','Goliard Clogs'},[40]={'Askar Dirs','Denali Kecks','Goliard Trews'},
 [60]={'Askar Manopolas','Denali Wristbands','Goliard Cuffs'},[80]={'Askar Korazin','Denali Jacket','Goliard Saio'},
 [100]={'Askar Zucchetto','Denali Bonnet','Goliard Chapeau'}}
local weapons={'WAR Sturdy Axe','MNK Burning Fists','WHM Werebuster',"BLM Mage's Staff",'RDM Vorpal Sword',
 'THF Swordbreaker','PLD Brave Blade','DRK Death Sickle','BST Double Axe','BRD Dancing Dagger','RNG Killer Bow',
 'SAM Windslicer','NIN Sasuke Katana','DRG Radiant Lance','SMN Scepter Staff','BLU Wightslayer',
 'COR Quicksilver','PUP Inferno Claws','DNC Main Gauche','SCH Elder Staff'}
local unknown='Default locked (NYZUL_ENABLED=false); deployment unverified'
local entrance='If enabled: registered mercenary (past Immortal Sentries; Lv50+ Assault guidance); ID Tag from Rytaal (Whitegate K-10), Nyzul orders from Sorrowful Sage (Whitegate L-10); each entrant needs orders. Enter via Runic Seal in Alzadaal Undersea Ruins. Orders consumed on entry. 30 min, Lv75 recommended, 3–6 original-era party; pinned instance checks each entrant’s orders, not a minimum party size. Deployed party limits unverified.'
local sessions=setmetatable({},{__mode='k'})
-- Reset abandons only the unclassified session; zoning never implies a win.
function M.reset(c)if c then sessions[c]=nil else sessions=setmetatable({},{__mode='k'})end end
local function rank(c)return type(c)=='table'and type(c.mog_rank)=='table'and c.mog_rank or nil end
local function ledger(c,owner,create)
 local p=rank(c)
 if not p or type(owner)~='string'or owner==''or p.owner~=owner then return end
 local h=type(p.nyzul)=='table'and p.nyzul or nil
 if h and h.owner==owner then
  if create then
   if type(h.runs)~='table'then h.runs={}end
   if type(h.objectives)~='table'then h.objectives={}end
   if not int(h.serial,0,2147483647)then h.serial=0 end
  end
  return h
 end
 if create then h={owner=owner,runs={},objectives={},serial=0};p.nyzul=h;return h end
end
local function session(c,owner)
 local s=sessions[c]
 if not s or s.owner~=owner then s={owner=owner,seen={}};sessions[c]=s end
 return s
end
local function identity(ctx,now)
 if type(ctx)~='table'or ctx.zone~=M.zone or not int(ctx.self_id,1,4294967295)or not int(ctx.self_index,1,4095)
  or type(ctx.owner)~='string'or not int(now,0,4102444800)then return end
 local id,name=ctx.owner:match('^(%d+):([A-Za-z]+)$')
 if tonumber(id)~=ctx.self_id or not name or #name<3 or #name>15 then return end
 return name
end
local function special(e,ctx)
 local s=e.data
 if e.size~=64 or u32(s,4)~=ctx.self_id or u16(s,24)~=ctx.self_index or not zeros(s,29)then return end
 return u16(s,26)-32768,u32(s,8),u32(s,12),u32(s,16),u32(s,20)
end
local function named(e,ctx,name)
 local s=e.data
 if e.size~=112 or u32(s,4)~=ctx.self_id or u16(s,8)~=ctx.self_index or u16(s,12)~=4
  or u16(s,14)~=0 or s:sub(33,64)~=name..string.rep('\0',32-#name)or not zeros(s,65)then return end
 return u16(s,10)-32768,u32(s,16),u32(s,20),u32(s,24),u32(s,28)
end
-- Starting rune's exact event94 bitmask reveals only a five-floor group.
local function menu(e)
 if e.size~=52 then return end
 local s=e.data
 if u32(s,4)~=17093430 or u16(s,40)~=17093430%4096 or u16(s,42)~=M.zone or u16(s,44)~=94
  or u16(s,46)~=8 or u16(s,48)~=M.zone or u16(s,50)~=0
  or u32(s,8)~=879 or u32(s,16)~=1 or u32(s,24)~=100 or u32(s,28)~=200 or u32(s,32)~=300 then return end
 local mask=u32(s,36)
 for g=0,20 do if mask==4294967296-2^(g+2)then return g*5,u32(s,12)end end
end
local special_ids={[7368]=true,[7503]=true,[7502]=true,[7324]=true,[6398]=true,[6399]=true}
function M.wants(e)
 if type(e)~='table'or type(e.data)~='string'then return false end
 if e.id==0x027 and #e.data>=112 and e.size==112 then local id=u16(e.data,10)-32768;return id==7313 or id==7504 end
 if e.id==0x02A and #e.data>=64 and e.size==64 then
  local id=u16(e.data,26)-32768
  return special_ids[id]and (id~=6398 and id~=6399 or u32(e.data,8)==879 or u32(e.data,8)==880 or u32(e.data,8)==878)or false
 end
 if e.id==0x034 and #e.data>=52 and e.size==52 then return u32(e.data,4)==17093430 and u16(e.data,44)==94 end
 return false
end
local function remember(s,e,now)
 local prior=s.seen[e.data]
 if prior and (now<prior or now-prior<=4)then return false end
 for raw,at in pairs(s.seen)do if now>=at and now-at>4 then s.seen[raw]=nil end end
 s.seen[e.data]=now;return true
end
local function live(s,now)
 local r=s.run
 if r and now>=r.started and now-r.started<=1900 then return r end
end
local function add_floor(r,floor)
 if not r then return end
 for _,v in ipairs(r.floors)do if v==floor then return end end
 r.floors[#r.floors+1]=floor
end
local function archive(h,s,r,ctx,now,kind,source)
 if #h.runs>=1000 or h.serial>=2147483647 then s.run=nil;return false end
 h.serial=h.serial+1;r.id=h.serial;r.result=kind;r.result_source=source;r.finished=now;r.elapsed=math.max(0,now-r.started)
 if kind=='win'then r.observed=true;r.win_observed_at=now;Party.capture(r,ctx,'victory',now)end
 h.runs[#h.runs+1]=r;s.run=nil;return true
end
function M.incoming(c,event,ctx,now)
 local e=Packet.read(event);local name=identity(ctx,now)
 if not e or not name or not M.wants(e)or not rank(c)or rank(c).owner~=ctx.owner then return false end
 local msg,p0,p1,p2,p3
 if e.id==0x027 then msg,p0,p1,p2,p3=named(e,ctx,name)
 elseif e.id==0x02A then msg,p0,p1,p2,p3=special(e,ctx)
 else
  local lower,tokens=menu(e);if lower==nil then return false end
  local h=ledger(c,ctx.owner,true);local s=session(c,ctx.owner)
  if not remember(s,e,now)then return false end
  h.disk={lower=lower,upper=math.min(100,lower+4),at=now,source='starting rune menu',tokens=tokens}
  h.disk_seen=true;return true
 end
 if not msg then return false end
 local accepted=(msg==7313 and p0==51 and p1==0 and p2==0 and p3==0)
 or (msg==7504 and int(p0,1,100)and p1==p0 and p2==0 and p3==0)
 or (msg==7368 and int(p0,1,100)and p1==0 and p2==0 and p3==0)
 or (msg==7503 and p0==879 and int(p1,1,100)and p2==0 and p3==0)
 or (msg==7502 and int(p0,0,1000000)and p1==0 and p2==0 and p3==0)
 or (msg==7324 and p0==10 and p1==10 and p2==0 and p3==0)
 or ((msg==6398 or msg==6399)and (p0==879 or p0==880 or p0==878)and p1==0 and p2==0 and p3==0)
 if not accepted then return false end
 local h=ledger(c,ctx.owner,true);local s=session(c,ctx.owner)
 if not remember(s,e,now)then return false end
 local r=live(s,now)
 if msg==7313 or msg==6399 and p0==878 then
  -- Both messages are exact entry receipts for this instance; coalesce paired.
  if r and now-r.started<=10 then return false end
  r={name='Nyzul Isle Investigation',owner=ctx.owner,zone=M.zone,started=now,entry_observed_at=now,
   source='observed entry',entry_source=msg==7313 and 'mission 51 commence' or 'Nyzul orders consumed',floors={},drops={}}
  s.run=r;Party.capture(r,ctx,'entry',now);h.entry_seen=now;return true
 elseif msg==7504 then
  if not r then return false end
  r.first_floor_observed=r.first_floor_observed or p0;r.current_floor=p0;return false
 elseif msg==7368 then
  -- Floor objective complete is not a successful exit nor disc save.
  h.objectives[tostring(p0)]={at=now}
  if r then add_floor(r,p0);r.last_floor_observed=p0 end
  return true
 elseif msg==7503 then
  h.disk={lower=p1,upper=p1,at=now,source='personal floor-save receipt'};h.disk_seen=true
  h.highest_recorded=math.max(int(h.highest_recorded,0,100)and h.highest_recorded or 0,p1)
  if r then r.saved_floor=p1 end
  return true
 elseif msg==7502 then
  if not r then return false end
  r.tokens=p0;return archive(h,s,r,ctx,now,'win','Nyzul successful token exit')
 elseif msg==7324 then
  if not r then return false end
  return archive(h,s,r,ctx,now,'loss','Nyzul mission failure receipt')
 elseif p0==879 then
  h.disk_seen=msg==6398;if msg==6399 then h.disk=nil end;return true
 elseif p0==880 then
  -- Grant proves key award, not current disc floor or a successful exit;
  -- RUNIC_DISK_SAVE=false resets the disk on the eligible floor-100 award.
  h.runic_key={received=msg==6398,at=now}
  if msg==6398 and r then r.runic_key_award=true end
  if msg==6398 then h.disk=nil end
  return true
 end
 return false
end
function M.summary(ctx)
 local c=ctx and ctx.config;local p=rank(c);local h=p and ledger(c,ctx.owner or p.owner,false)
 if not h then return {status='Personal disc unknown; no observed Nyzul receipts',availability=unknown}end
 local d=h.disk;local label
 if d and int(d.lower,0,100)and int(d.upper,d.lower,100)then
  label=d.lower==d.upper and ('Recorded through floor '..d.lower..' (last observed save)')or
   ('Recorded floor group: '..d.lower..'–'..d.upper..' (last menu; exact floor unknown)')
 else label=h.disk_seen and 'Runic Disc observed; current checkpoint unknown' or 'Personal disc unknown' end
 if h.runic_key and h.runic_key.received then label=label..' | Runic Key award observed' end
 return {status=label,availability=h.entry_seen and 'Personal entry observed; current deployment status unverified' or unknown,
  highest_recorded=h.highest_recorded}
end
function M.rows(ctx)
 local c=ctx and ctx.config;local p=rank(c);local h=p and ledger(c,ctx.owner or p.owner,false)
 local d=h and h.disk;local summary=M.summary(ctx)
 -- One index pass per atlas build: don't scan the full run history 100 times.
 local index={}
 for _,r in ipairs(h and type(h.runs)=='table'and h.runs or {})do
  if type(r)=='table'and r.owner==h.owner and type(r.floors)=='table'then
   local seen={}
   for _,floor in ipairs(r.floors)do if int(floor,1,100)and not seen[floor]then
    seen[floor]=true;local b=index[floor]or{runs={},count=0};index[floor]=b
    b.runs[#b.runs+1]=r;if r.result=='win'and r.observed==true then b.count=b.count+1 end
   end end
  end
 end
 local out={}
 for floor=1,100 do
  local start=math.floor((floor-1)/5)*5+1;local boss=bosses[floor]
  local b=index[floor];local count=b and b.count or 0
  local direct=h and type(h.objectives)=='table'and h.objectives[tostring(floor)]
  local status='Unrecorded / status unknown'
  if direct then status='Objective witnessed (save/exit tracked separately)'end
  if count>0 then status='Floor objective in '..count..' successful observed run(s)'end
  if d and int(d.lower,0,100)and int(d.upper,d.lower,100)then
   local disc=floor<=d.lower and 'Covered by last personal disc observation' or
    floor<=d.upper and 'Within uncertain last recorded floor group' or 'Beyond last observed disc group'
   status=(direct or count>0)and status..' | '..disc or disc
  end
  local drops={}
  if boss then for _,n in ipairs(armor[floor])do drops[#drops+1]=n..' (era reference only; Phoenix armor not implemented in pinned source)'end end
  if floor==100 then
   drops[#drops+1]='Runic Key (eligible personal disc: saved floor + 1 >= start)'
   drops[#drops+1]='One random Vigil Weapon (source attempt); diskholder job weapon conditionally added'
  else drops[#drops+1]='Vigil Weapon chance 20% per qualifying NM when ENABLE_VIGIL_DROPS is on' end
  local detail=(boss and ('Boss: '..boss..'. Classic armor by slot is reference only; pinned boss mixin sets DropID(0).')or ordinary)..
   ' Starts are 1, 6, 11, ... 96. The rune operator pays the selected start fee only. Tokens start at 200 per floor, increase by 10 every five floors, reduced by 10% per party member beyond three; additional penalties may apply. Exit via active Rune of Transfer after a floor objective to save when eligible; timeout is not a save. Public default saves for all eligible disc holders; deployment can restrict credit to the starter. '..
   (floor==100 and ('Floor 100 key award does not prove exit/save. Vigil weapons: '..table.concat(weapons,', ')..'. ')or '')..entrance
  out[#out+1]={id=string.format('nyzul:%03d',floor),name=string.format('Nyzul Floor %03d',floor),group='nyzul',
   floor=floor,tier=math.ceil(floor/20),checkpoint=floor%5==0,boss=boss~=nil,start_floor=start,
   disk_covered=d and int(d.lower,0,100)and floor<=d.lower or false,objective_observed=not not direct,
   cost=string.format('%s tokens at start %d',costs[math.ceil(floor/5)],start),
   level='75 recommended; uncapped normal instance',players='3–6 original-era; min unverified',
   drops=drops,detail=detail,availability=summary.availability,status=status,wins=count>0 and count or nil,runs=b and b.runs or {}}
 end
 return out
end
return M
