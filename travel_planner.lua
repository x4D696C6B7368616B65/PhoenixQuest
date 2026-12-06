-- Zone-level planning only. This module never moves, casts, trades or injects.
local T=require('travel')
local N=require('travel_nearby')
local CQ=require('conquest')
local D=require('travel_planner_data')
local Era=require('era_filter')
local Req=require('travel_requirements')
local Catalog=require('travel_destination_catalog')
local M={data=D,catalog=Catalog}
M.is_destination=Catalog.available
M.resolve=Catalog.resolve
M.destinations=Catalog.choices
M.boundary='Zone-level route only. Arrival does not verify a specific NPC, interior, door or entry side; Sea Serpent Grotto coin-door access is not modeled.'
local function era_node(id)
 local node=D.nodes[id]
 return node~=nil and not Era.post_era_name(node.name)
end
function M.ensure(c)
    local t=T.ensure(c);if type(t.planner)~='table' then t.planner={} end
    local p=t.planner
    local destination=Catalog.records[p.destination]
    if not M.is_destination(p.destination) and not (destination and destination.scope=='unavailable_wotg') then p.destination=250 end
    for key,default in pairs({help=false,conditional=true,walk_only=false}) do
        if type(p[key])~='table' or type(p[key][1])~='boolean' then p[key]={default} end
    end
    if p.homepoint~=0 and (not era_node(p.homepoint) or D.nodes[p.homepoint].homepoint_note==false) then p.homepoint=0 end
    if type(p.land_scale)~='table' or type(p.land_scale[1])~='number' or p.land_scale[1]<50 or p.land_scale[1]>200 then p.land_scale={100} end
    if type(p.ride_left)~='table' or type(p.ride_left[1])~='number' or p.ride_left[1]<0 or p.ride_left[1]>30 then p.ride_left={0} end
    return p
end
function M.homepoint(c)
    if T.live.homepoint then return T.live.homepoint,'live Home Point zone' end
    local p=M.ensure(c);if p.homepoint~=0 then return p.homepoint,'your Home Point note' end
    return nil,'unknown; open Equipment to refresh character status, or set a note below'
