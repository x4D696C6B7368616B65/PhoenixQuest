-- Passive, fail-closed charmed-pet deaths. See CHARMED_PET_DEATH_SOURCE_PROOF.json.
-- The delayed 0x029 death message follows detach and is never an ownership proof.
local R=require('mog_rank');local S=require('mastery');local P=require('packet_event')
local M={};local int,u=S.integer,S.u
function M.reset()M.owner=nil;M.zone=nil;M.config=nil;M.now=nil;M.active=nil;M.charm=nil;M.sync=nil;M.seen={}end
M.reset()
local function clear()M.active=nil;M.charm=nil;M.sync=nil end
local function ready(c,ctx,now)
 local owner=R.ensure(c).owner
 if c~=M.config or owner~=M.owner or ctx and ctx.zone~=M.zone then M.reset();M.config=c;M.owner=owner;M.zone=ctx and ctx.zone end
 if type(owner)~='string' or not ctx or ctx.owner~=owner or not int(ctx.zone,1,511) or not int(now,0,4102444800)
  or ctx.pet==nil or not require('pet_journal').ensure(c).enabled[1] or M.now and now<M.now then clear();return end
 M.now=now
 if M.charm and now-M.charm.at>10 then M.charm=nil end
 if M.sync and not M.active and now-M.sync.at>10 then M.sync=nil end
 if M.active and ctx.pet~=M.active.id then clear()end
 return tonumber(owner:match('^(%d+):'))
end
local function monster(id,zone)return int(id,16777216,4294967295) and math.floor(id/4096)%4096==zone and int(id%4096,1,2047)end
local function remember(map,key,now)
 if map[key]then return false end
 local n,oldest,at=0
 for k,t in pairs(map)do
  if not int(t,0,4102444800) or now<t or now-t>600 then map[k]=nil
  else n=n+1;if not at or t<at then oldest,at=k,t end end
 end
 if n>=128 and oldest then map[oldest]=nil end
 map[key]=now;return true
end
local function activate(ctx)
 local a,b=M.charm,M.sync
 if a and b and a.id%4096==b.index and ctx.pet==a.id and math.abs(a.at-b.at)<=10 then
  M.active={id=a.id,index=b.index};M.charm=nil
 end
end
function M.summary(c,now)
 local g=require('pet_journal').ensure(c);local day=g.death_day
 return {total=g.counts.charmed_death or 0,today=type(day)=='table' and day.key==require('rank_clock').day(now or os.time()) and int(day.count,0,2147483647) and day.count or 0}
end
local function record(c,event,now)
 local g=require('pet_journal').ensure(c);local key=require('sha256')(M.owner..':'..M.zone..':'..event.data)
 g.death_receipts=type(g.death_receipts)=='table' and g.death_receipts or {}
 if not remember(g.death_receipts,key,now)then return false end
 local day=require('rank_clock').day(now)
 if type(g.death_day)=='table' and type(g.death_day.key)=='string' and day<g.death_day.key then return false end
 if type(g.death_day)~='table' or g.death_day.key~=day then g.death_day={key=day,count=0}end
 if not int(g.death_day.count,0,2147483647)then g.death_day.count=0 end
 g.counts.charmed_death=math.min(2147483647,g.counts.charmed_death+1)
 g.death_day.count=math.min(2147483647,g.death_day.count+1);g.since=g.since or now
 require('activity_xp').award(c,'charmed_death',now,key)
 return true
end
function M.refresh(c,ctx,now)if ready(c,ctx,now)then activate(ctx)end;return false end
function M.outgoing(c,event,ctx,now)
 if not ready(c,ctx,now)then return false end
 local s=S.packet(event,0x01A,28)
 if s and u(s,10,2)==9 and ({[52]=true,[71]=true,[85]=true})[u(s,12,4)]then clear()end
 return false
end
function M.incoming(c,event,ctx,now)
 local own=ready(c,ctx,now);if not own then return false end
 local e=P.read(event);if not e then clear();return false end
 if e.id==0x068 then
  local s=e.data
  if (#s~=28 and #s~=44) or s:byte(5)%64~=4 then clear();return false end
  if u(s,8,4)~=own then return false end
  if not int(ctx.self_index,1,2047) or u(s,6,2)~=ctx.self_index then clear();return false end
  local message_size=math.floor(u(s,4,2)/64)
  local index=u(s,12,2)
  if #s~=44 or not int(message_size,25,44) or not int(index,1,2047) or s:byte(15)>100 then clear();return false end
  if M.active and M.active.index~=index then clear()end
  if M.charm and M.charm.id%4096~=index then M.charm=nil end
  M.sync={index=index,at=now};activate(ctx)
  if M.active and s:byte(15)>0 then M.active.zero_at=nil end
 elseif e.id==0x00E then
  local s=e.data;if #s~=72 and #s~=88 then clear();return false end
  activate(ctx)
  local id=u(s,4,4);local index=u(s,8,2)
  local watched=M.active and id==M.active.id or M.charm and id==M.charm.id
   or M.sync and monster(id,ctx.zone) and id%4096==M.sync.index
  if watched then
   local mask=s:byte(11)
   if index~=id%4096 or math.floor(mask/32)%2==1
    or math.floor(mask/4)%2==1 and (math.floor(s:byte(40)/8)%2~=1 or s:byte(31)>100)then clear()
   elseif M.active and math.floor(mask/4)%2==1 then
    -- Source GetHPP is zero iff HP is zero; living HP is rounded up to >=1.
    -- Require the same update to retain the player-master bit. The generic
    -- action Defeated flag alone also covers scripted despawn and is unsafe.
    if s:byte(31)>0 then M.active.zero_at=nil
    elseif remember(M.seen,'hp:'..require('sha256')(s),now)then M.active.zero_at=now end
   end
  end
 elseif e.id==0x028 then
  local a=require('observed_action').parse(e,true);if not a then clear();return false end
  activate(ctx)
  local relevant=a.actor==own and a.category==6 and ({[52]=true,[71]=true,[85]=true})[a.ability]
  if not relevant and M.active and a.category==1 then
   for _,target in ipairs(a.targets)do if target.id==M.active.id then relevant=true;break end end
  end
  if not relevant then return false end
  local digest=require('sha256')(e.data)
  if not remember(M.seen,digest,now)then return false end
  if a.actor==own and a.category==6 then
   if a.ability==71 or a.ability==85 then clear();return false end
   if a.ability==52 and (#a.targets~=1 or #a.targets[1].results~=1)then clear();return false end
   if a.ability==52 and #a.targets==1 and #a.targets[1].results==1 then
    local target=a.targets[1]
    if target.results[1].message==136 and monster(target.id,ctx.zone)then
     M.active=nil
     if M.sync and M.sync.index~=target.id%4096 then M.sync=nil end
     M.charm={id=target.id,at=now};activate(ctx)
    else clear()end
   end
  end
  -- Category 1 uses info as combat flags. Other categories overload these bits
  -- for animations/rolls and must never be interpreted as a death receipt here.
  activate(ctx)
  local active=M.active
  if active and active.zero_at and now>=active.zero_at and now-active.zero_at<=3 and a.category==1 and a.actor~=own and a.actor~=active.id and monster(a.actor,ctx.zone) and ctx.pet==active.id then
   for _,target in ipairs(a.targets)do if target.id==active.id then
    for _,r in ipairs(target.results)do
     if (r.message==1 or r.message==67) and int(r.info,0,31) and r.info%2==1 and r.value>0 then
      clear();return record(c,e,now)
     end
    end
   end end
  end
 end
 return false
end
return M
