-- Passive explicit guild-shop refusals. No actions, text matching, rank or XP.
local S=require('mastery');local D=require('guild_closed_data')
local int,u=S.integer,S.u
local M={request_seconds=5,visit_idle_seconds=60,visit_seconds=300,visit_yalms=30}
function M.reset()
 M.config=nil;M.account=nil;M.owner=nil;M.zone=nil;M.time=nil;M.pending=nil;M.visit=nil;M.ambiguous_until=nil
 M.requests=setmetatable({},{__mode='k'});M.responses=setmetatable({},{__mode='k'})
end
M.reset()
local function finite(v)return type(v)=='number' and v==v and math.abs(v)<1000000 end
local function point(e,i)
 local p={e:GetLocalPositionX(i),e:GetLocalPositionY(i),e:GetLocalPositionZ(i)}
 for n=1,3 do if not finite(p[n])then return end end
 return p
end
local function distance(a,b)
 if not a or not b then return end
 local d=0;for n=1,3 do d=d+(a[n]-b[n])^2 end;return d
end
local function player_position(core,ctx)
 local ok,p=pcall(function()
  local m=core:GetMemoryManager();local e=m:GetEntity();local party=m:GetParty();local i=party:GetMemberTargetIndex(0)
  if not int(i,1,2047) or tostring(e:GetServerId(i))..':'..e:GetName(i)~=ctx.owner then return end
  return point(e,i)
 end)
 return ok and p or nil
end
local function ready(c,ctx,now)
 -- Passive checks must never allocate settings. Only a confirmed receipt commits Life data.
 local p=type(c)=='table' and type(c.mog_rank)=='table' and c.mog_rank or nil
 if not p then M.reset();return end
 local g=type(p.life)=='table' and p.life or nil
 if M.config~=c or M.account~=p or M.owner~=p.owner or M.zone~=(ctx and ctx.zone) or M.time and int(now,0,4102444800) and now<M.time then
  M.reset();M.config=c;M.account=p;M.owner=p.owner;M.zone=ctx and ctx.zone
 end
 if type(p.owner)~='string' or p.owner=='' or not ctx or ctx.owner~=p.owner or not int(ctx.zone,1,511)
  or not int(now,0,4102444800) or g and type(g.enabled)=='table' and g.enabled[1]==false then M.reset();return end
 M.time=now
 if M.ambiguous_until and now>M.ambiguous_until then M.ambiguous_until=nil end
 if M.pending and now-M.pending.at>M.request_seconds then M.pending=nil end
 if M.visit and (now-M.visit.last>M.visit_idle_seconds or now-M.visit.at>M.visit_seconds)then M.visit=nil end
 return p
end
function M.refresh(c,ctx,now,core)
 if not ready(c,ctx,now)then return false end
 if M.visit then
  local d=distance(player_position(core,ctx),M.visit.anchor)
  if not d or d>M.visit_yalms^2 then M.visit=nil end
 end
 return false
end
local function vendor(core,d,ctx)
 local ok,match,anchor=pcall(function()
  local m=core:GetMemoryManager();local e=m:GetEntity();local p=m:GetPlayer();local party=m:GetParty()
  if p:GetIsZoning()~=0 or p:GetMainJobLevel()<=0 or party:GetMemberZone(0)~=ctx.zone
   or tostring(party:GetMemberServerId(0))..':'..party:GetMemberName(0)~=ctx.owner then return false end
  if e:GetServerId(d.index)~=d.id or e:GetSpawnFlags(d.index)~=2 or e:GetType(d.index)~=1 or e:GetName(d.index)~=d.name then return false end
  -- Position is optional for the ordinary counter, mandatory for colleague linking.
  local pos_ok,pos=pcall(point,e,d.index)
  return true,pos_ok and pos or nil
 end)
 return ok and match==true,anchor
end
function M.invalid(now)
 if M.pending or M.ambiguous_until then
  now=int(now,0,4102444800) and now or M.time or 0
  M.ambiguous_until=math.max(M.ambiguous_until or 0,now+M.request_seconds)
 end
 M.pending=nil;M.visit=nil
end
function M.outgoing(c,e,ctx,now,core)
 if not ready(c,ctx,now)then return false end
 M.refresh(c,ctx,now,core)
 -- Calling the same callback object twice is duplicate evidence, not another click.
 -- Do not debounce payload bytes or timestamps: successive manual taps may match.
 if e and M.requests[e]then return false end
 if e then M.requests[e]=true end
 -- Status replies contain no NPC id. Never guess which unresolved click owns one.
 if M.pending or M.ambiguous_until then
  M.pending=nil;M.visit=nil;M.ambiguous_until=now+M.request_seconds;return false
 end
 M.pending=nil
 local s=S.packet(e,0x01A,28)
 if not s or u(s,10,2)~=0 then M.visit=nil;return false end
 for o=12,24,4 do if u(s,o,4)~=0 then M.visit=nil;return false end end
 local id,index=u(s,4,4),u(s,8,2);local d=D.vendors[id]
 if not d or d.zone~=ctx.zone or d.index~=index then M.visit=nil;return false end
 local valid,anchor=vendor(core,d,ctx)
 if not valid then M.visit=nil;return false end
 if M.visit and M.visit.group~=d.group then M.visit=nil end
 M.pending={id=id,at=now,anchor=anchor}
 return false
end
local function receipt(e)
 local s=S.packet(e,0x086,12);if not s then return end
 if u(s,5,3)~=0 then return end
 local status,time=s:byte(5),u(s,8,4)
 if status>2 then return end
 return status,time
end
function M.incoming(c,e,ctx,now,core)
 if not ready(c,ctx,now)then return false end
 M.refresh(c,ctx,now,core)
 if not e or e.id~=0x086 or M.ambiguous_until then return false end
 if M.responses[e]then return false end
 M.responses[e]=true
 local status,time=receipt(e)
 local p=M.pending
 -- Passive/malformed evidence cannot erase an unresolved request's ambiguity.
 if status==nil or time>=2147483648 then M.invalid(now);return false end
 if status==0 then M.pending=nil;M.visit=nil;return false end
 if not p then return false end
 local d=D.vendors[p.id]
 if not d or d.zone~=ctx.zone or not vendor(core,d,ctx)then M.invalid(now);return false end
 if status==2 and time~=d.holiday then M.invalid(now);return false end
 if status==1 and (not int(d.closed_time,1,16777215) or time~=d.closed_time)then M.invalid(now);return false end
 M.pending=nil
 -- Standalone first load runs Life.reset; rebind the still-valid character afterwards.
 local Life=require('life_journal')
 if not ready(c,ctx,now)then return false end
 local g=Life.ensure(c)
 g.counts.guild_closed=math.min(2147483647,g.counts.guild_closed+1)
 local colleague=false;local pos=player_position(core,ctx);local near=distance(pos,p.anchor)
 if not near or near>M.visit_yalms^2 then M.visit=nil
 else
  local v=M.visit
  if not v or v.group~=d.group then v={group=d.group,at=now,last=now,anchor=p.anchor,seen={}};M.visit=v end
  if not v.seen[p.id]then
   colleague=next(v.seen)~=nil;v.seen[p.id]=true
   if colleague then g.counts.guild_colleague=math.min(2147483647,g.counts.guild_colleague+1)end
  end
  v.last=now
 end
 table.insert(g.recent,1,{kind='guild_closed',at=now,xp=0,credit=false,colleague=colleague,holiday=status==2})
 while #g.recent>12 do table.remove(g.recent)end
 return true
end
return M
