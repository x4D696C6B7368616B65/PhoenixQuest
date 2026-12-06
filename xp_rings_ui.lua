-- Passive charge display and recharge reminders. Preserve legacy service notes.
local X=require('xp_rings');local Theme=require('theme');local Planner=require('planner');local Help=require('ui_help');local Fit=require('board_tile_ui').fit
local M={views=setmetatable({},{__mode='k'})}
local function text(i,c,s)i.PushStyleColor(0,c);i.TextWrapped(s);i.PopStyleColor()end
local function width(i)local v=i.GetContentRegionAvail();return type(v)=='number'and v or v.x or v[1]end
local function button(i,label,id)
 local w=math.max(1,width(i));local style=i.GetStyle and i.GetStyle();local p=style and style.FramePadding;local pad=type(p)=='number'and p or p and(p.x or p[1])or 8
 local short=Fit(i,label,math.max(1,w-2*pad));local clicked=i.Button(short..'###'..id,{w,0});if short~=label then Help.tip(i,label)end;return clicked
end
function M.draw(i,ctx)
 Theme.select(ctx.config);local C=Theme.colors;local p=X.ensure(ctx.config);local now=os.time();local owner=ctx.config.mog_rank and ctx.config.mog_rank.owner
 local v=M.views[ctx.config];if not v or v.owner~=owner then v={owner=owner,pane={0}};M.views[ctx.config]=v end
 text(i,C.accent,'XP BANDS')
 if i.SetNextItemWidth then i.SetNextItemWidth(math.max(1,width(i)))end
 i.Combo('##xp_band_view',v.pane,'Bands\0Recharge guards\0Settings\0\0')
 local week=X.week(ctx.config,now)
 if week.used then
  text(i,C.amber,'Service recorded | reset estimate '..Planner.countdown(week.remaining))
  Help.tip(i,'Existing manual note only. Reset uses Daily / weekly settings; server allowance is not verified.')
 end
 if v.pane[1]==2 then
  if i.Checkbox('##xp_nearby',p.enabled)then ctx.save()end;i.SameLine();i.TextWrapped('Nearby recharge reminders')
  Help.tip(i,'Only mapped guards who serve your current nation. The reminder requires exactly one confirmed charge on this character.')
  i.TextWrapped('Guard distance (yalms)');if i.SetNextItemWidth then i.SetNextItemWidth(math.max(1,width(i)))end
  if i.SliderInt('##xp_radius',p.radius,10,100)then ctx.save()end
  text(i,C.muted,'Reminds only at one charge left.')
  if p.last_service and button(i,'Clear weekly service note','xp_clear_service')then p.last_service=nil;ctx.save()end
  return
 end
 if v.pane[1]==1 then
  text(i,C.muted,'Mapped recharge locations')
  Help.tip(i,'Cities, foreign consulates and Jeuno. Outpost/border and Sanction guards are not mapped for proximity reminders. Non-rechargeable rings are excluded.')
  for _,g in ipairs(X.data.guards)do if X.live.nation==nil or g.nation==3 or g.nation==X.live.nation then
   text(i,C.text,g.name);text(i,C.muted,(require('travel_routes_data').zone_names[g.zone]or tostring(g.zone))..' ('..g.grid..')')
  end end
  return
 end
 local rows=X.statuses(ctx.counts);local selected
 for _,s in ipairs(rows)do if s.ring.id==v.selected then selected=s end end
 if not selected then selected=rows[1];v.selected=selected and selected.ring.id end
 for _,s in ipairs(rows)do
  local w=math.max(1,width(i));local label=Fit(i,s.ring.name,w)
  if i.Selectable(label..'###xp_band_'..s.ring.id,v.selected==s.ring.id)then v.selected=s.ring.id;selected=s end
  Help.tip(i,s.ring.name)
  local detail=s.charges~=nil and(s.charges..'/'..s.ring.max..' charges'..(s.full and' | Full'or' | '..s.cost..' CP refill'))or'Charges unknown'
  i.TextColored(s.full and C.green or C.amber,Fit(i,detail,w));Help.tip(i,detail..'\nCharges are observed item data; no empty/full state is inferred when unreadable.')
 end
 if selected then
  local s=selected;i.Separator();text(i,C.accent,s.ring.name)
  if s.location~=''then text(i,C.muted,s.location)end
  if s.charges==nil then text(i,C.amber,'Inspect charges in game')end
  if s.copies>1 then text(i,C.amber,'Multiple copies: check the copy you trade');Help.tip(i,'The lowest readable charge count is shown; another copy may have different charges.')end
  if not s.full then
   text(i,C.text,s.main and'Trade this band to an eligible Conquest guard.'or'Move the band to Inventory, then trade it to an eligible Conquest guard.')
  end
  if X.at_reminder_charge(s) then
   local snooze=p.snoozed[tostring(s.ring.id)]
   if type(snooze)=='number'and snooze>now then text(i,C.muted,'Reminder snoozed: '..Planner.countdown(snooze-now))end
   if button(i,'Snooze 30 minutes','xp_snooze_'..s.ring.id)then X.snooze(ctx.config,s.ring.id,now);ctx.save()end
   if snooze and button(i,'Resume reminder','xp_resume_'..s.ring.id)then p.snoozed[tostring(s.ring.id)]=nil;ctx.save()end
  end
 else text(i,C.muted,ctx.counts and'No recharge bands in scanned bags'or'Waiting for fresh inventory')end
 local near=X.nearest(now);if near then text(i,C.accent,X.location(near))else text(i,C.muted,'No eligible mapped guard nearby')end
end
return M
