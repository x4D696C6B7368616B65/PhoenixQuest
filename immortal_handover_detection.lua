-- Passive Immortal Sentries handover receipt, Phoenix 21dff3a01128c1905fd794ae667429beeae30cb4.
-- Runtime only. The exact menu proves package-present on the ordinary mission
-- branch; accepted choice is intent only. Actual table1 clear PLUS the exact
-- own-player HAND_OVER_TO_IMMORTAL message prove only historical delivery.
-- No route choice, memory absence, currency delta or generic ACK is evidence.
local Packet=require('packet_event')
local Missions=require('missions')
local M={DIALOG_SECONDS=600,RECEIPT_SECONDS=15}
local actors={
 [17101364]={index=564,zone=79,scene=5,packet=0x034,message=40213},
 [17101363]={index=563,zone=79,scene=5,packet=0x032,message=40213},
 [16990645]={index=437,zone=52,scene=5,packet=0x032,message=40331},
 [17027561]={index=489,zone=61,scene=4,packet=0x032,message=40205},
 [16999048]={index=648,zone=54,scene=5,packet=0x032,message=41230},
}
local incoming_ids={[0x00A]=true,[0x00B]=true,[0x032]=true,[0x034]=true,[0x056]=true,[0x055]=true,[0x02A]=true,[0x052]=true}
local recent,order={},{} -- bounded observed replay fence; not a transaction nonce
local function integer(v,lo,hi)return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
local function u16(d,o)local a,b=d:byte(o+1,o+2);return a+b*256 end
local function u32(d,o)local a,b,c,f=d:byte(o+1,o+4);return a+b*256+c*65536+f*16777216 end
function M.reset()M.config=nil;M.owner=nil;M.zone=nil;M.player=nil;M.index=nil;M.last_time=nil;M.current=nil;M.pending=nil end
M.reset()
function M.cancel(c,key)if key=='toau:1' and M.config==c then M.pending=nil end end
local function identity(core,ctx,early)
 local ok,id,index=pcall(function()
  local mem=core:GetMemoryManager();local p=mem:GetPlayer();local party=mem:GetParty()
  local name,id,zone,index=party:GetMemberName(0),party:GetMemberServerId(0),party:GetMemberZone(0),party:GetMemberTargetIndex(0)
  if type(name)~='string' or name=='' or not integer(id,1,4294967295) or not integer(index,1,4095)
   or tostring(id)..':'..name~=ctx.owner or zone~=ctx.zone
   or not early and (p:GetIsZoning()~=0 or not integer(p:GetMainJobLevel(),1,99))then return end
  return id,index
 end)
 if ok then return id,index end