end
local function add(list,id,a,b,mode,low,high,detail,requirements,extra)
    if a==b and mode~='rent' and mode~='dismount' then return end
    local e={id=id,a=a,b=b,mode=mode,low=low,high=high,typical=(low+high)/2,detail=detail}
    for k,v in pairs(extra or {}) do e[k]=v end
    Req.summarize(e,requirements or {})
    list[#list+1]=e
end
local function unknown(id,label,why)return Req.new(id,label,nil,why)end
local function observed_owner(c,region,now)
 local row=c.conquest and c.conquest.regions and c.conquest.regions[tostring(region)]
 local mode=row and row[1] or 0
 local note=mode>0 and ('Manual ownership note: '..CQ.owner_label(mode-2)) or nil
 if CQ.fresh(now) then return CQ.owners[region],'Live',note end
 return nil,'not observed',note
end
local function no_writ()
 local v=(T.live.keys or {})[2351];if type(v)=='boolean' then v=not v end
 return Req.new('rental:writ','No Gladiatorial Writ of Summons rental refusal',v,'live key item 2351; pinned rental_chocobo source')
end
function M.graph(c,state,counts,destination,now)
    local p=M.ensure(c);local live=T.live;local graph={};local scale=p.land_scale[1]/100
    local function edge(id,a,b,...)
        if era_node(a) and era_node(b) then add(graph,id,a,b,...) end
    end
    for _,r in ipairs(D.roads) do
        edge(r.id,r.a,r.b,'walk',r.low*scale,r.high*scale,r.caution or 'Zone-level estimate; follow the correct exit.',
            {Req.new('topology:'..r.id,'Reviewed zone connection',true,r.source or ('travel_planner_data revision '..D.revision))}, {road=r,ride=r.ride})
    end
    if p.walk_only[1] then return graph end
    for _,s in ipairs(D.ships) do
        local requirements={}
        if s.unlock~='' then requirements[#requirements+1]=Req.unlock(c,state,s.unlock,counts)end
        requirements[#requirements+1]=unknown('ship:ticket-fare:'..s.id,'Current departure ticket and fare'..(s.fare and ('; inherited estimate '..s.fare..' gil') or ''),'Current seller quote/ticket state not observed; inherited numeric fare is not verified proof')
        Req.append(requirements,Req.resource_requirements({gil=0,unknown_fares=1,estimated_gil=s.fare or 0,consumed={}},counts))
        edge(s.id,s.a,s.b,s.kind,s.crossing+60,s.crossing+s.cycle+180,
            'Crossing '..math.floor(s.crossing/60)..'m '..s.crossing%60 ..'s; wait 0-'..string.format('%.1f',s.cycle/60)..'m plus 1-3m to board. Schedule is not read live.',requirements,{estimated_fare=s.fare,variable_fare=true,fare_provenance='unverified inherited planner estimate '..D.revision})
    end
    for _,r in ipairs(T.rows) do
        if r.kind=='mog' then
            for _,a in ipairs(r.zones) do for _,b in ipairs(r.zones) do
                edge('mog-'..a..'-'..b,a,b,'mog',30,120,'Enter the Mog House and select the destination district; '..r.name..'.',{Req.unlock(c,state,r.id,counts)})
            end end
        elseif r.kind=='wildcat' then
            local req={Req.unlock(c,state,r.id,counts)}
            req[#req+1]=unknown('wildcat:fare:'..r.id,'Current recruiter fare; inherited estimate 300 gil','No independently verified current fare/quote adapter')
            Req.append(req,Req.resource_requirements({gil=0,unknown_fares=1,estimated_gil=300,consumed={}},counts))
            edge(r.id,r.starter,50,'wildcat',45,150,'Find '..r.where..' and confirm the fare; inherited guide estimate is 300 gil.',req,{estimated_fare=300,variable_fare=true})
        elseif r.kind=='outpost' then
            local home
            for _,npc in ipairs(T.routes.teleporters) do if npc.nation==live.nation then home=npc end end
            if home then
                local _,gate_note=N.op_gate(c)
                local req={Req.unlock(c,state,r.id,counts),Req.level(r.warp_level),
                    unknown('op:service','Outpost service currently open','No authoritative service-state adapter; '..gate_note),
                    unknown('op:fare','Current outpost fee','No authoritative fee quote')}
                edge(r.id..'-out',home.zone,r.zones[1],'outpost',45,180,home.name..' to the '..CQ.regions[r.region]..' OP.',req,{variable_fare=true})
                local back={unknown('op:return-eligibility','Outpost return-warp eligibility','Forward registration and level gates do not establish the reverse service'),
                    unknown('op:fare','Current outpost fee','No authoritative fee quote')}
                local owner,origin,owner_note=observed_owner(c,r.region,now)
                local present
                -- A saved/manual ownership report cannot prove current vendor presence.
                if origin=='Live' and owner~=nil then present=owner~=3 end
                back[#back+1]=Req.new('op:vendor:'..r.id,'Outpost vendor present',present,origin or 'ownership not observed',{note=owner_note})
                edge(r.id..'-home',r.zones[1],home.zone,'outpost',90,300,'Reach the outpost vendor and check the current fee.',back,{variable_fare=true})
            end
        end
    end
    -- Destination mappings are source-exact; adjacency is not a rental contract.
    local exits={[48]=51,[230]=100,[234]=107,[241]=116,[244]=105,[245]=110,[246]=120,[247]=125,[250]=123,[252]=123,
        [51]=51,[102]=102,[108]=108,[114]=114,[117]=117,[124]=124}
    for _,s in ipairs(T.routes.services) do if s.kind=='chocobo' then
        local z=s.zones[1];local dest=exits[z];local duration=live.level and (live.level<20 and 15 or 30) or (s.min_level<20 and 15 or 30)
        if dest then
            local req={Req.unlock(c,state,'chocobo',counts),Req.level(s.min_level),no_writ(),
                unknown('rental:quote:'..z,'Current rental quote and enough gil','Dynamic source fee; no authoritative quote adapter')}
            edge('rent-'..z..(dest~=z and '-'..dest or ''),z,dest,'rent',dest==z and 30 or 45,dest==z and 120 or 150,
                'Rent from the attendant'..(dest~=z and ('; exits to '..D.nodes[dest].name) or '')..'; variable fee. '..duration..'-minute rental.',req,
                {duration=duration,variable_fare=true,source='scripts/globals/rental_chocobo.lua @ 21dff3a'})
        end
    end end
    local hp,hporigin=M.homepoint(c)
    local sources={};for z,node in pairs(D.nodes) do if node.portable_sources~=false then sources[#sources+1]=z end end;table.sort(sources)
    for _,a in ipairs(sources) do
        if hp and D.nodes[hp] and D.nodes[hp].homepoint_routes~=false then
            local hp_req=Req.new('homepoint','Home Point is '..D.nodes[hp].name,live.homepoint and live.homepoint==hp or nil,hporigin)
            local cast={hp_req};Req.append(cast,Req.spell(261,'Warp',4,17))
            edge('hp-'..a,a,hp,'warp',30,90,'Cast Warp; '..hporigin..'.',cast)
            local scroll={hp_req,Req.inventory(4181,1,counts,'Scroll of Instant Warp'),unknown('item-area:4181','Area permits Instant Warp','No authoritative item-area adapter')}
            edge('scroll-'..a,a,hp,'warp',30,90,'Use your Inventory Scroll of Instant Warp (consumed); '..hporigin..'.',scroll,{consumes={[4181]=1},consumes_scroll=true})
            edge('cudgel-'..a,a,hp,'warp',60,150,'Warp Cudgel to '..hporigin..'.',{hp_req,Req.inventory(17040,1,counts,'Warp Cudgel'),Req.level(36),
                unknown('cudgel:ready','Cudgel equipped, charged, ready and area permits use','No authoritative equipment charge/recast/area adapter')})
            if p.help[1] then edge('warp2-'..a,a,hp,'warp',180,900,'Ask another player for Warp II; '..hporigin..'.',{hp_req,unknown('help:warp2','Available Warp II caster and valid casting conditions','Player assistance not observed')})end
        end
        for _,s in ipairs(D.teleports) do
            local req={Req.key(s.key,s.name..' gate crystal')};Req.append(req,Req.spell(s.spell,s.name,3,s.level))
            edge('tele-'..s.id..'-'..a,a,s.zone,'teleport',30,90,'Cast '..s.name..'.',req)
            if p.help[1] then edge('help-'..s.id..'-'..a,a,s.zone,'teleport',180,900,'Ask for '..s.name..'.',
                {Req.key(s.key,s.name..' gate crystal'),unknown('help:'..s.id,'Available '..s.name..' caster and valid casting conditions','Player assistance not observed')})end
        end
        edge('olduum-'..a,a,51,'ring',60,150,'Olduum Ring to Wajaom Leypoint.',{Req.inventory(15769,1,counts,'Olduum Ring'),Req.level(60),
            unknown('olduum:ready','Ring equipped, charged, ready and area permits use','No authoritative equipment charge/recast/area adapter')})
    end
    edge('kaduru',50,243,'return',60,240,"Kaduru-Haiduru to Ru'Lude Gardens.",{
        unknown('kaduru:fare','Current return fare/item requirement; guide suggests an Imperial Silver Piece','Exact item and consumption rule are not independently verified'),
        unknown('kaduru:refusal','No refusal from recent Shihu-Danhu use','Recent service interaction not observed')},{variable_fare=true})
    if p.help[1] and live.nation~=nil then
        for _,g in ipairs(T.routes.guards) do if g.nation==live.nation then
            for _,ef in ipairs(T.routes.expeditionary) do
                local standing=CQ.fresh(now) and CQ.ranks[live.nation];local need=({[1]=6,[2]=5,[3]=4})[standing]
                local rank=type(live.rank)=='number' and live.rank>=3 or nil
                if type(live.rank)=='number' and live.rank<3 then rank=false end
                edge('ef-'..g.zone..'-'..ef.zone,g.zone,ef.zone,'ef',300,1800,'Sign up with '..g.name..'; EF dispatch lands at the outpost.',{
                    Req.level(ef.minimum),Req.new('ef:rank','Nation rank 3+',rank,'live nation rank'),
                    unknown('ef:group','Assemble '..(need or '4-6')..' eligible same-nation members; verify prior visit, ownership and alliance','EF group and dispatch eligibility not fully observed')})
            end
        end end
    end
    local adj={}
    for _,e in ipairs(graph) do adj[e.a]=adj[e.a] or {};adj[e.a][#adj[e.a]+1]=e end
    return graph,adj
end
local function key(z,ride,used)return z..':'..ride..':'..(used and 1 or 0)end
local SEARCH_LIMIT=12000
local LABEL_LIMIT=8
local function budget_ready(resources,counts)
 if resources.unknown_fares>0 then return false end
 if resources.gil>0 and (type(T.live.gil)~='number' or resources.gil>T.live.gil)then return false end
 local main=counts and (counts._main or counts)
 for id,n in pairs(resources.consumed)do if not main or (main[id] or 0)<n then return false end end
 return true
end
local function dominates(a,b)
 if a.cost>b.cost or a.resources.gil>b.resources.gil or a.resources.unknown_fares>b.resources.unknown_fares then return false end
 for id,n in pairs(a.resources.consumed)do if n>(b.resources.consumed[id] or 0)then return false end end
 return true
end
local function push(heap,value)
 heap[#heap+1]=value;local i=#heap
 while i>1 do local p=math.floor(i/2);if heap[p].cost<=value.cost then break end;heap[i]=heap[p];i=p end
 heap[i]=value
end
local function pop(heap)
 local value=heap[1];local last=table.remove(heap)
 if #heap>0 then local i=1
  while i*2<=#heap do local child=i*2;if child<#heap and heap[child+1].cost<heap[child].cost then child=child+1 end
   if last.cost<=heap[child].cost then break end;heap[i]=heap[child];i=child
  end;heap[i]=last
 end
 return value
end
local function finish(s,counts,stats)
 local requirements={};local seen={}
 if s.initial_ride then requirements[#requirements+1]=unknown('ride:remaining','Currently mounted with '..s.initial_ride..' minutes left','Manual remaining-ride note')end
 for index,step in ipairs(s.steps)do
  local req={};Req.append(req,step.edge.requirements)
  -- Edge-local budgets are replaced by cumulative requirements for this leg.
  for i=#req,1,-1 do if req[i].id=='budget:gil' then table.remove(req,i)end end
  Req.append(req,Req.resource_requirements(step.resources,counts));Req.summarize(step,req)
  for _,r in ipairs(step.requirements)do
   if r.id~='budget:gil' then
    local id=r.id..':'..r.status..':'..tostring(r.required)
    if not seen[id] then
     local copy={};for k,v in pairs(r)do copy[k]=v end;copy.leg=index;copy.edge_id=step.edge.id
     requirements[#requirements+1]=copy;seen[id]=true
    end
   end
  end
 end
 Req.append(requirements,Req.resource_requirements(s.resources,counts));Req.summarize(s,requirements)
 s.search=stats;s.boundary=M.boundary
 return s
end
local function shortest(c,start,dest,adj,conditional,banned,counts)
 local p=M.ensure(c)
 local ride=conditional and not p.walk_only[1] and p.ride_zone==start and math.floor(p.ride_left[1]) or 0
 local initial={zone=start,ride=ride,used=ride>0,initial_ride=ride>0 and ride or nil,cost=0,low=0,high=0,steps={},resources=Req.resources(nil,{})}
 local queue={initial};local labels={[key(start,ride,initial.used)]={initial}}
 local stats={expanded=0,labels_dropped=0,limit=SEARCH_LIMIT,labels_per_state=LABEL_LIMIT}
 while #queue>0 and stats.expanded<SEARCH_LIMIT do
  local current=pop(queue)
  if not current.discarded then
   local s=current
   if s.zone==dest and (not conditional or s.used)then return finish(s,counts,stats),stats end
   stats.expanded=stats.expanded+1
   local choices={};for _,e in ipairs(adj[s.zone] or {})do choices[#choices+1]=e end
   if s.ride>0 then
    local e={id='dismount-'..s.zone,a=s.zone,b=s.zone,mode='dismount',low=5,high=10,detail='Dismount before using a service or walking indoors.'}
    Req.summarize(e,{Req.new('dismount','Dismount before continuing',true,'ordinary mounted-state transition')});choices[#choices+1]=e
   end
   for _,e in ipairs(choices)do
    local revisits=e.b~=s.zone and e.b==start
    if e.b~=s.zone then for _,step in ipairs(s.steps)do if step.edge.b==e.b then revisits=true;break end end end
    if not revisits and not banned[e.id] and not banned['mode:'..e.mode] and (conditional or e.eligibility=='ready')then
     local next_ride=s.ride;local low,high,mode=e.low,e.high,e.mode;local allowed=true
     if e.mode=='walk' and next_ride>0 then
      if e.ride then low,high,mode=low/2,high/2,'chocobo';local spent=math.ceil(high/60)
       if spent>next_ride then allowed=false else next_ride=D.nodes[e.b].city and 0 or next_ride-spent end
      else allowed=false end
     elseif e.mode=='rent' then if next_ride>0 then allowed=false else next_ride=e.duration end
     elseif e.mode=='dismount' then next_ride=0
     elseif next_ride>0 then allowed=false end
     if allowed then
      local resources=Req.resources(s.resources,e);local funded=budget_ready(resources,counts)
      if conditional or funded then
       local used=s.used or e.eligibility~='ready' or not funded
       local next={zone=e.b,ride=next_ride,used=used,cost=s.cost+(low+high)/2,low=s.low+low,high=s.high+high,resources=resources,initial_ride=s.initial_ride}
       local k=key(e.b,next_ride,used);local bucket=labels[k] or {};local rejected=false
       for _,old in ipairs(bucket)do if not old.discarded and dominates(old,next)then rejected=true;break end end
       if not rejected then
        for i=#bucket,1,-1 do if bucket[i].discarded or dominates(next,bucket[i])then bucket[i].discarded=true;table.remove(bucket,i)end end
        -- Explicitly bounded resource labels. Preserve cheapest time labels and
        -- report pruning rather than claiming an exhaustive constrained search.
        if #bucket>=LABEL_LIMIT then
         stats.labels_dropped=stats.labels_dropped+1;local worst=1
         for i=2,#bucket do if bucket[i].cost>bucket[worst].cost then worst=i end end
         if next.cost>=bucket[worst].cost then rejected=true else bucket[worst].discarded=true;table.remove(bucket,worst)end
        end
        if not rejected then
         local steps={};for i,v in ipairs(s.steps)do steps[i]=v end
         steps[#steps+1]={edge=e,mode=mode,low=low,high=high,resources=resources};next.steps=steps
         bucket[#bucket+1]=next;labels[k]=bucket;push(queue,next)
        end
       end
      end
     end
    end
   end
  end
 end
 stats.exhausted=#queue>0
 return nil,stats
end
local function signature(r)
    local s={};for _,x in ipairs(r.steps) do s[#s+1]=x.edge.id end;return table.concat(s,'|')
end
local function alternatives(c,start,dest,adj,conditional,counts)
    local best,stats=shortest(c,start,dest,adj,conditional,{},counts)
    local total={expanded=stats.expanded,labels_dropped=stats.labels_dropped,exhausted=stats.exhausted==true,attempts=1}
    if not best then return {},total end
    local rows={best};local seen={[signature(best)]=true}
    local modes,ordered={},{}
    for _,x in ipairs(best.steps) do if x.edge.mode~='walk' and x.edge.mode~='dismount' and not modes[x.edge.mode] then modes[x.edge.mode]=true;ordered[#ordered+1]=x.edge.mode end end
    table.sort(ordered)
    -- Compare bounded meaningful transport strategies, not detours to the same warp.
    for index,mode in ipairs(ordered) do
        if index>6 then total.strategy_limit=true;break end
        local next,attempt=shortest(c,start,dest,adj,conditional,{['mode:'..mode]=true},counts)
        total.expanded=total.expanded+attempt.expanded;total.labels_dropped=total.labels_dropped+attempt.labels_dropped;total.exhausted=total.exhausted or attempt.exhausted==true;total.attempts=total.attempts+1
        if next and not seen[signature(next)] then rows[#rows+1]=next;seen[signature(next)]=true end
    end
    table.sort(rows,function(a,b)if a.cost==b.cost then return signature(a)<signature(b)end;return a.cost<b.cost end)
    while #rows>3 do table.remove(rows) end
    return rows,total
end
local function compute_plan(c,state,counts,now)
    local p=M.ensure(c);local start=T.live.zone;local result={start=start,destination=p.destination,ready={},conditional={},boundary=M.boundary,search_limits={expansions=SEARCH_LIMIT,labels_per_state=LABEL_LIMIT,alternatives=3}}
    if not start then result.message='Waiting for your current zone.';return result end
    if not M.is_destination(p.destination) then result.message='Destination unavailable for the selected catalog.';return result end
    if start==p.destination then result.message='You are already in the destination zone. Local NPC navigation is not modeled.';return result end
    if not D.nodes[p.destination]then result.message=Catalog.note(p.destination);return result end
    if not D.nodes[start] then
        result.message='This starting zone is outside the reviewed land map. Portable exits require an area-permission check.'
        if not T.routes.zone_names[start] then return result end
    end
    local edges,adj=M.graph(c,state,counts,p.destination,now)
    if not adj then adj={};for _,e in ipairs(edges) do adj[e.a]=adj[e.a] or {};adj[e.a][#adj[e.a]+1]=e end end
    result.ready,result.ready_search=alternatives(c,start,p.destination,adj,false,counts)
    if p.conditional[1] and not p.walk_only[1] then result.conditional,result.other_search=alternatives(c,start,p.destination,adj,true,counts) end
    result.search_limited=result.ready_search.exhausted or result.ready_search.strategy_limit or result.ready_search.labels_dropped>0 or (result.other_search and (result.other_search.exhausted or result.other_search.labels_dropped>0 or result.other_search.strategy_limit)) or false
    if result.search_limited then result.search_note='Bounded search pruned candidate states; displayed routes may not include every feasible or fastest alternative.' end
    if #result.ready==0 and not result.message then result.message='No fully verified route was found within the reviewed map and bounded search. Other routes list missing and unconfirmed requirements.' end
    return result
end
-- Results are borrowed read-only snapshots. Consumers must not edit routes,
-- edges or requirement tables. Only this module owns the single-entry cache.
local cache
function M.invalidate()cache=nil end
function M.fingerprint(c,state,counts,now)
 local p=M.ensure(c);local t=c.travel;local l=T.live;local out={}
 local function add(value)out[#out+1]=tostring(value)end
 add(state and state.owner);add(c.mog_rank and c.mog_rank.owner)
 for _,k in ipairs({'zone','homepoint','job','level','subjob','sublevel','nation','rank','gil','party_here'})do add(l[k])end
 for _,k in ipairs({'destination','homepoint','ride_zone'})do add(p[k])end
 for _,k in ipairs({'help','conditional','walk_only','land_scale','ride_left'})do add(p[k][1])end
 add(t.op_gate[1])
 for _,r in ipairs(T.rows)do
  add(r.id);add(t.confirmed[r.id])
  if r.key_item then add((l.keys or {})[r.key_item])end
  if r.spell then add((l.spells or {})[r.spell])end
  if r.kind=='mog' or r.kind=='wildcat' then local a,b,d=Req.quest_evidence(c,state,r.quest);add(a);add(b);add(d)end
  if r.kind=='outpost' then
   local nation=tostring(l.nation);local obs=t.observed_outposts[nation];local notes=t.outposts[nation]
   add(obs and obs.values and obs.values[r.id]);add(notes and notes[r.id])
  end
 end
 add((l.keys or {})[2351])
 for _,tele in ipairs(D.teleports)do add((l.keys or {})[tele.key]);add((l.spells or {})[tele.spell])end
 local main=counts and (counts._main or counts);add(main~=nil)
 for _,id in ipairs({4181,17040,15769,2186})do add(main and (main[id] or 0))end
 local mission=require('missions').status(state,'toau:1');local _,current=require('missions').current(state,'toau');add(mission.completed);add(current)
 local fresh=CQ.fresh(now);add(fresh)
 -- Key expiry transitions, not raw timestamps or ordinary refresh counters.
 for region=1,#CQ.regions do
  local row=c.conquest and c.conquest.regions and c.conquest.regions[tostring(region)]
  add(row and row[1] or 0);add(fresh and CQ.owners[region] or nil)
 end
 for nation=0,2 do add(fresh and CQ.ranks[nation] or nil)end
 return table.concat(out,'|')
end
function M.plan(c,state,counts,now)
 local stamp=M.fingerprint(c,state,counts,now)
 if cache and cache.config==c and cache.state==state and cache.stamp==stamp and cache.graph==M.graph then return cache.result end
 local result=compute_plan(c,state,counts,now)
 cache={config=c,state=state,stamp=stamp,graph=M.graph,result=result}
 return result
end
function M.minutes(low,high)
    local a=math.max(1,math.floor(low/60+.5));local b=math.max(a,math.ceil(high/60))
    return a==b and (a..' min') or (a..'-'..b..' min')
end
function M.summary(r)
    local out,seen={},{}
    for _,s in ipairs(r.steps) do local mode=s.mode=='rent' and 'chocobo' or s.mode
        if mode~='dismount' and not seen[mode] then seen[mode]=true;out[#out+1]=mode end
    end
    return table.concat(out,' + ')
end
return M
