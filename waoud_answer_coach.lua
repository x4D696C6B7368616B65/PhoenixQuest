-- Passive, session-only Waoud answer guidance. Never grants progress or XP.
local Packet=require('packet_event')
local M={}
local options={2,6,9,12,13,18,21,24,26,30}
local answers={'One forges for oneself','Absolutely','Burn the scroll','Without hesitation','A chaotic life','Embrace life as a beast','Cut him down','Grant the request','End his pain','Follow your sense of justice'}
local function finite_integer(v,lo,hi)return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
local function relevant(event,ids)
 local k=type(event);if k~='table' and k~='userdata' and k~='cdata'then M.reset();return false end
 local ok,id=pcall(function()return event.id end);if not ok then M.reset();return false end
 return ids[id]==true
end
local function u(s,o,n)local v=0;for i=n,1,-1 do v=v*256+s:byte(o+i)end;return v end
function M.reset()M.session=nil end
local function identity(c,state,core,now)
 if type(c)~='table' or type(state)~='table' or state.bound_config~=c or type(state.owner)~='string' or state.owner=='' or type(now)~='number' or now~=now or now%1~=0 or now<0 or now>4102444800 then return nil end
 local ok,owner=pcall(function()
  local mem=core:GetMemoryManager();local p=mem:GetPlayer();local party=mem:GetParty()
  local id,name,zone=party:GetMemberServerId(0),party:GetMemberName(0),party:GetMemberZone(0)
  if not finite_integer(id,1,4294967295) or type(name)~='string' or name=='' or zone~=50 or p:GetIsZoning()~=0 or not finite_integer(p:GetMainJobLevel(),1,99) then return nil end
  return tostring(id)..':'..name
 end)
 if not ok or owner~=state.owner then return nil end
 return owner
end
local function current(c,state,core,now)
 local owner=identity(c,state,core,now);local s=M.session
 if not owner or not s or s.config~=c or s.owner~=owner or now<(s.last_at or s.at) or now-s.at>600 then M.reset();return nil end
 s.last_at=now
 return s
end
function M.incoming(c,state,event,core,now)
 if not relevant(event,{[0x032]=true,[0x034]=true,[0x00A]=true,[0x00B]=true})then return end
 local e=Packet.read(event);if not e then M.reset();return end
 if e.id==0x00A or e.id==0x00B then M.reset();return end
 local owner=identity(c,state,core,now);if not owner then M.reset();return end
 -- A duplicate of the same active scene cannot restart question numbering.
 local prior=current(c,state,core,now)
 if prior and prior.scene==e.data then return end
 M.reset()
 if e.id~=0x034 or e.size~=52 then return end
 local d=e.data
 if u(d,4,4)~=16982297 or u(d,40,2)~=281 or u(d,42,2)~=50 or u(d,44,2)~=60 or u(d,46,2)~=8 or u(d,48,2)~=50 or u(d,50,2)~=0 then return end
 for i=1,7 do if u(d,8+i*4,4)~=0 then return end end
 if M.last_scene==e.data then return end
 M.last_scene=e.data
 M.session={config=c,owner=owner,at=now,last_at=now,next=1,scene=e.data}
end
function M.outgoing(c,state,event,core,now)
 if not relevant(event,{[0x05B]=true})then return end
 local e=Packet.read(event);if not e then M.reset();return end
 local s=current(c,state,core,now);if not s then return end
 if e.size~=20 then M.reset();return end
 local d=e.data
 if u(d,4,4)~=16982297 or u(d,12,2)~=281 or u(d,16,2)~=50 or u(d,18,2)~=60 then M.reset();return end
 local mode,option=u(d,14,2),u(d,8,4)
 if mode==0 or option==4294967295 then M.reset();return end
 if mode~=1 then M.reset();return end
 if option==40 then s.awaiting=true;return end
 if s.awaiting or s.mismatch then return end
 if option==s.last then return end
 if not s.anchored and option~=options[1] then return end
 if option==options[s.next] then s.anchored=true;s.last=option;s.next=s.next+1
 else s.mismatch=true end
end
function M.view(c,state,core,now)
 local s=current(c,state,core,now);if not s then return nil end
 if s.mismatch then return {title='Waoud · Progress uncertain',answer='Check the required answers in the quest details.'}end
 if s.awaiting then return {title='Waoud · Divination result',answer='Wait for Waoud’s result.'}end
 if s.next>10 then return {title='Waoud · Answers selected',answer='Wait for the divination result.'}end
 if not s.anchored then return {title='Waoud · First required answer',answer=answers[1]}end
 return {title='Waoud · Question '..s.next..'/10',answer=answers[s.next]}
end
return M
