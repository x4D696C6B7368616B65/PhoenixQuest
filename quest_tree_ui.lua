-- Continuous scroll skill-tree forest. Only visible cards are rendered.
local Model=require('quest_tree')
local Help=require('ui_help')
local Menu=require('task_menu_ui')
local Nav=require('colored_nav_ui')
local Style=require('atlas_style')
local M={visible={false}}
local P={bg={.026,.043,.075},paper={.075,.113,.181},floor={.050,.078,.130},complete={.39,.86,.65},active={.26,.73,1},manual={.98,.74,.36},pending={.65,.71,.81},unknown={.49,.58,.69},gold={.98,.74,.36},white={.92,.96,.99},purple={.78,.64,.97}}
local function rgba(c,a)return math.floor(c[1]*255)+math.floor(c[2]*255)*256+math.floor(c[3]*255)*65536+math.floor((a or 1)*255)*16777216 end
local function text(i,c,s)local col=P[c] or P.white;i.PushStyleColor(0,{col[1],col[2],col[3],1});Help.literal(i,tostring(s),true);i.PopStyleColor()end
local function rect(d,x,y,w,h,c,a,r)d:AddRectFilled({x,y},{x+w,y+h},rgba(c,a),r or 0)end
local function line(d,x,y,x2,y2,c,a,w)d:AddLine({x,y},{x2,y2},rgba(c,a),w or 1)end
local function point(a,b)if type(a)=='number'then return a,b elseif a then return a.x or a[1],a.y or a[2]end end
local function ink(d,x,y,s,c,f)for l in s:gmatch('[^\n]+')do d:AddText({x,y},rgba(c),l);y=y+f end;return y end
local function owner(c)return c and c.mog_rank and c.mog_rank.owner end
local function new_state(c)return {config=c,owner=owner(c),query={''},mode='all',raise=true,dirty=true}end
function M.open(c)M.state=new_state(c);M.visible[1]=true;return true end
function M.close()M.visible[1]=false;M.state=nil end
-- Explicit deep-links reveal the complete forest, including prerequisites
-- and successors across regions. A stale filter must not hide the target.
function M.focus(c,key)
 if not Model.by_key[key]then return false end
 local m=M.state
 if not m or m.config~=c or m.owner~=owner(c)then M.open(c);m=M.state end
 m.focus=key;m.jump=key;m.query={''};m.mode='all';m.port=nil;m.chains=false
 m.dirty=true;m.layout=nil;m.reset_scroll=false;m.ready=false;m.raise=true
 M.visible[1]=true
 return true
