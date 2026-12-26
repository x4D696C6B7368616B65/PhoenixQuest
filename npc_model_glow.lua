-- Local-only compatibility bridge for the approved stock-HeadsUp outline path.
-- No automatic native plugin load, targeting, packets, trades or warps.
local Q=require('npc_live_quest_glow')
local CityQuest=require('npc_city_quest_glow')
local Starters=require('npc_quest_starter_glow')
local MissionStarts=require('npc_mission_start_glow')
local Active=require('npc_active_objective_glow')
local Travel=require('npc_travel_glow')
local T=require('travel')
local CQ=require('conquest')
local Missions=require('missions')
local Quest=require('quest_steps')
local Op=require('npc_op_glow_rules')
local Whitegate=require('npc_whitegate_glow_rules')
local CityWarp=require('npc_city_warp_glow_rules')
local Birds=require('npc_chocobo_glow')
local M={}
local max_slots=8
local travel_color=1 -- Existing native mint outline; same for all eligible travel.
local event='phoenixquest_npc_outline_v4'
local cap='[PhoenixQuestGlow:5]'
local function manager(core)
 local ok,m=pcall(function()
  local p=core:GetPluginManager()
  if not p or p:IsLoaded('HeadsUp')~=true or p:IsLoaded('PhoenixQuestGlow')~=true then return end
  local x=p:Get('PhoenixQuestGlow');local d=x and x:GetDescription()
  if type(d)=='string' and d:find(cap,1,true) then return p end
 end)
 if ok then return m end
