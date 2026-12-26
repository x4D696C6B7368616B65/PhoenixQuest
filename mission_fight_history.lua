-- Forward-only battle history for instanced mission encounters.
-- Server receipt mapping at 197a6cf3092fa21bb08c41b8a24c1358b875bed0.
-- A win here means this character received the battlefield win event; it
-- does not claim the mission journal has advanced (helpers can also win).
local M={}
local P=require('packet_event')
local u=require('mastery').u
local Party=require('battle_atlas_party')
local by,entry,terminal={},{},{}
M.data=require('mission_fight_history_data')
for _,r in ipairs(M.data)do
 by[r.zone]=by[r.zone] or {};assert(not by[r.zone][r.index]);by[r.zone][r.index]=r
 entry[r.entry]=true;terminal[r.timeout]=true;terminal[r.wipe]=true
 r.id='missionfight:'..r.zone..':'..r.index
end
local function storage(c,create)
 local p=c and c.mog_rank
 if not p or type(p.owner)~='string' or p.owner=='' then return end
 local h=p.mission_fight_observed
 if type(h)=='table' and h.owner==p.owner and type(h.runs)=='table' then return h end
 if create then h={owner=p.owner,serial=0,runs={}};p.mission_fight_observed=h;return h end
end
-- An entry paired with a clear is strictly same runtime session. A reload
-- cannot accidentally attach last session's entry snapshot to a later win.
local live=setmetatable({},{__mode='k'})
local function finish(h,now,result,source)
 local r=h.active;if not r then return false end
 r.result=result;r.result_source=source;r.finished=now
 if r.entry_observed_at and now>=r.started then r.elapsed=now-r.started end
 h.runs[#h.runs+1]=r;h.active=nil;live[h]=nil
 return true
end
local function reconcile(h,now)
 if h and h.active and live[h]~=h.active then
  -- On reload retain the old observed entry as an incomplete attempt.
  return finish(h,math.max(now,h.active.started or now),'unknown','reload without terminal receipt')
 end
 return false
end
local function begin(h,r,ctx,now,entered)
 if #h.runs>=2000 then return end
 h.serial=(tonumber(h.serial) or 0)+1
 local a={id=h.serial,fight_id=r.id,name=r.name,keys=r.keys,group='mission',owner=h.owner,zone=r.zone,started=now,result='unknown',source=entered and 'observed entry' or 'observed victory only',drops={}}
 h.active=a;live[h]=a
 if entered then a.entry_observed_at=now;Party.capture(a,ctx,'entry',now)end
 return a
end
function M.rows(ctx,key)
 local h=storage(ctx and ctx.config,false);local result={}
 if not h or ctx.owner and ctx.owner~=h.owner or ctx.state and ctx.state.owner and ctx.state.owner~=h.owner then return result end
 for _,a in ipairs(h.runs)do
  if a.owner==h.owner then
   if not key then result[#result+1]=a
   else for _,k in ipairs(a.keys or {})do if k==key then result[#result+1]=a;break end end end
  end
 end
 return result
end
function M.zone_supported(z)return by[z]~=nil end
function M.wants(e)
 if e.id==0x02A and e.size==64 then
  local msg=u(e.data,26,2)-32768
  return entry[msg] or terminal[msg] or false
 elseif e.id==0x034 and e.size==52 then return u(e.data,44,2)==32001
 elseif e.id==0x032 and e.size==20 then return u(e.data,12,2)==32002 end
 return false
end
function M.tick(c,now)
 local h=storage(c,false);local changed=reconcile(h,now)
 local a=h and h.active
 if a and now>=a.started and (now-a.started>3900 or a.exit_observed_at and now-a.exit_observed_at>15)then
  return finish(h,now,'unknown',a.exit_observed_at and 'unclassified exit' or 'no terminal receipt')
 end
 return changed
end
function M.zone_changed(c,now)
 local h=storage(c,false)
 if h and h.active then return finish(h,now or os.time(),'unknown','zone changed without terminal receipt') end
 return false
end
local function source_valid(s,offset,ctx)
 local id,ix=u(s,4,4),u(s,offset,2)
 if id==ctx.self_id and ix==ctx.self_index then return true end
 -- startEvent may carry a real local NPC target rather than the player.
 return id>=16777216 and math.floor(id/4096)%4096==ctx.zone and id%4096==ix and ix>0
end
function M.incoming(c,state,event,ctx,now)
 if not ctx or not by[ctx.zone] or not c.mog_rank or ctx.owner~=c.mog_rank.owner or
    not state or state.owner~=ctx.owner or not ctx.self_id or not ctx.self_index or
    tonumber(ctx.owner:match('^(%d+):'))~=ctx.self_id then return false end
 local e=P.read(event);if not e or not M.wants(e)then return false end
 now=now or os.time()
 local s=e.data;local h=storage(c,false);local changed=reconcile(h,now);local a=h and h.active
 if a and (a.zone~=ctx.zone or now<a.started or now-a.started>3900)then
  finish(h,math.max(now,a.started),'unknown','entry context expired');a=nil;changed=true
 end
 if e.id==0x02A then
  if u(s,4,4)~=ctx.self_id or u(s,24,2)~=ctx.self_index or s:sub(29)~=string.rep('\0',36)then return changed end
  local msg,p0,p1,p2,p3=u(s,26,2)-32768,u(s,8,4),u(s,12,4),u(s,16,4),u(s,20,4)
  if p0~=0 or p2~=0 or p3~=0 then return changed end
  local r=by[ctx.zone][p1]
  if entry[msg] and (not r or r.entry==msg) then
   -- The zone has a different BF at this index: retire our previous run,
   -- but do not claim the unrelated run. Require venue's own entry message.
   local venue=false;for _,v in pairs(by[ctx.zone])do if v.entry==msg then venue=true;break end end
   if not venue then return changed end
   if a and r and a.fight_id==r.id and now-a.started<=4 then return changed end
   if a then finish(h,now,'unknown','superseded by another entry');changed=true end
   if not r then return changed end
   h=storage(c,true);return begin(h,r,ctx,now,true)~=nil or changed
  end
  if a and p1==0 then
   for _,v in pairs(by[ctx.zone])do
    if v.id==a.fight_id and (msg==v.timeout or msg==v.wipe)then return finish(h,now,'loss',msg==v.timeout and 'time limit expired' or 'party wipe cleanup') end
   end
  end
  return changed
 end
 local numbered=e.id==0x034;local o=numbered and 40 or 8
 if not source_valid(s,o,ctx) or u(s,o+2,2)~=ctx.zone or u(s,o+8,2)~=ctx.zone or u(s,o+10,2)~=0 then return changed end
 if not numbered then
  if a and not a.exit_observed_at and u(s,o+6,2)==0 then a.exit_observed_at=now;return true end
  return changed
 end
 if u(s,o+6,2)~=8 or u(s,24,4)~=ctx.zone or u(s,32,4)>1 then return changed end
 local r=by[ctx.zone][u(s,28,4)];local area=u(s,8,4)
 local promy=ctx.zone==17 or ctx.zone==19 or ctx.zone==21
 local arg8=u(s,36,4);if promy then if arg8<1 or arg8>3 then return changed end elseif arg8~=0 then return changed end
 local maxarea=(ctx.zone==140 or ctx.zone==35) and 1 or 3
 if not r or area<1 or area>maxarea or (a and a.fight_id~=r.id)then return changed end
 local last=h and h.runs[#h.runs]
 if not a and last and last.fight_id==r.id and last.result=='win' and last.finished and now>=last.finished and now-last.finished<=10 then return changed end
 h=storage(c,true)
 if not a then a=begin(h,r,ctx,now,false);if not a then return changed end end
 a.area=area;a.win_observed_at=now;a.exit_observed_at=now
 a.repeat_or_skip=u(s,32,4)==1
 -- Past record's party size is not this run's participant proof, so never
 -- populate roster count from 32001 arguments 1/2.
 Party.capture(a,ctx,'victory',now)
 return finish(h,now,'win','victory exit')
end
return M
