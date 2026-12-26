-- Independent battle atlas: same navy canvas idiom as Job/Mission Tree.
local Model=require('battle_atlas')
local Graph=require('battle_atlas_graph')
local Icon=require('job_tree_icons')
local Party=require('battle_atlas_party')
local H=require('battle_atlas_history')
local Menu=require('task_menu_ui')
local Help=require('ui_help')
local Nav=require('colored_nav_ui')
local Style=require('atlas_style')
local M={visible={false}}
local P={bg={.027,.043,.074},paper={.075,.113,.181},floor={.057,.086,.139},white={.93,.96,1},soft={.67,.76,.84},
 green={.40,.86,.66},blue={.30,.74,1},gold={.98,.75,.38},muted={.50,.59,.69},purple={.76,.62,.99},rose={1,.55,.55}}
local colors={all=Nav.colors.ice,bcnm=Nav.colors.blue,ksnm=Nav.colors.violet,enm=Nav.colors.green,assault=Nav.colors.gold,nyzul=Nav.colors.rose}
local function rgba(c,a)return math.floor(c[1]*255)+math.floor(c[2]*255)*256+math.floor(c[3]*255)*65536+math.floor((a or 1)*255)*16777216 end
local text=Style.text
local function point(a,b)if type(a)=='number'then return a,b elseif a then return a.x or a[1],a.y or a[2]end end
local function rect(d,x,y,w,h,c,a,r)d:AddRectFilled({x,y},{x+w,y+h},rgba(c,a),r or 0)end
local function line(d,x,y,x2,y2,c,a,w)d:AddLine({x,y},{x2,y2},rgba(c,a),w or 1) end
local function wrap(i,s,w)return Menu.wrap(i,tostring(s or ''),w)end
local function printlines(d,x,y,s,c,f)
 for l in s:gmatch('[^\n]+')do d:AddText({x,y},rgba(c),l);y=y+f end;return y
end
local function val(v,default)return v~=nil and tostring(v) or default end
local function desc(r)
 local lv=val(r.level,'Level ?');if type(r.level)=='number'then lv=r.level==0 and 'Uncapped' or 'Lv '..r.level end
 local players=val(r.players,'Party ?');if type(r.players)=='number'then players='up to '..players end
 local cost=val(r.cost_text or r.cost,'Cost not confirmed')
 return lv..' | '..players..' | '..cost
end
local function color(r)
 if r.cleared then return P.green elseif r.manual_wins>0 then return P.gold end
 if r.availability and (tostring(r.availability):lower():find('lock',1,true) or tostring(r.availability):lower():find('post-75',1,true)) then return P.muted end
 return r.status and (r.status:find('Currently assigned',1,true) or r.status:find('Run in progress',1,true)) and P.blue or P.muted
end
-- Measured layout is shared by the actual draw-list and geometry tests.
M.layout=Graph.layout
local function width(i,s)
 local n=i.CalcTextSize and point(i.CalcTextSize(s))
 return type(n)=='number' and n or #s*Menu.font(i)*.6
end
local function center(i,d,cx,y,s,c,f)
 for l in s:gmatch('[^\n]+')do
  d:AddText({cx-width(i,l)/2,y},rgba(c),l);y=y+f
 end
 return y
end
local function dot(d,x,y,col,a,r)
 if d.AddCircleFilled then d:AddCircleFilled({x,y},r,rgba(col,a),16)
 else rect(d,x-r,y-r,r*2,r*2,col,a,r)end
end
local sigils={bcnm='fang',ksnm='crystal',enm='orbit',assault='ward',nyzul='star'}
local function orb(i,d,n,x,y,f)
 local r=n.row;local cx,cy=x+n.cx,y+n.cy
 local tint=colors[r.group] or P.blue;local col=color(r)
 local confirmed=r.cleared
 if confirmed or r.boss then dot(d,cx,cy,confirmed and P.green or P.gold,.14,n.r+6)end
 dot(d,cx,cy,col,confirmed and 1 or .72,n.r+1)
 dot(d,cx,cy,P.bg,1,n.r-.8)
 dot(d,cx,cy,tint,.32,n.r-3)
 dot(d,cx,cy,P.paper,1,n.r-5)
 Icon.draw(d,sigils[r.group] or 'blade',cx,cy,n.r*.60,rgba(tint,.98),1.55)
 if confirmed then
  local px,py=cx+n.r*.78,cy+n.r*.64
  dot(d,px,py,P.bg,1,7);dot(d,px,py,P.green,1,5.5)
  line(d,px-2.8,py,px-.6,py+2,P.bg,1,1.4)
  line(d,px-.6,py+2,px+3,py-2.2,P.bg,1,1.4)
 elseif r.manual_wins>0 then
  dot(d,cx+n.r*.78,cy+n.r*.64,P.gold,1,4)
 end
 local yy=cy+n.r+6
 yy=center(i,d,cx,yy,n.title,P.white,f)
 yy=center(i,d,cx,yy,n.meta,P.soft,f)
 yy=center(i,d,cx,yy,n.status,col,f)
 if n.preview~='' then yy=center(i,d,cx,yy,n.preview,P.gold,f)end
 if n.proofs~='' then center(i,d,cx,yy,n.proofs,P.green,f)end
