local D=require('trophy_wall_data');local Theme=require('theme');local Fit=require('board_tile_ui').fit;local Tip=require('card_tooltip_ui')
local M={states=setmetatable({},{__mode='k'}),page_size=12,stats={tiles=0,lines=0,filters=0}}
local function text(i,c,s)
 if i.PushStyleColor and i.PopStyleColor then i.PushStyleColor(0,c);i.TextWrapped(s);i.PopStyleColor()else i.TextColored(c,s)end
end
local function x(v)return type(v)=='number' and v or type(v)=='table' and (v.x or v[1])end
local function available(i)return math.max(1,x(i.GetContentRegionAvail()) or 1)end
local function metric(i,key,fallback)
 if i.GetStyle then local ok,value=pcall(function()return x(i.GetStyle()[key])end);if ok and type(value)=='number'then return value end end
 return fallback
end
local function measure(i,s)return i.CalcTextSize and x(i.CalcTextSize(s)) or #s*8 end
-- Preserve the compact toolbar, wrapping controls only when they no longer fit.
local function controls(i)
 local limit=available(i);local used=0;local pad=metric(i,'FramePadding',7)
 return function(label,id)
  local shown=Fit(i,label,math.max(0,limit-2*pad));local size=measure(i,shown)+2*pad
  if used>0 and used+6+size<=limit then i.SameLine(0,6);used=used+6 else used=0 end
  local clicked=i.SmallButton(shown..id);used=used+size
  if shown~=label and i.IsItemHovered and i.IsItemHovered() and i.BeginTooltip then local tip=Tip.begin(i);i.TextWrapped(label);Tip.finish(i,tip)end
  return clicked
 end
end
function M.state(c,room,scope)
 local states=M.states[c];if not states then states={};M.states[c]=states end
 scope=D.scope(scope)
 local key=scope~='general' and scope..':'..room or room
 if not states[key]then states[key]={mode='wall',query={''},filter={0},page=1,applied='',category='All treasures'}end
 return states[key]