end
local function current(state)
 local r=M.current;local s=state.missions
 return r and r.missions==s and s.current and s.current.toau==1
  and s.seen and s.seen[0x80]==r.generation and not (s.postponed and s.postponed.toau)
  and not (s.completed and type(s.completed.toau)=='string' and #s.completed.toau==8 and math.floor(s.completed.toau:byte(1)/2)%2==1)
end
local function ready(c,state,core,ctx,now,early)
 if type(c)~='table' or type(state)~='table' or type(ctx)~='table' or type(ctx.owner)~='string' or ctx.owner==''
  or not integer(ctx.zone,1,511) or state.owner~=ctx.owner or state.bound_config~=c or type(state.missions)~='table'
  or not integer(now,0,4102444800) then M.reset();return false end
 local id,index=identity(core,ctx,true)
 if not id then M.reset();return false end
 if M.config~=c or M.owner~=ctx.owner or M.zone~=ctx.zone or M.player~=id or M.index~=index or M.last_time and now<M.last_time then
  M.reset();M.config=c;M.owner=ctx.owner;M.zone=ctx.zone;M.player=id;M.index=index
 end
 M.last_time=now
 if require('step_detection').ensure(c).mode[1]==0 or require('mission_assist').helping(c,'toau:1')then M.current=nil;M.pending=nil;return false end
 if M.current and not current(state)then M.current=nil;M.pending=nil end
 local ready_id,ready_index=identity(core,ctx,false)
 if not early and ready_id and (ready_id~=id or ready_index~=index)then M.reset();return false end
 if not early and not ready_id then
  M.pending=nil
  if not (M.current and M.current.awaiting_ready)then M.reset()end
  return false
 end
 if not early and M.current then M.current.awaiting_ready=nil end
 local p=M.pending
 if p and (not p.choice_at and now-p.at>M.DIALOG_SECONDS or p.choice_at and now-p.choice_at>M.RECEIPT_SECONDS)then M.pending=nil end
 return true
end
function M.tick(c,state,core,ctx,now)return ready(c,state,core,ctx,now,false)end
function M.suspend(c,state,core,settings,now)
 -- Initial zone/login journal may precede job readiness. Preserve only a
 -- genuinely new receipt acquired while unready, never an old live interaction.
 if not ready(c,state,core,require('toau_unlock_detection').journal_context(core,settings),now,true)then return end
 M.pending=nil
 if M.current and not M.current.awaiting_ready then M.current=nil end
end
function M.invalid(snapshot,outgoing)
 local id=require('quest_ingress_guard').identity(snapshot)
 if id==nil or (outgoing and (id==0x05B or id==0x00A or id==0x00B)) or not outgoing and incoming_ids[id]then M.reset();return true end
 return false
end
local function duplicate(e)
 -- Distinct packets in one chunk may share sequence bytes: compare full data,
 -- not sequence alone. Survives reset within this module instance, not reload.
 local key=M.owner..':'..e.data
 if recent[key]then return true end
 recent[key]=true;order[#order+1]=key
 if #order>128 then recent[table.remove(order,1)]=nil end
 return false
end
local function finish()
 local p=M.pending
 if p and p.choice_at and p.removed and p.message then
  M.pending=nil;M.current=nil
  return 'toau-1-sentry-handover'
 end
end
function M.incoming(c,state,event,core,ctx,now)
 local e,_,snapshot=Packet.read(event);if not e then M.invalid(snapshot);return end
 if e.id==0x00A or e.id==0x00B then M.reset();return end
 if not incoming_ids[e.id]then return end
 if not ready(c,state,core,ctx,now,e.id==0x056)then
  -- Do not queue loading-time evidence, or let its exact replay become fresh
  -- after readiness. An initial journal alone may survive this interval.
  if M.owner and (e.id==0x032 or e.id==0x034 or e.id==0x055 and e.size==136 and u16(e.data,132)==1
   or e.id==0x02A and e.size==64 and u32(e.data,8)==775)then duplicate(e)end
  return
 end
 if e.id==0x056 then
  if e.size~=40 then M.reset();return end
  if u16(e.data,36)~=0x80 then return end
  M.current=nil;M.pending=nil
  local fresh=Missions.new();local s=state.missions
  if Missions.ingest(fresh,e) and fresh.current.toau==1 and s.current and s.current.toau==1
   and s.seen and integer(s.seen[0x80],1,2147483647)then
   M.current={missions=s,generation=s.seen[0x80],awaiting_ready=identity(core,ctx,false)==nil}
   if not current(state)then M.current=nil end
  end
  return
 end
 if e.id==0x052 then
  -- Release/ACK cannot certify success. Cancel mode2 terminates context.
  if e.size~=8 or e.data:byte(5)==2 then M.pending=nil end
  return
 end
 if e.id==0x032 or e.id==0x034 then
  local prior=M.pending
  if duplicate(e)then
   -- Exact active menu retransmission neither resets nor extends its lifetime.
   if not prior or prior.data~=e.data then M.pending=nil end
   return
  end
  M.pending=nil
  if not current(state) or e.size~=(e.id==0x032 and 20 or 52)then return end
  local d=e.data;local actor=u32(d,4);local r=actors[actor];local offset=e.id==0x032 and 8 or 40
  if not r or r.packet~=e.id or ctx.zone~=r.zone or u16(d,offset)~=r.index or u16(d,offset+2)~=r.zone
   or u16(d,offset+4)~=r.scene or u16(d,offset+6)~=(e.id==0x032 and 0 or 8)
   or u16(d,offset+8)~=r.zone or u16(d,offset+10)~=0 then return end
  if e.id==0x034 then for n=0,7 do if u32(d,8+n*4)~=(n==0 and 1 or 0)then return end end end
  M.pending={actor=actor,rule=r,at=now,data=e.data}
  return
 end
 -- Ignore ordinary unrelated messages/tables; malformed relevant input fails
 -- closed. Capture observed receipts even before arming to fence later replay.
 if e.id==0x055 then
  if e.size~=136 then M.pending=nil;return end
  if u16(e.data,132)~=1 then return end
  if u16(e.data,134)~=0 then M.pending=nil;return end
  if duplicate(e)then return end
  local p=M.pending;if not p or not p.choice_at or not current(state)then return end
  if math.floor(e.data:byte(37)/128)%2==1 then M.pending=nil;return end
  p.removed=true;return finish()
 end
 if e.id==0x02A then
  local p=M.pending
  if e.size~=64 then
   if p and e.size>=28 and u32(e.data,4)==M.player and u16(e.data,24)==M.index and u16(e.data,26)==p.rule.message then M.pending=nil end
   return
  end
  -- A message about another topic/player is not our receipt or a cancellation.
  if not p or u32(e.data,4)~=M.player or u16(e.data,24)~=M.index or u16(e.data,26)~=p.rule.message then
   local message=u16(e.data,26)
   if message==40213 or message==40331 or message==40205 or message==41230 then duplicate(e)end
   return
  end
  if duplicate(e)then return end
  local d=e.data
  if u32(d,8)~=775 or u32(d,12)~=0 or u32(d,16)~=0 or u32(d,20)~=0 or d:sub(29)~=string.rep('\0',36)then M.pending=nil;return end
  if not p.choice_at or not current(state)then return end
  p.message=true;return finish()
 end
end
function M.outgoing(c,state,event,core,ctx,now)
 local e,_,snapshot=Packet.read(event);if not e then M.invalid(snapshot,true);return end
 if e.id~=0x05B then return end
 if not ready(c,state,core,ctx,now,false)then return end
 local p=M.pending;if not p or not current(state)then return end
 if e.size~=20 then M.pending=nil;return end
 local d=e.data;local r=p.rule
 if u32(d,4)~=p.actor or u16(d,12)~=r.index or u16(d,16)~=r.zone or u16(d,18)~=r.scene
  then M.pending=nil;return end
 local mode,option=u16(d,14),u32(d,8)
 -- A bound UpdatePending before End is ordinary dialog traffic, never proof.
 -- It cannot extend either deadline; an update after End supersedes the request.
 if mode==1 and not p.choice_at and option~=4294967295 then return end
 if mode~=0 or option~=1 then M.pending=nil;return end
 -- End mode0, option1 is only a request; repeats never extend the deadline.
 if not p.choice_at then p.choice_at=now end
end
return M
