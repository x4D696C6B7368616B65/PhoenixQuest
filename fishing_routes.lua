-- Passive, bounded reference fishing planner. Never sends game input.
local D=require('fishing_routes_data')
local M={data=D,by_spot={}}
for _,s in ipairs(D.spots)do M.by_spot[s.id]=s end
local function finite(n,min,max)return type(n)=='number' and n==n and n>=min and n<=max end
function M.context(ctx)
 local v=require('job_unlock_nearby').context(ctx);if not v then return end
 local out={owner=v.owner,zone=v.zone,rod_status='unknown',bait_status='unknown'}
 if type(ctx.fishing_context)=='function'then
  local ok,f=pcall(ctx.fishing_context)
  local after=require('job_unlock_nearby').context(ctx)
  if not after or after.owner~=v.owner or after.zone~=v.zone then return end
  if ok and type(f)=='table' and f.owner==v.owner and f.zone==v.zone then
   if finite(f.skill,0,110)then out.skill=f.skill end
   if D.baits[f.bait_id]then out.bait_id=f.bait_id end
   if D.rods[f.rod_id]then out.rod_id=f.rod_id end
   for _,kind in ipairs({'rod','bait'})do
    local id=f[kind..'_id'];local status=f[kind..'_status']
    if out[kind..'_id']then out[kind..'_status']='equipped'
    elseif status=='empty' then out[kind..'_status']='empty'
    elseif finite(id,1,65534) and (status==nil or status=='equipped')then out[kind..'_status']='other';out[kind..'_other_id']=id end
   end
  end
 end
 return out
end
function M.band(skill,cap)
 if not finite(skill,0,110)then return 'Skill unknown' end
 local gap=cap-skill
 if gap<=0 then return 'Reference cap reached' end
 if gap>12 then return 'Above preferred range (+'..string.format('%g',gap)..')' end
 return 'Within preferred +12 range (+'..string.format('%g',gap)..')'
end
local function contains(t,id)for _,v in ipairs(t)do if v==id then return true end end;return false end
function M.pool(spot_id,bait_id,skill)
 local s,b=M.by_spot[spot_id],D.baits[bait_id];if not s or not b then return {}end
 local rows={}
 for _,id in ipairs(s.fish)do
  if contains(b.fish,id)then
   local f=D.fish[id];rows[#rows+1]={fish=f,label=M.band(skill,f.cap),gap=skill and f.cap-skill or nil}
  end
 end
 table.sort(rows,function(a,b)if a.fish.cap~=b.fish.cap then return a.fish.cap<b.fish.cap end;return a.fish.name<b.fish.name end)
 return rows
end
function M.alternatives(spot_id,fish_id)
 local out={};local s=M.by_spot[spot_id];if not s or not contains(s.fish,fish_id)then return out end
 for id,b in pairs(D.baits)do
  if contains(b.fish,fish_id)then out[#out+1]={bait=b,pool=M.pool(spot_id,id)}end
 end
 table.sort(out,function(a,b)if #a.pool~=#b.pool then return #a.pool<#b.pool end;return a.bait.name<b.bait.name end)
 return out
end
function M.suggestions(ctx,zone_only)
 local c=M.context(ctx);if not c or c.skill==nil then return {}end
 local out={}
 for _,s in ipairs(D.spots)do
  if not zone_only or s.zone==c.zone then
   for _,id in ipairs(s.fish)do
    local f=D.fish[id]
    -- Special prerequisites stay visible in pool details, not ready recommendations.
    if f.cap>c.skill and not f.quest_only and f.keyitem==0 then
     out[#out+1]={spot=s,fish=f,gap=f.cap-c.skill,distance=math.abs(f.cap-c.skill-12)}
    end
   end
  end
 end
 table.sort(out,function(a,b)
  if a.distance~=b.distance then return a.distance<b.distance end
  if (a.spot.zone==c.zone)~=(b.spot.zone==c.zone)then return a.spot.zone==c.zone end
  if a.fish.name~=b.fish.name then return a.fish.name<b.fish.name end
  return a.spot.id<b.spot.id
 end)
 return out
end
local function saved(ctx,owner,create)
 local all=ctx.config.fishing_routes
 if all~=nil and (type(all)~='table' or all.version~=1 or type(all.by_owner)~='table')then return end
 if not all and create then all={version=1,by_owner={}};ctx.config.fishing_routes=all end
 if not all then return end
 local r=all.by_owner[owner];if r~=nil and type(r)~='table'then return end
 if not r and create then r={};all.by_owner[owner]=r end
 return r
end
function M.pin(ctx,spot_id,fish_id,bait_id,rod_id,expected_owner)
 local c=M.context(ctx);local s=M.by_spot[spot_id];local f=D.fish[fish_id]
 if not c or c.owner~=expected_owner or not s or not f or not contains(s.fish,fish_id)then return false end
 if bait_id and (not D.baits[bait_id] or not contains(D.baits[bait_id].fish,fish_id))then return false end
 if rod_id and not D.rods[rod_id]then return false end
 local r=saved(ctx,c.owner,true);if not r then return false end
 r.goal={spot=spot_id,fish=fish_id,bait=bait_id,rod=rod_id};return true
end
function M.goal(ctx)
 local c=M.context(ctx);if not c then return end
 local r=saved(ctx,c.owner,false);local g=r and r.goal
 if type(g)~='table' or not M.by_spot[g.spot] or not D.fish[g.fish] or not contains(M.by_spot[g.spot].fish,g.fish)then return end
 return g,c
end
function M.rows(ctx)
 local g,c=M.goal(ctx);if not g then return {}end
 local s,f=M.by_spot[g.spot],D.fish[g.fish]
 return {{id='fishing-route:goal',kind='fishing_route',key=g.spot,owner=c.owner,fish_id=g.fish,
  title='Fishing: '..f.name,objective=s.zone_name..' → '..s.area,
  progress='Fishing '..(c.skill and tostring(c.skill) or '?')..' / reference cap '..f.cap..' | '..M.band(c.skill,f.cap),
  compact=false,priority=40,auto_order=305,fingerprint=g.spot..':'..g.fish,automatic=true}}
end
function M.current(ctx,row)
 if type(row)~='table'then return end
 for _,r in ipairs(M.rows(ctx))do if r.id==row.id and r.owner==row.owner and r.key==row.key and r.fish_id==row.fish_id then return r end end
end
function M.unpin(ctx,row)
 local r=M.current(ctx,row);if not r then return false end
 local store=saved(ctx,r.owner,false);store.goal=nil;return true
end
function M.rod_note(rod_id,fish_id)
 local r,f=D.rods[rod_id],D.fish[fish_id];if not r or not f then return 'Rod suitability unknown; choose tackle to inspect.' end
 if f.rank>r.max_rank then return 'Fish rank exceeds this rod reference rating; review stronger tackle.' end
 if f.size~=r.size and not r.legendary then return 'Fish and rod size types differ; landing may be affected.' end
 return 'Reference rating covers this fish; not a guarantee against line loss, breakage or other catches.'
end
return M
