-- Read-only host adapter. Never sends packets, commands, spells, or movement.
-- A complete pinned source audit is supplied outside the runtime. Native game
-- validation remains pending; uncertain raise provenance is kept unclassified.
local J=require('job_life');local S=require('mastery');local P=require('packet_event')
local int,u=S.integer,S.u;local M={departure_timeout=10};local sessions=setmetatable({},{__mode='k'})
local function session(c,settings)
 local owner=require('journal_cache').owner(settings);local g=J.ensure(c)
 if not owner or owner~=g.owner then M.reset(c);return nil end
 local s=sessions[c]
 if not s or s.owner~=owner then s={owner=owner,seen={},count=0};sessions[c]=s end
 return s
end
function M.reset(c)
 if c then sessions[c]=nil;J.reset(c)else sessions=setmetatable({},{__mode='k'});J.reset()end
end
function M.context(core,settings)
 local ctx=require('fame').context(core,settings);if not ctx then return nil end
 local ok,index=pcall(function()
  local mm=core:GetMemoryManager();local ix=mm:GetParty():GetMemberTargetIndex(0)
  if not int(ix,1,2047) or mm:GetEntity():GetServerId(ix)~=tonumber(ctx.owner:match('^(%d+):'))then return nil end
  return ix
 end)
 if not ok or not index or not int(ctx.main_job,1,18)then return nil end
 ctx.self_index=index;return ctx
end
local function clear(s)
 s.health=nil;s.death=nil;s.home=nil;s.offer=nil;s.homepoint=nil;s.stat_candidate=nil
end
function M.invalid(c)
 local s=sessions[c];if s then clear(s)end;J.invalidate(c)
end
function M.unavailable(c,now)
 M.invalid(c);return J.suspend(c,now)
end
local function fresh(s,e,now)
 if not int(now,0,4102444800) or s.now and now<s.now then return false end
 s.now=now
 local digest=require('sha256')(e.data)
 if s.seen[digest]then return false end
 -- Bounded per-session replay window. Death receipt hashes additionally persist
 -- in the owner-bound counter ledger; the living/dead pair is never reused.
 for k,at in pairs(s.seen)do if now-at>120 then s.seen[k]=nil;s.count=s.count-1 end end
 if s.count>=1024 then clear(s);J.invalidate(s.config);return false end
 s.seen[digest]=now;s.count=s.count+1;return true,digest
end
local function matched_death(c,s,ctx,now)
 local d,h=s.death,s.health
 if not d or not h or h.alive or h.zone~=ctx.zone or d.zone~=ctx.zone
  or h.job~=d.job or ctx.main_job~=d.job
  or now<h.at or now<d.at or now-h.at>3 or now-d.at>3 then return false end
 s.death=nil
 local changed=J.death(c,ctx,d.digest,now)
 if changed then
  s.homepoint=nil
  local candidate=s.stat_candidate
  if candidate and candidate.receipt==d.digest and candidate.job==d.job and now>=candidate.at and now-candidate.at<=3 then
   s.homepoint={zone=candidate.zone,receipt=d.digest,at=candidate.at}
  end
 end
 s.stat_candidate=nil;return changed
end
local function own_name(owner)return owner:match('^%d+:(.+)$')end
local function home_stable(c,s,ctx,now)
 local h=s.home;local pending=J.ensure(c).pending
 if h and (not pending or pending.receipt~=h.receipt)then s.home=nil;return false end
 if not h or not h.arrival or not ctx or ctx.owner~=s.owner or ctx.zone~=h.zone
  or ctx.self_index~=h.arrival.index
  or now<h.at or now-h.at>J.arrival_timeout or now<h.arrival.at then return false end
 -- Both server transition packets plus current authenticated destination are
 -- required; HomePoint may restore HP before SendToZone itself fails.
 local changed=J.home_arrival(c,s.owner,h.zone,now)
 changed=J.observe(c,ctx,true,now) or changed
 s.home=nil;return changed
