-- Gold-only coverage. Keep renderer, range, cadence and prior slots unchanged.
local Data=require('npc_quest_starter_data')
local Journal=require('detector')
local Steps=require('quest_steps')
local Available=require('phoenix_availability')
local Fame=require('fame')
local Missions=require('missions')
local M={}
local by_zone={}
local player_zones={}
local keys={}
local function key(k)
 if not keys[k] then
  local port,id=k:match('^(%d+):(%d+)$')
  port,id=tonumber(port),tonumber(id)
  assert(Journal.valid(port,id),'Invalid quest starter key: '..k)
  keys[k]={port=port,byte=math.floor(id/8)+1,bit=2^(id%8),bytes=(Journal.logs[port].limit or 256)/8}
 end
 return keys[k]
end
for zone,list in pairs(Data) do
 local groups,lookup={},{}
 for _,r in ipairs(list) do
  local g=lookup[r.id]
  if not g then
   g={id=r.id,name=r.name,index=r.id%4096,rules={}}
   lookup[r.id]=g;groups[#groups+1]=g
  end
  g.rules[#g.rules+1]=r
  if r.key then key(r.key) end
  if r.title or r.ki or r.missing_ki or r.fishing then player_zones[zone]=true end
  for _,kind in ipairs({'finish','accept','avoid','unused','started'}) do
   for _,k in ipairs(r[kind] or {}) do key(k) end
  end
 end
 by_zone[zone]=groups
end

function M.has_zone(zone) return by_zone[zone]~=nil end
function M.needs_player(zone) return player_zones[zone]==true end

local function flags(s,k)
 local f=keys[k];local p=f.port;local seen=s.seen
 if not seen or type(seen[p])~='number' or type(seen[p+64])~='number'
  or seen[p]<=0 or seen[p+64]<=0 or (s.saved and s.saved[p]) then return end
 local a=s.active and s.active[p];local b=s.completed and s.completed[p]
 if type(a)~='string' or type(b)~='string' or #a~=f.bytes or #b~=f.bytes then return end
 return math.floor(a:byte(f.byte)/f.bit)%2==1,math.floor(b:byte(f.byte)/f.bit)%2==1
end
local function requirements(c,s,ctx,r,now,fame_cache,counts,rank)
 if r.level and (type(ctx.main_level)~='number' or ctx.main_level<r.level) then return false end
 if r.job and ctx.main_job~=r.job then return false end
 if r.max_job and (type(ctx.main_job)~='number' or ctx.main_job<1 or ctx.main_job>r.max_job) then return false end
 if r.max_level and (type(ctx.main_level)~='number' or ctx.main_level>r.max_level) then return false end
 if r.not_item then
  if type(counts)~='table' or type(counts._main)~='table' then return false end
  for _,id in ipairs(r.not_item) do
   local count=counts[id]
   if type(count)=='number' and count>0 then return false end
  end
 end
 if r.rank and (type(rank)~='number' or rank<r.rank) then return false end
 if r.capacity and (type(counts)~='table' or counts._main_capacity~=r.capacity) then return false end
 if r.item then
  local n=type(counts)=='table' and type(counts._main)=='table' and counts._main[r.item]
  if type(n)~='number' or n<1 then return false end
 end
 if r.cop_at then
  local j=s.missions
  if not j or not j.seen or not j.seen[0xFFFF] or (j.saved and j.saved.cop) or (j.postponed and j.postponed.cop) then return false end
  local mission,raw=Missions.current(s,'cop')
  if not mission or type(raw)~='number' or raw<r.cop_at then return false end
 end
 if r.missions then
  for _,k in ipairs(r.missions) do
   local g=k:match('^(%w+):')
   local sect=g=='cop' and 0xFFFF or g=='toau' and 0xD8
   if not sect or not s.missions or not s.missions.seen or not s.missions.seen[sect] then return false end
   local status=Missions.status(s,k)
   if status.completed~=true or status.saved or status.postponed then return false end
  end
 end
 if r.fame then
  local area,level=r.fame[1],r.fame[2]
  if fame_cache[area]==nil then
   local f=type(now)=='number' and c.fame and c.fame.owner==ctx.owner and Fame.get(c,area)
   fame_cache[area]=(f and f.seen_at<=now and now-f.seen_at<=600 and f.level) or false
  end
  local known=fame_cache[area]
  if not known or known<level then return false end
 end
 if r.finish then for _,k in ipairs(r.finish) do local _,done=flags(s,k);if done~=true then return false end end end
 if r.started then
  for _,k in ipairs(r.started) do local active,done=flags(s,k);if active~=true and done~=true then return false end end
 end
 if r.accept then for _,k in ipairs(r.accept) do local active,done=flags(s,k);if active~=true or done~=false then return false end end end
 if r.avoid then for _,k in ipairs(r.avoid) do if flags(s,k)~=false then return false end end end
 if r.unused then for _,k in ipairs(r.unused) do local active,done=flags(s,k);if active~=false or done~=false then return false end end end
 return true
end
local function nearby(entity,g)
 local i=g.index
 if entity:GetServerId(i)~=g.id or entity:GetSpawnFlags(i)~=2 or entity:GetName(i)~=g.name then return end
 local d=entity:GetDistance(i)
 -- Same staging margin as the stable-bird path. Native range stays 30 yalms.
 if type(d)=='number' and d>=0 and d<=1444 then return d end
end
local function not_manual(c,k)
 local record=c.quest_steps and c.quest_steps.progress and c.quest_steps.progress[k]
 if type(record)~='table' then return true end
 if record.manual_complete==true or record.repeat_run==true then return false end
 if type(record.done)=='table' then
  for _,v in pairs(record.done) do if v==true then return false end end
 end
 return true
end
local function current_gate(player,readings,r)
 if not r.ki and not r.missing_ki and not r.title and not r.fishing then return true end
 if not player then return false end
 if r.fishing then
  if readings.fishing==nil then
   local ok,v=pcall(function()return player:GetCraftSkill(0):GetSkill()end)
   readings.fishing=ok and type(v)=='number' and v>=0 and v<=120 and v or false
  end
  if not readings.fishing or readings.fishing<r.fishing then return false end
 end
 if r.title then
  if readings.title==nil then
   local ok,v=pcall(function() return player:GetTitle() end)
   readings.title=ok and type(v)=='number' and v or false
  end
  if readings.title~=r.title then return false end
 end
 local k=r.ki or r.missing_ki
 if not k then return true end
 if readings[k]==nil then
  local ok,v=pcall(function() return player:HasKeyItem(k) end)
  readings[k]=ok and type(v)=='boolean' and (v and 'owned' or 'absent') or 'unknown'
 end
 return readings[k]==(r.ki and 'owned' or 'absent')
end
local function is_offer(c,s,ctx,r,now,cache,counts,rank)
 if not r.key then
  -- Kazham pass has no quest-log entry; require a live authenticated snapshot
  -- before the client-side key item check. Never assume absence on read error.
  local seen=s.missions and s.missions.seen and s.missions.seen[0xFFFF]
  return r.missing_ki and type(seen)=='number' and seen>0
 end
 local active,done=flags(s,r.key)
 return active==false and done==false and Available.quest(r.key)
  and requirements(c,s,ctx,r,now,cache,counts,rank) and not_manual(c,r.key)
end
local function nearest(c,s,ctx,now,entity,used,counts,rank,player)
 local hits,cache,readings={},{},{}
 for _,g in ipairs(by_zone[ctx.zone]) do
  if not used[g.id] then
   local distance
   for _,r in ipairs(g.rules) do
    if is_offer(c,s,ctx,r,now,cache,counts,rank) then
     if distance==nil then distance=nearby(entity,g) or false end
     if distance==false then break end
     if current_gate(player,readings,r) and (not r.key or not Steps.hidden(c,s,r.key)) then
      hits[#hits+1]={id=g.id,distance=distance};break
     end
    end
   end
  end
 end
 table.sort(hits,function(a,b)
  if a.distance==b.distance then return a.id<b.id end
  return a.distance<b.distance
 end)
 return hits
end

function M.append(c,s,ctx,now,entity,rows,used,add,max_rows,counts,rank,player)
 if #rows>=max_rows or not entity or not ctx or not by_zone[ctx.zone]
  or not Available.zone(ctx.zone) or type(ctx.owner)~='string' or ctx.owner==''
  or not s or s.owner~=ctx.owner or s.bound_config~=c or not c.mog_rank or c.mog_rank.owner~=ctx.owner then return rows end
 -- Failure of the optional expansion cannot clear existing quest/travel glow.
 local ok,hits=pcall(nearest,c,s,ctx,now,entity,used,counts,rank,player)
 if ok then
  for _,hit in ipairs(hits) do
   if #rows>=max_rows then break end
   add(hit.id,3)
  end
 end
 return rows
end
return M
