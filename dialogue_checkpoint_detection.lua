-- Source-backed, passive intermediate NPC dialogue detection. One indexed
-- pending event, exact actor/zone/scene/params, exact final response, release.
-- No per-frame entity scan, no "talked to NPC" guess, no auto game actions.
local Data=require('dialogue_checkpoint_data')
local Extra=require('dialogue_checkpoint_tavnazia')
for _,r in ipairs(Data.scenes)do
 if r.key=='112:75' and r.event==748 then r.prior={'step1','step2','step3','step4'} end
 if r.key=='112:75' and r.event==518 then r.prior={'step1','step2','step3','step4','step5'} end
 if r.key=='112:77' and r.event==320 then r.prior={'step1'} end
end
for _,kind in ipairs({'scenes','journal','ki'})do
 for _,r in ipairs(Extra[kind])do Data[kind][#Data[kind]+1]=r end
end
local D=require('step_detection')
local J=require('detector')
local QS=require('quest_steps')
local MS=require('mission_step_detection')
local Missions=require('missions')
local Packet=require('packet_event')
local M={data=Data}
local index,by_port,by_ki={},{},{}
local refresh_cache=setmetatable({},{__mode="k"})
local function id_for(r,suffix)
 return 'dialogue-'..r.key:gsub(':','-')..'-'..r.event..'-'..suffix
end
local function registration(id,key,steps,reason,journal,mission)
 if not steps or #steps==0 then return end
 local r={id=id,key=key,steps=steps,reason=reason,no_xp=true}
 if mission then
  -- Mission detector already has owner-scoped evidence and no rank reward
  -- on observed checkpoints; reuse its standard suggestion/automatic path.
  assert(not MS.rules[id],'duplicate mission scene rule');MS.rules[id]=r
 elseif journal then
  r.journal_confirmation=journal;assert(D.register(r),'invalid journal scene rule '..id)
 else
  r.prior_state_confirmation=true;r.respect_mode=true
  assert(D.register(r),'invalid dialogue rule '..id)
 end
 return r
end
local function integer(v,lo,hi)return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
local function packet_key(actor,scene)return tostring(actor)..':'..tostring(scene)end
for _,r in ipairs(Data.scenes)do
 r.f_rule=registration(id_for(r,'finish'),r.key,r.finish,'Finished source-mapped progress dialogue '..r.event..' at '..r.name..' and observed its server release.',nil,r.phase=='mission')
 r.p_rule=registration(id_for(r,'prior'),r.key,r.prior,'The exact source-mapped scene '..r.event..' is offered only after the listed prior checkpoints.',nil,r.phase=='mission')
 local k=packet_key(r.actor,r.event)
 index[k]=index[k] or {};index[k][#index[k]+1]=r
end
for _,r in ipairs(Data.journal)do
 local port=tonumber(r.key:match('^(%d+):'))
 r.a_rule=registration('dialogue-journal-'..r.key:gsub(':','-')..'-accepted',r.key,r.accepted,'The fresh own accepted quest journal confirms these mandatory first-clear opening checkpoints.','accepted')
 r.c_rule=registration('dialogue-journal-'..r.key:gsub(':','-')..'-completed',r.key,r.complete,'The fresh own completed quest journal confirms these mandatory first-clear checkpoints; not current possession or optional scenes.','completed')
 by_port[port]=by_port[port] or {};by_port[port][#by_port[port]+1]=r
end
for _,r in ipairs(Data.ki)do
 r.rule=registration('dialogue-ki-'..r.key:gsub(':','-')..'-'..r.ki,r.key,r.steps,'Current '..r.name..' while the quest is active proves the exact mandatory acquisition and listed prior quest stages.')
 by_ki[#by_ki+1]=r
end
local function owner(c,s,ctx,now)
 return type(ctx)=='table' and type(ctx.owner)=='string' and ctx.owner~=''
  and type(s)=='table' and s.bound_config==c and s.owner==ctx.owner
  and type(c.mog_rank)=='table' and c.mog_rank.owner==ctx.owner
  and integer(ctx.zone,1,511) and integer(now,0,4102444800)
end
local function flags(s,key)
 local p,i=key:match('^(%d+):(%d+)$');p,i=tonumber(p),tonumber(i)
 if not p or not i or not s.seen or not integer(s.seen[p],1,1e9) or not integer(s.seen[p+64],1,1e9)
   or s.saved and s.saved[p] then return end
 return J.flag(s,'active',p,i),J.flag(s,'completed',p,i)
end
local function phase(c,s,ctx,r,now)
 if not owner(c,s,ctx,now) or ctx.zone~=r.zone then return false end
 if r.phase=='mission' then
  local group=r.key:match('^(%a+):');local j=s.missions;local section=group=='toau' and 0x80 or 0xFFFF
  if not j or not j.seen or not integer(j.seen[section],1,1e9) or group=='cop' and j.saved and j.saved.cop then return false end
  local v=Missions.status(s,r.key)
  return v.current==true and not require('mission_assist').helping(c,r.key)
 end
 local a,b=flags(s,r.key)
 if r.phase=='completed' then return a==false and b==true end
 if b~=false then return false end
 return (r.phase=='available' and a==false or r.phase=='active' and a==true)
end
local function apply(c,r,ctx,now)
 if not r then return false end
 if r.key:match('^%a+:') then return MS.observe_dialogue(c,r.id,ctx.owner,now) end
 return D.observe(c,r,now,ctx.owner)==true
end
local function u(d,o,n)local v=0;for i=n,1,-1 do v=v*256+d:byte(o+i)end;return v end
function M.reset()M.pending=nil end
local function note(ctx,line)
 if not ctx or not ctx.owner then return end
 if not M.trace or M.trace.owner~=ctx.owner or M.trace.zone~=ctx.zone then M.trace={owner=ctx.owner,zone=ctx.zone,rows={}} end
 local rows=M.trace.rows;rows[#rows+1]=line;if #rows>6 then table.remove(rows,1)end
end
function M.diagnostic(ctx)
 if not ctx or not M.trace or M.trace.owner~=ctx.owner or M.trace.zone~=ctx.zone then return {'No recent scene receipts in this zone.'}end
 return M.trace.rows
end
function M.invalid(event,out)
 local ok,i=pcall(function()return event.id end)
 if not ok or i==nil or (out and i==0x05B) or (not out and (i==0x032 or i==0x034 or i==0x052 or i==0x00A or i==0x00B))then M.reset()end
end
local function matches(r,e,o)
 local d=e.data;local plain=e.id==0x032
 if u(d,o,2)~=r.actor%4096 or u(d,o+2,2)~=r.zone or u(d,o+6,2)~=(plain and 0 or 8)
  or u(d,o+8,2)~=r.zone or u(d,o+10,2)~=0 then return false end
 if plain then return #r.params==0 end
 for i=0,7 do if u(d,8+i*4,4)~=(r.params[i+1] or 0) then return false end end
 return true
end
local function pending(c,s,ctx,now)
 local p=M.pending
 if not p or p.c~=c or p.s~=s or p.owner~=(ctx and ctx.owner) or now<p.at or now-p.at>900
  or p.finished and (now<p.finished or now-p.finished>30) or not phase(c,s,ctx,p.r,now) then M.reset();return end
 return p
end
function M.incoming(c,s,event,ctx,now)
 local e=Packet.read(event)
 if not e then M.invalid(event,false);return false end
 if e.id==0x00A or e.id==0x00B then M.reset();M.trace=nil;return false end
 if e.id==0x056 then
  -- Only reconcile relevant fresh journal lanes, not every quest every frame.
  if not owner(c,s,ctx,now) or e.size~=40 then return false end
  local port=u(e.data,36,2);if port>=64 and not by_port[port] then port=port-64 end
  local list=by_port[port];if not list then return false end
  local changed=false
  for _,r in ipairs(list)do
   local a,b=flags(s,r.key)
   if a==true and b==false then changed=apply(c,r.a_rule,ctx,now) or changed
   elseif a==false and b==true then changed=apply(c,r.c_rule,ctx,now) or changed end
  end
  return changed
 end
 if e.id~=0x032 and e.id~=0x034 and e.id~=0x052 then return false end
 if not owner(c,s,ctx,now)then M.reset();return false end
 if e.id==0x032 or e.id==0x034 then
  local plain=e.id==0x032;local o=plain and 8 or 40
  if e.size~=(plain and 20 or 52)then M.reset();return false end
  local old=pending(c,s,ctx,now);local d=e.data
  if old and old.data==d then return false end
  M.reset()
  local options=index[packet_key(u(d,4,4),u(d,o+4,2))]
  if not options then note(ctx,'NPC #'..u(d,4,4)..' scene '..u(d,o+4,2)..' | not mapped by shared detector');return false end
  local match
  for _,r in ipairs(options)do
   if phase(c,s,ctx,r,now) and matches(r,e,o) then
    if match then note(ctx,'Ambiguous scene; no checkpoint changed');return false end -- fail closed for cross-quest scene collision
    match=r
   end
  end
  if not match then note(ctx,'Mapped NPC/scene, but phase or parameters did not match');return false end
  local tail_changed=false
  if match.phase=='completed' and match.key=='112:80' and (match.event==562 or match.event==559) then
   -- The exact post-journal scene is a currently offered reward route, not item receipt.
   tail_changed=require('quest_reward_tail').truth_offer(c,s)
  end
  note(ctx,match.key..' '..match.step..' scene '..match.event..' | exact offer')
  local changed=apply(c,match.p_rule,ctx,now) or tail_changed
  if match.f_rule then M.pending={r=match,c=c,s=s,owner=ctx.owner,at=now,data=d}end
  return changed
 end
 local p=pending(c,s,ctx,now);if not p then return false end
 if e.size~=8 then M.reset();return false end
 local mode=u(e.data,4,4)
 if mode%256==2 then M.reset();return false end
 if mode~=1 or not p.finished then return false end
 M.reset()
 local changed=apply(c,p.r.f_rule,ctx,now)
 note(ctx,p.r.key..' '..p.r.step..' | final release '..(changed and 'recorded' or 'already checked, off, or overridden'))
 return changed
end
function M.outgoing(c,s,event,ctx,now)
 local e=Packet.read(event);if not e then M.invalid(event,true);return end
 if e.id~=0x05B then return end
 local p=pending(c,s,ctx,now);if not p then return end
 local r=p.r;local d=e.data
 if e.size~=20 or u(d,4,4)~=r.actor or u(d,12,2)~=r.actor%4096
  or u(d,16,2)~=r.zone or u(d,18,2)~=r.event or u(d,14,2)~=0
  or u(d,8,4)~=r.option then note(ctx,'Client finish did not match (cancel, different actor/scene/option)');M.reset();return end
 p.finished=p.finished or now;note(ctx,r.key..' '..r.step..' | final client response; waiting for server')
end
-- Existing once-per-second scan only. No new frame loop; no broad memory read.
function M.refresh(c,s,ctx,player,now)
 if not owner(c,s,ctx,now) or not player then return false end
 local cache=refresh_cache[c]
 if not cache or cache.state~=s or cache.owner~=ctx.owner then
  cache={state=s,owner=ctx.owner,keys={}};refresh_cache[c]=cache
 end
 local mode=type(c.step_detection)=='table' and type(c.step_detection.mode)=='table' and c.step_detection.mode[1] or 2
 local changed=false
 for _,r in ipairs(Data.journal)do
  local a,b=flags(s,r.key)
  local token=tostring(a)..':'..tostring(b)..':'..tostring(mode)
  local k='j:'..r.key
  if cache.keys[k]~=token then
   cache.keys[k]=token
   if a==true and b==false then changed=apply(c,r.a_rule,ctx,now) or changed
   elseif a==false and b==true then changed=apply(c,r.c_rule,ctx,now) or changed end
  end
 end
 if mode==0 then return changed end
 for _,r in ipairs(by_ki)do
  local a,b=flags(s,r.key);local k='ki:'..r.key
  if b==false and (a==true or r.available and a==false) then
   local ok,owned=pcall(function()return player:HasKeyItem(r.ki)end)
   local a2,b2=flags(s,r.key)
   if ok and owned==true and owner(c,s,ctx,now) and b2==false and (a2==true or r.available and a2==false) then
    local token='owned:'..tostring(mode)
    if cache.keys[k]~=token then
     cache.keys[k]=token
     changed=apply(c,r.rule,ctx,now) or changed
    end
   else cache.keys[k]=nil end
  else cache.keys[k]=nil end
 end
 return changed
end
return M
