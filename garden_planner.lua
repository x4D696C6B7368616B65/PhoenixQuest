-- Target-driven gardening plans. Selecting a target/path never feeds a pot.
local M={}
local Gardening=require('gardening');local Data=require('garden_data')
local Conquest=require('conquest');local Vendors=require('vendors');local Help=require('ui_help')
local Outcomes=require('garden_outcomes')
M.feed_windows=Data.feed_windows;M.outcomes=Outcomes
local by_seed,by_target,by_path,targets,item_names,by_feed={},{},{},{},{},{}
local function feed_key(r)return r.seed..':'..r.first..':'..tostring(r.second)end
for _,r in ipairs(Outcomes)do
 r.target='seed:'..r.seed..':'..r.item;item_names[r.item]=r.name
 by_seed[r.seed]=by_seed[r.seed] or {};by_seed[r.seed][#by_seed[r.seed]+1]=r
 by_target[r.target]=by_target[r.target] or {};by_target[r.target][#by_target[r.target]+1]=r
 local key=feed_key(r);by_feed[key]=by_feed[key]or{};by_feed[key][#by_feed[key]+1]=r
 by_path[r.id]=r;targets[r.target]={id=r.target,name=r.name,seed=r.seed,item=r.item}
end
local legacy_names={[620]='Tarutaru Rice',[4363]='Buburimu Grapes',[4503]='Ice/Ice fruit result',[4445]='Fire/Fire fruit result',[4450]='Lightning fruit result',[4274]='Tree-cutting result'}
M.targets={{id=0,name='No target'}}
for id,v in pairs(targets)do M.targets[#M.targets+1]=v end
table.sort(M.targets,function(a,b)if a.id==0 or b.id==0 then return a.id==0 end;if a.name~=b.name then return a.name<b.name end;return a.id<b.id end)
local function int(v,a,b)return type(v)=='number' and v%1==0 and v>=a and v<=b end
function M.ensure(c)
 if type(c.garden_planner)~='table'then c.garden_planner={all=0,pots={}}end
 local p=c.garden_planner
 if type(p.pots)~='table'then p.pots={}end
 if type(p.owners)~='table'then p.owners={}end
 return p
end
local function owner(c)local v=type(c.mog_rank)=='table'and c.mog_rank.owner;return type(v)=='string'and v~=''and v or nil end
local function address(p)
 if type(p)~='table'or not Data.pots[p.id]or(p.bag~=1 and p.bag~=9)or not int(p.slot,1,80)then return end
 return Data.key(p)
end
local function cycle(p)
 if p.seed==0 and p.planted==0 then return false end
 if int(p.seed,1,8)and type(p.planted)=='number'and p.planted>0 then return Data.cycle(p)end
end
local function scope(c,create)
 local s=M.ensure(c);local who=owner(c);if not who then return end
 if type(s.owners[who])~='table'then if not create then return end;s.owners[who]={}end
 return s.owners[who]
end
local function resolve(c,p)
 local slots=scope(c,false);local key=address(p);local e=slots and key and slots[key]
 if type(e)~='table'then return nil,false end
 local current=cycle(p);if current==nil then return nil,false end
 if e.id~=p.id or(e.cycle~=false and e.cycle~=current)then slots[key]=nil;return nil,true end
 if e.cycle==false and current~=false then e.cycle=current;return e,true end
 return e,false
end
function M.goal(c,p)
 local e,changed;if p then e,changed=resolve(c,p)end
 if e and e.goal~=nil then return e.goal,changed end
 return M.ensure(c).all or 0,changed or false
end
function M.sync(c,rows)local changed=false;for _,p in ipairs(rows or {})do local _,v=M.goal(c,p);changed=v or changed end;return changed end
local function set_entry(c,p,goal,path,seed)
 local slots=scope(c,true);local key=address(p);local current=p and cycle(p)
 if not slots or not key or current==nil then return false end
 slots[key]={id=p.id,cycle=current,goal=goal,path=path,seed=seed};return true
end
local function crystal(s)
 s=tostring(s or ''):lower();if s:find('none',1,true)or s:find('skip',1,true)or s:find('n/a',1,true)then return 0 end
 local word=s:match('^%s*(%a+)');for i,v in ipairs(Data.crystals)do if v:lower()==word then return i end end
end
local function seed_id(name)for i,v in ipairs(Data.seeds)do if v[2]==name then return i end end end
local function legacy(c,id)
 if type(id)~='number'or id==0 then return end
 local r=Gardening.get(c,id);if not r then return end
 local seed=seed_id(r.seed);local a,b=crystal(r.feed1),crystal(r.feed2);local default_path
 for _,path in ipairs(by_seed[seed]or{})do if path.item==id and path.first==a and(path.second==b or path.second==nil and b==0)then default_path=path.id;break end end
 return {id=id,name=item_names[id]or legacy_names[id]or('Item #'..id),seed=seed,item=id,custom=r.manual,recipe=r,review=id==4363 and not r.manual,default_path=default_path}
end
local function target(c,id)return targets[id]or legacy(c,id)end
function M.observed_feeds(p)
 local w=p and M.feed_windows[p.seed]
 if w==1 then return p.feed2,0,w end
 if w==2 then return p.feed1,p.feed2,w end
end
-- Retained public legacy helper for custom paths; never treats zero as an intentional skip.
function M.compatible(p,r)
 if not p or not r then return 'unknown'end
 local seed=Data.seeds[p.seed];if not seed then return 'unknown'end
 if seed[2]~=r.seed then return 'wrong seed'end
 local fs={crystal(r.feed1),crystal(r.feed2)};local a,b,w=M.observed_feeds(p)
 if fs[1]==nil or fs[2]==nil or not w or(w==1 and fs[2]~=0)then return 'unknown'end
 for i=1,2 do local v=a;if i==2 then v=b end;if not int(v,0,8)then return 'unknown'end;if v>0 and v~=fs[i]then return 'feed mismatch'end end
 return 'compatible'
end
local function feed_allowed(p,value,which)
 if not p or p.seed==0 then return true end
 local w=M.feed_windows[p.seed];local a,b=M.observed_feeds(p);local observed=a;if which==2 then observed=b end
 if not int(observed,0,8)then return false end
 local window=which==1 and(w==1 and 7 or 4)or 7
 if observed>0 then return observed==value end
 -- A later raw stage with zero proves no crystal is recorded for that window,
 -- not that the player deliberately selected a skip. Saved snapshots stay labeled.
 if int(p.stage,0,11)and p.stage>window then return value==0 end
 return true
end
function M.path_compatible(p,r)
 if not r then return false end
 if p and(not int(p.stage,0,11)or not int(p.seed,0,8))then return false end
 if p and p.seed~=0 and p.seed~=r.seed then return false end
 return feed_allowed(p,r.first,1)and(r.second==nil or feed_allowed(p,r.second,2))
end
-- Immutable seed/feed index built once at module load, never per frame or owner.
-- Pot affects optional strength, not the SQL lookup; this is a catalog, not odds.
function M.path_outcomes(p,r)
 if not p or not Data.pots[p.id]then return {},'unknown pot' end
 if not r or by_path[r.id]~=r or not M.path_compatible(p,r)then return {},'incompatible path'end
 return by_feed[feed_key(r)]or{}
end
local pot_elements={[216]='Wind',[217]='Fire',[218]='Earth',[219]='Water',[220]='Light',[221]='Dark'}
function M.pot_note(p)
 local element=p and pot_elements[p.id]
 if not element then return 'Pot effect unknown; no bonus applied.'end
 return Data.pots[p.id]..': optional +10 '..element..' strength, not +10 yield. Live server setting unknown; no bonus applied here.'
end
local function yield_label(r)
 return r.min==r.max and tostring(r.min)or(r.min..'-'..r.max)
end
function M.draw_path_outcomes(i,p,path,preview)
 local results,reason=M.path_outcomes(p,path)
 if #results==0 then i.TextWrapped('Other harvests unavailable: '..tostring(reason)..'.');return end
 local alternatives={}
 for _,r in ipairs(results)do if r.item~=path.item then alternatives[#alternatives+1]=r.name..' ('..yield_label(r)..')'end end
 local shown={};for n=1,math.min(3,#alternatives)do shown[n]=alternatives[n]end
 i.TextWrapped((preview and 'Also on this example path: 'or'Also on this path: ')..(#shown>0 and table.concat(shown,', ')or'No other catalogued harvests')..(#alternatives>3 and(' + '..(#alternatives-3)..' more below.')or'.'))
 if i.CollapsingHeader('All '..#results..' harvests | same seeds & feeds##grow_path_outcomes')then
  i.TextWrapped('Reference quantities for this '..(preview and 'example' or 'planned')..' seed/feed path; pot effects are not calculated or applied. Not guaranteed results or odds.')
  for _,r in ipairs(results)do i.TextWrapped((r.item==path.item and 'Target: 'or'Other: ')..r.name..' | '..yield_label(r))end
 end
end
function M.paths(c,p,id,seed)
 local t=target(c,id);seed=t and t.seed or seed or(p and p.seed)
 local rows={};if not int(seed,1,8)or(t and t.review)then return rows end
 for _,r in ipairs(by_seed[seed]or{})do if(not t or r.item==t.item)and M.path_compatible(p,r)then rows[#rows+1]=r end end
 return rows
end
function M.available_targets(c,p,seed)
 local out={{id=0,name='No target'}};local seen={}
 for _,r in ipairs(M.paths(c,p,0,seed))do if not seen[r.target]then seen[r.target]=true;out[#out+1]=targets[r.target]end end
 for id in pairs(Gardening.data)do local v=legacy(c,id);if v and v.custom and v.seed==seed and(not p or p.seed==0 or M.compatible(p,v.recipe)=='compatible')then out[#out+1]={id=id,name=v.name..' (custom)',seed=seed,item=id}end end
 table.sort(out,function(a,b)if a.id==0 or b.id==0 then return a.id==0 end;if a.name~=b.name then return a.name<b.name end;return tostring(a.id)<tostring(b.id)end)
 return out
end
local function feed_name(v)return v==0 and'No crystal (skip)'or(Data.crystals[v]or'Unknown')..' Crystal'end
function M.path_label(r)return feed_name(r.first)..(r.second~=nil and(' -> '..feed_name(r.second))or'')end
function M.feed_instructions(r)
 local lines={'Feed 1: '..feed_name(r.first)..(r.first~=0 and' x1'or'')}
 if r.second~=nil then lines[#lines+1]='Feed 2: '..feed_name(r.second)..(r.second~=0 and' x1'or'')
 else lines[#lines+1]='One feed cycle for these seeds.'end
 return lines
end
function M.set_target(c,p,id,seed)
 local t=target(c,id);if id~=0 and not t then return false end
 if p and p.seed~=0 and t and t.seed~=p.seed then return false end
 if p and t and not t.custom and #M.paths(c,p,id)==0 then return false end
 local e=p and resolve(c,p);local path=e and e.goal==id and e.path or nil
 return set_entry(c,p,id,path,t and t.seed or seed)
end
function M.set_path(c,p,id)
 local goal=M.goal(c,p);local t=target(c,goal);local r=id and by_path[id]
 if id and(not t or not r or r.item~=t.item or r.seed~=t.seed or not M.path_compatible(p,r))then return false end
 return set_entry(c,p,goal,id or false,t and t.seed)
end
function M.apply_matching(c,p,rows,ctx,now)
 now=now or os.time()
 local goal=M.goal(c,p);local t=target(c,goal)
 local detail={unverified=0,incompatible=0,inactive=0}
 if not p or not t or p.seed~=t.seed or not owner(c)then return 0,0,detail end
 local e=resolve(c,p);local route=e and e.path
 if route==nil and type(goal)=='number'and not t.custom then route=t.default_path end
 local selected=route and by_path[route]
 local invalid_route=route and(not selected or selected.item~=t.item or selected.seed~=t.seed)
 -- Use the same live authority as the selected-pot planner. Saved journal
 -- timestamps are checkpointed less often and cannot decide batch freshness.
 local source=M.window_state(c,p,ctx,now)
 local source_ready=source.fresh==true and source.status~='unknown'
 local applied,skipped=0,0
 for _,other in ipairs(rows or {})do
  if other.seed==p.seed then
   local reason
   if not int(other.stage,1,9)or other.dried or not other.installed or not cycle(other)then reason='inactive'
   else
    local current=M.window_state(c,other,ctx,now)
    if not source_ready or not current.fresh or current.status=='unknown'then reason='unverified'
    else
     local observed=current.observed
     local possible=not invalid_route and(t.custom and M.compatible(observed,t.recipe)=='compatible'or(not t.custom and #M.paths(c,observed,goal)>0))
     if possible and(not selected or M.path_compatible(observed,selected))and set_entry(c,observed,goal,route,t.seed)then applied=applied+1
     else reason='incompatible' end
    end
   end
   if reason then skipped=skipped+1;detail[reason]=detail[reason]+1 end
  end
 end
 return applied,skipped,detail
end
function M.apply_summary(applied,detail)
 local parts={'Applied to '..applied..' matching pots'}
 for _,entry in ipairs({{'unverified','need a fresh observation'},{'incompatible','incompatible with this target / path'},{'inactive','not growing'}})do
  local count=detail and detail[entry[1]]or 0
  if count>0 then parts[#parts+1]=count..' '..entry[2]..' (unchanged)'end
 end
 return table.concat(parts,' | ')
end

local function active(p)return p and p.installed and not p.dried and int(p.stage,1,9)end
function M.guidance(p,r,now)
 now=now or os.time()
 if not p or p.seed==0 then return 'Plant '..Data.seeds[r.seed][2]..' -> '..M.path_label(r)end
 if not int(p.seen_at,0,4102444800)or now<p.seen_at or now-p.seen_at>5 then return 'Refresh the pot observation before following this path.'end
 if not M.path_compatible(p,r)then return 'Recorded feeds do not match this path.'end
 if not active(p)then return 'No feeding action for this observed pot state.'end
 local w=M.feed_windows[p.seed];local first,second=M.observed_feeds(p)
 local index=w==1 and 1 or(p.stage<=4 and 1 or 2)
 local window=index==1 and(w==1 and 7 or 4)or 7
 local value=index==1 and r.first or r.second
 if p.stage>7 then return 'Feeding windows passed -> await harvest.'end
 if(first>0 and index==1)or(second>0 and index==2)then return 'Feed recorded -> await the next observed stage.'end
 if p.stage<window then return 'Next: feed '..index..' of '..w..' -> '..feed_name(value)..' when its window opens.'end
 if value==0 then return 'Feed '..index..' of '..w..': leave this window unfed; choosing this plan does not skip it for you.'end
 return 'Feed '..index..' of '..w..' now -> '..feed_name(value)..' x1.'
end
-- Missed-window guidance requires a fresh, same-owner observation, not a saved plan.
local function snapshot_key(p)
 if not p then return '' end
 local parts={};for _,k in ipairs({'id','bag','slot','seed','planted','nextstep','stage','feed1','feed2','installed','dried'})do parts[#parts+1]=tostring(p[k])end
 return table.concat(parts,':')
end
function M.window_state(c,p,ctx,now)
 now=now or os.time();local G=require('garden_journal');local who=owner(c)
 local state={status='unknown',missed={},snapshot=snapshot_key(p)}
 if not p or p.seed==0 then state.status='none';return state end
 local live=G.live[address(p)or'']
 local function fresh(v)return int(v,0,4102444800)and now>=v and now-v<=5 end
 if not who or type(ctx)~='table'or ctx.owner~=who or G.owner~=who or not int(ctx.zone,1,65535)or G.zone~=ctx.zone
  or not fresh(G.scan_at)or not live or not fresh(live.seen_at)
  or snapshot_key(live)~=state.snapshot or not cycle(p)or not p.installed or p.dried or not int(p.stage,1,10)then return state end
 -- Saved journal checkpoints lag live scans by up to a minute. The matching
 -- live snapshot, not the persistence timestamp, authorizes current planning.
 state.fresh=true;state.observed=live
 local a,b,w=M.observed_feeds(p)
 if not w or not int(a,0,8)or(w==2 and not int(b,0,8))then return state end
 state.status='none'
 for n=1,w do
  local window=n==1 and(w==1 and 7 or 4)or 7
  local value=n==1 and a or b
  if p.stage>window and value==0 then state.missed[#state.missed+1]=n end
 end
 if #state.missed==0 then return state end
 state.status='changed';state.paths=M.paths(c,p,0,p.seed);state.targets={}
 local seen={};for _,r in ipairs(state.paths)do if not seen[r.target]then seen[r.target]=true;state.targets[#state.targets+1]=targets[r.target]end end
 table.sort(state.targets,function(x,y)return x.name<y.name end)
 local goal=M.goal(c,p);local t=target(c,goal)
 if t and not t.custom and not t.review then state.target_possible=#M.paths(c,p,goal)>0 end
 if w==2 and p.stage<=7 and b==0 then
  state.remaining=2;state.open=p.stage==7;state.choices={};seen={}
  for _,r in ipairs(state.paths)do if not seen[r.second]then seen[r.second]=true;state.choices[#state.choices+1]=r.second end end
  table.sort(state.choices)
 end
 return state
end
local function choose(i,label,current,options)
 local selected
 if type(i.BeginCombo)=='function'and type(i.Selectable)=='function'and type(i.EndCombo)=='function'then
  if i.BeginCombo(label,current)then for _,o in ipairs(options)do if i.Selectable(o.name..'##'..tostring(o.id),false)then selected=o.id end end;i.EndCombo()end
 else for _,o in ipairs(options)do if i.SmallButton(o.name..'##'..label..'_'..tostring(o.id))then selected=o.id end end end
 return selected
end
function M.draw(i,ctx,p,rows)
 local c=ctx.config;local who=owner(c);local s=M.ensure(c);local goal,changed=M.goal(c,p);if changed then ctx.save()end
 local function same_owner()
  -- The chat observer uses a name-only key; saved plans use character ID:name.
  -- Re-read host identity at click time, rather than authorizing a stale frame.
  local live
  if type(ctx.garden_plan_context)=='function' then
   local ok,value=pcall(ctx.garden_plan_context)
   if not ok or type(value)~='table'or not int(value.zone,1,65535)then return false end
   if type(ctx.garden_context)=='table'and ctx.garden_context.zone~=nil and value.zone~=ctx.garden_context.zone then return false end
   live=value.owner
  elseif type(ctx.garden_context)=='table' then live=ctx.garden_context.owner
  else live=ctx.garden_owner end
  if who==nil or ctx.config~=c or owner(c)~=who or live~=who then return false end
  if ctx.garden_context~=nil and(type(ctx.garden_context)~='table'or ctx.garden_context.owner~=who)then return false end
  local chat=ctx.garden_owner;local name=who:match('^%d+:([A-Za-z]+)$')
  return chat==nil or chat==who or(name~=nil and chat==name)
 end
 local function current_context()
  if type(ctx.garden_plan_context)=='function'then local ok,v=pcall(ctx.garden_plan_context);if ok then return v end;return nil end
  return ctx.garden_context
 end
 local window=M.window_state(c,p,current_context())
 local view_p=p
 if window.status=='unknown'and p and int(p.seed,1,8)then
  view_p={seed=p.seed,stage=1,feed1=0,feed2=0}
 end
 local function select_target(id,seed)
  if window.status~='unknown'then return M.set_target(c,p,id,seed)end
  local t=target(c,id)
  if id~=0 and(not t or t.seed~=p.seed)then return false end
  return set_entry(c,p,id,nil,t and t.seed or seed)
 end

 local function select_path(id)
  if window.status=='unknown'then return false end
  return M.set_path(c,p,id)
 end
 local function plan_action()
  if not same_owner()or snapshot_key(p)~=window.snapshot then return false end
  if p and p.seed~=0 then
   local current=M.window_state(c,p,current_context())
   return current.fresh==true and current.status==window.status and current.snapshot==window.snapshot
  end
  local live=p and require('garden_journal').live[address(p)or'']
  if live and snapshot_key(live)~=window.snapshot then return false end
  return true
 end
 if not i.CollapsingHeader('Grow planner | target & potential yields')then return end
 i.TextWrapped('Choose a harvest target. Plans do not feed or change recorded crystals.')
 local e=p and resolve(c,p);local t=target(c,goal);local seed=p and p.seed~=0 and p.seed or(e and e.seed)or(t and t.seed)
 if not p then i.TextWrapped('Select a pot to plan its next harvest.');return end
 if p.seed==0 then
  local options={{id=0,name='Choose seeds'}};for id,v in ipairs(Data.seeds)do options[#options+1]={id=id,name=v[2]}end
  local chosen=choose(i,'Plan seeds',seed and Data.seeds[seed][2]or'Choose seeds',options)
  if chosen and chosen~=0 and plan_action()and set_entry(c,p,0,nil,chosen)then M.last_apply=nil;ctx.save();seed=chosen;goal=0;t=nil;e=resolve(c,p)end
 else i.Text('Seeds: '..(Data.seeds[p.seed]and Data.seeds[p.seed][2]or'Unknown'))end
 if not owner(c)then i.TextWrapped('Owner unavailable: per-pot plans cannot be saved.');return end
 if not same_owner()then i.TextWrapped('Current character not confirmed; planning is read-only.')end
 if not int(seed,1,8)then return end
 if window.status=='changed'then
  local labels={};for _,n in ipairs(window.missed)do labels[#labels+1]=tostring(n)end
  i.TextWrapped('Feed '..table.concat(labels,' / ')..' window passed without a crystal -> possible outcomes updated.')
  if window.target_possible~=nil then i.TextWrapped('Original target: '..(window.target_possible and 'still possible.'or 'not reachable this cycle; kept until you choose another.'))end
  if window.remaining then
   local names={};for _,v in ipairs(window.choices)do names[#names+1]=v==0 and 'No crystal'or Data.crystals[v]end
   i.TextWrapped('Feed 2 '..(window.open and 'now'or 'when its window opens')..': '..table.concat(names,' / ')..'.')
  else i.TextWrapped(p.stage==10 and 'No feeding windows remain -> ready to harvest.'or 'No feeding windows remain -> await harvest.')end
  local names={};for n,v in ipairs(window.targets)do if n<=4 then names[#names+1]=v.name end end
  i.TextWrapped('Possible now: '..(#names>0 and table.concat(names,', ')or 'no source-backed outcomes known')..(#window.targets>4 and (' + '..(#window.targets-4)..' more in Change target')or '')..'.')
  local replacement=choose(i,'Change target (optional)','Keep current target',window.targets)
  if replacement and plan_action()and select_target(replacement,seed)then M.last_apply=nil;ctx.save();goal=replacement;t=target(c,goal);e=resolve(c,p)end
 elseif window.status=='unknown'then
  i.TextWrapped('Feed history unconfirmed -> showing seed-only possibilities. Refresh this pot before following a path.')
  if not window.fresh then i.TextWrapped('Current pot not verified: target changes are read-only until a fresh same-character observation.')end
 end
 local choices=M.available_targets(c,view_p,seed)
 local chosen=choose(i,'Harvest target',t and t.name or(goal==0 and'No target'or'Saved target unavailable'),choices)
 if chosen~=nil and plan_action()and select_target(chosen,seed)then M.last_apply=nil;ctx.save();goal=chosen;t=target(c,goal);e=resolve(c,p)end
 if next(s.pots)then i.TextWrapped('Older ambiguous targets retained; reselect this pot if needed.')end
 if t and t.review then
  i.TextWrapped('Legacy target needs review: Buburimu Grapes was mislabeled. Item 4363 is Faerie Apple. Select Buburimu Grape above for grapes.')
 elseif t and t.seed~=seed then
  i.TextWrapped('Saved target is not compatible with the detected seeds; retained until you choose another target.')
 elseif t and t.custom then
  i.TextWrapped('Custom target (unverified): '..t.name)
  i.TextWrapped(t.recipe.seed..' | '..t.recipe.feed1..' -> '..t.recipe.feed2..' | '..tostring(t.recipe.yield))
  i.TextWrapped('Custom guidance does not replace recorded feeds. Source-backed alternatives remain in Harvest target.')
 elseif t and window.status=='unknown'then
  i.TextWrapped('Target retained as a goal only; current feed path and feasibility are unconfirmed.')
 elseif t then
  local paths=M.paths(c,view_p,goal,seed)
  if t.seed~=seed or #paths==0 then
   i.TextWrapped(window.status=='unknown'and 'Saved target retained; current feasibility needs a fresh pot observation.'or 'Saved target is not compatible with these seeds / recorded feeds. Choose another target above.')
  else
   local path_id=e and e.path
   if path_id==nil and type(goal)=='number'then path_id=t.default_path end
   local path=path_id and by_path[path_id]
   if path and(path.item~=t.item or not M.path_compatible(view_p,path))then path=nil;i.TextWrapped('Saved path no longer matches the observed feeds.')end
   local preview=not path
   if not path then path=paths[1]end -- Preview a valid route; never silently persist a choice.
   if #paths>1 and window.status~='unknown'then
    local options={{id=false,name='Any compatible path'}}
    for _,r in ipairs(paths)do options[#options+1]={id=r.id,name=M.path_label(r)..' | '..r.min..'-'..r.max}end
    local pick=choose(i,'Plan feed path',path and M.path_label(path)or'Choose a compatible path',options)
    if pick~=nil and plan_action()and select_path(pick or nil)then M.last_apply=nil;ctx.save();e=resolve(c,p);path=e and e.path and by_path[e.path];preview=not path;if not path then path=paths[1]end end
   elseif #paths==1 then path=paths[1]end
   if path then
    if preview and #paths>1 then i.TextWrapped('Showing one of '..#paths..' compatible feed paths. Select a path above to save it.')end
    i.TextWrapped((window.status=='unknown'and 'Potential plan (feed history unconfirmed): 'or preview and #paths>1 and'Example path (target only): 'or'Plan: ')..M.path_label(path)..' | Reference yield '..path.min..'-'..path.max..' '..t.name)
    M.draw_path_outcomes(i,view_p,path,preview and #paths>1)
    if window.status~='changed'then for _,line in ipairs(M.feed_instructions(path))do i.TextWrapped(line)end end
    i.TextWrapped(window.status=='unknown'and 'Refresh the pot observation before following this path.'or M.guidance(window.observed or p,path))
   else i.TextWrapped(tostring(#paths)..' compatible feed paths. Choose one to see the next action.')end
  end
 end
 if goal~=0 and t and not t.review and t.seed==p.seed then
  if i.SmallButton('Apply to '..Data.seeds[seed][2]..' pots##grow_matching')and plan_action()then
   local n,k,detail=M.apply_matching(c,p,rows,current_context(),os.time());if n>0 then ctx.save()end
   M.last_apply={owner=owner(c),key=address(p),cycle=cycle(p),text=M.apply_summary(n,detail)}
  end
  if M.last_apply and M.last_apply.owner==owner(c)and M.last_apply.key==address(p)and M.last_apply.cycle==cycle(p)then i.TextWrapped(M.last_apply.text)end
 end
 if i.CollapsingHeader('Other targets | seeds / recorded feeds')then
  i.TextWrapped('These targets may need different future feeds. The harvests beside your plan use exactly that feed path.')
  local options=M.available_targets(c,view_p,seed)
  if #options<=1 then i.TextWrapped('No compatible source outcomes. Actual harvest remains unknown.')end
  for _,v in ipairs(options)do if v.id~=0 then
   if i.SmallButton(v.name..'##grow_outcome_'..v.id)and plan_action()and select_target(v.id,seed)then M.last_apply=nil;ctx.save()end
  end end
 end
 if s.all and s.all~=0 and i.CollapsingHeader('Older global focus')then
  i.TextWrapped('Older global focus applies where no per-pot target exists. Matching-seed actions do not change it.')
  if i.SmallButton('Clear older global focus##grow_clear_legacy')and same_owner()then s.all=0;ctx.save()end
 end
 i.TextWrapped('Reference harvests and quantity ranges; not guarantees. Pot / server conditions can change which results are reachable.')
 if i.CollapsingHeader('Pot effects & yield details')then
  i.TextWrapped(M.pot_note(p))
  i.TextWrapped('Pot, planting day, harvest moon and furniture aura are optional strength modifiers. Reference defaults disable them; deployed settings are unconfirmed.')
  i.TextWrapped('Strength chooses a harvest and a quantity within its reference range. Table weights are not drop percentages; no exact odds or bonus yield is predicted.')
  i.TextWrapped('The gardening wilt bonus extends the care grace period, not harvest quantity. No Moghancement yield bonus is assumed.')
 end
 if p.seen_at and os.time()-p.seen_at>5 then i.TextWrapped('Saved observation: examine the pot to refresh its stage before acting.')end
end
function M.supply(imgui,ctx)
 if not imgui.CollapsingHeader('Regional supply opportunities') then return end
 local owner,source=Conquest.owner(ctx.config,7,os.time())
 imgui.TextWrapped('Kolshushu: '..Conquest.owner_label(owner)..' ('..source..')')
 imgui.TextWrapped('Conquest may change NPC access; verify vendor eligibility. No market-price prioritization.')
 local options=Vendors.options(ctx.config,4503)
 if #options==0 then imgui.TextWrapped('Buburimu Grapes: no vendor source catalogued; check other sources.') end
 for _,v in ipairs(options)do imgui.TextWrapped(v.source.name..' | '..v.status..' | '..v.reason) end
end
return M