end
local function owner(c)return c.mog_rank and c.mog_rank.owner end
function M.open(c,g)
 if g and not Model.labels[g] then return false end
 if not M.state or M.state.config~=c or M.state.owner~=owner(c)then M.state={config=c,owner=owner(c),group=g or 'all',query={''},filter='all'} end
 if g then M.state.group=g;M.state.dirty=true;M.state.selected=nil;M.state.reward_item=nil;M.state.reward_back=nil;M.state.reward_restore=nil;M.state.detail_reset=nil;M.state.reset_scroll=true;M.state.return_scroll=nil;M.state.restore_scroll=nil end
 M.state.raise=true;M.visible[1]=true;return true
end
-- Open exactly one known fight from a spell/item acquisition link. Replace
-- prior atlas search/filter, preserve ordinary tab navigation on return.
function M.open_reward(c,ctx,id,group)
 if type(id)~='string' or not Model.labels[group] or group=='all' then return false end
 local target
 for _,r in ipairs(Model.rows(ctx,group,'','all'))do if r.id==id then target=r;break end end
 if not target or not M.open(c,group)then return false end
 local m=M.state;m.query={target.name};m.filter='all';m.selected=id;m.dirty=true;m.reset_scroll=true;m.detail_reset=true;m.return_scroll=nil;m.restore_scroll=nil
 return true
end
function M.close()M.visible[1]=false;M.state=nil end
local function hit(i,id,w,h)
 if i.InvisibleButton then return i.InvisibleButton(id,{w,h}) end
 for _,v in ipairs({0,21,22,23})do i.PushStyleColor(v,{0,0,0,0})end
 local pressed=i.Button(id,{w,h});i.PopStyleColor(4);return pressed
end
local function select(m,id,scroll)
 -- Idempotent selection: a release and native click can never close focus
 -- accidentally. Rendering the next frame's body uses the selected row ID.
 m.selected=id;m.reward_item=nil;m.reward_back=nil;m.reward_restore=nil;m.detail_reset=true;m.return_scroll=scroll;m.restore_scroll=nil
end
local function canvas(i,m,w,h)
 local f=Menu.font(i);local effective=math.floor(math.max(80,w-32))
 if not m.layout or m.layout.w~=effective or m.font~=f then m.layout=M.layout(i,m.rows,effective);m.font=f;m.canvas_ready=false end
 local g=m.layout
 i.PushStyleColor(3,{P.bg[1],P.bg[2],P.bg[3],1})
 if i.BeginChild('Battle constellation##pq_battle_atlas',{w,h},1,0)then
  local d=i.GetWindowDrawList and i.GetWindowDrawList();local x,y,bx,by
  if i.GetCursorScreenPos then x,y=point(i.GetCursorScreenPos())end
  if i.GetCursorPos then bx,by=point(i.GetCursorPos())end
  local sy=i.GetScrollY and i.GetScrollY() or 0
  if m.reset_scroll and i.SetScrollY then i.SetScrollY(0);m.reset_scroll=false end
  -- Native ImGui clamps against last frame's content extent. Restore only
  -- after the returned graph has submitted its full virtual size once.
  if m.restore_scroll and m.canvas_ready and i.SetScrollY then i.SetScrollY(m.restore_scroll);m.restore_scroll=nil end
  if d and d.AddLine and d.AddRectFilled and d.AddText and x and y and bx and by and i.SetCursorPos and i.Dummy then
   local function visible(yy,hh)return yy+hh>=sy-24 and yy<=sy+h+24 end
   for _,e in ipairs(g.edges)do
    local low,hi=math.min(e.y1,e.y2),math.max(e.y1,e.y2)
    if visible(low,hi-low)then line(d,x+e.x1,y+e.y1,x+e.x2,y+e.y2,e.kind=='floor' and P.blue or P.soft,e.kind=='floor' and .72 or .32,e.kind=='floor' and 1.8 or 1)end
   end
   for _,s in ipairs(g.sections)do if visible(s.y,s.h)then
    local cy=y+s.y+s.h*.5
    rect(d,x+g.rail+9,y+s.y,g.w-g.rail-18,s.h,P.floor,1,5)
    dot(d,x+g.rail,cy,P.gold,.18,9);dot(d,x+g.rail,cy,P.gold,.94,4)
    printlines(d,x+g.rail+16,y+s.y+6,s.heading,P.gold,g.f)
    line(d,x+g.rail+9,y+s.y+s.h,x+g.w-9,y+s.y+s.h,P.gold,.28,1)
   end end
   for _,n in ipairs(g.nodes)do if visible(n.y,n.h)then
    orb(i,d,n,x,y,g.f)
    i.SetCursorPos({bx+n.x,by+n.y})
    if hit(i,'##pq_battle_graph_node:'..n.row.id,n.w,n.h)then select(m,n.row.id,sy)end
    Help.tip(i,n.row.name..'\n'..desc(n.row)..'\nSelect to open full details and drops.')
   end end
   i.SetCursorPos({bx+g.w-2,by+g.h});i.Dummy({1,1})
  else
   -- Native fallback uses the same exact levels and selection state, so
   -- even a client missing draw-list bindings retains every detail.
   local prior
   for _,n in ipairs(g.nodes)do
    if prior~=n.tier then prior=n.tier;text(i,P.gold,Model.band(n.row))end
    if i.Selectable(n.row.name..' | '..n.meta..' | '..n.status..'###pq_battle_fallback_'..n.row.id,false)then select(m,n.row.id,sy)end
   end
  end
  if #m.rows==0 then text(i,P.muted,'No matches. Change the search or filter.')end
  m.canvas_ready=true
 end;i.EndChild();i.PopStyleColor()