end
function M.refresh(c,core,settings,now)
 local s=session(c,settings)
 if not s then return J.stop(c)end;s.config=c
 if not int(now,0,4102444800) or s.now and now<s.now then clear(s);s.now=nil;return J.suspend(c,now)end
 s.now=now
 local ctx=M.context(core,settings)
 if not ctx then return J.suspend(c,now)end
 if not J.ensure(c).pending and not s.death and (not s.health or s.health.alive)then
  local ok,hp=pcall(function()return core:GetMemoryManager():GetParty():GetMemberHP(0)end)
  local after=ok and M.context(core,settings)
  if int(hp,1,2147483647) and after and after.owner==ctx.owner and after.zone==ctx.zone
   and after.main_job==ctx.main_job and after.main_level==ctx.main_level and after.self_index==ctx.self_index then J.baseline(c,ctx,now)end
 end
 if s.home and now-s.home.at>J.arrival_timeout then s.home=nil end
 local changed=home_stable(c,s,ctx,now)
 changed=J.tick(c,now) or changed
 return changed
end
function M.incoming(c,event,core,settings,now)
 local s=session(c,settings);if not s then return J.stop(c)end;s.config=c
 if not int(now,0,4102444800) or s.now and now<s.now then clear(s);s.now=nil;return J.suspend(c,now)end
 local e=P.read(event);if not e then M.invalid(c);return false end
 local own=tonumber(s.owner:match('^(%d+):'));local raw,a,ctx
 -- Filter wire structure and own relevance before hashing/replay accounting or
 -- native context reads. Other actors' combat must not exhaust our own window.
 if e.id==0x028 then
  local n=#e.data
  if n<20 or n>1020 or n%4~=0 or u(e.data,5,4)~=own then return false end
  a=require('job_life_packet').action(e)
  if not a or a.actor~=own or a.category~=4 or a.ability~=0 or #a.targets~=1
   or a.targets[1].id~=own or #a.targets[1].results~=1 then return false end
  local animation=a.targets[1].results[1].animation
  if animation~=511 and animation~=512 and animation~=496 and animation~=847 then return false end
 elseif e.id==0x029 then
  raw=S.packet(e,0x029,28)
  if not raw or u(raw,8,4)~=own or (u(raw,24,2)~=20 and u(raw,24,2)~=97)then return false end
 elseif e.id==0x037 then
  raw=S.packet(e,0x037,96);if not raw or u(raw,36,4)~=own then return false end
 elseif e.id==0x0F9 then
  raw=S.packet(e,0x0F9,12)
  if not raw or u(raw,4,4)~=own or u(raw,10,2)~=1 then return false end
 elseif e.id==0x061 then
  raw=S.packet(e,0x061,112);if not raw or not int(u(raw,74,2),1,511)then return false end
 elseif e.id==0x00B then
  raw=S.packet(e,0x00B,28);if not raw then M.invalid(c);return false end
 elseif e.id==0x00A then
  raw=S.packet(e,0x00A,260)
  if not raw or u(raw,4,4)~=own or raw:sub(133,148):match('^[^%z]*')~=own_name(s.owner)then
   s.home=nil;J.invalidate(c);return J.suspend(c,now)
  end
 else return false end
 -- Preserve the original own-candidate replay fence even when native context
 -- is unavailable. Otherwise that same packet could become new proof after a
 -- loading gap. Index/job checks still gate all state changes below.
 local yes,digest=fresh(s,e,now);if not yes then return false end
 if e.id~=0x00B and e.id~=0x00A then
  ctx=M.context(core,settings);if not ctx then return J.suspend(c,now)end
  if e.id==0x029 and u(raw,22,2)~=ctx.self_index or e.id==0x0F9 and u(raw,8,2)~=ctx.self_index then return false end
  if e.id==0x061 and (raw:byte(13)~=ctx.main_job or raw:byte(14)~=ctx.main_level)then return false end
 end
 if e.id==0x00B then
  local state=raw:byte(5)
  if state~=2 then clear(s);return J.stop(c)end
  local pending=J.ensure(c).pending
  if s.home and pending and s.home.receipt==pending.receipt and not s.home.departed and u(raw,24,4)==0 and now>=s.home.at and now-s.home.at<=M.departure_timeout then s.home.departed=now
  else s.home=nil;J.invalidate(c)end
  s.health=nil;s.death=nil;s.offer=nil
  return J.suspend(c,now)
 elseif e.id==0x00A then
  local h=s.home;local pending=J.ensure(c).pending
  if not raw or not h or not pending or pending.receipt~=h.receipt or not h.departed or u(raw,4,4)~=own or raw:sub(133,148):match('^[^%z]*')~=own_name(s.owner)
   or not int(u(raw,8,2),1,2047) or h.arrival and u(raw,8,2)~=h.arrival.index or not int(u(raw,48,4),1,511) or h.zone and u(raw,48,4)~=h.zone or not int(raw:byte(31),1,100) or raw:byte(32)==3
   or now<h.departed or now-h.at>J.arrival_timeout then
   s.home=nil;J.invalidate(c);return J.suspend(c,now)
  end
  h.zone=u(raw,48,4);h.arrival=h.arrival or {at=now,index=u(raw,8,2)};return home_stable(c,s,M.context(core,settings),now)
 end
 if e.id==0x061 then
  local p=J.ensure(c).pending;local d=s.death
  if p and s.health and not s.health.alive and s.health.zone==ctx.zone and now>=s.health.at and now-s.health.at<=15 then
   s.homepoint={zone=u(raw,74,2),receipt=p.receipt,at=now}
  elseif d and d.zone==ctx.zone and d.job==ctx.main_job and now>=d.at and now-d.at<=3 then
   -- Die queues its message before XP-loss stats, but status may follow later.
   -- Bind this candidate only when the same death receipt becomes confirmed.
   s.stat_candidate={zone=u(raw,74,2),job=ctx.main_job,receipt=d.digest,at=now}
  end
  return false
 elseif e.id==0x037 then
  if math.floor(u(raw,84,2)/32768)%2==1 then
   -- Monstrosity has a different death/return menu, not this main-job flow.
   clear(s);return J.stop(c)
  end
  local hpp,animation=raw:byte(43),raw:byte(49)
  local alive=hpp>0 and hpp<=100 and animation~=3
  local dead=hpp==0 and animation==3
  if not alive and not dead then M.invalid(c);return false end
  if dead and s.home and s.home.arrival and now>=s.home.arrival.at then
   -- An older alive arrival must not override a newer death observation.
   s.home=nil;J.invalidate(c)
  end
  s.health={alive=alive,zone=ctx.zone,job=ctx.main_job,at=now}
  local changed=J.observe(c,ctx,alive,now)
  return matched_death(c,s,ctx,now) or changed
 elseif e.id==0x029 then
  s.death={at=now,zone=ctx.zone,job=ctx.main_job,digest=digest}
  return matched_death(c,s,ctx,now)
 elseif e.id==0x0F9 then
  s.offer={at=now,zone=ctx.zone}
  -- This packet does not encode source. Never count or classify an offer.
  return false
 elseif e.id==0x028 then
  -- Actual successful Raise animation. Original raiser is absent. External
  -- casts may report success without replacing an existing Reraise offer, so
  -- source attribution remains fail-closed until independently proved.
  return J.raise_success(c,ctx,'unknown',now)
 end
 return false
