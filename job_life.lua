-- Passive own-player death episodes. Stored counts are owner-bound and never XP.
-- The host adapter is the only runtime producer of observations. Missing cause
-- is deliberately unknown, never guessed from weakness, HP, or a Raise offer.
local S=require('mastery');local R=require('mog_rank');local D=require('job_life_data')
local M={data=D,max_episode=7200,max_gap=15,arrival_timeout=120,revival_grace=3}
local int=S.integer
local sessions=setmetatable({},{__mode='k'})
local keys={'deaths','revivals','raises','reraises','bloodwarps','unknown'}
-- Older builds included HP-only transitions in "revivals", so that field
-- alone is not evidence of a completed Raise. Preserve it for old saves.
function M.confirmed_revivals(row)
 if type(row)~='table'then return 0 end
 if int(row.confirmed_revivals,0,2147483647)then return row.confirmed_revivals end
 return math.min(2147483647,
  (int(row.raises,0,2147483647)and row.raises or 0)
  +(int(row.reraises,0,2147483647)and row.reraises or 0))
end
local function valid_owner(v)return type(v)=='string' and v:match('^%d+:[^:]+$')~=nil end
function M.ensure(c)
 local p=R.ensure(c);local g=p.job_life
 if type(g)~='table' or g.owner~=p.owner then g={owner=p.owner,by_job={}};p.job_life=g end
 if type(g.by_job)~='table'then g.by_job={}end
 if type(g.receipts)~='table'then g.receipts={}end
 if type(g.enabled)~='table' or type(g.enabled[1])~='boolean'then g.enabled={true}end
 if not int(g.serial,0,2147483647)then g.serial=0 end
 for j=1,18 do
  local k=tostring(j);local row=g.by_job[k]
  if type(row)~='table'then row={};g.by_job[k]=row end
  for _,key in ipairs(keys)do if not int(row[key],0,2147483647)then row[key]=0 end end
 end
 local pnd=g.pending
 if pnd~=nil and (type(pnd)~='table' or pnd.owner~=g.owner or not int(pnd.job,1,18)
  or not int(pnd.at,0,4102444800) or not int(pnd.serial,1,2147483647) or pnd.serial~=g.serial
  or type(pnd.receipt)~='string' or #pnd.receipt~=64 or pnd.receipt:find('[^0-9a-f]')
  or g.receipts[pnd.receipt]~=pnd.at or g.by_job[tostring(pnd.job)].deaths<1)then g.pending=nil end
 return g
end
local function session(c)
 local g=M.ensure(c);local s=sessions[c]
 if not s or s.owner~=g.owner then s={owner=g.owner};sessions[c]=s end
 return g,s
end
function M.reset(c)if c then sessions[c]=nil else sessions=setmetatable({},{__mode='k'})end end
local function clear_proof(s)s.raise=nil;s.home=nil;s.revival=nil end
-- Suspension preserves only the bounded death episode across loading. It does
-- not preserve an alive baseline that could invent a death on another zone.
function M.suspend(c,now)
 local g,s=session(c);s.last=nil;s.alive_at=nil
 if not int(now,0,4102444800) or s.now and now<s.now then
  clear_proof(s);s.dead=nil;local changed=g.pending~=nil;g.pending=nil;return changed
 end
 s.now=now
 if g.pending and (now<g.pending.at or now-g.pending.at>M.max_episode)then g.pending=nil;s.dead=nil;clear_proof(s);return true end
 return false
end
function M.stop(c)
 local g,s=session(c);local changed=g.pending~=nil;g.pending=nil;sessions[c]=nil;return changed
end
local function ready(c,ctx,now)
 local g,s=session(c)
 if not valid_owner(g.owner) or not ctx or ctx.owner~=g.owner or not g.enabled[1] then return nil end
 if not int(now,0,4102444800) or s.now and now<s.now then return nil end
 s.now=now;return g,s
end
local function add(g,job,key)
 local row=g.by_job[tostring(job)];row[key]=math.min(2147483647,row[key]+1)