end
local function emit(m,owner,zone,rows)
 local ffi=require('ffi');local a=ffi.new('uint8_t[72]')
 local function put(at,value)
  for i=0,3 do a[at+i]=math.floor(value/(256^i))%256 end
 end
 put(0,owner);put(4,zone)
 for i=1,math.min(#rows,max_slots)do put(i*8,rows[i].id);put(i*8+4,rows[i].code)end
 m:RaiseEvent(event,tonumber(ffi.cast('uintptr_t',a)),72)
end
function M.option(c)
 if type(c.npc_model_glow)~='table' or type(c.npc_model_glow[1])~='boolean' then c.npc_model_glow={true} end
 return c.npc_model_glow
end
function M.clear(core)
 M.sent=nil
 if not M.active then return end
 M.active=nil;M.last=nil
 local m=manager(core);if m then pcall(emit,m,0,0,{})end
end
local function registered(c,region,unlock)
 local p=T.ensure(c)
 local reading=p.observed_outposts[tostring(T.live.nation)]
 return reading and reading.values and reading.values[unlock]==true or false
end
function M.resolve(c,s,ctx,counts,now,player,entity)
 local rows,used={},{}
 local function add(id,code)if id and not used[id] then rows[#rows+1]={id=id,code=code};used[id]=true end end
 Active.append(c,s,ctx,entity,rows,add,max_slots)
 for _,r in ipairs(Q.resolve(c,s,ctx,counts,now))do add(r.id,r.code)end
 for _,r in ipairs(CityQuest.resolve(c,s,ctx,counts,now))do add(r.id,r.code)end
 add(Travel.district_npc(ctx.zone),travel_color)
 local r=Whitegate.by_zone[ctx.zone]
 -- A free-warp locator, like the district Tarus. Phoenix's published live
 -- source currently holds the Candescence. The renderer still requires this
 -- exact NPC to be present, visible and within the ordinary outline range.
 if r and r.kind=='shihu' then add(r.server_id,travel_color) end
 local live=T.live
 local rank=live.owner==ctx.owner and live.zone==ctx.zone and live.rank or nil
 local function finish()
  Birds.append(ctx,entity,rows,add,max_slots)
  MissionStarts.append(c,s,ctx,player,entity,rows,add,max_slots)
  return Starters.append(c,s,ctx,now,entity,rows,used,add,max_slots,counts,rank,player)
 end
 if live.owner~=ctx.owner or live.zone~=ctx.zone then return finish() end
 if r and r.kind~='shihu' then
  local _,mission=Missions.current(s,'toau')
  local inv=type(counts)=='table' and counts._main
  local f={owner=ctx.owner,zone=ctx.zone,visible=true,now=now,gil=live.gil,
    past_immortal_sentries=type(mission)=='number' and mission>1 and mission<65535,
    inventory_silver=type(inv)=='table' and (inv[2185] or 0)>0,
    completed=function(key)
      local q=Quest.status(c,s,key);return q.live_complete==true and q.saved_complete~=true
    end}
  if Whitegate.eligible(r,f) then add(r.server_id,travel_color) end
 end
 local inputs={visible=true,owner=ctx.owner,zone=ctx.zone,nation=live.nation,level=live.level,gil=live.gil,now=now}
 inputs.registered=function(region,unlock)return registered(c,region,unlock)end
 inputs.conquest_owner=function(region)
  return CQ.fresh(now) and CQ.owners[region] or nil
 end
 inputs.return_receipt=Op.last_return_offer
 for _,match in ipairs(Op.for_zone(ctx.zone,inputs))do add(match.server_id,travel_color)end
 if CityWarp.by_zone[ctx.zone] then
  local f={owner=ctx.owner,zone=ctx.zone,visible=true,nation=live.nation,now=now,
    main_job=ctx.main_job,main_level=ctx.main_level,main_inventory=type(counts)=='table' and counts._main,
    ef_badge=player~=nil and CityWarp.has_ef_badge(player)}
  f.active_quest=function(key)
   local q=Quest.status(c,s,key)
   return q.active==true and q.live_complete==false and not q.saved_complete
  end
  for _,hit in ipairs(CityWarp.for_zone(ctx.zone,f))do add(hit.server_id,travel_color) end
 end
 return finish()
end
function M.tick(core,settings,c,s,counts,now,preview)
 if preview or not M.option(c)[1] then M.clear(core);M.last_status=preview and 'demo active' or 'disabled';return end
 if M.last and now>=M.last and now-M.last<1 then return end
 if M.last and now<M.last then M.clear(core)end
 M.last=now
 local m=manager(core)
 if not m then M.active=nil;M.sent=nil;M.last_status='matching native renderer/HeadsUp not loaded';return end
 local ctx=require('fame').context(core,settings)
 local owner=ctx and tonumber(ctx.owner:match('^(%d+):'))
 if not owner or not s or s.owner~=ctx.owner or s.bound_config~=c or not c.mog_rank or c.mog_rank.owner~=ctx.owner then M.clear(core);M.last=now;M.last_status='character identity not ready';return end
 local player
 if CityWarp.by_zone[ctx.zone] or MissionStarts.has_zone(ctx.zone) or Starters.needs_player(ctx.zone) then
  local found,v=pcall(function()return core:GetMemoryManager():GetPlayer()end)
  if found then player=v end
 end
 local entity
 if Birds.has_zone(ctx.zone) or Starters.has_zone(ctx.zone) or MissionStarts.has_zone(ctx.zone) or Active.has_zone(ctx.zone) then
  local found,v=pcall(function()return core:GetMemoryManager():GetEntity()end)
  if found then entity=v end
 end
 local ok,rows=pcall(M.resolve,c,s,ctx,counts,now,player,entity)
 if not ok or #rows==0 then M.clear(core);M.last=now;M.last_status=ok and 'no eligible nearby rows' or ('resolver error: '..tostring(rows));M.sent=nil;return end
 local sent,err=pcall(emit,m,owner,ctx.zone,rows)
 if sent then M.active=true;M.last_status='sent to native renderer';M.sent={zone=ctx.zone,at=now,rows=rows}
 else M.last_status='native event error: '..tostring(err);M.sent=nil end
end
function M.status(core,c)
 if not manager(core) then return 'Load the matching PhoenixQuestGlow renderer alongside stock HeadsUp. No outline is sent.' end
 if not M.option(c)[1]then return 'Off.' end
 return 'Gold: eligible quest or mission start. Blue: next mapped quest or mission objective. Mint: verified travel, warps, or stable birds.'
end
function M.diagnostic(core,settings,c,s,now)
 local lines={'Glow: '..(M.last_status or 'not yet ticked')..' | '..(M.option(c)[1] and 'enabled' or 'disabled')}
 if require('perf_quiet').quiet then lines[#lines+1]='Display isolation is on (/pq perf normal).' end
 local ctx=require('fame').context(core,settings)
 if not ctx then lines[#lines+1]='Character/zone not ready.';return lines end
 local ok,entity=pcall(function()return core:GetMemoryManager():GetEntity()end)
 if ok and entity then
  local got,rows=pcall(Active.diagnostic,c,s,ctx,entity)
  if got then for _,line in ipairs(rows)do lines[#lines+1]=line end else lines[#lines+1]='Objective diagnosis error: '..tostring(rows)end
  -- Native stock HeadsUp shares stencil references. Diagnostic only, never
  -- on the frame path: the renderer refuses >=96 actors (source kActorsCeiling).
  local measured,count=pcall(function()
   local n=entity:GetEntityMapSize();if type(n)~='number' or n<1 or n>4096 then return end
   local total=0
   for i=0,n-1 do local raw=entity:GetRawEntity(i);if raw and raw~=0 then local actor=entity:GetActorPointer(i);if actor and actor~=0 then total=total+1 end end end
   return total
  end)
  if measured and count then lines[#lines+1]='Native actor count: '..count..(count>=96 and ' (renderer crowd limit reached)' or ' / 96 ceiling')end
 end
 local sent=M.sent
 if sent and sent.zone==ctx.zone and now-sent.at<=3 then
  local parts={};for i=1,math.min(#sent.rows,8)do local r=sent.rows[i];parts[#parts+1]=r.id..':'..r.code end
  lines[#lines+1]='Last native rows (ID:color): '..table.concat(parts,', ')
 else lines[#lines+1]='No fresh rows sent in this zone.' end
 return lines
end
function M.draw(i,ctx,core)
 if i.Checkbox('Live model glow: verified quest and travel NPCs',M.option(ctx.config))then
  if not M.option(ctx.config)[1]then M.clear(core)end
  ctx.save()
 end
 i.TextWrapped(M.status(core,ctx.config))
end
return M
