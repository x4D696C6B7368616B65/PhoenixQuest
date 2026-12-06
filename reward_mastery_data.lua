-- Cosmetic reward overview. Counts use the existing evidence models, on a
-- detached projection so opening the hall cannot normalize or select rewards.
local A=require('activity_ranks');local R=require('mog_rank');local Taxi=require('tele_taxi')
local E=require('reward_eligibility');local C=require('craft_cosmetics');local M={cache=setmetatable({},{__mode='k'}),dynamic_cache=setmetatable({},{__mode='k'}),builds=0,dynamic_builds=0}
C.register(A,{}) -- The ten fixed synthesis tracks are part of the fixed catalog.
local fixed={};for _,key in ipairs(A.order)do if not key:match('^synth_item:')then fixed[#fixed+1]=key end end
local empty={}
local function tableof(t)return type(t)=='table' and t or empty end
local function copy(t)local out={};for k,v in pairs(tableof(t))do out[k]=v end;return out end
local function count(n)return type(n)=='number' and n==n and n>=0 and n<math.huge and n or 0 end
local function project(c)
 local p=tableof(c.mog_rank);local q={owner=p.owner,xp=p.xp,stats=copy(p.stats)}
 local function field(parent,key)return tableof(tableof(p[parent])[key])end
 q.signet={owner=tableof(p.signet).owner,applications=tableof(p.signet).applications}
 q.sanction={owner=tableof(p.sanction).owner,applications=tableof(p.sanction).applications}
 q.garden={counts=copy(field('garden','counts'))}
 q.gathering={counts=copy(field('gathering','counts'))};q.hunts={rank_points=tableof(p.hunts).rank_points}
 q.monsters={cycle=copy(field('monsters','cycle'))};q.taxi=copy(p.taxi)
 q.taxi.theme=copy(q.taxi.theme);q.taxi.palette=copy(q.taxi.palette)
 q.mastery={job=copy(field('mastery','job')),craft=copy(field('mastery','craft'))}
 q.trophies={points=tableof(p.trophies).points,items={}}
 for _,egg in ipairs(require('chocobo_data').eggs)do q.trophies.items[tostring(egg.id)]=field('trophies','items')[tostring(egg.id)]end
 for id in pairs(require('legendary_activity_data').relic_terminal_items)do q.trophies.items[tostring(id)]=field('trophies','items')[tostring(id)]end
 local life=tableof(p.life);q.life={credits=copy(life.credits),selected=life.selected,shells={},chocobo_birds=life.chocobo_birds}
 if life.selected then q.life.shells[life.selected]=copy(tableof(life.shells)[life.selected])end
 q.chatter={counts=copy(field('chatter','counts'))};q.pets={counts=copy(field('pets','counts'))}
 local commerce=tableof(p.commerce);q.commerce={successful=commerce.successful}
 for _,key in ipairs({'counts','credits','units','gil'})do q.commerce[key]=copy(commerce[key])end
 q.parse={points=tableof(p.parse).points}
 local travel=tableof(p.travel_roles);q.travel_roles={owner=travel.owner,tracks={},recent={}}
 if type(p.owner)=='string' and p.owner~='' and travel.owner==p.owner then
  for key,row in pairs(tableof(travel.tracks))do q.travel_roles.tracks[key]=copy(row)end
 end
 q.zone_visits=copy(p.zone_visits);q.zone_visits.zones=copy(q.zone_visits.zones);q.zone_visits.regions=copy(q.zone_visits.regions);q.zone_visits.recent={}
 local craft=tableof(p.craft_history)
 q.craft_history={crafts=tableof(craft.crafts),recipes=tableof(craft.recipes),items={}}
 local trail=require('trail_markings').view(c,p.owner)
 local projected={owner=trail.owner,checks=trail.checks,entries=trail.entries,unique=copy(trail.unique),entered=copy(trail.entered)}
 return {mog_rank=q,trail_markings=projected},p,craft
end
M.project=project
local function tier(thresholds,value)return E.tier(thresholds,value)end
local function color(c)return {c[1],c[2],c[3],c[4] or 1}end
local function anonymous()return {name='Undiscovered',earned=false,search=''}end
local function reward(name,palette,category,kind,key,index,current)
 local row={name=name,earned=true,color=color(palette),category=category,search=(name..' '..category):lower(),kind=kind,key=key,index=index}
 return require('reward_milestones').attach(row,kind,key,index,current)
end
local function group(name,kind,key,earned,total)
 -- The group identity is public only after canonical activity evidence.
 return {id=kind..':'..(key or ''),name=name,earned=earned,total=total,remaining=total-earned,rows={}}
end
local function sort_groups(groups)
 table.sort(groups,function(a,b)local aa,bb=a.name:lower(),b.name:lower();if aa==bb then return a.id<b.id end;return aa<bb end)
end
function M.get(c)
 local view,p,craft=project(c);local taxi_credits=Taxi.ensure(view).credits;local values={};local signature={tostring(p),tostring(p.owner),tostring(view.mog_rank.xp),tostring(taxi_credits),tostring(Taxi.reward_tier(view)),tostring(R.reward_tier(view))}
 for _,key in ipairs(fixed)do local n=count(A.count(view,key));values[key]=n;signature[#signature+1]=tostring(n)end
 local total=tableof(craft.total)
 -- Receipt totals are the canonical content revision; attempts alone do not
 -- rebuild thousands of discovered item titles. Identity catches owner reloads.
 local craft_version=table.concat({tostring(p),tostring(p.owner),tostring(craft),tostring(craft.items),tostring(total.success),tostring(total.failed),tostring(total.hq),tostring(total.unique),tostring(total.output_units)},'|')
 signature[#signature+1]=craft_version
 local version=table.concat(signature,'|');local cached=M.cache[c]
 if cached and cached.version==version then return cached,cached.revision end
 local out={fixed={},dynamic={},groups={},dynamic_groups={},activities={},earned=0,total=0,discovered_items=0,dynamic_earned=0,undiscovered_activities=0,version=version,owner=p.owner}
 local unknown={id='undiscovered',anonymous=true,name='Undiscovered activities',earned=0,total=0,remaining=0,rows={}}
 local function track(name,thresholds,n,title,palette,kind,key,verified)
  local earned=verified or tier(thresholds,n);local size=#thresholds
  out.total=out.total+size;out.earned=out.earned+earned
  local g
  local discovered=verified~=nil and verified>0 or verified==nil and n>0
  if discovered then
   out.activities[#out.activities+1]={name=name,earned=earned,total=size,remaining=size-earned,search=name:lower()}
   g=group(name,kind,key,earned,size);out.groups[#out.groups+1]=g
  else
   out.undiscovered_activities=out.undiscovered_activities+1;g=unknown
   unknown.total=unknown.total+size;unknown.remaining=unknown.total
  end
  for index=1,size do
   -- Locked rows never receive source keys, indices, categories, hints, colors,
   -- milestone text or search terms. Only discovered group totals are public.
   local row=index<=earned and reward(title(index),palette(index),name,kind,key,index,n) or anonymous()
   out.fixed[#out.fixed+1]=row;g.rows[#g.rows+1]=row
  end
 end
 local ranks={};for n,t in ipairs(R.tiers)do ranks[n]=t.level end
 track('PhoenixQuest rank',ranks,R.level(view.mog_rank.xp),function(n)return R.tiers[n].name end,function(n)return R.tiers[n].color end,'rank',nil,R.reward_tier(view))
 local taxi={};for n,t in ipairs(Taxi.tiers)do taxi[n]=t.count end
 track('TeleTaxi',taxi,taxi_credits,function(n)return Taxi.tiers[n].name end,function(n)return Taxi.tiers[n].color end,'taxi',nil,Taxi.reward_tier(view))
 for _,key in ipairs(fixed)do local d=A.data[key]
  track(d.name,d.thresholds,values[key],function(n)return d.titles[n]end,function(n)return A.color(key,n)end,'activity',key)
 end
 -- Item-synthesis tracks are unbounded and discovered from this character's
 -- receipts only. They never change the fixed denominator or expose future tiers.
 local previous=M.dynamic_cache[c]
 if previous and previous.version==craft_version then
  out.dynamic=previous.rows;out.dynamic_groups=previous.groups;out.discovered_items=previous.items;out.dynamic_earned=#previous.rows;out.dynamic_revision=previous.revision
 else
 local items={};for id,item in pairs(tableof(craft.items))do
  if type(id)=='string' and id:match('^%d+$') and type(item)=='table' and count(item.success)>=1 then items[#items+1]=id end
 end
 table.sort(items,function(a,b)return tonumber(a)<tonumber(b)end)
 if #items>0 then
  view.mog_rank.craft_history.items=tableof(craft.items);C.register(A,view)
  for _,id in ipairs(items)do local key='synth_item:'..id;local d=A.data[key];local n=count(craft.items[id].success)
   out.discovered_items=out.discovered_items+1
   local g=group(d.name,'activity',key,tier(d.thresholds,n),#d.thresholds);out.dynamic_groups[#out.dynamic_groups+1]=g
   for index=1,#d.thresholds do
    local row=index<=g.earned and reward(d.titles[index],A.color(key,index),d.name,'activity',key,index,n) or anonymous()
    g.rows[#g.rows+1]=row
    if row.earned then out.dynamic[#out.dynamic+1]=row end
   end
  end
 end
 out.dynamic_earned=#out.dynamic
 table.sort(out.dynamic,function(a,b)return a.name:lower()<b.name:lower()end)
 M.dynamic_builds=M.dynamic_builds+1
 out.dynamic_revision=M.dynamic_builds
 sort_groups(out.dynamic_groups)
 M.dynamic_cache[c]={version=craft_version,rows=out.dynamic,groups=out.dynamic_groups,items=out.discovered_items,revision=out.dynamic_revision}
 end
 sort_groups(out.groups)
 if unknown.total>0 then out.groups[#out.groups+1]=unknown end
 -- Preserve the flat earned-first projection for existing consumers. The Hall
 -- groups use canonical tier order within each discovered activity; never-seen
 -- activities remain pooled, without a source-to-slot mapping.
 local earned,unknown={},{};for _,row in ipairs(out.fixed)do local dest=row.earned and earned or unknown;dest[#dest+1]=row end
 table.sort(earned,function(a,b)return a.name:lower()<b.name:lower()end)
 out.fixed=earned;for _,row in ipairs(unknown)do out.fixed[#out.fixed+1]=row end
 table.sort(out.activities,function(a,b)return a.name:lower()<b.name:lower()end)
 M.builds=M.builds+1;out.revision=M.builds;M.cache[c]=out;return out,out.revision
end
return M
