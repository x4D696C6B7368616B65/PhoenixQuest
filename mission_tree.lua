-- Read-only graph model; journal is authoritative, local steps are explicitly marked.
local Missions=require('missions')
local Steps=require('mission_steps')
local Readiness=require('mission_readiness')
local M={}
local function set(list)
 local out={};for n in list:gmatch('%d+') do out[tonumber(n)]=true end;return out
end
-- Reviewed against the authored mission guides, where combat is an objective
-- (mere hostile travel is not a fight). Item gathering is separately identified.
local fights={
 sandoria=set('2 5 13 14 15 16 17 18 19 20 21 22 23'),
 bastok=set('5 10 13 14 15 16 17 18 19 20 21 22 23'),
 windurst=set('4 5 13 14 15 16 17 18 21 23'),
 zilart=set('8 10 12 16 23 26 28'),
 cop=set('118 128 228 248 325 358 418 428 448 518 530 618 638 738 748 800 818 828 840'),
 toau=set('12 14 21 28 30 34 41 43')
}
local fetch={
 sandoria=set('0 1 3 4 11 12 13'),bastok=set('2 3 4 11 12 13'),
 windurst=set('0 1 2 3 12 13 19 20 22'),zilart=set('14'),cop=set('358'),toau=set('0 1 3 8 11 16 29 33 35 40')
}
local milestones={
 cop={
 [118]={'First Promyvion counts toward 1-3','Choose any of Holla, Dem or Mea. It counts toward The Mothercrystals; you do not fight a fourth Promyvion.'},
 [128]={'Lufaise Meadows','Third new Light opens the Tavnazian Archipelago; arrival scene follows.'},
 [138]={'Tavnazian Safehold','Enter the Safehold; Misareaux Coast and local story paths.'},
 [218]={'Phomiuna Aqueducts','Sewer Entrance scene starts 2-3; the subsequent Yes enters Aqueducts.'},
 [248]={'Riverne Site A01','Access during this mission; Ancient Vows battlefield cap 40.'},
 [358]={'Tavnazia auction house • Dreamlands Dynamis gate','Darkness Named opens Tavnazian auction house services (Eliot, Ferocious Artisan, Senvaleget) and meets the Dreamlands story requirement. Lv65 and zone-specific entry key items still required.'},
 [418]={'Riverne Site B01','Access during this mission; Ouryu battlefield cap 50.'},
 [428]={'Sacrarium','Access during this mission; dungeon and NM encounter.'},
 [448]={'Promyvion-Vahzl','Access on this mission after Nunyunuwi.'},
 [648]={'Ducal Guard’s Ring','Lufaise arrival scene; free inventory slot or recovery at the arrival ???.'},
 [748]={'Sea / Al’Taieu • Limbus','Tenzen victory leads to Al’Taieu; Sagheera at Port Jeuno unlocks Limbus services at 8-1. Entry requirements and fees still apply.'},
 [800]={'Grand Palace of Hu’Xzoi • Tavnazian Ring','After three Rubious Crystal encounters, enter the palace and finish the first door scene for Tavnazian Ring. Second scene completes the mission.'},
 [818]={'Garden of Ru’Hmet','After Hu’Xzoi route and Ix’ghrah victory.'},
 [840]={'Choose Rajas / Sattva / Tamas Ring','After Promathia and ending scenes; next JST midnight, Marble Bridge choice. Ring optional and not implied by journal completion.'},
 [850]={'Combined Zilart + CoP epilogue','Both stories required. Storms of Fate, Shadows of the Departed and Apocalypse Nigh are separate quests; final earring choice is separate.'},
 },
 zilart={
 [0]={'Requires Rank 6 story clear','After the Shadow Lord, enter Norg. City Rank 10 is not required.'},
 [12]={'Mog Wardrobe 3 +5 slots','Phoenix first ZM6 completion reward.'},
 [28]={'Mog Wardrobe 3 +5 slots','Phoenix first ZM16 completion reward.'},
 [16]={'Mog Wardrobe 3 +5 slots','Phoenix first ZM8 completion reward after the separate victory scene.'},
 [24]={'Sky / Ru’Aun Gardens','Travel from Hall of the Gods and finish the Sky arrival scene. Sky NM gear progression is separate.'},
 [26]={'Divine Might earring (optional)','All five Ark Angels individually OR Divine Might alliance. Accept and turn in the separate quest to choose an earring.'},
 [31]={'Combined Zilart + CoP epilogue','Both stories required. Storms of Fate, Shadows of the Departed and Apocalypse Nigh lead to a separate earring choice.'},
 },
 toau={
 [0]={'Whitegate / Aht Urhgan','Requires Boarding Permit via The Road to Aht Urhgan; travel precedes registration.'},
 [1]={'Mercenary badge • Assault / Einherjar gates','PSC Wildcat Badge after registration; five staging points to unlock individually. Assault Lv50 (Phoenix: PSC missions only, promotions through Superior Private); Einherjar Lv60 base + lamp and entry rules; availability can vary.'},
 [2]={'Mog Locker','Locker explanation and separate lease or renewal.'},
 [8]={'Astral Compass / Alzadaal','Undersea scouting route; not a blanket unlock of Salvage or Nyzul.'},
 [16]={'Salvage story gate (era)','Guests of the Empire; era Lv65 and Remnants Permit / Assault Point requirements. Server availability and actual permit must be checked.'},
 [40]={'Nyzul Isle Route','Rodin-Comidin’s story key item for Path of Darkness; separate from ordinary Nyzul Isle Investigation eligibility.'},
 [45]={'Choose Balrahn / Ulthalam / Jalzahn Ring','Optional ring and Imperial Standard from the coronation; story completion does not prove claim.'},
 [46]={'Glory Crown','Crown reward after final Naja platform scene.'},
 }
}
local common={
 [2]={'Rank 2','Nation mission progression; rank points may be required for new assignments.'},
 [5]={'Rank 3','Consulate route plus dragon/eye victory and home report.'},
 [12]={'Rank 4','Ambassador rescue at Delkfutt’s Tower.'},
 [13]={'Rank 5 • Airship Pass','Magicite reward is Airship Pass or gil if already owned; final embassy report for Rank 5.'},
 [15]={'Rank 6 • Zilart / Dynamis gates','Zilart begins in Norg. Dynamis is NOT a Zilart mission unlock: own-nation Rank 6, Lv65, Xarcabard introduction and zone entry requirements.'},
 [17]={'Rank 7','Finish your nation’s rank report.'},[19]={'Rank 8','Finish your nation’s rank report.'},
 [21]={'Rank 9','Finish your nation’s rank report.'},[23]={'Rank 10 • Nation flag','Finish final nation mission and rank report; flag reward may require inventory room.'}
}
local function b(name,id,kind,detail)
 return {name=name,step=id,kind=kind or 'Fight',detail=detail}