end
local function reward_rows(i,ctx,m,r,shop)
 local R=require('battle_atlas_rewards');local Items=require('item_effects_ui')
 if m.reward_cache_id~=r.id then m.reward_cache_id=r.id;m.reward_cache={}end
 local key=shop and 'shop' or 'drops'
 local rows=m.reward_cache[key]
 if not rows then rows=R.rows(r,shop);m.reward_cache[key]=rows end
 for _,a in ipairs(rows)do
  local label=a.label
  if #a.ids==0 then text(i,P.white,label)
  elseif #a.ids==1 then
   if Items.row(i,ctx,a.ids[1],label,a.key)then
    m.reward_item=a.ids[1];m.reward_label=label;m.reward_back=i.GetScrollY and i.GetScrollY() or 0;m.reward_reset=true
   end
  else
   text(i,P.white,label)
   for j,id in ipairs(a.ids)do
    local item=require('item_catalog').get(id)
    if Items.row(i,ctx,id,item and item.name or ('Item '..id),a.key..':'..j)then
     m.reward_item=id;m.reward_label=label;m.reward_back=i.GetScrollY and i.GetScrollY() or 0;m.reward_reset=true
    end
   end
  end
 end
end
local function result_details(i,ctx,m,r)
 text(i,P.gold,Model.band(r));text(i,P.soft,desc(r));text(i,P.gold,r.availability or 'Availability not confirmed')
 text(i,color(r),r.display_status..(r.manual_wins>0 and r.observed_wins>0 and (' | '..r.manual_wins..' self-reported') or ''))
 if r.detail and r.detail~='' then text(i,P.soft,r.detail)end
 if #r.drops==0 then text(i,P.muted,'No verified reward list for this activity.')end
 if #r.drops>0 then text(i,P.gold,(r.loot_complete and 'FULL SOURCE REWARD LIST (' or 'ALL LISTED POSSIBLE REWARDS (')..#r.drops..')');reward_rows(i,ctx,m,r,false)end
 if r.shop_rewards and #r.shop_rewards>0 then text(i,P.gold,'ASSAULT POINT SHOP (not drops)');reward_rows(i,ctx,m,r,true)end
 text(i,P.blue,'YOUR CLEAR HISTORY')
 if #r.runs==0 then text(i,P.muted,'No individual run records. A journal clear does not preserve the old party.')end
 local latest={};for _,run in ipairs(r.runs)do latest[#latest+1]=run end
 table.sort(latest,function(a,b)return (tonumber(a.finished or a.started or a.at) or 0)>(tonumber(b.finished or b.started or b.at) or 0)end)
 for k,run in ipairs(latest)do
  if k>50 then text(i,P.muted,'Older runs retained; showing most recent 50.');break end
  local timestamp=tonumber(run.finished or run.started or run.at)
  if timestamp and (timestamp<0 or timestamp>4102444800)then timestamp=nil end
  local manual=run.observed~=true and run.result_source~='victory exit' and run.result_source~='verified battlefield crate'
  local result=tostring(run.result or 'unknown'):upper()
  text(i,manual and P.gold or run.result=='win' and P.green or P.soft,result..(timestamp and (' | '..os.date('%Y-%m-%d %H:%M',timestamp)) or '')..(manual and ' | self-reported' or ' | '..val(run.result_source,'recorded result')))
  local label,roles=Party.summary(run)
  if not Model.supports_party_challenges(r.group) then
   local roster=run.roster_victory or run.roster_entry
   label=roster and (#roster.members..' observed party slot(s)'..(roster.complete and '' or ' / incomplete')) or 'Party not recorded'
  end
  text(i,P.soft,label)
  for _,role in ipairs(roles)do text(i,P.white,role)end
  if run.roster_entry and run.roster_victory and not Party.match(run)then
   text(i,P.muted,'Entry and finish differed or were incomplete; not proof of a fixed party composition.')
   for _,member in ipairs(run.roster_entry.members or {})do text(i,P.soft,'Entry: '..(member.name or '?')..': '..Party.job(member))end
  end
  if type(run.drops)=='table' and #run.drops>0 then
   for _,d in ipairs(run.drops)do if type(d)=='table' then text(i,P.soft,(ctx.item_name and ctx.item_name(d.item) or ('Item '..tostring(d.item)))..' x'..val(d.qty,'?')..' → '..val(d.recipient,'Unresolved'))else text(i,P.soft,d)end end
  end
  i.Separator()
 end
 text(i,P.muted,'Matched entry/clear rosters are local observations, not a server participant list. No roster is invented for older wins.')
 if not H.active(ctx.config) and ctx.battle_context and not (r.group=='nyzul' and not r.checkpoint) and not tostring(r.availability):find('Locked on Phoenix',1,true) then
  if i.Button('Start manual run note##atlas_manual_start')then
   if H.start(ctx.config,r,ctx.battle_context(),os.time())then ctx.save();m.dirty=true end
  end
  Help.tip(i,'For missed or unsupported receipts only. Start inside the activity and finish after it ends. Manual results remain self-reported.')
 end
end
local function refresh(ctx,m)
  local now=os.time()
  if m.dirty or not m.rows or now~=m.refreshed then
   m.rows=Model.rows(ctx,m.group,m.query[1],m.filter);m.refreshed=now;m.dirty=false
   m.by_id={};for _,r in ipairs(m.rows)do m.by_id[r.id]=r end
   local signatures={}
   for _,r in ipairs(m.rows)do signatures[#signatures+1]=table.concat({r.id,r.display_status or '',r.availability or '',tostring(r.objective_observed),tostring(r.matched_solo),tostring(r.matched_duo)},'|')end
   local signature=table.concat(signatures,'\n')
   if signature~=m.signature then m.signature=signature;m.layout=nil;m.canvas_ready=false
   elseif m.layout then local by={};for _,r in ipairs(m.rows)do by[r.id]=r end;for _,n in ipairs(m.layout.nodes)do n.row=by[n.row.id] or n.row end end
  end
end
local function manual_controls(i,ctx,m,now)
  local active=H.active(ctx.config)
  if active then
   text(i,P.gold,'Manual record in progress: '..active.name)
   for index,v in ipairs({{'win','Win'},{'loss','Loss'},{'unknown','Unknown'}})do
    if index>1 then i.SameLine()end
    if i.SmallButton(v[2]..'##atlas_manual_finish_'..v[1]) and ctx.battle_context and H.finish(ctx.config,v[1],ctx.battle_context(),now)then ctx.save();m.dirty=true end
   end
   i.SameLine();if i.SmallButton('Discard note##atlas_manual_discard')and ctx.battle_context and H.discard(ctx.config,ctx.battle_context())then ctx.save();m.dirty=true end
  end
end
function M.draw_content(i,ctx)
 local m=M.state
 if not m or m.config~=ctx.config or m.owner~=owner(ctx.config)then
  M.open(ctx.config);m=M.state
 end
  -- Details replace the chart body only on explicit selection. No empty
  -- inspector, no SameLine sizing conflict, no nested scrollable child.
  if m.selected then
   refresh(ctx,m)
   local focus=m.by_id[m.selected]
   if focus then
    if i.Button('Back to battle tree##atlas_clear') then
     m.selected=nil;m.reward_item=nil;m.reward_back=nil;m.reward_restore=nil;m.restore_scroll=m.return_scroll or 0;m.return_scroll=nil;m.canvas_ready=false
    else
     local cw,ch=Menu.region(i,820,450)
     -- The selected fight title is outside the scroll region: even a very
     -- small client always indicates the exact selected activity.
     if m.reward_item then
      if i.Button('Back to drops##atlas_reward_back')then
       m.reward_item=nil;m.reward_restore=m.reward_back or 0;m.reward_back=nil;m.reward_reset=nil;m.reward_restore_ready=false
      end
     end
     if cw>=520 then i.SameLine()end
     text(i,P.white,focus.name)
     cw,ch=Menu.region(i,820,450)
     i.PushStyleColor(3,{P.paper[1],P.paper[2],P.paper[3],1})
     if i.BeginChild('Selected fight##pq_battle_detail_'..focus.id,{cw,math.max(70,ch-3)},1,0)then
      if m.detail_reset and i.SetScrollY then i.SetScrollY(0);m.detail_reset=false end
      if m.reward_item then
       if m.reward_reset and i.SetScrollY then i.SetScrollY(0);m.reward_reset=false end
       text(i,P.gold,'REWARD DETAILS • '..(m.reward_label or ''))
       require('item_effects_ui').full(i,ctx,m.reward_item,m.reward_label)
      else
       if m.reward_restore and m.reward_restore_ready and i.SetScrollY then i.SetScrollY(m.reward_restore);m.reward_restore=nil end
       manual_controls(i,ctx,m,os.time())
       result_details(i,ctx,m,focus)
       m.reward_restore_ready=true
      end
     end
     i.EndChild();i.PopStyleColor()
     return
    end
   else m.selected=nil;m.detail_reset=nil end
  end
  local w=Menu.region(i,820,450)
  local nav={{key='all',label='Overview',id='atlas_all',color=colors.all}}
  for _,g in ipairs(Model.groups)do nav[#nav+1]={key=g,label=Model.labels[g],id='atlas_'..g,color=colors[g],tip=Model.descriptions[g]}end
  local nextgroup=Nav.draw(i,nav,m.group,w,3)
  if nextgroup and nextgroup~=m.group then m.group=nextgroup;m.selected=nil;m.dirty=true;m.reset_scroll=true;m.restore_scroll=nil end
  if m.group~='all' then text(i,P.soft,Model.descriptions[m.group])else text(i,P.soft,'Overview: offered Assaults and Nyzul 5-floor checkpoints. Tabs show every entry; search includes all.')end
  if m.group=='nyzul' then local v=require('battle_atlas_nyzul').summary(ctx);text(i,P.gold,v.status..' | '..v.availability)end
  Help.fit(i,'Search fights / drops');if i.InputText('Search fights / drops',m.query,160)then m.dirty=true;m.reset_scroll=true;m.restore_scroll=nil end
  local filters={
   {key='all',label='All',id='atlas_filter_all',color=colors.all},
   {key='cleared',label='Cleared',id='atlas_filter_clear',color=Nav.colors.green},
   {key='missing',label='No clear',id='atlas_filter_missing',color=Nav.colors.blue},
   {key='solo',label='Solo wins',id='atlas_filter_solo',color=Nav.colors.violet},
   {key='duo',label='Duo wins',id='atlas_filter_duo',color=Nav.colors.violet}
  }
  if m.group~='all' and not Model.supports_party_challenges(m.group) then
   filters[5]=nil;filters[4]=nil
   if m.filter=='solo' or m.filter=='duo' then m.filter='all';m.dirty=true;m.selected=nil;m.reset_scroll=true end
  end
  local f=Nav.draw(i,filters,m.filter,w,5)
  if f and f~=m.filter then m.filter=f;m.dirty=true;m.reset_scroll=true;m.selected=nil;m.restore_scroll=nil end
  refresh(ctx,m)
  manual_controls(i,ctx,m,os.time())
  text(i,P.soft,#m.rows..' activities | Green: confirmed / saved • Gold: manual • Select an orb for details.')
  local cw,ch=Menu.region(i,820,450)
  canvas(i,m,cw,math.max(70,ch-3))
end

function M.draw(i,ctx)
 if not M.visible[1]then return end
 local m=M.state;if not m or m.config~=ctx.config or m.owner~=owner(ctx.config)then M.close();return end
 if i.SetNextWindowSize then i.SetNextWindowSize({880,600},4)end
 if i.SetNextWindowSizeConstraints then i.SetNextWindowSizeConstraints({380,330},{100000,100000})end
 if m.raise then if i.SetNextWindowFocus then i.SetNextWindowFocus()end;m.raise=false end
 local skin=Style.push(i)
 if i.Begin('Battle Atlas###pq_battle_atlas',M.visible,0)then M.draw_content(i,ctx)end
 i.End();Style.pop(i,skin)
end
return M
