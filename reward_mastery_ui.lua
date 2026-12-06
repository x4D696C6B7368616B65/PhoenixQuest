local D=require('reward_mastery_data');local Theme=require('theme');local Fit=require('board_tile_ui').fit;local Tip=require('card_tooltip_ui')
local M={states=setmetatable({},{__mode='k'}),page_size=12,stats={tiles=0,filters=0,groups=0,group_filters=0}}
local function scalar(v)return type(v)=='number' and v or v.x or v[1]end
local function text(i,c,s)i.TextColored(c,s)end
local function wrap(i,c,s)i.PushStyleColor(0,c);i.TextWrapped(s);i.PopStyleColor()end
function M.state(c,owner)
 local s=M.states[c];if not s or s.owner~=owner then s={owner=owner,query={''},filter={0},source={0},page=1,activity_page=1,applied='',ids={},next_id=0};M.states[c]=s end;return s
end
function M.filtered(s,data,revision,now)
 if s.pending and now-s.pending>=.25 then s.applied=s.query[1]:lower();s.pending=nil end
 revision=s.source[1]==1 and data.dynamic_revision or revision
 local filter=s.applied..'|'..s.filter[1]..'|'..s.source[1];local key=revision..'|'..filter
 if key~=s.key then
  local out={};for _,r in ipairs(s.source[1]==1 and data.dynamic or data.fixed)do
   if (s.filter[1]==0 or s.filter[1]==1 and r.earned or s.filter[1]==2 and not r.earned) and (s.applied=='' or r.earned and r.search:find(s.applied,1,true))then out[#out+1]=r end
  end
  if s.filterkey~=filter then s.page=1 end
  s.rows=out;s.key=key;s.filterkey=filter;s.selected=nil;M.stats.filters=M.stats.filters+1
 end
 return s.rows
end
-- Build the grouped page index only when evidence or controls change. This is
-- separate from filtered(): the flat earned-only adapter remains compatible.
function M.grouped(s,data,revision,now)
 M.filtered(s,data,revision,now)
 if s.group_key~=s.key then
  local out={};local groups=s.source[1]==1 and data.dynamic_groups or data.groups
  if groups then
   for _,g in ipairs(groups)do
    local category=s.applied~='' and not g.anonymous and (g.name:lower():find(s.applied,1,true)
         or g.id=='activity:moneybags' and s.applied=='moneybags')
    for position,r in ipairs(g.rows)do
     local included=s.filter[1]==0 or s.filter[1]==1 and r.earned or s.filter[1]==2 and not r.earned
     if included and (s.applied=='' or category or r.earned and r.search:find(s.applied,1,true))then
      out[#out+1]={row=r,group=g,position=position}
     end
    end
   end
  else
   -- Existing callers may provide only the legacy flat projection.
   for position,r in ipairs(s.rows)do out[#out+1]={row=r,position=position}end
  end
  s.entries=out;s.group_key=s.key;M.stats.group_filters=M.stats.group_filters+1
 end
 return s.entries
end
-- Only count the current bounded page, not every reward on every frame.
function M.page_group_note(rows,first,last,start)
 local group=rows[start] and rows[start].group
 if not group then return nil end
 local finish=start
 while finish<last and rows[finish+1].group==group do finish=finish+1 end
 local before=start==first and first>1 and rows[first-1].group==group
 local after=finish==last and rows[last+1] and rows[last+1].group==group
 if not before and not after then return nil end
 return (finish-start+1)..' shown here'..(before and ' | More on Prev' or '')..(after and ' | More on Next' or '')
end
function M.identity(s,entry)
 local r,g=entry.row,entry.group
 -- Never put a locked source key, tier index or title in a widget label. Opaque
 -- IDs persist across filtering, page changes, progress changes and resizing.
 local key=r.earned and require('rank_unlocks').reward_id(r)
 key=key and 'earned:'..key or 'empty:'..(g and g.id or 'anonymous')..':'..(entry.position-(g and g.earned or 0))
 key=s.source[1]..':'..key
 if not s.ids[key]then s.next_id=s.next_id+1;s.ids[key]=s.next_id end
 return s.ids[key]
end
local function bar(i,fraction,width,height,label)
 if type(i.ProgressBar)=='function'then i.ProgressBar(fraction,{width,height},label or '')end
end
-- Measure the live font/style so compact controls stay usable with large fonts
-- and custom padding. Only presentation state changes here.
local function layout(i,font)
 local style
 if type(i.GetStyle)=='function'then local ok,v=pcall(i.GetStyle);if ok then style=v end end
 local function metric(key,fallback)
  local ok,v=pcall(function()return scalar(style[key])end)
  return ok and type(v)=='number' and v>=0 and v or fallback
 end
 local pad,gap=metric('FramePadding',14),metric('ItemSpacing',12)
 local function measure(label)
  local size=type(i.CalcTextSize)=='function' and scalar(i.CalcTextSize(label))
  return type(size)=='number' and size or #label*font*.6
 end
 local frame=type(i.GetFrameHeight)=='function' and i.GetFrameHeight()
 return measure,pad,gap,type(frame)=='number' and frame or font+12
end
local function pager(i,page,pages,id,w,font,count)
 if pages<=1 then if count then wrap(i,Theme.colors.muted,count..' slots')end;return 1 end
 local measure,pad,gap=layout(i,font)
 local previous,next_label='Prev','Next'
 local a,b=measure(previous)+pad*2,measure(next_label)+pad*2
 if a+b+gap>w then previous,next_label='<','>';a,b=measure(previous)+pad*2,measure(next_label)+pad*2 end
 a,b=math.min(a,w),math.min(b,w)
 if i.Button(previous..'###mastery_'..id..'_previous',{a,0})then page=math.max(1,page-1)end
 if a+b+gap<=w then i.SameLine(0,gap)end
 if i.Button(next_label..'###mastery_'..id..'_next',{b,0})then page=math.min(pages,page+1)end
 local summary=(count and count..' slots  |  ' or '')..page..' / '..pages
 local room=w-a-b-gap*2
 if a+b+gap<=w and room>=measure(page..' / '..pages)then
  i.SameLine(0,gap)
  if measure(summary)>room then summary=page..' / '..pages end
 end
 wrap(i,Theme.colors.muted,summary)
 return page
end
local function controls(i,s,w,font)
 local measure,pad,gap,frame=layout(i,font)
 local source=math.max(measure('Fixed rewards'),measure('Item synthesis'))+pad*2+frame
 local filter=math.max(measure('All rewards'),measure('Empty slots'))+pad*2+frame
 local paired=source+filter+gap<=w
 local source_width=paired and math.floor((w-gap)*source/(source+filter)) or w
 if i.SetNextItemWidth then i.SetNextItemWidth(math.max(1,source_width))end
 i.Combo('##mastery_source',s.source,'Fixed rewards\0Item synthesis\0\0')
 if paired then i.SameLine(0,gap)end
 if i.SetNextItemWidth then i.SetNextItemWidth(math.max(1,paired and w-source_width-gap or w))end
 i.Combo('##mastery_filter',s.filter,'All rewards\0Earned\0Empty slots\0\0')
 -- Keep the visible label on the input row. The search still indexes only
 -- discovered activity names and earned rewards; hidden metadata never enters it.
 text(i,Theme.colors.muted,'Search')
 local input_width=w-measure('Search')-gap
 if input_width>=frame*2 then i.SameLine(0,gap)else input_width=w end
 if i.SetNextItemWidth then i.SetNextItemWidth(math.max(1,input_width))end
 if i.InputText('##mastery_search',s.query,100)then s.pending=i.GetTime and i.GetTime() or os.clock()end
end
local function packed(c,a)return math.floor(c[1]*255)+math.floor(c[2]*255)*256+math.floor(c[3]*255)*65536+math.floor(a*255)*16777216 end
local function art(i,row,width,height,p,q,unread)
 if not i.GetWindowDrawList then return end
 local d=i.GetWindowDrawList();if not d or not d.AddLine then return end
 local x,y=type(p)=='number' and p or p.x or p[1],type(p)=='number' and q or p.y or p[2]
 local c=row.earned and row.color or Theme.colors.muted
 local w=math.min(width*.30,34);local cx=width/2;local top=10;local bottom=math.min(height*.46,50)
 local function line(ax,ay,bx,by,alpha,thickness)d:AddLine({x+ax,y+ay},{x+bx,y+by},packed(c,alpha),thickness)end
 local alpha=row.earned and 1 or .30
 if unread then local gold={1,.79,.4};for k,rad in ipairs{1,2,2.5,2,1}do local yy=y+7+k-3;d:AddLine({x+width-7-rad,yy},{x+width-7+rad,yy},packed(gold,1),1)end end
 -- Identical anonymous cup silhouette, with no tier, category or palette hint.
 line(cx-w/2,top,cx+w/2,top,alpha,3);line(cx-w/2,top,cx-w*.3,bottom-12,alpha,3)
 line(cx+w/2,top,cx+w*.3,bottom-12,alpha,3);line(cx-w*.3,bottom-12,cx+w*.3,bottom-12,alpha,3)
 line(cx,bottom-12,cx,bottom,alpha,3);line(cx-w*.35,bottom,cx+w*.35,bottom,alpha,3)
 if row.earned then
  line(4,4,width-4,4,1,1);line(4,4,4,height-4,1,1);line(width-4,4,width-4,height-4,1,1);line(4,height-4,width-4,height-4,1,1)
 end
end
function M.draw(i,ctx)
 local data,revision=D.get(ctx.config);local s=M.state(ctx.config,data.owner)
 local w=math.max(1,scalar(i.GetContentRegionAvail()));local font=i.GetTextLineHeight and i.GetTextLineHeight() or 16
 local summary=string.format('%d/%d unlocked · %.1f%%',data.earned,data.total,100*data.earned/math.max(1,data.total))
 local shown=Fit(i,summary,w);i.PushStyleColor(0,Theme.colors.text)
 if type(i.TextUnformatted)=='function'then i.TextUnformatted(shown)else i.TextWrapped(shown)end
 i.PopStyleColor();if shown~=summary then require('ui_help').tip(i,summary)end
 bar(i,data.earned/math.max(1,data.total),w,12)
 -- Optional overview is closed on first use, keeping reward tiles in view.
 -- Its renamed widget ID also drops the old default-open saved header state.
 if i.CollapsingHeader('Activity progress##mastery_overview')then
  local pages=math.max(1,math.ceil(#data.activities/4));s.activity_page=math.max(1,math.min(s.activity_page,pages))
  for n=(s.activity_page-1)*4+1,math.min(#data.activities,s.activity_page*4)do local a=data.activities[n]
   text(i,Theme.colors.text,Fit(i,a.name,w-(i.CalcTextSize and scalar(i.CalcTextSize('  '..a.earned..'/'..a.total)) or 70))..'  '..a.earned..'/'..a.total);bar(i,a.earned/a.total,w,8)
  end
  wrap(i,Theme.colors.muted,#data.activities..'/'..(#data.activities+data.undiscovered_activities)..' activities')
  if pages>1 then s.activity_page=pager(i,s.activity_page,pages,'activity',w,font)end
  -- A small, explicit divider prevents the source selector touching the last
  -- activity line without spending a large blank block of vertical space.
  if i.Dummy then i.Dummy({0,4})end
  if i.Separator then i.Separator()end
 end
 if i.Dummy then i.Dummy({0,4})end
 controls(i,s,w,font)
 if s.source[1]==1 then wrap(i,Theme.colors.muted,string.format('%d rewards from %d discovered items',data.dynamic_earned,data.discovered_items))end
 local rows=M.grouped(s,data,revision,i.GetTime and i.GetTime() or os.clock())
 local pages=math.max(1,math.ceil(#rows/M.page_size));s.page=math.max(1,math.min(s.page,pages))
 local previous=s.page;s.page=pager(i,s.page,pages,'page',w,font,#rows)
 if previous~=s.page then s.selected=nil end
 local columns=math.max(1,math.min(4,math.floor((w+6)/math.max(116,font*6))))
 local width=math.max(1,math.floor((w-(columns-1)*6)/columns));local height=math.max(105,font*4+16)
 M.stats.tiles=0;M.stats.groups=0
 local last_group,column=nil,0
 for n=1,math.min(M.page_size,#rows-(s.page-1)*M.page_size)do
  local entry=rows[(s.page-1)*M.page_size+n];local r,g=entry.row,entry.group
  if g~=last_group then
   if last_group and i.Spacing then i.Spacing()end
   local continuation=n==1 and s.page>1 and rows[(s.page-1)*M.page_size].group==g
   local name=(g.anonymous and 'Empty slots' or g.name)..(continuation and ' (continued)' or '')
   wrap(i,Theme.colors.text,name)
   local summary=g.anonymous and (data.undiscovered_activities..' activities | '..g.remaining..' empty slots')
    or (g.earned..'/'..g.total..' earned')
   local measure,_,gap=layout(i,font)
   local label_gap=math.max(gap,font*.8)
   if measure(name)+measure(summary)+label_gap<=w then i.SameLine(0,label_gap)end
   wrap(i,Theme.colors.muted,summary)
   local note=M.page_group_note(rows,(s.page-1)*M.page_size+1,math.min(#rows,s.page*M.page_size),(s.page-1)*M.page_size+n)
   if note then wrap(i,Theme.colors.muted,note)end
   last_group=g;column=0;M.stats.groups=M.stats.groups+1
  end
  if column%columns~=0 then i.SameLine(0,6)end
  local p,q=i.GetCursorScreenPos()
  local clicked=i.Button('\n\n\n'..(r.earned and Fit(i,r.name,width-12) or '')..'###mastery_slot_'..M.identity(s,entry),{width,height})
  column=column+1
  local hovered=i.IsItemHovered and i.IsItemHovered();local unlocks=require('rank_unlocks');local reward_id=unlocks.reward_id(r)
  -- The cached row already proves eligibility. Reading a dot must not call
  -- normalizing rank/life helpers or initialize a ledger merely by rendering.
  local progress=ctx.config.mog_rank;local ledger=type(progress)=='table' and progress.unlocks
  local unread=reward_id and type(ledger)=='table' and ledger.owner==data.owner and type(ledger.unread)=='table' and ledger.unread[reward_id]~=nil
  art(i,r,width,height,p,q,unread);M.stats.tiles=M.stats.tiles+1
  if unread and hovered and (type(i.IsItemVisible)~='function' or i.IsItemVisible()) and unlocks.viewed(ctx.config,reward_id)then ctx.save()end
  if clicked then s.selected=r.earned and r or nil end
  if r.earned and hovered and i.BeginTooltip then
   local tip=Tip.begin(i);i.TextWrapped(r.name);i.TextWrapped(r.category..' | Earned title + theme');require('reward_milestones').draw(i,r);Tip.finish(i,tip)
  end
 end
 if #rows==0 then wrap(i,Theme.colors.muted,'No rewards match this view.')end
 if s.selected then local r=s.selected
  wrap(i,r.color,r.name);wrap(i,Theme.colors.muted,r.category..' | Earned title + theme');require('reward_milestones').draw(i,r)
  -- Existing controls remain the only place that changes the selected title,
  -- color, combinations, or creator preview. The hall itself is read-only.
 end
end
return M