end
-- Explicit branch policy is presentation of the actual story gates, not
-- a predicted journal transition or a set of inferred completed checkpoints.
local branches={
 ['cop:128']={strategy='promy',mode='First new Light starts 1-3; all three Lights required',nodes={
  b('Promyvion-Holla','holla','Fight','Lv30 • La Theine; Ancient Flames Beckon'),
  b('Promyvion-Dem','dem','Fight','Lv30 • Konschtat; Ancient Flames Beckon'),
  b('Promyvion-Mea','mea','Fight','Lv30 • Tahrongi; Ancient Flames Beckon')}},
 ['cop:325']={strategy='all',mode='Both city paths • either order',join='BOTH paths → Cid report',nodes={
  b('San d’Oria path','hinaree','Fight + story','Overgrown Ivy, then Hinaree'),
  b('Windurst path','windy_finish','Fight + story','Lioumere, Mimeo Jewel and final contacts')},journal=true},
 ['cop:530']={strategy='all',mode='All three paths • any order',join='ALL THREE final Cid reports',nodes={
  b('Louverance','l_done','Fight + story','A Century of Hardship, Gold Key, Cid'),
  b('Tenzen','t_done','Fight + story','Disaster Idol, Pso’Xja, Cid'),
  b('Ulmia','u_done','Fight + story','Head Wind, Flames for the Dead, Cid')},journal=true},
 ['cop:518']={strategy='ordered',mode='Three rescue scenes in ascent order',join='Then Spire of Vahzl battle • Lv50',nodes={
  b('Propagator','propagator','Fight','First Memory Flux rescue'),
  b('Solicitor','solicitor','Fight','Second Memory Flux rescue'),
  b('Ponderer','ponderer','Fight','Third Memory Flux rescue')}},
 ['cop:638']={strategy='ordered',mode='Sequential airship encounters • era cap Lv60',join='Finish the victory aftermath',nodes={
  b('Mammets',nil,'Fight','First stage • one continuous battlefield'),
  b('Omega',nil,'Fight','Second stage • use Airship Door between stages'),
  b('Ultima',nil,'Fight','Final stage • finish the victory aftermath')}},
 ['cop:648']={strategy='all',mode='All three scenes • any order after Safehold arrival',join='ALL THREE required',nodes={
  b('Walnut Door','walnut','Story'),b('Sewer Entrance','sewer','Story'),b('Sealion’s Den','den','Story')}},
 ['cop:738']={strategy='all',mode='All three encounters • no required order',join='ALL THREE → Cid and Sueleen',nodes={
  b('Boggelmann','boggelmann'),b('Cryptonberries','cryptonberries'),b('Dalham','dalham')}},
 ['cop:800']={strategy='all',mode='All three Rubious Crystals • any order',join='ALL THREE → enter Palace',nodes={
  b('South Crystal','south'),b('West Crystal','west'),b('East Crystal','east')}},
 ['zilart:10']={strategy='headstones',mode='Dark Fragment from prior mission; all seven other headstones required',join='All eight fragments credited',nodes={
  b('Dark','dark','Story','Acquired through the preceding mission'),
  b('Water','water','Collect'),b('Ice','ice','Collect'),b('Earth','earth','Collect'),
  b('Fire','fire','Fight + collect'),b('Wind','wind','Fight + collect'),b('Lightning','lightning','Fight + collect'),b('Light','light','Fight + collect')}},
 ['zilart:26']={strategy='ark',mode='Five individual shard fights OR one Divine Might alliance',join='All five shards required by story',nodes={
  b('Ark Angel HM','apathy','Fight','Shard of Apathy'),
  b('Ark Angel EV','arrogance','Fight','Shard of Arrogance'),
  b('Ark Angel TT','cowardice','Fight','Shard of Cowardice'),
  b('Ark Angel MR','envy','Fight','Shard of Envy'),
  b('Ark Angel GK','rage','Fight','Shard of Rage'),
  b('Divine Might',nil,'Alternative raid','Up to 18 eligible players; can award all five shards at once. Separate optional earring turn-in.')}},
 ['toau:1']={strategy='staging',mode='Deliver supplies to ONE Immortal; register all five Runic Portals independently',join='ONE supply delivery → Naja',alternative=true,nodes={
  b('Azouph Isle','portal-azouph-isle','Runic Portal','Caedarva Mire • Heavy Iron Gate K-9 (Map 1)'),b('Dvucca Isle','portal-dvucca-isle','Runic Portal','Caedarva Mire • I-9 (Map 2)'),
  b('Mamool Ja','portal-mamool-ja','Runic Portal','Bhaflau Thickets • H-11 (staging area Map 2)'),b('Halvung','portal-halvung','Runic Portal','Mount Zhayolm • Heavy Iron Gate K-6'),
  b('Ilrusi Atoll','portal-ilrusi-atoll','Runic Portal','Arrapago Reef • G-5 (Map 2)')}}
}
local citynames={sandoria={"Bastok","Windurst"},bastok={"San d’Oria","Windurst"},windurst={"San d’Oria","Bastok"}}
for group,dests in pairs(citynames)do
 branches[group..':5']={strategy='city_order',mode='Choose ONE destination order; both cities must be finished',join='ONE complete two-city route → home report',alternative=true,nodes={
  b(dests[1]..' first',nil,dests[1]=='San d’Oria' and 'Fight + report' or 'First-city errand',dests[1]..' then '..dests[2]),
  b(dests[2]..' first',nil,'First-city errand',dests[2]..' then '..dests[1]),
  b(dests[2]..' second',nil,'Dragon + eye fight','Lv25 era battlefield; then consulate report'),
  b(dests[1]..' second',nil,'Dragon + eye fight','Lv25 era battlefield; then consulate report')}}
 branches[group..':13']={strategy='all',mode='All three Magicite stones • any order',join='ALL THREE → Audience Chamber and embassy',nodes={
  b('Davoi','optistone','Collect','Optistone; Monastic Cavern'),
  b('Castle Oztroja','orastone','Collect','Orastone; Altar Room'),
  b('Beadeaux','aurastone','Collect','Aurastone; Qulun Dome')}}