end
local function finish(g,s,kind,now,proved_raise)
 local p=g.pending;if not p then return false end
 local row=g.by_job[tostring(p.job)]
 local proved=M.confirmed_revivals(row)
 add(g,p.job,kind)
 if proved_raise then
  add(g,p.job,'revivals');row.confirmed_revivals=math.min(2147483647,proved+1)
 end
 g.last={job=p.job,kind=kind,at=now,serial=p.serial}
 g.pending=nil;s.dead=nil;clear_proof(s);return true
end
local function resolve(g,s,now)
 if not g.pending or not s.revival then return false end
 local r=s.revival;local h=s.home;local a=s.raise
 if h and not a then
  if h.arrived and r.zone==h.zone and now>=h.at and now-h.at<=M.arrival_timeout then
   return finish(g,s,'bloodwarps',now)
  end
  -- Do not close an early HP-restoration observation while an otherwise
  -- coherent Home Point transfer can still arrive inside its bounded window.
  if now>=h.at and now-h.at<=M.arrival_timeout then return false end
  s.home=nil;h=nil
 end
 if a and not h and r.zone==a.zone and now>=a.at and now-a.at<=10
  and r.last>=a.at-3 and r.last<=a.at+10 then
  return finish(g,s,a.kind,now,true)
 end
 -- A lone positive packet can occur during temporary status churn. An
 -- independently observed living status after the grace only re-arms death
 -- tracking; no Raise or revival credit is awarded without explicit proof.
 if r.last-r.at>=M.revival_grace then return finish(g,s,'unknown',now)end
 return false
end
-- Official IParty:GetMemberHP positive HP can refresh a living baseline only.
-- It cannot create a death, resolve a revival, or restore lost source proof.
function M.baseline(c,ctx,now)
 local g,s=ready(c,ctx,now)
 if not g or g.pending or s.dead or s.revival or not int(ctx.zone,1,511) or not int(ctx.main_job,1,18)then return false end
 s.alive_at=now;s.alive_zone=ctx.zone;return false
end
-- Requires an authenticated own-player health observation. Dead and alive are
-- explicit booleans from the qualified adapter, never animation alone.
function M.observe(c,ctx,alive,now)
 local g,s=ready(c,ctx,now)
 if not g then
  if ctx and ctx.owner and ctx.owner~=M.ensure(c).owner or not M.ensure(c).enabled[1]then return M.stop(c)end
  return M.suspend(c,now)
 end
 if not int(ctx.zone,1,511) or not int(ctx.main_job,1,18) or type(alive)~='boolean'then return M.suspend(c,now)end
 local changed=false
 if g.pending and (now<g.pending.at or now-g.pending.at>M.max_episode)then g.pending=nil;s.dead=nil;clear_proof(s);changed=true end
 if alive then
  if g.pending and s.dead then
   s.revival=s.revival or {at=now,last=now,zone=ctx.zone}
   if s.revival.zone~=ctx.zone then
    local home=s.home
    if not home or not home.arrived or home.zone~=ctx.zone then clear_proof(s)end
    s.revival={at=now,last=now,zone=ctx.zone}
   end
   s.revival.last=now
   changed=resolve(g,s,now) or changed
  elseif g.pending then
   -- A saved open episode without an observed dead state is not proof of an
   -- offline/reload revival; close it without inventing a resolution count.
   g.pending=nil;clear_proof(s);changed=true
  end
  if not g.pending then s.last={alive=true,at=now,zone=ctx.zone,job=ctx.main_job};s.alive_at=now;s.alive_zone=ctx.zone;s.dead=nil end
 else
  if g.pending then
   -- Another zero-HP status disqualifies a transient positive sample. Keep
   -- this same death open until the return is proved or remains stably alive.
   s.dead=true;s.revival=nil
  end
  s.dead=true
  s.last={alive=false,at=now,zone=ctx.zone,job=ctx.main_job}
 end
 return changed
