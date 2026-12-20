-- Local progress estimate for Blade of Darkness only. Phoenix counts its hidden
-- variable on ATTACK, not on a generic defeat. Require the player's own normal
-- damage action followed by the corroborating delayed defeat message.
local J=require('detector')
local P=require('packet_event')
local S=require('mastery')
local D=require('step_detection')
local F=require('fame')
local A=require('observed_action')
local M={key='88:28',sword=16607,goal=100}
local int,u=S.integer,S.u
local pending
local spells={}
local function owner_id(owner)
 return type(owner)=='string' and tonumber(owner:match('^(%d+):'))
end
local function bound(c,state,settings)
 local owner=require('journal_cache').owner(settings)
 return owner_id(owner) and state and state.bound_config==c and state.owner==owner and owner or nil
end
local function eligible(c,state,owner)
 local active=J.flag(state,'active',88,28)
 if J.flag(state,'completed',88,28)==true or active==false then return false end
 return active==true or J.flag(state,'completed',88,28)==false and D.applied_no_xp(c,M.key,'accept','drk-accepted-journal')
end
local function totals(c,owner)
 local h=c.chaosbringer_progress
 if owner_id(owner) and type(h)=='table' and h.owner==owner and int(h.count,0,M.goal) then return h end
end
function M.count(c,state)
 local owner=state and state.bound_config==c and state.owner
 local h=totals(c,owner);return h and h.count or 0
end
function M.line(c,state)
 local n=M.count(c,state)
 if n>=M.goal then return '100 / 100 recorded | Head to Beadeaux from Pashhow to confirm.' end
 return string.format('%d / 100 recorded | %d left (local tally)',n,100-n)
end
function M.reset()pending=nil;spells={} end
local function is_mob(id,zone)
 return int(id,16777216,4294967295) and math.floor(id/4096)%4096==zone and id%4096>0 and id%4096<1024
end
local function context(core,settings,owner)
 local ctx=F.context(core,settings)
 if ctx and ctx.owner==owner and int(ctx.zone,1,511)then return ctx end
end
local function main_slot(core)
 local ok,index=pcall(function()
  local inv=core:GetMemoryManager():GetInventory()
  local item=inv:GetEquippedItem(0)
  local idx=item and item.Index
  if not int(idx,1,4351) or idx%256<1 or idx%256>80 then return end
  local slot=inv:GetContainerItem(math.floor(idx/256),idx%256)
  if slot and slot.Id==M.sword and slot.Count==1 then return idx end
 end)
 return ok and index or nil
end
local function live(core,settings,owner,ctx)
 local slot=main_slot(core)
 local after=context(core,settings,owner)
 if slot and after and after.zone==ctx.zone then return slot end
end
local function record(c,owner,id,action_seq,defeat_seq,now)
 local h=totals(c,owner)
 if h and h.count>=M.goal then return false end
 h=h or {owner=owner,count=0}
 if h.last_target==id and int(h.last_time,0,4102444800) and now>=h.last_time and now-h.last_time<=5 and
    (h.last_action==action_seq or h.last_defeat==defeat_seq)then return false end
 h.count=h.count+1;h.last_target=id;h.last_action=action_seq;h.last_defeat=defeat_seq;h.last_time=now
 c.chaosbringer_progress=h;return true
end
function M.incoming(c,state,event,core,settings,now)
 if not event then return false end
 if event.id==0x00A or event.id==0x00B then M.reset();return false end
 if event.id~=0x028 and event.id~=0x029 then return false end
 if event.id==0x029 and not pending then return false end
 local s=event.data
 if event.id==0x028 and (type(s)~='string' or #s<20 or u(s,5,4)~=settings.server_id)then return false end
 local owner=bound(c,state,settings)
 if not owner or not int(now,0,4102444800) or not eligible(c,state,owner)then M.reset();return false end
 local e=P.read(event);s=e and e.data
 if not e or e.injected or e.blocked or type(s)~='string' or #s<12 or e.data_modified and e.data_modified~=s then return false end
 local self=owner_id(owner)
 -- Fast path for other actors, with no native reads, table allocations, or
 -- per-frame work. A foreign defeat does disarm a candidate on the same mob.
 if e.id==0x029 then
  local raw=S.packet(e,0x029,28);if not raw or u(raw,24,2)~=6 then return false end
  if not pending or pending.config~=c or pending.state~=state or pending.owner~=owner or pending.target~=u(raw,8,4)then return false end
  local shot=pending;pending=nil
  local mixed=spells[shot.target];spells[shot.target]=nil
  if mixed and now>=mixed and now-mixed<=600 then return false end
  if u(raw,4,4)~=self or u(raw,22,2)~=shot.target%4096 or now<shot.at or now-shot.at>2 then return false end
  local ctx=context(core,settings,owner)
  if not ctx or ctx.zone~=shot.zone or live(core,settings,owner,ctx)~=shot.slot or
     bound(c,state,settings)~=owner or not eligible(c,state,owner)then return false end
  return record(c,owner,shot.target,shot.seq,u(raw,2,2),now)
 end
 if #s<20 or u(s,5,4)~=self then return false end
 local a=A.parse(e,true)
 local function clear()pending=nil;return false end
 -- A self-cast spell or ability on this target can leave delayed damage.
 -- Suppress mixed-source ambiguity rather than awarding a false tally entry.
 if a and (a.category==4 or a.category==6 or a.category==14) then
  local ctx=context(core,settings,owner);local n=0
  for id,at in pairs(spells)do if now<at or now-at>600 then spells[id]=nil else n=n+1 end end
  if ctx and n<64 then for _,target in ipairs(a.targets)do if is_mob(target.id,ctx.zone)then spells[target.id]=now end end end
 end
 -- Latest observed action must be one clean outgoing melee round. Ranged,
 -- weapon skills, magic, harmful procs and unclear results clear the candidate.
 if not a or a.actor~=self or a.category~=1 or #a.targets~=1 then return clear() end
 local t=a.targets[1];local r=t.results[#t.results]
 if not r or (r.message~=1 and r.message~=67) or not int(r.value,1,131071) then return clear() end
 for _,hit in ipairs(t.results)do if hit.extra or hit.spikes then return clear() end end
 local h=totals(c,owner);if h and h.count>=M.goal then return clear() end
 local ctx=context(core,settings,owner)
 if not ctx or not is_mob(t.id,ctx.zone)then return clear() end
 local slot=live(core,settings,owner,ctx)
 if not slot or bound(c,state,settings)~=owner or not eligible(c,state,owner)then return clear() end
 pending={owner=owner,config=c,state=state,zone=ctx.zone,slot=slot,target=t.id,seq=a.sequence,at=now}
 return false
end
function M.command(c,state,core,settings,action,value)
 local owner=bound(c,state,settings)
 if action=='set' then
  local n=type(value)=='string' and value:match('^%d+$') and tonumber(value) or nil
  if not int(n,0,M.goal)then return 'Usage: /pq chaosbringer set <0-100>',false end
  if not owner or not context(core,settings,owner) then return 'Wait for your character to finish loading.',false end
  if J.flag(state,'completed',88,28)==true then return 'Blade of Darkness is already complete.',false end
  local h=totals(c,owner) or {owner=owner,count=0}
  h.count=n;c.chaosbringer_progress=h;M.reset()
  return M.line(c,state),true
 end
 return M.line(c,state)..' | /pq chaosbringer set <0-100> to enter or correct your total.',false
end
return M
