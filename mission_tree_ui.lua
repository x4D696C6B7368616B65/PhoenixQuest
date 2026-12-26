-- Mission constellation: real directed edges and orb/diamond vertices, not a
-- grid of cards. This content can be hosted by Progression Atlas or standalone.
local Model=require('mission_tree')
local Missions=require('missions')
local Menu=require('task_menu_ui')
local Help=require('ui_help')
local Nav=require('colored_nav_ui')
local Style=require('atlas_style')
local M={visible={false}}
local P={bg={.026,.040,.074},panel={.048,.075,.124},core={.071,.113,.177},soft={.68,.77,.84},white={.92,.96,1},
 green={.39,.86,.65},blue={.26,.73,1},gold={.98,.74,.36},muted={.49,.58,.69},purple={.72,.61,.96},rose={.99,.54,.53}}
local statecolor={complete=P.green,current=P.blue,rule=P.gold,skipped=P.purple,blocked=P.gold,unknown=P.muted,pending=P.muted}
local function rgba(c,a)return math.floor(c[1]*255)+math.floor(c[2]*255)*256+math.floor(c[3]*255)*65536+math.floor((a or 1)*255)*16777216 end
local function point(a,b)if type(a)=='number'then return a,b elseif a then return a.x or a[1],a.y or a[2] end end
local text=Style.text
local function line(d,x,y,x2,y2,c,a,w)d:AddLine({x,y},{x2,y2},rgba(c,a),w or 1)end
local function dot(d,x,y,col,a,r)
 if d.AddCircleFilled then d:AddCircleFilled({x,y},r,rgba(col,a),16)
 else d:AddRectFilled({x-r,y-r},{x+r,y+r},rgba(col,a),r)end
end
local function width(i,s)
 local x=i.CalcTextSize and point(i.CalcTextSize(s));return type(x)=='number' and x or #s*Menu.font(i)*.6
end
local function lines(i,s,w)
 local a,n=Menu.wrap(i,s or '',math.max(1,w));return a,n
end
local function print_center(i,d,cx,y,s,c,a,f)
 for l in s:gmatch('[^\n]+')do
  d:AddText({cx-width(i,l)/2,y},rgba(c,a),l);y=y+f
 end
 return y
end
local function typecolor(k)return k and (k:lower():find('fight',1,true) or k:find('raid',1,true)) and P.rose or P.soft end
local reserved_status=
 {'CURRENT / completed before','START NOT CONFIRMED','NOT COMPLETE','Required by mission clear','Local checkpoint checked',
  'Shard requirement met; route not inferred','Shard held; route not inferred','Route not established',
  'REGISTRATION UNKNOWN','UNLOCKED (your note)','NOT UNLOCKED','Leg complete (journal)','Selected route','Alternative route available','Requirement met','5 / 5 confirmed'}