end
function M.outgoing(c,event,core,settings,now)
 local s=session(c,settings);if not s then return J.stop(c)end;s.config=c
 if not int(now,0,4102444800) or s.now and now<s.now then clear(s);s.now=nil;return J.suspend(c,now)end
 local e=P.read(event);if not e then M.invalid(c);return false end
 if e.id==0x0E7 then clear(s);return J.stop(c)end
 if e.id~=0x01A then return false end
 local raw=S.packet(e,0x01A,28)
 if not raw then M.invalid(c);return false end
 local action=u(raw,10,2)
 if action==0x0D or action==0x13 then
  if s.home then s.home=nil;J.invalidate(c)end
  return false
 end
 -- SendResRdy (0x14) is normal loading/spawn sync, not competing travel.
 -- Other unrelated actions are not treated as transfer attempts by name.
 if action~=0x0B then return false end
 if u(raw,12,4)~=0 then s.home=nil;J.invalidate(c);return false end
 local ctx=M.context(core,settings)
 if not ctx then M.invalid(c);return false end
 local pending=J.ensure(c).pending;local hp=s.homepoint
 if not pending then return false end
 local zone=hp and hp.receipt==pending.receipt and int(hp.zone,1,511) and now>=hp.at and hp.zone or nil
 -- Exact HomepointMenu + successful server transfer is the ordinary source-
 -- backed flow. Fresh same-episode stats are an optional destination cross-
 -- check, not a requirement: ordinary no-XP-loss deaths may emit no stats.
 if not s.home or s.home.receipt~=pending.receipt then s.home={at=now,zone=zone,receipt=pending.receipt}end
 J.home_request(c,ctx,zone,now);return false
end
return M
