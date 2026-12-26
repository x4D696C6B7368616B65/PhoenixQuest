-- Blue means the next mapped personal objective, not a guarantee that every
-- hidden server prerequisite is satisfied. Existing starter gold stays separate.
-- Static exact zone/ID/name bindings, no live entity scan and no packet writes.
local Data=require('active_objective_npcs')
local Missions=require('missions')
local MS=require('mission_steps')
local QS=require('quest_steps')
local A=require('phoenix_availability')
local M={}
local preaccept={}
for _,r in ipairs(require('dialogue_checkpoint_data').scenes)do
 if r.phase=='available' then preaccept[r.key..' '..r.step]=true end
end
local by_zone={}
for k,r in pairs(Data)do
 local key,step=k:match('^(%S+) (.+)$')
 local z=by_zone[r.zone] or {};by_zone[r.zone]=z
 local g=z[key] or {};z[key]=g;g[step]=r
end
function M.has_zone(zone)return by_zone[zone]~=nil end
local function fresh(j,section)
 return j and j.seen and type(j.seen[section])=='number' and j.seen[section]>0
end
local groups={'sandoria','bastok','windurst','zilart','cop','toau'}
local function helping(c,k,mission)
 local shares=type(c.quest_shares)=='table' and c.quest_shares
 local sessions=shares and shares[mission and 'mission_sessions' or 'sessions']
 local r=type(sessions)=='table' and sessions[k]
 return type(r)=='table' and r.active==true and r.mode=='help'
end
local function target(c,s,k)
 local group=k:match('^(%a+):')
 if group then
  local section=group=='toau' and 0x80 or 0xFFFF
  local j=s.missions
  if not fresh(j,section) or group=='cop' and j.saved and j.saved[group] then return end
  local st=Missions.status(s,k)
  if not st.current or st.postponed or helping(c,k,true) then return end
  -- No creation of saved mission records while only rendering a marker.
  local model=type(c.mission_steps)=='table' and type(c.mission_steps[k])=='table' and c or {}
  local v=MS.view(model,k)
  if v and not v.needs_route then return v.next_step end
 else
  -- Do not inspect every active quest or create new tracking state. Only a
  -- personal pin/focus can request the marker, as for existing blue outlines.
  local q=c.quest_steps
  if not (c.goals and c.goals[k] or q and q.focus_key==k) or not A.quest(k) then return end
  local port,id=k:match('^(%d+):(%d+)$');port,id=tonumber(port),tonumber(id)
  if not port or not id or not fresh(s,port) or not fresh(s,port+64) or s.saved and s.saved[port] then return end
  local d=require('detector')
  local active=d.flag(s,'active',port,id)
  if active==nil or d.flag(s,'completed',port,id)~=false or QS.hidden(c,s,k) or require('quest_assist').helping(c,k) then return end
  local status=QS.status(c,s,k)
  if status and not status.completed and not status.repeat_run then
   if active==true then return status.next_step end
   -- Source-mapped multi-scene acceptance: after a confirmed earlier local
   -- checkpoint in a pinned/focused quest, its next preaccept conversation is
   -- blue although the journal hasn't accepted the quest yet. First offer
   -- remains gold; an unknown journal or arbitrary inactive quest is not blue.
   if status.done>0 and status.next_step and preaccept[k..' '..status.next_step.id] then return status.next_step end
  end
 end
end
local function resolve(c,s,ctx,entity)
 local out={}
 local zone=by_zone[ctx.zone] or {}
 local candidates={}
 for _,group in ipairs(groups)do local m=Missions.current(s,group);if m and zone[m.key] then candidates[m.key]=true end end
 for k in pairs(type(c.goals)=='table' and c.goals or {})do if zone[k] then candidates[k]=true end end
 local focus=type(c.quest_steps)=='table' and c.quest_steps.focus_key
 if focus and zone[focus] then candidates[focus]=true end
 for k in pairs(candidates)do
  -- One bad/temporarily unloaded entity or checklist must not suppress the
  -- whole zone. The native renderer already checks the exact server ID,
  -- static index, NPC flags/type, HP, and distance. Keep the same identity
  -- and distance checks here where available; do not double-gate by UI name.
  local ok,hit=pcall(function()
   local steps=zone[k];local step=target(c,s,k)
   local r=step and steps[step.id]
   if not r or step.title~=r.title or step.optional then return end
   local n=r.id%4096
   if entity and entity:GetServerId(n)==r.id and entity:GetSpawnFlags(n)==2 then
    local d=entity:GetDistance(n)
    if type(d)=='number' and d>=0 and d<=1444 then return {id=r.id,distance=d,code=4} end
   end
  end)
  if ok and hit then out[#out+1]=hit end
 end
 table.sort(out,function(a,b)if a.distance==b.distance then return a.id<b.id end return a.distance<b.distance end)
 return out
end
function M.append(c,s,ctx,entity,rows,add,max_rows)
 if not ctx or not entity or not M.has_zone(ctx.zone) or not s or not A.zone(ctx.zone)
  or type(ctx.owner)~='string' or ctx.owner=='' or s.owner~=ctx.owner or s.bound_config~=c
  or not c.mog_rank or c.mog_rank.owner~=ctx.owner then return rows end
 local ok,hits=pcall(resolve,c,s,ctx,entity)
 if ok then for _,r in ipairs(hits)do if #rows>=max_rows then break end;add(r.id,r.code) end end
 return rows
end
function M.diagnostic(c,s,ctx,entity)
 local lines={}
 for _,group in ipairs(groups)do
  local m,raw=Missions.current(s,group)
  if m then
   local st=Missions.status(s,m.key)
   local v=MS.view(type(c.mission_steps)=='table' and type(c.mission_steps[m.key])=='table' and c or {},m.key)
   local step=v and v.next_step
   local r=step and Data[m.key..' '..step.id]
   if r and r.zone==ctx.zone then
    local usable=target(c,s,m.key)~=nil
    lines[#lines+1]=m.number..' '..step.title..' | mission '..tostring(raw)..' | '..(usable and 'eligible' or 'not eligible: '..st.label)
    local n=r.id%4096
    local ok,id,name,flags,kind,hp,dist=pcall(function()
     return entity:GetServerId(n),entity:GetName(n),entity:GetSpawnFlags(n),entity:GetType(n),entity:GetHPPercent(n),entity:GetDistance(n)
    end)
    lines[#lines+1]=string.format('Expected %s #%d idx%d | live %s #%s flags=%s type=%s HP=%s d2=%s',r.name,r.id,n,ok and tostring(name) or 'unavailable',tostring(id),tostring(flags),tostring(kind),tostring(hp),tostring(dist))
   elseif group=='cop' then
    lines[#lines+1]='CoP '..tostring(raw)..' | '..(step and step.title or 'no next step')..' | '..(r and ('target zone '..r.zone) or 'no exact NPC binding')
   end
  elseif group=='cop' then lines[#lines+1]='CoP current mission not received (raw '..tostring(raw)..'). Zone once if just loaded.' end
 end
 return lines
end
return M