end
function M.filtered(s,rows,version,now)
 if s.pending and now-s.pending>=.25 then s.applied=s.query[1]:lower();s.pending=nil end
 local filterkey=s.applied..'|'..s.filter[1]..'|'..tostring(s.category);local key=version..'|'..filterkey
 if s.key~=key then
  local out={};for _,r in ipairs(rows)do
   if (s.filter[1]==0 or s.filter[1]==1 and r.earned or s.filter[1]==2 and r.known and not r.earned) and (not s.category or s.category=='All treasures' or r.category==s.category) and r.search:find(s.applied,1,true)then out[#out+1]=r end
  end
  s.rows=out;s.key=key;if s.filterkey~=filterkey then s.page=1 end;s.filterkey=filterkey;s.selected=nil;M.stats.filters=M.stats.filters+1
 end
 return s.rows
end
local function status(r)return r.marker and 'RECORDED LOSS' or r.earned and 'EARNED / COLLECTED' or 'LOCKED' end
local function rgba(c,a)return math.floor(c[1]*255)+math.floor(c[2]*255)*256+math.floor(c[3]*255)*65536+math.floor((a or 1)*255)*16777216 end
local function art(i,row,width,height,p,q)
 if not i.GetWindowDrawList then return end
 local x,y=type(p)=='number' and p or p.x or p[1],type(p)=='number' and q or p.y or p[2]
 local d=i.GetWindowDrawList();if not d or not d.AddLine then return end
 local color=row and (row.earned or row.marker) and (row.color or Theme.colors.accent) or Theme.colors.muted
 if width<8 or height<8 then return end
 local function line(ax,ay,bx,by,a,w)
  w=math.min(w or 1,width-2,height-2);local half=w/2
  local function bound(v,limit)return math.max(half,math.min(limit-half,v))end
  d:AddLine({x+bound(ax,width),y+bound(ay,height)},{x+bound(bx,width),y+bound(by,height)},rgba(color,a),w);M.stats.lines=M.stats.lines+1
 end
 -- Recessed wall frame, with empty spaces intentionally not counted as trophies.
 local earned=row and row.earned;local frame_alpha=earned and 1 or .35;local frame_width=earned and 2 or 1
 line(3,3,width-3,3,frame_alpha,frame_width);line(3,3,3,height-3,frame_alpha,frame_width);line(width-3,3,width-3,height-3,frame_alpha,frame_width);line(3,height-3,width-3,height-3,frame_alpha,frame_width)
 if earned then line(width-22,14,width-17,19,1,2);line(width-17,19,width-8,9,1,2)end
 if not row then return end
 local cx=width/2;local alpha=row.earned and 1 or .24;local thick=row.earned and 2 or 5
 if row.marker then
  -- A confirmed loss gets a named empty mount, never an earned trophy icon.
  line(cx-17,14,cx-8,14,.85,2);line(cx-17,14,cx-17,23,.85,2);line(cx+8,14,cx+17,14,.85,2);line(cx+17,14,cx+17,23,.85,2)
  line(cx-17,40,cx-17,49,.85,2);line(cx-17,49,cx-8,49,.85,2);line(cx+17,40,cx+17,49,.85,2);line(cx+8,49,cx+17,49,.85,2)
 elseif row.room=='players' or row.room=='groups'then
  line(cx-15,12,cx+15,12,alpha,thick);line(cx-15,12,cx-15,48,alpha,thick);line(cx+15,12,cx+15,48,alpha,thick);line(cx-15,48,cx+15,48,alpha,thick)
  if row.earned then line(cx-8,23,cx+8,23,alpha,2);line(cx-8,33,cx+8,33,alpha,2)end
 elseif row.room=='blue'then
  line(cx,10,cx+17,30,alpha,thick);line(cx+17,30,cx,50,alpha,thick);line(cx,50,cx-17,30,alpha,thick);line(cx-17,30,cx,10,alpha,thick)
 elseif row.room=='craft'then
  line(cx-14,15,cx+13,15,alpha,7);line(cx+13,15,cx+13,25,alpha,6);line(cx,18,cx-7,48,alpha,5)
 elseif row.room=='chocobos'then
  -- A simple feather drawn with primitives; no guessed item/texture asset IDs.
  line(cx-11,42,cx+11,17,alpha,2);line(cx+11,17,cx+14,28,alpha,2);line(cx+14,28,cx+4,42,alpha,2)
  line(cx+4,42,cx-11,42,alpha,2);line(cx-11,42,cx-10,29,alpha,2);line(cx-10,29,cx+11,17,alpha,2)
 else
  line(cx-17,14,cx+17,14,alpha,thick);line(cx-17,14,cx-10,34,alpha,thick);line(cx+17,14,cx+10,34,alpha,thick)
  line(cx-10,34,cx+10,34,alpha,thick);line(cx,34,cx,47,alpha,thick);line(cx-11,49,cx+11,49,alpha,thick)
 end
end
-- Read-only one-slot projection. No catalog lookup, selection, or navigation.
function M.preview_slot(i,row,key)
 local w=math.min(220,available(i));local h=math.max(105,(i.GetTextLineHeight and i.GetTextLineHeight() or 16)*4+12)
 local p,q=i.GetCursorScreenPos();i.Button((row and ('\n\n\n'..Fit(i,row.name,w-12)) or '')..'##preview_slot:'..key,{w,h});art(i,row,w,h,p,q)
 if row then text(i,Theme.colors.muted,status(row)) end
end
function M.draw(i,ctx,room)
 local scope=ctx.trophy_wall_scope
 if not D.allowed(room,scope)then return end
 local s=M.state(ctx.config,room,scope);local rows,version=D.get(ctx.config,room,scope)
 local now=i.GetTime and i.GetTime() or os.clock()
 text(i,Theme.colors.accent,(room=='all' and D.scope(scope)=='cards' and 'All card trophies' or D.labels[room]):upper()..' | TROPHY WALL')
 local search_label='Search';local search_width=available(i)-measure(i,search_label)-metric(i,'ItemInnerSpacing',4)
 if search_width<40 then search_label='';search_width=available(i)end
 if i.SetNextItemWidth then i.SetNextItemWidth(math.max(1,search_width))end
 if i.InputText(search_label..'##wall:'..room,s.query,100)then s.pending=now end
 local filter=controls(i)
 for n,label in ipairs({'All','Collected','Missing'})do
  if filter((s.filter[1]==n-1 and '['..label..']' or label),'##wall_filter:'..room..':'..n)then s.filter[1]=n-1 end
 end
 if room=='treasures'then
  local category=controls(i)
  for _,label in ipairs(require('trophies').categories)do
   if category(s.category==label and '['..label..']' or label,'##wall_category:'..label)then s.category=label end
  end
 end
 local visible=M.filtered(s,rows,version,now);local pages=math.max(1,math.ceil(#visible/M.page_size));s.page=math.max(1,math.min(s.page,pages))
 local pager=controls(i)
 if pager('Previous','##wall:'..room)then s.page=math.max(1,s.page-1)end
 if pager('Next','##wall:'..room)then s.page=math.min(pages,s.page+1)end
 text(i,Theme.colors.muted,#visible..' entries | Page '..s.page..' / '..pages..(s.pending and ' | Searching...' or ''))
 local w=available(i);local font=i.GetTextLineHeight and i.GetTextLineHeight() or 16
 -- Keep readable tile widths before adding columns. Below one tile, fit the
 -- label and retain its full tooltip rather than forcing a wider outer window.
 local minimum=math.max(110,math.min(220,font*110/16))
 local columns=math.max(1,math.min(4,math.floor((w+6)/(minimum+6))))
 local width=math.max(1,math.min(w,math.floor((w-(columns-1)*6)/columns)))
 local height=math.max(105,font*4+12);local label_width=math.max(0,width-2*metric(i,'FramePadding',6))
 M.stats.tiles=0;M.stats.lines=0
 for n=1,M.page_size do
  if (n-1)%columns~=0 then i.SameLine(0,6)end
  local r=visible[(s.page-1)*M.page_size+n]
  -- Draw only the current page. No textures or hidden-page widgets are allocated.
  local inspectable=r and not r.hidden_reward and (r.earned or r.known or r.marker)
  local label=inspectable and label_width>=measure(i,'...') and Fit(i,r.name,label_width) or ''
  local p,q=i.GetCursorScreenPos();local clicked=i.Button((r and ('\n\n\n'..label) or '')..'##wall:'..room..':'..n,{width,height})
  local hovered=i.IsItemHovered and i.IsItemHovered()
  -- Draw from the button's captured origin without extending layout boundaries.
  art(i,r,width,height,p,q)
  M.stats.tiles=M.stats.tiles+1
  if clicked then s.selected=inspectable and r or nil end
  if inspectable and hovered and i.BeginTooltip then local tip=Tip.begin(i);i.TextWrapped(r.name..' | '..status(r));i.TextWrapped(r.detail);require('reward_milestones').draw(i,r);Tip.finish(i,tip)end
 end
 if s.selected and (s.selected.hidden_reward or not(s.selected.earned or s.selected.known or s.selected.marker))then s.selected=nil end
 if s.selected then
  local r=s.selected;text(i,r.color or Theme.colors.accent,r.name);i.TextWrapped(r.detail);require('reward_milestones').draw(i,r)
  text(i,Theme.colors.muted,status(r)..' | '..D.labels[r.room])
  if r.room=='treasures' and r.ref then
   local rank=ctx.config.mog_rank or {};local records=rank.trophies and rank.trophies.items or {}
   for _,v in ipairs(r.ref.items)do local owned=records[tostring(v.id)]
    i.TextWrapped(v.data.name..' | '..v.data.variant..' | '..(owned and 'COLLECTED' or 'Not recorded'))
    if owned and type(owned.first)=='number'then text(i,Theme.colors.muted,'First recorded '..os.date('%Y-%m-%d',owned.first))end
   end
  elseif room=='craft' and r.earned and r.ref then
   local cosmetic=controls(i)
   if cosmetic('Use title','##wall_title:'..r.id)then require('activity_ranks').set_title_rank(ctx.config,r.ref.key,r.ref.rank);ctx.save()end
   if cosmetic('Use palette','##wall_palette:'..r.id)then require('activity_ranks').set_theme(ctx.config,r.ref.key,r.ref.rank);ctx.save()end
  end

  local details=controls(i)
  if room~='all' and room~='chocobos' and details('Open details & controls','##wall:'..room)then
   s.mode='details'
   if room=='treasures'then require('trophy_ui').search={r.name}
   elseif room=='blue'then local b=require('blue_collection_ui');b.config=ctx.config;b.search={r.name};b.view={0};b.range={0};b.page=1
   elseif room=='craft'then require('craft_history_ui').search={r.name}end
  end
 end
 if room=='treasures'then
  local help=controls(i);if help('Help','##wall:treasures')then s.help=not s.help end
  if s.help then i.TextWrapped('Your own bags confirm collection, including items owned before installation. Records stay after selling, dropping or trading. Family upgrades only pay the difference; reacquiring never repeats XP. First recorded means when the addon observed ownership. An observed NM drop bonus is separate and is not required to collect the item.')end
 end
 if room=='all'then
  local help=controls(i);if help('Help','##wall:all')then s.help=not s.help end
  if s.help then i.TextWrapped('Read-only overview. Open the original room for claims, titles or collection controls.')end
 end
end
function M.gate(i,ctx,room,selected)
 local scope=ctx.trophy_wall_scope;local cards=D.scope(scope)=='cards'
 if not D.allowed(room,scope)then return true end
 local s=M.state(ctx.config,room,scope)
 -- Drop a stale cross-room mode left by an older shared-wall selector.
 if (s.mode=='chocobos' and not D.allowed('chocobos',scope)) or (s.mode=='all' and not D.allowed('all',scope))then s.mode='wall'end
 local navigation=controls(i)
 local function nav(label)return navigation(label,'##wall_mode:'..room)end
 if nav('Trophy wall')then s.mode='wall';selected=nil end
 if room~='chocobos' and nav('Details & controls')then s.mode='details'end
 if D.allowed('all',scope) and nav(cards and 'All card trophies' or 'All trophies')then s.mode='all';selected=nil end
 if selected then return false end
 if s.mode=='details'then return false end
 M.draw(i,ctx,s.mode=='all' and 'all' or s.mode=='chocobos' and 'chocobos' or room);return true
end
return M