end
local function select(m,n)if m.focus==n.key then m.focus=nil else m.focus=n.key end;m.layout=nil end
local function wrap(i,s,w)local a,b=Menu.wrap(i,tostring(s),w);return a,b end
-- Wrapped rows fit the viewport even when several prerequisite branches share a rank.
function M.layout(i,forest,w,focus,history)
 local f=Menu.font(i)+3;local width=math.max(190,math.floor(w))
 local cols=math.max(1,math.min(4,math.floor((width-30)/math.max(215,Menu.font(i)*16))))
 local gap=18;local cw=math.floor((width-30-gap*(cols-1))/cols)
 local ret={w=width,f=f,nodes={},by_key={},blocks={},h=0};local y=10
 for _,group in ipairs(forest)do
  local block={top=y,nodes={},edges={}};local by={}
  local linked=#group>1 and not group.isolated
  if linked then block.label='QUEST CHAIN · '..#group..' linked quests';y=y+f+7 end
  local row,depth={},nil
  local function flush()
   if #row==0 then return end
   local h=0;local x=(width-#row*cw-(#row-1)*gap)/2
   for _,v in ipairs(row)do v.x=x;v.y=y;h=math.max(h,v.h);x=x+cw+gap end
   for _,v in ipairs(row)do v.h=h;ret.nodes[#ret.nodes+1]=v;ret.by_key[v.node.key]=v;by[v.node.key]=v;block.nodes[#block.nodes+1]=v end
   y=y+h+(linked and 29 or 10);row={}
  end
  for _,entry in ipairs(group)do
   local n=entry.node
   if depth~=entry.depth or #row>=cols then flush();depth=entry.depth end
   local title,nt=wrap(i,n.name,cw-20);local level,nl=wrap(i,n.region..' · '..n.level,cw-20)
   local reward,nr=wrap(i,n.rewards[1] or 'Reward not mapped',cw-20)
   local hint,nh=wrap(i,#n.parents..' reviewed prereq · '..#n.children..' follow-up',cw-20)
   local v={node=n,w=cw,h=35+(nt+nl+nr+nh+2)*f,title=title,level=level,reward=reward,hint=hint}
   if focus==n.key then
    local details={n.place,n.availability}
    if #n.rewards>1 then details[#details+1]='Rewards: '..table.concat(n.rewards,' / ')end
    for _,r in ipairs(n.requirements)do details[#details+1]=r end
    if #n.requirements==0 then details[#details+1]='Additional requirements not mapped.' end
    for _,e in ipairs(n.parents)do details[#details+1]='Requires: '..Model.by_key[e.key].name end
    for _,v in ipairs(history or {})do details[#details+1]=v end
    local dt,nn=wrap(i,table.concat(details,'\n'),cw-20);v.detail=dt;v.h=v.h+nn*f+f+34
   end
   row[#row+1]=v
  end
  flush()
  for _,v in ipairs(block.nodes)do for _,e in ipairs(v.node.children)do
   if by[e.key]then block.edges[#block.edges+1]={a=v,b=by[e.key]}end
  end end
  block.bottom=y;ret.blocks[#ret.blocks+1]=block
  y=y+(linked and 13 or 0)
 end
 ret.h=y+10;return ret
end
local function jump(i,m,g)
 if not m.jump then return end
 local v=g.by_key[m.jump]
 if v and i.SetScrollY then i.SetScrollY(math.max(0,v.y-20))end
 if v then m.jump=nil end
end
local function canvas(i,ctx,m,w,h)
 local font=Menu.font(i);local view=math.floor(w-26)
 local history=m.focus and require('story_fight_history_ui').preview(ctx,m.focus)or{}
 local sig=table.concat(history,'\n')
 if not m.layout or m.font~=font or m.view~=view or m.history_sig~=sig then m.layout=M.layout(i,m.forest,view,m.focus,history);m.font=font;m.view=view;m.history_sig=sig end
 local g=m.layout
 i.PushStyleColor(3,{P.bg[1],P.bg[2],P.bg[3],1})
 if i.BeginChild('Quest progression##qt_forest',{w,h},1,0)then
  if m.reset_scroll and i.SetScrollY then i.SetScrollY(0);m.reset_scroll=false end
  if m.ready then jump(i,m,g)end
  local d=i.GetWindowDrawList and i.GetWindowDrawList();local x,y,bx,by
  if i.GetCursorScreenPos then x,y=point(i.GetCursorScreenPos())end
  if i.GetCursorPos then bx,by=point(i.GetCursorPos())end
  if d and d.AddLine and d.AddRectFilled and d.AddText and x and y and bx and by and i.SetCursorPos and i.Dummy then
   local sy=i.GetScrollY and i.GetScrollY() or 0
   local function visible(yy,hh)return yy+hh>=sy-32 and yy<=sy+h+32 end
   local l,r=1,#g.blocks
   while l<r do local mid=math.floor((l+r)/2);if g.blocks[mid].bottom<sy-32 then l=mid+1 else r=mid end end
   for j=l,#g.blocks do
    local block=g.blocks[j];if block.top>sy+h+32 then break end
    if block.label then ink(d,x+10,y+block.top,block.label,P.purple,g.f)end
    for _,e in ipairs(block.edges)do
     local a,b=e.a,e.b
     if visible(math.min(a.y,b.y),math.max(a.y+a.h,b.y+b.h)-math.min(a.y,b.y))then
      local ax,ay=x+a.x+a.w/2,y+a.y+a.h;local xx,yy=x+b.x+b.w/2,y+b.y
      if b.y<a.y+a.h+10 or b.y>a.y+a.h+44 then -- skip intervening rows through the left gutter
       local rail=x+4;line(d,ax,ay,ax,ay+8,P.purple,.8,2);line(d,ax,ay+8,rail,ay+8,P.purple,.8,2);line(d,rail,ay+8,rail,yy-8,P.purple,.8,2);line(d,rail,yy-8,xx,yy-8,P.purple,.8,2);line(d,xx,yy-8,xx,yy,P.purple,.8,2)
      else
       local mid=ay+12
       line(d,ax,ay,ax,mid,P.purple,.8,2);line(d,ax,mid,xx,mid,P.purple,.8,2);line(d,xx,mid,xx,yy,P.purple,.8,2)
      end
      line(d,xx-4,yy-7,xx,yy,P.purple,.9,2);line(d,xx+4,yy-7,xx,yy,P.purple,.9,2)
     end
    end
    for _,v in ipairs(block.nodes)do if visible(v.y,v.h)then
     local n=v.node;local label,c=Model.status(ctx.config,ctx.state,n);local col=P[c]or P.unknown
     local xx,yy=x+v.x,y+v.y
     rect(d,xx-1,yy-1,v.w+2,v.h+2,col,m.focus==n.key and 1 or .38,9);rect(d,xx,yy,v.w,v.h,P.paper,1,8);rect(d,xx,yy,4,v.h,col,1,2)
     local ox,oy=xx+v.w*.5,yy+11
     if d.AddCircleFilled then
      d:AddCircleFilled({ox,oy},10,rgba(col,.20),16);d:AddCircleFilled({ox,oy},6,rgba(col,.92),16);d:AddCircleFilled({ox,oy},3,rgba(P.bg,.96),16)
     else rect(d,ox-5,oy-5,10,10,col,.9,5)end
     local off=ink(d,xx+10,yy+23,v.title,P.white,g.f)
     off=ink(d,xx+10,off,v.level,P.gold,g.f)
     local status=wrap(i,label,v.w-20);off=ink(d,xx+10,off,status,col,g.f)
     off=ink(d,xx+10,off,v.hint,P.pending,g.f);off=ink(d,xx+10,off,v.reward,P.gold,g.f)
     local cut=v.detail and off-yy+3 or v.h
     i.SetCursorPos({bx+v.x,by+v.y});local click
     if i.InvisibleButton then click=i.InvisibleButton('##qt_node_'..n.key,{v.w,cut})else click=i.Button('##qt_node_'..n.key,{v.w,cut})end
     if click then select(m,n)end
     if v.detail then
      off=ink(d,xx+10,off+4,v.detail,P.white,g.f)
      i.SetCursorPos({bx+v.x+8,by+v.y+v.h-32})
      if i.Button('Open walkthrough##qt_walk_'..n.key,{v.w-16,25}) and ctx.open_tracker_row then ctx.open_tracker_row({kind='quest',key=n.key})end
     end
    end end
   end
   i.SetCursorPos({bx+g.w-1,by+g.h});i.Dummy({1,1});m.ready=true
  else
   -- Compatibility fallback remains one continuous scroll, not pages.
   for _,v in ipairs(g.nodes)do
    local n=v.node;local label,c=Model.status(ctx.config,ctx.state,n)
    if i.Button(n.name..'##qt_node_'..n.key)then select(m,n)end
    if m.jump==n.key and i.SetScrollHereY then i.SetScrollHereY(0);m.jump=nil end;text(i,c,label..' | '..n.level);text(i,'gold',n.rewards[1]or'Reward unknown')
    if v.detail then text(i,'white',v.detail);if i.Button('Open walkthrough##qt_walk_'..n.key)and ctx.open_tracker_row then ctx.open_tracker_row({kind='quest',key=n.key})end end
   end
  end
 end;i.EndChild();i.PopStyleColor()
end
-- Compare small immutable journal sections only. A catalog status filter updates
-- as soon as a completed section is replaced; no rebuilding when unchanged.
local function journal_changed(m,s)
 local sig={s and s.owner or false,s and s.bound_config or false}
 for _,group in ipairs(Model.groups)do
  local p=group.port;sig[#sig+1]=s and s.completed and s.completed[p]or false;sig[#sig+1]=s and s.saved and s.saved[p]or false
 end
 local old=m.journal;m.journal=sig
 if not old then return true end
 for k,v in ipairs(sig)do if old[k]~=v then return true end end
 return false
end
function M.draw_content(i,ctx)
 local m=M.state
 if not m or m.config~=ctx.config or m.owner~=owner(ctx.config)then M.state=new_state(ctx.config);m=M.state end
 text(i,'white','Quest progression | '..#Model.nodes..' journal catalog quests')
 text(i,'unknown','Green: journal complete · Blue: active · Gold: manual / rewards · Arrows: reviewed prerequisites')
 local w=Menu.region(i,760,440)
 -- A compact region picker preserves vertical space on Steam Deck.
 local names={'All regions'};local selected=0
 for index,g in ipairs(Model.groups)do names[#names+1]=g.name;if m.port==g.port then selected=index end end
 if i.Combo then
  local sel={selected}
  if i.SetNextItemWidth then i.SetNextItemWidth(math.min(w,math.max(180,Menu.font(i)*17)))end
  if i.Combo('##qt_region',sel,table.concat(names,'\0')..'\0\0')then
   m.port=Model.groups[sel[1]] and Model.groups[sel[1]].port or nil;m.dirty=true;m.reset_scroll=true
  end
 else
  local nav={{key='all',label='All regions',id='qt_all',color=Nav.colors.ice}}
  for _,g in ipairs(Model.groups)do nav[#nav+1]={key=tostring(g.port),label=g.name,id='qt_port_'..g.port,color=Nav.colors.blue}end
  local port=Nav.draw(i,nav,m.port and tostring(m.port)or'all',w,4)
  if port then m.port=tonumber(port);m.dirty=true;m.reset_scroll=true end
 end
 local modes={{key='all',label='All',id='qt_mode_all',color=Nav.colors.ice},
 {key='completed',label='Completed',id='qt_mode_completed',color=Nav.colors.green},
 {key='pending',label='Not completed',id='qt_mode_pending',color=Nav.colors.blue},
 {key='unknown',label='Unknown',id='qt_mode_unknown',color=Nav.colors.violet}}
 local mode=Nav.draw(i,modes,m.mode,w,4)
 if mode and mode~=m.mode then m.mode=mode;m.dirty=true;m.reset_scroll=true end
 if i.InputText('Search name / reward / area##qt_search',m.query,128)then m.dirty=true;m.reset_scroll=true end
 if i.Button((m.chains and 'Show all quests' or 'Show only linked quests')..'##qt_chain')then m.chains=not m.chains;m.dirty=true;m.reset_scroll=true end
 local changed=journal_changed(m,ctx.state)
 if m.mode~='all' and changed then m.dirty=true end
 if m.dirty or not m.forest then
  m.rows=Model.filter(m.port,m.query[1],m.chains,ctx.config,ctx.state,m.mode)
  m.forest=Model.forest(m.rows);m.layout=nil;m.dirty=false
 end
 text(i,'white',#m.rows..' quests | Scroll the entire tree. Click a card for its requirements.')
 Help.tip(i,'Missing links do not imply no requirements. Unknown journal state is separate from incomplete.')
 local cw,ch=Menu.region(i,760,400);canvas(i,ctx,m,cw,math.max(65,ch))
end
function M.draw(i,ctx)
 if not M.visible[1]then return end
 if i.SetNextWindowSize then i.SetNextWindowSize({870,610},4)end
 if i.SetNextWindowSizeConstraints then i.SetNextWindowSizeConstraints({390,340},{100000,100000})end
 if M.state and M.state.raise and i.SetNextWindowFocus then i.SetNextWindowFocus();M.state.raise=false end
 local skin=Style.push(i)
 if i.Begin('Quest Tree###pq_quest_tree',M.visible,24)then M.draw_content(i,ctx)end;i.End();Style.pop(i,skin)
 if not M.visible[1]then M.state=nil end
end
return M