-- Pure measured layout. The canvas can scroll horizontally when 5–7
-- siblings need space, but the outer inspector never uses this virtual width.
-- Every edge has concrete endpoints and elbow coordinates for geometry tests.
function M.layout(i,g,w)
 if not g.vertices then g=Model.graph(g[1] and g[1].mission.group or 'cop')end
 local f=Menu.font(i)+3;local margin=20;local slot_min=math.max(100,Menu.font(i)*8.7)
 w=math.floor(math.max(w,math.max(300,margin*2+g.max_slots*slot_min)))
 local result={w=w,h=0,f=f,graph=g,nodes={},by_id={},by_key={},edges={},rows={},tiers={}}
 local y=18
 local last_tier
 for _,row in ipairs(g.rows)do
  -- Place the heading in the left half, leaving the central story spine
  -- unobstructed. Longer labels wrap at small Deck widths.
  if row.tier and row.tier.id~=last_tier then
   local title,nt=lines(i,row.tier.label,w/2-32)
   local h=nt*f+14
   result.tiers[#result.tiers+1]={y=y,h=h,title=title,tier=row.tier}
   y=y+h+8;last_tier=row.tier.id
  end
  local row_h=0;local sw=(w-margin*2)/row.slots
  local boxes={}
  for _,v in ipairs(row.vertices)do
   local cx=margin+(v.slot-1+v.span*.5)*sw
   local lw=math.min(v.role=='mission' and 450 or v.role=='gate' and 400 or 220,v.span*sw-12)
   local r=v.role=='mission' and math.max(14,Menu.font(i)*1.25)or v.role=='gate' and math.max(8,Menu.font(i)*.65)or math.max(11,Menu.font(i)*.9)
   local title,nt=lines(i,v.name,lw)
   local note,nn
   if v.role=='mission'then
    note,nn=lines(i,v.kind,lw)
   elseif v.role=='branch'then note,nn=lines(i,v.kind,lw) end
   local level,nl;if v.level_label then level,nl=lines(i,v.level_label,lw)end
   local reward,nr;if v.reward then reward,nr=lines(i,'REWARD: '..v.reward[1],lw)end
   local status_n=1
   for _,t in ipairs(reserved_status)do local _,n=lines(i,t,lw);status_n=math.max(status_n,n)end
   local h=2*r+9+f*(nt+(nn or 0)+(nl or 0)+(nr or 0)+status_n)+5
   if v.role=='gate' then
    -- Pure topology gates need just a label, rule and optional result.
    h=2*r+9+f*(nt+(v.join and 2 or 1))+5
    status_n=v.join and 2 or 1
   end
   local box={v=v,node=v.source,id=v.id,x=cx-lw/2,y=y,w=lw,h=h,cx=cx,cy=y+r,r=r,lw=lw,
    title=title,note=note,level=level,reward=reward,status_n=status_n,top=y,bottom=y+h}
   boxes[#boxes+1]=box;result.nodes[#result.nodes+1]=box;result.by_id[v.id]=box
   if v.role=='mission'then result.by_key[v.mission_key]=box end
   row_h=math.max(row_h,h)
  end
  result.rows[#result.rows+1]={y=y,h=row_h,boxes=boxes}
  -- Connect all outgoing endpoints from a shared row exit. The shorter
  -- labels retain a visible vertical stem; their horizontal paths never
  -- collide with a longer neighboring label.
  for _,box in ipairs(boxes)do box.exit=y+row_h end
  y=y+row_h+math.max(22,Menu.font(i)*1.85)
 end
 for _,e in ipairs(g.edges)do
  local a,b=result.by_id[e.from],result.by_id[e.to]
  assert(a and b and a.exit<b.top,'invalid vertical graph edge')
  local my=(a.exit+b.top)/2
  result.edges[#result.edges+1]={from=e.from,to=e.to,kind=e.kind,
   x1=a.cx,y1=a.exit,x2=b.cx,y2=b.top,mid=my,source_bottom=a.bottom}
 end
 result.h=y+8
 return result
end
local function owner(c)return c and c.mog_rank and c.mog_rank.owner end
local function validgroup(g)return type(g)=='string' and Missions.data.by_group[g] and #Missions.data.by_group[g]>0 end
local function initial_group(ctx)
 local g=Missions.campaign(ctx.config,ctx.state)
 return validgroup(g) and g or 'cop'
end
local function choose(m,g)
 if m.group~=g then m.group=g;m.graph=nil;m.layout=nil;m.key=nil;m.jump=true;m.jump_id=nil;m.ready=false end
end
function M.open(c,group)
 if group and not validgroup(group)then return false end
 M.state={config=c,owner=owner(c),group=group,raise=true,jump=true}
 M.visible[1]=true;return true
end
function M.close()M.visible[1]=false;M.state=nil end
-- Exact mission deep-link from any walkthrough, independent of the current
-- journal and independent of whether the user arrived from this tree.
function M.focus(c,key)
 local target=Missions.data.by_key[key]
 if not target or not validgroup(target.group)then return false end
 if not M.state or M.state.config~=c or M.state.owner~=owner(c)then
  M.open(c,target.group)
 else choose(M.state,target.group)end
 local m=M.state
 m.key=key;m.jump_id=key;m.jump=true;m.top=false;m.raise=true
 M.visible[1]=true
 return true
end
local function getstate(ctx,group)
 local c=ctx and ctx.config
 if not c then return end
 local m=M.state
 if not m or m.config~=c or m.owner~=owner(c)then
  m={config=c,owner=owner(c),group=validgroup(group) and group or initial_group(ctx),jump=true}
  M.state=m
 end
 if validgroup(group)then choose(m,group)elseif not validgroup(m.group)then choose(m,initial_group(ctx))end
 if not m.graph then m.graph=Model.graph(m.group);m.campaign=Model.campaign(m.group);m.layout=nil end
 return m
end
local function hit(i,id,w,h)
 if i.InvisibleButton then return i.InvisibleButton(id,{w,h})end
 return i.Button(id,{w,h})
end
local function node_status(ctx,box,memo)return Model.vertex_progress(ctx,box.v,memo)end
local function edge_color(kind)
 if kind=='alternative' then return P.gold,.60
 elseif kind=='bypass' then return P.purple,.55
 elseif kind=='required'then return P.blue,.65
 elseif kind=='sequence'then return P.soft,.57
 else return P.soft,.47 end
end
local function segment(d,x1,y1,x2,y2,c,a,dashed)
 if not dashed then line(d,x1,y1,x2,y2,c,a,2);return end
 local dx,dy=x2-x1,y2-y1;local len=math.sqrt(dx*dx+dy*dy)
 if len<1 then return end
 for n=0,len,10 do
  local f1=n/len;local f2=math.min(len,n+6)/len
  line(d,x1+dx*f1,y1+dy*f1,x1+dx*f2,y1+dy*f2,c,a,1.5)
 end
end
local function paint_edge(d,e,x,y)
 local color,a=edge_color(e.kind);local dashed=e.kind=='bypass' or e.kind=='alternative'
 -- Branch/join elbows are connected to the same origin/terminus, so even
 -- six siblings form one visible fan-out/fan-in rather than separate cards.
 if e.source_bottom<e.y1 then segment(d,x+e.x1,y+e.source_bottom,x+e.x1,y+e.y1,color,a,dashed)end
 segment(d,x+e.x1,y+e.y1,x+e.x1,y+e.mid,color,a,dashed)
 segment(d,x+e.x1,y+e.mid,x+e.x2,y+e.mid,color,a,dashed)
 segment(d,x+e.x2,y+e.mid,x+e.x2,y+e.y2,color,a,dashed)
 -- Downward chevrons give the actual edge direction.
 line(d,x+e.x2-3,y+e.y2-5,x+e.x2,y+e.y2-1,color,a,1.4)
 line(d,x+e.x2+3,y+e.y2-5,x+e.x2,y+e.y2-1,color,a,1.4)
end
local function paint_node(i,d,box,st,m,x,y,f)
 local v=box.v;local color=statecolor[st.state] or P.muted
 local cx,cy=x+box.cx,y+box.cy;local r=box.r
 if v.role=='gate'then
  -- Gold diamond = topology condition; green once the actual evidence shows
  -- the relevant requirement met. Gate nodes are not additional missions.
  dot(d,cx,cy,P.core,1,r)
  if m.key==v.id then dot(d,cx,cy,P.white,.45,r+3)end
  line(d,cx,cy-r,cx+r,cy,color,1,2)
  line(d,cx+r,cy,cx,cy+r,color,1,2)
  line(d,cx,cy+r,cx-r,cy,color,1,2)
  line(d,cx-r,cy,cx,cy-r,color,1,2)
  dot(d,cx,cy,color,st.done and .9 or .5,math.max(2,r*.25))
 else
  if m.key==v.id or st.current then dot(d,cx,cy,color,.16,r+8);dot(d,cx,cy,color,.5,r+4)end
  -- Radiant center + thin orbit ring, using the skill tree's visual idiom.
  dot(d,cx,cy,color,(st.done or st.current) and .95 or .78,r)
  dot(d,cx,cy,P.core,1,r-2)
  dot(d,cx,cy,color,st.done and 1 or st.current and .95 or .52,math.max(3,r*.44))
  if st.done then
   line(d,cx-r*.3,cy,cx-r*.06,cy+r*.25,P.bg,1,2)
   line(d,cx-r*.06,cy+r*.25,cx+r*.38,cy-r*.25,P.bg,1,2)
  elseif v.kind:lower():find('fight',1,true)or v.kind:find('raid',1,true)then
   dot(d,cx+r*.78,cy-r*.78,P.rose,.98,math.max(3,r*.22))
  elseif v.reward then dot(d,cx+r*.78,cy-r*.78,P.gold,.95,math.max(3,r*.22))end
 end
 local yy=cy+r+7
 yy=print_center(i,d,cx,yy,box.title,v.role=='gate' and P.gold or P.white,1,f)
 if box.note then yy=print_center(i,d,cx,yy,box.note,typecolor(v.kind),1,f)end
 if box.level then yy=print_center(i,d,cx,yy,box.level,P.gold,1,f)end
 local label=lines(i,st.label,box.lw)
 yy=print_center(i,d,cx,yy,label,color,1,f)
 if box.reward then print_center(i,d,cx,yy,box.reward,P.gold,1,f)end
end
local function canvas(i,ctx,m,w,h)
 local font=Menu.font(i);local effective=math.floor(math.max(w-28,math.max(300,40+m.graph.max_slots*math.max(100,font*8.7))))
 if not m.layout or m.layout.w~=effective or m.font~=font then m.layout=M.layout(i,m.graph,effective);m.font=font;m.ready=false end
 local layout=m.layout
 i.PushStyleColor(3,{P.bg[1],P.bg[2],P.bg[3],1})
 local drawn=i.BeginChild('Mission constellation##pq_mission_tree',{w,h},1,2048)
 if drawn then
  local d=i.GetWindowDrawList and i.GetWindowDrawList();local x,y,bx,by
  if i.GetCursorScreenPos then x,y=point(i.GetCursorScreenPos())end
  if i.GetCursorPos then bx,by=point(i.GetCursorPos())end
  if d and d.AddLine and d.AddRectFilled and d.AddText and x and y and bx and by and i.SetCursorPos and i.Dummy then
   local sy=i.GetScrollY and i.GetScrollY()or 0
   if m.jump and m.ready then
    local cur=Missions.current(ctx.state,m.group);local at=cur and layout.by_key[cur.key]
    if m.jump_id then at=layout.by_id[m.jump_id] or at end
    -- If 1-3 is current, show the parallel Promyvion branch before its
    -- arrival node; the current mission is the whole three-Light set.
    if not m.jump_id and cur and cur.key=='cop:128' then at=layout.by_id['cop:128:fork'] or at end
    if i.SetScrollY then i.SetScrollY(at and math.max(0,at.y-24)or 0)end
    if i.SetScrollX then i.SetScrollX(at and math.max(0,math.min(layout.w-w,at.cx-w/2)) or math.max(0,(layout.w-w)/2))end;m.jump=false;m.jump_id=nil
   end
   if m.top and m.ready then if i.SetScrollY then i.SetScrollY(0)end;m.top=false end
   local function visible(yy,hh)return yy+hh>=sy-30 and yy<=sy+h+30 end
   -- Level-band strips are not vertices or eligibility gates. The story
   -- spine passes through them without clipping the label.
   for _,t in ipairs(layout.tiers)do
    if visible(t.y,t.h)then
     d:AddRectFilled({x+8,y+t.y},{x+layout.w/2-13,y+t.y+t.h},rgba(P.core,1),5)
     local yy=y+t.y+7
     for l in t.title:gmatch('[^\n]+')do d:AddText({x+17,yy},rgba(P.gold),l);yy=yy+layout.f end
    end
   end
   -- Edges paint first, behind labeled orb vertices, and clip to canvas.
   for _,e in ipairs(layout.edges)do if visible(e.y1,e.y2-e.y1)then paint_edge(d,e,x,y)end end
   local memo={}
   for _,box in ipairs(layout.nodes)do
    if visible(box.y,box.h)then
     local st=node_status(ctx,box,memo)
     paint_node(i,d,box,st,m,x,y,layout.f)
     i.SetCursorPos({bx+box.x,by+box.y})
     if hit(i,'##mission_vertex_'..box.id,box.w,box.h)then m.key=box.id end
     local tip=box.v.name..'\n'..st.label..(box.v.detail and '\n'..box.v.detail or '')
     if box.v.source.branch and box.v.role~='mission'then tip=tip..'\n'..box.v.source.branch.mode end
     if box.v.reward then tip=tip..'\n'..box.v.reward[2]end
     if box.v.source.tier then tip=tip..'\n'..box.v.source.tier.note end
     if box.v.readiness then tip=tip..'\n'..box.v.readiness end
     Help.tip(i,tip..'\nSelect for walkthrough.')
    end
   end
   i.SetCursorPos({bx+layout.w,by+layout.h});i.Dummy({1,1});m.ready=true
  else
   text(i,P.soft,'Graph renderer unavailable in this client. Mission and branch details remain selectable.')
   local memo={}
   local tier
   for _,v in ipairs(m.graph.vertices)do
    if v.source.tier and tier~=v.source.tier.id then tier=v.source.tier.id;text(i,P.gold,v.source.tier.label)end
    local st=Model.vertex_progress(ctx,v,memo);local prefix=v.role=='mission'and '' or v.role=='gate'and '◇  'or '  • '
    if i.Selectable(prefix..v.name..(v.level_label and (' | '..v.level_label) or '')..' | '..st.label,m.key==v.id)then m.key=v.id end
   end
  end
 end
 i.EndChild();i.PopStyleColor()
end
local function sample_keys(ctx,m)
 local current=Missions.current(ctx.state,m.group)
 local ck=current and current.key
 local now=os.time()
 if ck~=m.sample_key or now~=m.sample_at then
  m.sample_at=now;m.sample_key=ck;m.keys=nil
  local ids=Model.key_ids(ck)
  if #ids>0 and ctx.mission_tree_key_snapshot then
   local held=ctx.mission_tree_key_snapshot(ids)
   if held then m.keys={key=ck,owned=held}end
  end
 end
end
-- Standalone or hosted inside the Progression Atlas tab. Only the actual
-- canvas is horizontally virtualized; selected details and action controls
-- are presented before that child. No nested cross-window navigation.
function M.draw_content(i,ctx,group)
 local m=getstate(ctx,group);if not m then return end
 local w=Menu.region(i,760,450)
 if not validgroup(group)then
  local entries={}
  for _,g in ipairs(Missions.data.campaigns)do if not g.unavailable then entries[#entries+1]={key=g.key,label=g.short,id='pq_tree_campaign_'..g.key,color=Nav.colors.blue,tip=g.name}end end
  local g=Nav.draw(i,entries,m.group,w,3)
  if g and g~=m.group then choose(m,g);m=getstate(ctx,g)end
 end
 local done,unknown,skipped=0,0,0
 for _,n in ipairs(m.campaign)do local s=Missions.status(ctx.state,n.mission.key);if s.completed then done=done+1 elseif s.unknown then unknown=unknown+1 elseif s.skipped then skipped=skipped+1 end end
 text(i,P.white,Missions.data.campaign_by_key[m.group].name..'  |  '..done..' / '..#m.campaign..' journal complete'..(skipped>0 and '  |  '..skipped..' optional skipped' or '')..(unknown>0 and '  |  '..unknown..' unknown' or ''))
 text(i,P.soft,'Level bands suggest party readiness, not entry minimums. *Era cap: check live restriction.')
 text(i,P.soft,'Green: confirmed • Blue: current • Gold diamonds: gates • Coral: fights • Dashed: alternative')
 if i.ProgressBar then i.ProgressBar(done/math.max(1,#m.campaign),{w,7},'')end
 if i.Button('Find current##mission_tree_current')then
  local cur=Missions.current(ctx.state,m.group);if cur then m.key=cur.key end
  m.jump=true;m.jump_id=nil;m.top=false
 end
 if w>=Menu.font(i)*24 then i.SameLine()end
 if i.Button('Start##mission_tree_start')then m.top=true;m.jump=false;m.jump_id=nil end
 if m.group=='toau' then
  local staging=m.graph.by_id['toau:1']
  local _,rows=Model.progress(ctx,staging.source)
  local unlocked=0;local unknown=0
  for _,r in ipairs(rows)do if r.done then unlocked=unlocked+1 elseif r.label=='REGISTRATION UNKNOWN'then unknown=unknown+1 end end
  if w>=Menu.font(i)*35 then i.SameLine()end
  if i.Button(('Staging points %d/5##pq_tree_staging'):format(unlocked))then
   m.key='toau:1:branch:1';m.jump=true;m.jump_id=m.key;m.top=false
  end
  if unknown>0 then Help.tip(i,unknown..' unread • open Whitegate Runic Portal menu to refresh all five.')end
 end
 sample_keys(ctx,m)
 -- Copy the tiny context rather than leaving this window's sampled KI data
 -- on the shared caller context when a sibling atlas view draws afterward.
 local view={};for k,v in pairs(ctx)do view[k]=v end;view.mission_tree_keys=m.keys
 local focus=m.key and m.graph.by_id[m.key]
 if not focus then
  local cur=Missions.current(ctx.state,m.group)
  focus=cur and m.graph.by_id[cur.key]
  -- Walkthrough for the active mission remains readily accessible even
  -- before the user selects an orb.
 end
 if focus then
  local r=Missions.data.by_key[focus.mission_key]
  local title=focus.role=='mission' and focus.name or focus.name..' | '..r.number..' '..r.name
  text(i,P.white,title)
  local st=Model.vertex_progress(view,focus);text(i,statecolor[st.state] or P.soft,st.label)
  if ctx.open_tracker_row and i.Button('Open walkthrough##mission_tree_details')then
   ctx.open_tracker_row({kind='mission',key=focus.mission_key});return true
  end
  if m.key then
   if w>=Menu.font(i)*26 then i.SameLine()end
   if i.Button('Clear selection##mission_tree_clear')then m.key=nil end
  end
  if focus.source.tier then text(i,P.gold,focus.source.tier.label);Help.tip(i,focus.source.tier.note)end
  if focus.level_label then text(i,P.gold,focus.level_label)end
  if focus.source.readiness then text(i,P.soft,focus.source.readiness)end
  if focus.detail then text(i,P.soft,focus.detail)end
  if focus.portal_id then
   local T=require('travel');local portal=T.by_id[focus.portal_id]
   local access=portal and T.access(ctx.config,ctx.state,portal)
   if access then
    text(i,P.soft,access.origin)
    if access.value==nil then
     text(i,P.soft,'Open the Whitegate Runic Portal menu once to read all registrations. No warp or Imperial Standing needed.')
    end
    local identity=T.live.owner
    if identity and ctx.state.owner==identity and ctx.state.bound_config==ctx.config and ctx.save then
     local p=T.ensure(ctx.config)
     if p.confirmed[focus.portal_id] or access.value~=true then
      local label=p.confirmed[focus.portal_id] and 'Clear my unlock note' or 'I verified this portal is unlocked'
      if i.Button(label..'##pq_tree_portal_note')then
       -- Recheck the current owner at click time, not just cached display.
       local live=ctx.garden_plan_context and ctx.garden_plan_context()
       if live and live.owner==identity then
        p.confirmed[focus.portal_id]=not p.confirmed[focus.portal_id] or nil;ctx.save()
       end
      end
     end
    end
   end
  end
  if focus.source.branch and focus.role~='mission'then text(i,P.gold,focus.source.branch.mode)end
  if focus.source.reward then text(i,P.gold,focus.source.reward[1]);Help.tip(i,focus.source.reward[2])end
  local history=require('story_fight_history_ui').preview(view,focus.mission_key)
  if #history>0 then text(i,P.soft,history[1]);Help.tip(i,table.concat(history,'\n')..'\nOpen walkthrough for fight history.')end
  require('story_fight_history_ui').draw(i,view,focus.mission_key)
 else
  text(i,P.soft,'Select any mission, branch or gate to open its walkthrough.')
 end
 local cw,ch=Menu.region(i,760,400)
 -- The parent may be short or narrow. Controls above retain their real
 -- width/height; only the graph occupies a bounded, scrollable child.
 canvas(i,view,m,cw,math.max(70,ch-3))
end
function M.draw(i,ctx)
 if not M.visible[1]then return end
 local m=M.state;if not m or m.config~=ctx.config or m.owner~=owner(ctx.config)then M.close();return end
 if i.SetNextWindowSize then i.SetNextWindowSize({870,570},4)end
 if i.SetNextWindowSizeConstraints then i.SetNextWindowSizeConstraints({360,300},{100000,100000})end
 if m.raise then if i.SetNextWindowFocus then i.SetNextWindowFocus()end;m.raise=false end
 local skin=Style.push(i)
 local opened=false
 if i.Begin('Mission Tree###pq_mission_tree',M.visible,24)then opened=M.draw_content(i,ctx)==true end
 i.End();Style.pop(i,skin)
 if opened then M.close()end
end
return M
