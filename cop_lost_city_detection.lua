-- Passive CoP 2-2 checkpoint observer. Source: Phoenix live
-- scripts/missions/cop/2_2_The_Lost_City.lua (102 finish sets Status=1;
-- 106 with argument 1 and 103 offer require Status=1).
-- Never send packets, alter the mission log, infer progress from talk alone,
-- or treat an event start as completion of that same event.
local Packet=require('packet_event')
local M={}
local elder,sewer,zone=16883721,16883731,26
local function u(s,o,n)local v=0;for i=n,1,-1 do v=v*256+s:byte(o+i)end;return v end
local function current(c,s,ctx,now)
 local m=s and s.missions
 return type(ctx)=='table' and type(ctx.owner)=='string' and ctx.owner~='' and ctx.zone==zone
  and type(s)=='table' and s.owner==ctx.owner and s.bound_config==c and m and m.current and m.current.cop==218
  and m.seen and type(m.seen[65535])=='number' and m.seen[65535]>0
  and not (m.saved and m.saved.cop) and not (m.postponed and m.postponed.cop)
  and type(now)=='number' and now>=0
end
function M.reset()M.pending=nil end
local function pending(c,s,ctx,now)
 local p=M.pending
 if not p or not current(c,s,ctx,now) or p.c~=c or p.s~=s or p.m~=s.missions
  or p.owner~=ctx.owner or now<p.at or now-p.at>900
  or p.finished and (now<p.finished or now-p.finished>30) then M.reset();return end
 return p
end
local function scene(e)
 local plain=e.id==0x032
 if not (plain and e.size==20 or e.id==0x034 and e.size==52) then return end
 local d=e.data;local o=plain and 8 or 40
 local actor,idx,cs=u(d,4,4),u(d,o,2),u(d,o+4,2)
 if (actor~=elder and actor~=sewer) or idx~=actor%4096 or u(d,o+2,2)~=zone
  or u(d,o+6,2)~=(plain and 0 or 8) or u(d,o+8,2)~=zone or u(d,o+10,2)~=0 then return end
 local arg=plain and 0 or u(d,8,4)
 if not plain then for j=1,7 do if u(d,8+4*j,4)~=0 then return end end end
 return actor,cs,arg
end
function M.incoming(c,s,event,ctx,now,apply)
 local e=Packet.read(event)
 if not e then M.reset();return false end
 if e.id==0x00A or e.id==0x00B then M.reset();return false end
 if e.id~=0x032 and e.id~=0x034 and e.id~=0x052 then return false end
 if not current(c,s,ctx,now)then M.reset();return false end
 if e.id==0x032 or e.id==0x034 then
  local old=pending(c,s,ctx,now)
  local actor,cs,arg=scene(e)
  if old and old.data==e.data and actor==elder and cs==102 and arg==0 then return false end
  M.reset()
  if actor==elder and cs==102 and arg==0 then
   M.pending={c=c,s=s,m=s.missions,owner=ctx.owner,at=now,data=e.data}
  elseif (actor==elder and cs==106 and arg==1) or (actor==sewer and cs==103 and arg==0) then
   -- Downstream server offer proves the *previous* scene finished already.
   return apply('cop-218-elder-prior')
  end
  return false
 end
 local p=pending(c,s,ctx,now);if not p then return false end
 if e.size~=8 then M.reset();return false end
 local mode=u(e.data,4,4)
 if mode%256==2 then M.reset();return false end
 if mode~=1 or not p.finished then return false end
 M.reset()
 return apply('cop-218-elder-finish')
end
function M.outgoing(c,s,event,ctx,now)
 local e=Packet.read(event);if not e then M.reset();return end
 if e.id~=0x05B then return end
 local p=pending(c,s,ctx,now);if not p then return end
 if e.size~=20 then M.reset();return end
 local d=e.data
 if u(d,4,4)~=elder or u(d,12,2)~=elder%4096 or u(d,16,2)~=zone
  or u(d,18,2)~=102 or u(d,14,2)~=0 or u(d,8,4)~=0 then M.reset();return end
 p.finished=p.finished or now
end
return M