end
local ki={
 ['cop:128']={holla=590,dem=591,mea=592},
 ['zilart:10']={fire=239,water=240,earth=241,wind=242,lightning=243,ice=244,light=245,dark=246},
 ['zilart:26']={apathy=455,arrogance=456,cowardice=457,envy=458,rage=459},
}
for g in pairs(citynames)do ki[g..':13']={optistone=14,orastone=16,aurastone=15}end
function M.key_ids(key)
 local out={};for _,id in pairs(ki[key=='cop:118' and 'cop:128' or key] or {})do out[#out+1]=id end;table.sort(out);return out
end
local function classification(r)
 local fight=fights[r.group][r.id]
 if fight then return 'Fight + story' end
 if (r.group=='cop' and r.id==850) or (r.group=='zilart' and r.id==31) or (r.group=='toau' and r.id==47)then return 'Epilogue' end
 if fetch[r.group][r.id]then return 'Tasks + story' end
 return 'Story / travel'
end
function M.campaign(group)
 local out={}
 for _,r in ipairs(Missions.data.by_group[group] or {})do
  local tier,cap,extra=Readiness.get(r)
  local kind=classification(r)
  out[#out+1]={mission=r,kind=kind,tier=tier,cap=Readiness.cap_text(cap),readiness=extra,level_label=Readiness.level_label(r,kind,tier,cap),reward=milestones[group] and milestones[group][r.id] or citynames[group] and common[r.id] or nil,branch=branches[r.key]}
 end
 return out
end
local function bits_of(state,group)
 local m=state and state.missions
 local raw=m and m.completed and m.completed[group]
 if type(raw)~='string' or #raw~=8 then return end
 return function(id)return math.floor(raw:byte(math.floor(id/8)+1)/2^(id%8))%2==1 end
end
local function own_route(ctx,r,status)
 local bit=bits_of(ctx.state,r.group)
 local rank,status_idx
 if status.current and status.raw and status.raw>=6 and status.raw<=9 then
  status_idx=status.raw==6 or status.raw==9
  rank=status_idx and 1 or 2
 elseif bit and (bit(6)~=bit(7)) then rank=bit(6) and 1 or 2
 end
 if rank and bit then
  if rank==1 and (bit(7) or bit(8)) or rank==2 and (bit(6) or bit(9))then rank=nil end
 end
 return rank,bit
end
function M.progress(ctx,node)
 local r=node.mission;local status=Missions.status(ctx.state,r.key)
 local rows={}
 if not node.branch then return status,rows end
 local B=node.branch
 local j=B.journal and Missions.branches(ctx.state,r.key) or {}
 local v
 local promy_open=B.strategy=='promy' and Missions.status(ctx.state,'cop:118').current
 local active=status.current or promy_open
 if active and ctx.config and ctx.config.mission_steps and ctx.config.mission_steps[r.key]then v=Steps.view(ctx.config,r.key)end
 local city,bit
 if B.strategy=='city_order'then city,bit=own_route(ctx,r,status)end
 for i,n in ipairs(B.nodes)do
  local label='Not confirmed';local done=false;local selected=false
  if B.strategy=='staging'then
   -- The journal proves the mission, not which field portal is registered.
   -- Share the existing Travel ledger (Whitegate menu and field receipts),
   -- including historical owner-bound observations, even after mission clear.
   local T=require('travel')
   local portal=T.by_id[n.step]
   local access=ctx.config and portal and T.access(ctx.config,ctx.state,portal)
   if access and access.value==true then
    done=true;label=access.origin=='your unlock note' and 'UNLOCKED (your note)' or 'UNLOCKED'
   elseif access and access.value==false then label='NOT UNLOCKED'
   else label='REGISTRATION UNKNOWN' end
  elseif B.strategy=='city_order'then
   local route=(i-1)%2+1
   selected=city==route
   local stepbit=i<=2 and (route==1 and 6 or 7)or (route==1 and 9 or 8)
   if selected and bit and bit(stepbit)then
    label='Leg complete (journal)';done=true
   elseif selected and status.current then label='Selected route';if i>2 and status.raw and status.raw<8 then label='Later leg';selected=false end
   elseif status.completed then label='Route not established'
   elseif city then label='Other route' end
  elseif B.strategy=='ark' and i==6 then
   label=status.completed and 'Route not established' or 'Alternative route available'
  elseif status.completed and not B.alternative then
   label=B.strategy=='ark' and 'Shard requirement met; route not inferred' or 'Required by mission clear';done=true
  elseif status.completed and B.alternative then label='Route not recorded'
  elseif active and ki[r.key] and ki[r.key][n.step] and ctx.mission_tree_keys
    and (ctx.mission_tree_keys.key==r.key or promy_open and ctx.mission_tree_keys.key=='cop:118')
    and ctx.mission_tree_keys.owned[ki[r.key][n.step]]then
   label=B.strategy=='ark' and 'Shard held; route not inferred' or 'Key item held';done=true
  elseif j[i]then label=j[i].label;done=j[i].done;selected=j[i].label=='In progress'
  elseif v and n.step and v.checked[n.step] and not B.alternative then
   label='Local checkpoint checked';done=true
  end
  rows[i]={name=n.name,kind=n.kind,label=label,done=done,selected=selected,detail=n.detail,portal_id=B.strategy=='staging' and n.step or nil}
 end
 return status,rows
end

-- Real directed graph: rows are a layout order only. Progression connections
-- are explicit edges; fan-outs and joins must agree with mission semantics.
-- Optional bypasses do not turn an unaccepted mission into a completion.
local function graph_builder(group)
 local G={group=group,vertices={},by_id={},edges={},rows={},mission_nodes={},max_slots=1}
 local function add_row(vertices,slots)
  slots=slots or #vertices
  G.max_slots=math.max(G.max_slots,slots)
  local row={slots=slots,vertices=vertices,tier=vertices[1].source.tier}
  G.rows[#G.rows+1]=row
  for i,v in ipairs(vertices)do
   assert(not G.by_id[v.id],'duplicate graph vertex '..v.id)
   v.slot=v.slot or i;v.span=v.span or 1;v.row=#G.rows
   G.by_id[v.id]=v;G.vertices[#G.vertices+1]=v
   if v.role=='mission'then G.mission_nodes[v.mission_key]=v end
  end
  return row
 end
 local function edge(a,b,kind)
  if not a or not b then return end
  G.edges[#G.edges+1]={from=a.id,to=b.id,kind=kind or 'story'}
 end
 local function mission(n,slot,span)
  local r=n.mission
  return {id=r.key,mission_key=r.key,role='mission',name=r.number..'  '..r.name,kind=n.kind,source=n,slot=slot,span=span,
   reward=n.reward,cap=n.cap,readiness=n.readiness,level_label=n.level_label,optional=r.optional}
 end
 local function gate(n,suffix,label,mode,slot,span,requirements,join)
  return {id=n.mission.key..':'..suffix,mission_key=n.mission.key,role='gate',name=label,kind='Gate',source=n,mode=mode,
   slot=slot,span=span,requirements=requirements,join=join}
 end
 local function branch(n,i,slot,span)
  local b=n.branch.nodes[i]
  local cap=Readiness.branch_cap(n.mission.key,i)
  return {id=n.mission.key..':branch:'..i,mission_key=n.mission.key,role='branch',name=b.name,kind=b.kind,detail=b.detail,source=n,
   portal_id=n.branch.strategy=='staging' and b.step or nil,branch_index=i,slot=slot,span=span,cap=Readiness.cap_text(cap),level_label=Readiness.level_label(n.mission,b.kind,n.tier,cap,i,b.name)}
 end
 local function group_branches(n,prior)
  local B=n.branch;local strategy=B.strategy;local start=1
  if strategy=='headstones'then
   -- Dark is granted by the preceding mission; the remaining seven are
   -- parallel. Do not falsely create eight independently required encounters.
   local dark=branch(n,1);add_row({dark});edge(prior,dark);prior=dark;start=2
  end
  if strategy=='ordered'then
   local f=gate(n,'fork','IN ORDER','SEQUENCE')
   add_row({f});edge(prior,f)
   local last=f;local requirements={}
   for i=1,#B.nodes do local v=branch(n,i);add_row({v});edge(last,v,'sequence');last=v;requirements[#requirements+1]=i end
   local j=gate(n,'join',B.join or 'ALL stages required','AND',nil,nil,requirements,true)
   add_row({j});edge(last,j,'sequence');return j
  end
  if strategy=='ark'then
   local f=gate(n,'fork','CHOOSE ONE ROUTE','OR')
   add_row({f});edge(prior,f)
   local all=gate(n,'individual','ALL FIVE individual shards','AND',1,5)
   local raid=gate(n,'alliance','ONE alliance raid','OR',6,1)
   add_row({all,raid},6);edge(f,all,'alternative');edge(f,raid,'alternative')
   local children={};for i=1,6 do children[i]=branch(n,i,i)end
   add_row(children,6)
   for i=1,5 do edge(all,children[i],'required')end
   edge(raid,children[6],'alternative')
   local j1=gate(n,'individual_join','All five shards','AND',1,5,{1,2,3,4,5},true)
   j1.route_unconfirmed=true
   local j2=gate(n,'raid_join','Five shards from one raid','OR',6,1,nil,true)
   add_row({j1,j2},6)
   for i=1,5 do edge(children[i],j1,'required')end
   edge(children[6],j2,'alternative')
   local j=gate(n,'join','ALL FIVE shards credited • either method','OR',nil,nil,{1,2,3,4,5},true)
   -- The final requirement is all five shards even when produced by the
   -- alliance. The route is intentionally not inferred from historical bits.
   j.require_all_items=true
   add_row({j});edge(j1,j,'alternative');edge(j2,j,'alternative');return j
  end
  if strategy=='city_order'then
   local f=gate(n,'fork','CHOOSE DESTINATION ORDER','OR')
   add_row({f});edge(prior,f)
   local first={branch(n,1),branch(n,2)}
   local second={branch(n,3),branch(n,4)}
   add_row(first,2);add_row(second,2)
   for i=1,2 do edge(f,first[i],'alternative');edge(first[i],second[i],'sequence')end
   local j=gate(n,'join',B.join,'OR',nil,nil,{3,4},true)
   add_row({j});for i=1,2 do edge(second[i],j,'alternative')end
   return j
  end
  local any=strategy=='any' or strategy=='staging'
  local promy=strategy=='promy'
  local f=gate(n,'fork',promy and 'FIRST NEW LIGHT starts 1-3' or strategy=='staging' and 'DELIVER TO ONE • OPTIONAL PORTAL UNLOCKS' or any and 'CHOOSE ONE' or 'ANY ORDER • ALL REQUIRED',promy and 'FIRST' or any and 'OR' or 'AND')
  add_row({f});edge(prior,f)
  local children,requirements={},{}
  for i=start,#B.nodes do
   children[#children+1]=branch(n,i);requirements[#requirements+1]=i
  end
  add_row(children)
  if strategy=='headstones'then table.insert(requirements,1,1)end
  local j=gate(n,'join',promy and 'ALL THREE LIGHTS → Lufaise' or B.join,any and 'OR' or 'AND',nil,nil,requirements,true)
  add_row({j})
  for _,child in ipairs(children)do
   edge(f,child,any and 'alternative' or 'required')
   edge(child,j,any and 'alternative' or 'required')
  end
  return j
 end
 local story=M.campaign(group)
 local prev
 for _,n in ipairs(story)do
  local r=n.mission
  if r.optional then
   local f=gate(n,'optional_fork','OPTIONAL • rank-point bypass','OR')
   add_row({f});edge(prev,f)
   local v=mission(n,1);local bypass=gate(n,'bypass','Skip using rank points','OR',2)
   add_row({v,bypass},2);edge(f,v,'alternative');edge(f,bypass,'bypass')
   local j=gate(n,'optional_join','Next accepted assignment','OR',nil,nil,nil,true)
   add_row({j});edge(v,j,'alternative');edge(bypass,j,'bypass');prev=j
  elseif r.key=='cop:128' then
   -- First fight belongs to Below the Arks and the same set belongs to
   -- Mothercrystals. Render three fights ONCE, transitioning through one
   -- first-clear threshold and the required all-three join before arrival.
   prev=group_branches(n,prev)
   local v=mission(n);v.detail='The Mothercrystals is current while you clear remaining Lights; this node marks the final arrival.'
   add_row({v});edge(prev,v);prev=v
  else
   local v=mission(n);add_row({v});edge(prev,v);prev=v
   if n.branch then prev=group_branches(n,prev)end
  end
 end
 return G
end
function M.graph(group)return graph_builder(group)end
-- UI passes its frame-local progress cache to avoid repeated native/journal
-- reads for several vertices belonging to the same mission.
function M.vertex_progress(ctx,v,memo)
 memo=memo or {}
 local p=memo[v.mission_key]
 if not p then local s,rows=M.progress(ctx,v.source);p={status=s,rows=rows};memo[v.mission_key]=p end
 local s=p.status
 if v.role=='mission'then
  local state=s.current and 'current' or s.completed and 'complete' or s.skipped and 'skipped'
   or (s.initial or s.postponed) and 'blocked' or s.unknown and 'unknown' or 'pending'
  local label=s.current and s.completed and 'CURRENT / prior clear' or s.label
  if s.saved then label=label..' (saved)'end
  return {label=label,state=state,done=s.completed==true and not s.current,current=s.current==true}
 elseif v.role=='branch'then
  local r=p.rows[v.branch_index]
  return {label=r.label,state=r.done and 'complete' or r.selected and 'current' or 'unknown',done=r.done,current=r.selected}
 end
 if v.join then
  local count,total=0,#(v.requirements or {})
  for _,index in ipairs(v.requirements or {})do if p.rows[index] and p.rows[index].done then count=count+1 end end
  local reached
  if total>0 then reached=(v.mode=='AND' or v.require_all_items)and count==total or v.mode=='OR' and not v.require_all_items and count>0 end
  -- The parent's historical completion proves a mandatory all/any gate
  -- was crossed, not a specific alternative. It does not prove Divine Might.
  if v.mission_key=='toau:1' and v.id=='toau:1:join' then
   -- A portal registered later is not a receipt for the first mission.
   -- A historical journal clear, or an active walkthrough's confirmed
   -- delivery, establishes the story gate, independently of portal count.
   local delivered=false
   if s.current and ctx.config and ctx.config.mission_steps and ctx.config.mission_steps['toau:1'] then
    local view=Steps.view(ctx.config,'toau:1')
    delivered=view and view.checked and view.checked.deliver==true
   end
   reached=s.completed==true or delivered==true
   return {label=reached and 'Delivery requirement met' or 'Delivery not confirmed',state=reached and 'complete' or 'rule',done=reached}
  end
  if s.completed and (v.id:match(':join$') or v.id:match(':optional_join$'))then reached=true end
  if v.route_unconfirmed then
   return {label=count..' / '..total..' shards; route unknown',state='rule',done=false}
  end
  if s.skipped and v.id:match(':optional_join$')then return {label='Bypass confirmed',state='complete',done=true}end
  return {label=reached and 'Requirement met' or total>0 and (count..' / '..total..' confirmed')or 'Route-dependent',
   state=reached and 'complete' or 'rule',done=reached==true}
 end
 return {label=v.mode,state='rule',done=false}
end
return M
