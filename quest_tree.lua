-- Read-only progression map. No quest acceptance, pinning, writes or readiness predictions.
local C=require('catalog')
local D=require('detector')
local E=require('era_filter')
local S=require('quest_tree_source')
local G=require('quest_guides')
local L=require('quest_levels')
local R=require('quest_reference')
local Z=require('travel_routes_data').zone_names
local M={groups={},nodes={},by_key={},by_port={}}
local function append(a,b)for _,v in ipairs(b or {})do a[#a+1]=v end end
local function split(k)local p,id=k:match('^(%d+):(%d+)$');return tonumber(p),tonumber(id)end
for p,v in pairs(D.logs)do M.groups[#M.groups+1]={port=p,name=v.name};M.by_port[p]={}end
table.sort(M.groups,function(a,b)return a.port<b.port end)
for k,n in pairs(C)do
 local p,id=split(k)
 if D.valid(p,id) and E.available_quest({name=n}) then
  local guide,ref,level,src=G[k] or {},R[k] or {},L[k] or {},S[k] or {}
  local min=tonumber(src.level) or guide.minimum_level or level.minimum_level
  local actual=src.level=='xi.settings.main.ADVANCED_JOB_LEVEL' and ('Advanced-job setting'..(min and ' (reference Lv '..min..')' or '')) or min and ('Lv '..min..(tonumber(src.level) and ' min (source)' or ' min (reference)')) or 'Level unknown'
  local requirements,rewards,places={},{},{}
  append(requirements,guide.prerequisites)
  append(requirements,src.fame)
  if #requirements==0 and not src.source and ref.has_fame and # (ref.fame_areas or {})>0 then
   requirements[#requirements+1]='Reference checks '..table.concat(ref.fame_areas,' / ')..' fame (threshold unverified)'
  end
  if guide.fame_requirement then
   local a=guide.fame_requirement
   requirements[#requirements+1]=tostring(a.area)..' fame '..tostring(a.level)..' (reference)'
  end
  if guide.reward_summary and guide.reward_summary~='' then rewards[#rewards+1]=guide.reward_summary
  else append(rewards,ref.reward_items);append(rewards,ref.reward_key_items);if ref.gil and #ref.gil>0 then rewards[#rewards+1]=table.concat(ref.gil,' / ')..' gil (reference)'end end
  local seen={}
  for _,z in ipairs(ref.zones or {})do local label=Z[z];if label and not seen[label] then places[#places+1]=label;seen[label]=true end end
  local where=guide.steps and guide.steps[1] and require('step_locations').format(guide.steps[1])
  local r={key=k,name=guide.name or n,port=p,id=id,region=D.logs[p].name,level=actual,minimum=min,availability=type(min)=='number' and min>75 and 'Outside Lv75 era; not a current Phoenix activity' or p==136 and 'Crystal War era availability not verified' or src.source and 'Source-reviewed quest gate; live availability not verified' or 'Catalog entry; availability not verified',
   requirements=requirements,rewards=rewards,place=where or (#places>0 and table.concat(places,' / ') or D.logs[p].name..' journal; exact start unknown'),
   source=src.source,parents={},children={},guide=G[k]~=nil,reward_reference=not (guide.reward_summary and guide.reward_summary~='')}
  M.nodes[#M.nodes+1]=r;M.by_key[k]=r;M.by_port[p][#M.by_port[p]+1]=r
 end
end
local function cmp(a,b)return a.name:lower()<b.name:lower() end
table.sort(M.nodes,cmp)
for _,g in ipairs(M.groups)do table.sort(M.by_port[g.port],cmp)end
local function link(a,b,source)
 a,b=M.by_key[a],M.by_key[b];if not a or not b or a==b then return end
 for _,e in ipairs(b.parents)do if e.key==a.key then return end end
 a.children[#a.children+1]={key=b.key,source=source};b.parents[#b.parents+1]={key=a.key,source=source}
end
for k,s in pairs(S)do for _,p in ipairs(s.edges or {})do link(p,k,s.source)end end
for k,s in pairs(require('quest_successors').rules)do link(s.from,k,s.source)end
for _,n in ipairs(M.nodes)do
 local seen={}
 for _,e in ipairs(n.parents)do seen[e.key]=true end
 for _,k in ipairs((R[n.key] or {}).quest_checks or {})do
  if k~=n.key and not seen[k] and M.by_key[k] then n.requirements[#n.requirements+1]='Reference checks '..M.by_key[k].name..' (relationship not verified)';seen[k]=true end
 end
 local function order(a,b)return cmp(M.by_key[a.key],M.by_key[b.key])end
 table.sort(n.parents,order);table.sort(n.children,order)
 n.search=(n.name..' '..n.region..' '..n.place..' '..n.level..' '..table.concat(n.rewards,' ')..' '..table.concat(n.requirements,' ')):lower()
end
function M.status(c,s,n)
 if type(n)=='string'then n=M.by_key[n]end
 if not n then return 'Unknown','unknown' end
 if s and ((s.bound_config and s.bound_config~=c) or (s.owner and c and c.mog_rank and c.mog_rank.owner and s.owner~=c.mog_rank.owner))then return 'Waiting for journal','unknown' end
 local a,d
 if s and s.active and s.completed then
  local ok;ok,a=pcall(D.flag,s,'active',n.port,n.id);if not ok then a=nil end
  ok,d=pcall(D.flag,s,'completed',n.port,n.id);if not ok then d=nil end
 end
 if d then return s.saved and s.saved[n.port] and 'Complete (saved journal)' or 'Complete (journal)','complete' end
 if a then return 'Active (journal)','active'end
 local q=c and c.quest_steps and c.quest_steps.progress and c.quest_steps.progress[n.key]
 if q and q.manual_complete then return 'Manual checklist complete','manual' end
 if d==false and not (s.saved and s.saved[n.port]) then return 'Not completed','pending'end
 return 'Waiting for journal','unknown'
end
-- Filter by the actual completion flag, not manual checklist or active alone.
-- A saved negative is stale, so only a saved positive counts as known.
function M.completion(c,s,n)
 if not n or not s or (s.bound_config and s.bound_config~=c) or
  (s.owner and c and c.mog_rank and c.mog_rank.owner and s.owner~=c.mog_rank.owner) then return 'unknown' end
 local section=s.completed and s.completed[n.port]
 if type(section)~='string' or #section<(D.logs[n.port].limit or 256)/8 then return 'unknown' end
 local completed=math.floor(section:byte(math.floor(n.id/8)+1)/2^(n.id%8))%2==1
 if completed then return 'completed' end
 if s.saved and s.saved[n.port] then return 'unknown' end
 return 'pending'
end
function M.filter(port,query,chains,c,s,mode)
 local out={};query=tostring(query or ''):lower()
 for _,n in ipairs(M.by_port[port] or M.nodes)do
  if (not chains or #n.parents>0 or #n.children>0) and (query=='' or n.search:find(query,1,true)) and
   (not mode or mode=='all' or M.completion(c,s,n)==mode) then out[#out+1]=n end
 end
 return out
end
-- A whole-catalog graph is a forest of weakly connected components. Filtered
-- nodes are removed without inventing links or replacing hidden prerequisites.
function M.forest(nodes)
 local by,seen,groups={},{},{}
 for _,n in ipairs(nodes)do by[n.key]=n end
 for _,start in ipairs(nodes)do if not seen[start.key] then
  local members={start};seen[start.key]=true
  local at=1
  while at<=#members do
   local n=members[at];at=at+1
   for _,side in ipairs({n.parents,n.children})do for _,edge in ipairs(side)do
    local v=by[edge.key];if v and not seen[v.key] then seen[v.key]=true;members[#members+1]=v end
   end end
  end
  table.sort(members,cmp)
  local inside,depth,indegree,ready={},{},{},{}
  for _,n in ipairs(members)do inside[n.key]=true end
  for _,n in ipairs(members)do
   local count=0;for _,e in ipairs(n.parents)do if inside[e.key]then count=count+1 end end
   indegree[n.key]=count;depth[n.key]=0;if count==0 then ready[#ready+1]=n end
  end
  local r=1
  while r<=#ready do
   local n=ready[r];r=r+1
   for _,e in ipairs(n.children)do if inside[e.key]then
    depth[e.key]=math.max(depth[e.key],depth[n.key]+1)
    indegree[e.key]=indegree[e.key]-1
    if indegree[e.key]==0 then ready[#ready+1]=by[e.key] end
   end end
  end
  local component={}
  for _,n in ipairs(members)do component[#component+1]={node=n,depth=depth[n.key]}end
  table.sort(component,function(a,b)return a.depth==b.depth and cmp(a.node,b.node) or a.depth<b.depth end)
  if #component==1 then
   local prior=groups[#groups]
   if prior and prior.isolated then prior[#prior+1]=component[1]
   else component.isolated=true;groups[#groups+1]=component end
  else groups[#groups+1]=component end
 end end
 return groups
end
function M.component(key)
 local n=M.by_key[key];if not n then return {} end
 local rows,seen={},{}
 local function walk(v,depth,rel)
  if seen[v.key] then return end;seen[v.key]=true
  -- Only definite directed links; separate branches never imply prerequisites.
  if rel~='successor' then for _,e in ipairs(v.parents)do walk(M.by_key[e.key],depth-1,'prerequisite')end end
  rows[#rows+1]={node=v,depth=depth,relation=rel}
  if rel~='prerequisite' then for _,e in ipairs(v.children)do walk(M.by_key[e.key],depth+1,'successor')end end
 end
 walk(n,0,'selected');return rows
end
return M
