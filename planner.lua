-- Personal checklist; never infers weekly eligibility from lifetime quest flags.
local M={}
local RecurringUI=require('recurring_ui')
local WaitUI=require('wait_timers_ui')
local Help=require('ui_help')
local Fit=require('board_tile_ui').fit
M.defaults={
 {id='gp',name='Cooking guild points',cadence='daily',priority=1,note='Check Phoenix World Info > Guilds, price today\'s item, then turn in up to your cap. Skip if the cost is not worth it.'},
 {id='garden',name='Inspect plants / feed / harvest',cadence='daily',priority=2,note='Inspect every pot. Feed only when prompted; harvest when ready. This is a reminder, not a plant growth timer.'},
 {id='eco',name='Eco-Warrior (one nation)',cadence='weekly',priority=3,note='Group activity: choose ONE nation. Reference reward: 5,000 gil + Dragon Chronicles. Mark done after collecting the reward, not just defeating the enemies. Confirm prerequisites and Phoenix eligibility with the NPC.'},
 {id='market',name='Collect sales and restock',cadence='daily',priority=4,note='Check sales velocity and ingredient prices before another small batch. Avoid tying up all your gil in unsold food.'},
 {id='fish',name='Fishing / gil session',cadence='daily',priority=5,note='Pick a skill-up fish or a reliable NPC-profit fish. Choose one short session; this is a personal goal, not a game daily lockout.'},
 {id='progress',name='One progression step',cadence='daily',priority=6,note='Advance a pinned quest, mission, job or cooking milestone. Open Pinned or Quests for your tracked requirements.'},
 {id='conquest',name='Review regional vendors / outposts',cadence='weekly',priority=7,note='After Conquest tally, check region ownership for ingredient vendors and useful supply runs.'},
}
for _,task in ipairs(require('recurring_data').weeklies) do M.defaults[#M.defaults+1]=task end
function M.ensure(c)
 c.planner=c.planner or {};local p=c.planner
 p.tasks=p.tasks or {};p.daily_hour=p.daily_hour or {15};p.weekday=p.weekday or {0};p.weekly_hour=p.weekly_hour or {15};p.next_id=p.next_id or 1
 for _,d in ipairs(M.defaults) do if not p.tasks[d.id] then local t={};for k,v in pairs(d) do t[k]=v end;p.tasks[d.id]=t end end
 return p
end
function M.window(p,cadence,now)
 local period=cadence=='weekly' and 604800 or 86400
 -- Unix epoch Thursday; Sunday anchor = day 3. Hours are UTC, independent of DST.
 local anchor=cadence=='weekly' and ((3+p.weekday[1])*86400+p.weekly_hour[1]*3600) or p.daily_hour[1]*3600
 local start=math.floor((now-anchor)/period)*period+anchor
 return start,start+period
end
function M.status(p,t,now)
 local start,reset=M.window(p,t.cadence,now)
 if t.done and t.done>=start and t.done<=now then return 'DONE',reset end
 if t.skipped and t.skipped>=start and t.skipped<=now then return 'SKIPPED',reset end
 return 'TO DO',reset
end
function M.mark(p,id,action,now)
 local t=p.tasks[id];if not t then return end
 t.done=nil;t.skipped=nil
 if action=='done' or action=='skip' then t.timers=nil end
 if action=='done' then t.done=now elseif action=='skip' then t.skipped=now end
end
function M.rows(p,now)
 local rows={}
 for _,t in pairs(p.tasks) do if not t.hidden then local status,reset=M.status(p,t,now);rows[#rows+1]={task=t,status=status,reset=reset} end end
 table.sort(rows,function(a,b)
  if (a.status=='TO DO')~=(b.status=='TO DO') then return a.status=='TO DO' end
  if a.task.priority~=b.task.priority then return a.task.priority<b.task.priority end
  return a.task.id<b.task.id
 end)
 return rows
end
function M.countdown(seconds)
 seconds=math.max(0,seconds);return string.format('%dd %02dh %02dm',math.floor(seconds/86400),math.floor(seconds/3600)%24,math.floor(seconds/60)%60)
end
-- Transient view state is per character; selecting a row never writes a task.
function M.view(c)
 if M.config~=c then M.config=c;M.ui={};M.name={''};M.note={''};M.cadence={0};RecurringUI.close() end
 return M.ui
end
local function width(v)
 if type(v)=='number' then return v end
 local ok,n=pcall(function()return v.x or v[1]end);return ok and n or 0
end
local function available(i)
 return type(i.GetContentRegionAvail)=='function' and width(i.GetContentRegionAvail()) or 600
end
local function text_width(i,s)
 return type(i.CalcTextSize)=='function' and width(i.CalcTextSize(s)) or #s*8
end
local function small(i,label)
 local title,suffix=label:match('^(.-)(##.*)$');title=title or label
 local padding=14;if type(i.GetStyle)=='function' then padding=width(i.GetStyle().FramePadding) end
 local shown=Fit(i,title,math.max(1,available(i)-padding*2))
 local id=suffix and (suffix:sub(1,3)=='###' and suffix or '###'..suffix:sub(3)) or '###'..label
 local clicked=(i.SmallButton or i.Button)(shown..id)
 if shown~=title then Help.tip(i,title) end
 return clicked
end
-- Keep toolbar actions separate, wrapping only when the current font needs it.
local function controls(i,items)
 local total=available(i);local used=0;local gap=12;local padding=14
 if type(i.GetStyle)=='function' then
  local style=i.GetStyle();gap=width(style.ItemSpacing);padding=width(style.FramePadding)
 end
 for _,item in ipairs(items) do
  local size=text_width(i,item[1])+padding*2
  if used>0 and used+gap+size<=total then i.SameLine();used=used+gap else used=0 end
  local shown=Fit(i,item[1],math.max(1,total-padding*2))
  if small(i,shown..'###'..item[2]) then item[3]() end
  if item[4] or shown~=item[1] then Help.tip(i,item[4] or item[1]) end
  used=used+size
 end
end
local function field(i,label)
 i.TextWrapped(label);if type(i.SetNextItemWidth)=='function' then i.SetNextItemWidth(math.max(1,available(i))) end
end
local manual_help='Personal checklist, saved per character. TO DO does not prove game eligibility. Confirm prerequisites, repeat availability and rewards with the NPC. Daily goals use the configured reset clock; plant growth and ENM elapsed cooldowns are separate.'
local function detail(i,ctx,p,s,now)
 local t=s.selected and p.tasks[s.selected]
 if not t or t.hidden then s.selected=nil;s.mode=nil;return end
 local status,reset=M.status(p,t,now)
 i.TextWrapped(t.name..' | '..status)
 if t.note and t.note~='' then i.TextWrapped(t.note) end
 i.TextWrapped('Resets in '..M.countdown(reset-now)..' | '..os.date('!%a %Y-%m-%d %H:%M UTC',reset))
 if s.selected=='eco' then
  i.TextWrapped('Published Phoenix reset: Sunday 15:00 UTC (Monday 00:00 JST). The countdown above uses your saved clock. Confirm the current lock with the NPC.')
  i.TextWrapped('Check this task only after this week’s city reward. A past Completed entry is not proof, and an active quest from another nation can still block acceptance.')
 end
 local tracked={t.tracked==true};if i.Checkbox('Track##task_'..t.id,tracked) then t.tracked=tracked[1] or nil;ctx.save() end
 Help.tip(i,'Show this task on the quest tracker.')
 controls(i,{
  {'Skip cycle','skip_'..t.id,function()M.mark(p,t.id,'skip',now);ctx.save()end},
  {'Undo','undo_'..t.id,function()M.mark(p,t.id,'undo',now);ctx.save()end},
  {'Hide','hide_'..t.id,function()t.hidden=true;s.selected=nil;s.mode=nil;ctx.save()end},
 })
 if t.key and ctx.open_quest and small(i,'Open quest##task_'..t.id) then ctx.open_quest(t.key) end
 field(i,'Priority');local priority={t.priority};if i.SliderInt('##priority_'..t.id,priority,1,20) then t.priority=priority[1];ctx.save() end
 WaitUI.draw(i,ctx,'task',t.id,'turnin')
 if t.source and t.source~='' then i.TextWrapped('Reference: '..t.source) end
end
local function settings(i,ctx,p,s)
 s.clocks=s.clocks or {daily={p.daily_hour[1]},weekday={p.weekday[1]},weekly={p.weekly_hour[1]}}
 local e=s.clocks
 i.TextWrapped('Reset clocks (UTC)')
 Help.tip(i,'Reference defaults: daily 15:00 UTC (00:00 JST); Sunday 15:00 UTC (Monday 00:00 JST) Conquest. Phoenix timing is not verified. Adjust to the server. Personal goals share this clock; plants and ENM cooldowns do not.')
 field(i,'Daily hour');if i.SliderInt('##planner_daily_hour',e.daily,0,23) then s.confirm_clocks=nil end
 field(i,'Weekly day');if i.Combo('##planner_weekly_day',e.weekday,'Sunday\0Monday\0Tuesday\0Wednesday\0Thursday\0Friday\0Saturday\0\0') then s.confirm_clocks=nil end
 field(i,'Weekly hour');if i.SliderInt('##planner_weekly_hour',e.weekly,0,23) then s.confirm_clocks=nil end
 if s.confirm_clocks then
  i.TextWrapped('Change reset clocks? This can change which tasks count as done this cycle. Saved completion times are kept.')
  controls(i,{
   {'Confirm change','planner_confirm_clocks',function()p.daily_hour[1]=e.daily[1];p.weekday[1]=e.weekday[1];p.weekly_hour[1]=e.weekly[1];s.confirm_clocks=nil;ctx.save()end},
   {'Cancel','planner_cancel_clocks',function()s.confirm_clocks=nil end},
  })
 else controls(i,{{'Apply clocks','planner_apply_clocks',function()s.confirm_clocks=true end}}) end
 local hidden={};for id,t in pairs(p.tasks) do if t.hidden then hidden[#hidden+1]=t end end
 table.sort(hidden,function(a,b)return a.id<b.id end)
 if #hidden>0 then i.TextWrapped('Hidden tasks') end
 for _,t in ipairs(hidden) do
  if i.Selectable(Fit(i,'Restore '..t.name,available(i))..'###restore_'..t.id,false) then t.hidden=nil;ctx.save() end
  Help.tip(i,'Restore '..t.name)
 end
end
function M.draw(imgui,ctx)
 local p=M.ensure(ctx.config);local s=M.view(ctx.config);local now=os.time()
 if RecurringUI.open_requested then
  s.mode='enm';s.selected=nil;s.confirm_clocks=nil;s.clocks=nil;RecurringUI.close();RecurringUI.open_requested=false
 end
 local _,daily=M.window(p,'daily',now);local _,weekly=M.window(p,'weekly',now)
 imgui.TextWrapped('Daily '..M.countdown(daily-now)..' | Weekly '..M.countdown(weekly-now))
 local function mode(name)
  s.mode=s.mode~=name and name or nil;s.selected=nil;s.confirm_clocks=nil;s.clocks=nil;RecurringUI.close()
 end
 controls(imgui,{
  {'Manual','planner_manual',function()end,manual_help},
  {'Add task','planner_add',function()mode('add')end},
  {'Settings','planner_settings',function()mode('settings')end},
  {'ENM','planner_enm',function()mode('enm')end,'Entry-item routes and elapsed cooldowns, separate from weekly checklist resets.'},
 })
 local rows=M.rows(p,now)
 for _,r in ipairs(rows) do
  local t=r.task;local done={r.status=='DONE'}
  if imgui.Checkbox('##planner_done_'..t.id,done) then M.mark(p,t.id,done[1] and 'done' or 'undo',now);ctx.save();r.status=M.status(p,t,now) end
  Help.tip(imgui,(done[1] and 'Uncheck to undo: ' or 'Mark done: ')..t.name..'. This records only your checklist.')
  imgui.SameLine()
  local label='['..(t.cadence=='weekly' and 'Weekly' or 'Daily')..'] '..(r.status=='SKIPPED' and '[Skipped] ' or '')..t.name
  if imgui.Selectable(Fit(imgui,label,math.max(1,available(imgui)))..'###planner_select_'..t.id,s.mode=='task' and s.selected==t.id) then
   s.selected=t.id;s.mode='task';s.confirm_clocks=nil;RecurringUI.close()
  end
  Help.tip(imgui,t.name..' | '..r.status..' | '..t.cadence..' | Resets in '..M.countdown(r.reset-now))
 end
 if #rows==0 then imgui.TextWrapped('No visible tasks. Restore one in Settings or add a task.') end
 if not s.mode then return end
 imgui.Separator()
 if small(imgui,'Close##planner_detail') then s.mode=nil;s.selected=nil;s.confirm_clocks=nil;s.clocks=nil;RecurringUI.close();return end
 if s.mode=='task' then detail(imgui,ctx,p,s,now)
 elseif s.mode=='enm' then RecurringUI.draw(imgui,ctx)
 elseif s.mode=='settings' then settings(imgui,ctx,p,s)
 elseif s.mode=='add' then
  field(imgui,'Name');imgui.InputText('##planner_new_name',M.name,128)
  field(imgui,'Notes');imgui.InputText('##planner_new_note',M.note,512)
  field(imgui,'Repeat');imgui.Combo('##planner_new_repeat',M.cadence,'Daily\0Weekly\0\0')
  if small(imgui,'Create task##planner_create') and M.name[1]:match('%S') then
   local id='custom_'..p.next_id;p.next_id=p.next_id+1
   p.tasks[id]={id=id,name=M.name[1],note=M.note[1],cadence=M.cadence[1]==0 and 'daily' or 'weekly',priority=8}
   M.name={''};M.note={''};s.selected=id;s.mode='task';ctx.save()
  end
 end
end
return M