end
-- Receipt is the hash of an authenticated own death message paired with a
-- fresh own zero-HP/death-status observation. A zero-HP baseline alone cannot
-- create a historical death. Bounded durable receipts suppress reload replays.
function M.death(c,ctx,receipt,now)
 local g,s=ready(c,ctx,now)
 if not g or g.pending or not s.dead or not int(ctx.main_job,1,18) or not int(ctx.zone,1,511)
  or not s.alive_at or s.alive_zone~=ctx.zone or now<s.alive_at or now-s.alive_at>M.max_gap
  or type(receipt)~='string' or #receipt~=64 or receipt:find('[^0-9a-f]')then return false end
 local count=0
 for k,v in pairs(g.receipts)do
  if type(k)~='string' or #k~=64 or not int(v,0,4102444800) or now>=v and now-v>86400 then g.receipts[k]=nil
  else count=count+1 end
 end
 -- The replay horizon is explicit, not permanent packet identity: a future
 -- legitimate packet can reuse a wrapped header. Saturation inside the horizon
 -- fails closed; active-window tombstones are never evicted to make room.
 if g.receipts[receipt] or count>=256 then return false end
 g.receipts[receipt]=now;g.serial=math.min(2147483647,g.serial+1)
 g.pending={owner=g.owner,job=ctx.main_job,at=now,serial=g.serial,receipt=receipt}
 add(g,ctx.main_job,'deaths');g.since=g.since or now;clear_proof(s);return true
end
-- A completed raise animation plus fresh own living HP is required. Offers,
-- requests and current Reraise buffs must never call this function.
function M.raise_success(c,ctx,kind,now)
 local g,s=ready(c,ctx,now)
 if not g or not g.pending or not s.dead or (kind~='raises' and kind~='reraises' and kind~='unknown')
  or not int(ctx.zone,1,511) or now<g.pending.at or now-g.pending.at>M.max_episode then return false end
 if s.raise and (s.raise.kind~=kind or s.raise.zone~=ctx.zone)then kind='unknown'end
 local r=s.revival
 s.raise={kind=kind,zone=ctx.zone,at=now}
 local changed=resolve(g,s,now)
 if changed and not g.pending and r then s.alive_at=r.last;s.alive_zone=r.zone end
 return changed
end
function M.home_request(c,ctx,destination,now)
 local g,s=ready(c,ctx,now)
 if not g or not g.pending or now<g.pending.at or not s.dead or s.revival or (destination~=nil and not int(destination,1,511))then return false end
 -- Repeated requests cannot extend the evidence window or turn a new offer
 -- into success. Server arrival must match the captured destination.
 if not s.home then s.home={at=now,zone=destination}end
 return false
end
function M.home_arrival(c,owner,zone,now)
 local g,s=ready(c,{owner=owner},now);local h=s and s.home
 if not g or not g.pending or not h or not int(zone,1,511) or now<h.at or now-h.at>M.arrival_timeout or h.zone~=nil and zone~=h.zone then return false end
 h.zone=zone;h.arrived=true
 if s.revival and s.revival.zone~=zone then return false end
 return resolve(g,s,now)
end
function M.tick(c,now)
 local g,s=session(c)
 if not int(now,0,4102444800) or s.now and now<s.now then return M.suspend(c,now)end
 if g.pending and (now<g.pending.at or now-g.pending.at>M.max_episode)then return M.stop(c)end
 s.now=now;return resolve(g,s,now)
end
function M.invalidate(c)
 local _,s=session(c);s.last=nil;s.alive_at=nil;clear_proof(s)
end
function M.view(c,job,kind)
 local g=M.ensure(c);if not int(job,1,18) or not D.labels[kind]then return nil end
 local row=g.by_job[tostring(job)]
 local n=kind=='revivals' and M.confirmed_revivals(row) or row[kind];local earned={}
 for tier,threshold in ipairs(D.thresholds)do
  if n>=threshold and kind~='unknown'then earned[#earned+1]={tier=tier,threshold=threshold,name=D.title(job,kind,tier)}end
 end
 return {count=n,earned=earned,name=#earned>0 and earned[#earned].name or 'No title earned',next_threshold=D.thresholds[#earned+1]}
end
return M
