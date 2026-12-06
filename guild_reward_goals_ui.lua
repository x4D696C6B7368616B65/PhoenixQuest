local G=require('guild_reward_goals')
local T=require('theme')
local KI=require('guild_ki_info')
local M={views=setmetatable({},{__mode='k'})}
local choices=table.concat(G.data.crafts,'\0')..'\0\0'
local function text(i,color,s)i.PushStyleColor(0,color);i.PushTextWrapPos(0);i.TextUnformatted(s);i.PopTextWrapPos();i.PopStyleColor()end
local function number(n)if n==nil then return '?'end;return string.format('%.0f',n):reverse():gsub('(%d%d%d)','%1,'):reverse():gsub('^,','')end
-- Percent is deliberately formatted separately: literal '%' never becomes a format string.
function M.formatSafePercent(fraction)
 if type(fraction)~='number'or fraction~=fraction or fraction==math.huge or fraction==-math.huge then return '?'end
 return string.format('%.0f',math.floor(math.max(0,math.min(1,fraction))*100))..'%'
end
local function progress(i,r,v)
 local fraction,label
 if r.reward.external then return end
 if r.owned==true then fraction=1;label='Owned'
 elseif r.position then
  fraction=r.allocated and r.allocated/math.max(1,r.reward.cost)
  label=number(r.allocated)..' / '..number(r.reward.cost)..' GP | '..M.formatSafePercent(fraction)
  label=label..(v.balance_fresh and ' | Last reading' or ' | Saved reading')
 else return end
 text(i,r.owned==true and T.colors.green or T.colors.muted,label)
 if type(i.ProgressBar)=='function'and fraction~=nil then
  i.PushStyleColor(type(ImGuiCol_PlotHistogram)=='number'and ImGuiCol_PlotHistogram or 45,T.colors.green)
  i.ProgressBar(math.max(0,math.min(1,fraction)),{-1,8},'')
  i.PopStyleColor()
 end
end
local function width(v)if type(v)=='number'then return v end;return v and(v.x or v[1])end
local function combo(i,label,selection,options)if i.SetNextItemWidth then i.SetNextItemWidth(-1)end;return i.Combo(label,selection,options)end
local function move_button(i,label,enabled)
 if enabled then return i.Button(label)end
 if type(i.BeginDisabled)=='function'and type(i.EndDisabled)=='function'then
  i.BeginDisabled();i.Button(label);i.EndDisabled()
 else text(i,T.colors.muted,label:match('^[^#]+'))end
 return false
end
local function fit(i,s)
 if not i.CalcTextSize or not i.GetContentRegionAvail then return s end
 local w=math.max(20,(width(i.GetContentRegionAvail())or 200)-12)
 if width(i.CalcTextSize(s))<=w then return s end
 while #s>1 and width(i.CalcTextSize(s..'...'))>w do s=s:sub(1,-2)end
 return s..'...'
end
function M.state(ctx)
 local c=ctx.config;local name=ctx.state and ctx.state.owner;local s=M.views[c]
 if not s or s.owner~=name then s={owner=name,guild={8},filter={0},pane={0},selected=nil};M.views[c]=s end
 return s
end
function M.draw(i,ctx)
 local s=M.state(ctx);local now=os.time();local c=ctx.config;local name=s.owner
 text(i,T.colors.accent,'Guild reward goals')
 if combo(i,'##gp_reward_guild',s.guild,choices)then s.selected=nil end
 if type(s.guild[1])~='number'or s.guild[1]%1~=0 or s.guild[1]<0 or s.guild[1]>8 then s.guild[1]=8 end
 G.request(c,name,s.guild[1],now)
 local v=G.view(c,name,s.guild[1],now)
 if v.balance~=nil then
  text(i,T.colors.text,(v.balance_fresh and 'Observed: 'or 'Saved: ')..number(v.balance)..' '..v.craft..' GP')
  if not v.balance_fresh then text(i,T.colors.muted,'Refresh the normal currency menu for a current reading.')
  else text(i,T.colors.muted,'Last observed balance ('..v.balance_source..'); refresh after spending.')end
 else text(i,T.colors.muted,v.balance_needs_refresh and 'GP needs a fresh check after a guild menu action. Open the currency menu or guild NPC.'or 'GP unknown. Open the normal currency menu to record a balance.')end
 if not v.can_edit then text(i,T.colors.muted,v.error or 'Wishlist edits resume when this character is ready.')end
 combo(i,'##gp_reward_filter',s.filter,'Wanted\0All rewards\0Owned\0\0')
 local order={v.order=='custom'and 1 or 0}
 if combo(i,'##gp_reward_order',order,'Cheapest first\0My order\0\0')and G.order(c,name,order[1]==1 and 'custom'or 'cheapest',now)then ctx.save();v=G.view(c,name,s.guild[1],now)end
 if v.planned>0 then
  text(i,T.colors.text,'Plan: '..number(v.total)..' GP | Gap: '..number(v.gap))
  if v.unknown>0 then text(i,T.colors.muted,'Unknown ownership stays in the budget until confirmed.')end
 end
 local visible={};for _,r in ipairs(v.rows)do
  if s.filter[1]==1 or s.filter[1]==2 and r.owned==true or s.filter[1]==0 and r.wanted then visible[#visible+1]=r end
 end
 local wanted_positions={};local wanted_count=0
 for _,r in ipairs(v.rows)do if r.wanted and not r.reward.external then wanted_count=wanted_count+1;wanted_positions[r.key]=wanted_count end end
 local selected;local move_key;local move_step
 for _,r in ipairs(visible)do if r.key==s.selected then selected=r end end
 if not selected then selected=visible[1];s.selected=selected and selected.key end
 local line=i.GetTextLineHeightWithSpacing and i.GetTextLineHeightWithSpacing()or 20
 local child_height=math.max(100,math.min(250,line*8))
 local shown=i.BeginChild('gp_reward_list##'..tostring(v.guild),{0,child_height},1,0)
 if shown~=false then
  if #visible==0 then text(i,T.colors.muted,s.filter[1]==0 and 'No wanted rewards. Choose All rewards to pick rewards.'or 'No confirmed owned rewards in this view.')end
  local special_heading=false
  for _,r in ipairs(visible)do
   local d=r.reward
   if d.external and not special_heading then text(i,T.colors.accent,'Special Cooking gear (not GP rewards)');special_heading=true end
   local label=(r.position and r.position..'. 'or '')..d.name
   local highlighted=s.selected==r.key
   if highlighted then i.PushStyleColor(0,T.colors.accent)end
   local w=i.GetContentRegionAvail and width(i.GetContentRegionAvail())or 200
   if i.Button(fit(i,label)..'###gp_reward_'..r.key,{math.max(1,w),0})then s.selected=r.key;selected=r end
   if highlighted then i.PopStyleColor()end
   local money=r.owned==true and 'Owned'or r.position and('Gap '..number(r.gap))or r.wanted and 'Wanted'or 'Not tracked'
   text(i,T.colors.muted,(d.external and 'External acquisition' or number(d.cost)..' GP')..' | '..money)
   progress(i,r,v)
   if s.selected==r.key and r.position then
    local pos=wanted_positions[r.key]
    if move_button(i,'Move up##gp_reward_up_'..r.key,v.can_edit and pos>1)then move_key=r.key;move_step=-1 end
    i.SameLine()
    if move_button(i,'Move down##gp_reward_down_'..r.key,v.can_edit and pos<wanted_count)then move_key=r.key;move_step=1 end
   end
  end
 end
 i.EndChild()
 if move_key and G.move(c,name,move_key,move_step,now)then
  ctx.save();v=G.view(c,name,s.guild[1],now)
  for _,r in ipairs(v.rows)do if r.key==s.selected then selected=r;break end end
 end
 if selected then
  local r=selected;local d=r.reward
  text(i,T.colors.accent,d.name..(d.kind=='ki'and ' | KI'or ''))
  local info=KI.get(d)
  if info then
   text(i,T.colors.text,info.purpose)
   local examples={};for _,example in ipairs(info.examples)do examples[#examples+1]=example.name end
   if #examples>0 then text(i,T.colors.muted,'Examples: '..table.concat(examples,', '))end
   if i.Button('KI details##gp_reward_ki_'..r.key)then s.ki_details=s.ki_details~=r.key and r.key or nil end
   if s.ki_details==r.key then text(i,T.colors.muted,info.note..' Other recipe requirements still apply.')end
  end
  text(i,T.colors.text,r.status..' | Ownership: '..r.ownership)
  if d.external then
   text(i,T.colors.text,d.equipment)
   text(i,T.colors.muted,d.acquisition)
   text(i,T.colors.muted,d.reference)
  else text(i,T.colors.muted,'Requires '..d.rank_name..' | '..(r.rank_met==true and 'Rank met'or r.rank_met==false and 'Rank needed'or 'Your rank unknown'))end
  local want={r.wanted}
  if i.Checkbox('Wanted##gp_reward_want_'..r.key,want)and G.want(c,name,r.key,want[1],now)then ctx.save()end
  if r.position then
   text(i,T.colors.text,'Cost '..number(d.cost)..' | Plan target '..number(r.target)..' GP')
   text(i,T.colors.muted,'Reserved in plan: '..number(r.allocated)..' | Gap: '..number(r.gap)..' GP')
   if r.budget_met then text(i,T.colors.green,'Budget covered'..(v.balance_fresh and ''or ' by saved reading')..'. Ownership still needs confirmation.')end
  elseif not d.external then text(i,T.colors.muted,'Cost '..number(d.cost)..' GP')end
 end
 if i.Button('Help##gp_reward_help')then s.help=not s.help end
 if s.help then
  text(i,T.colors.muted,'One shared GP balance funds the wanted list in order. Bars show estimated reservations from the last observed balance, not new earnings. Refresh the currency menu or guild NPC after buying; remaining GP is not reset to zero.')
  text(i,T.colors.muted,'Ownership uses this character\'s observed server key-item snapshot and accessible inventory. Missing KI tables or bags stay Unknown; alt caches do not count. Detecting an owned reward never subtracts its cost again.')
  text(i,T.colors.muted,'Phoenix source '..G.data.revision:sub(1,7)..'. Disabled and expansion-gated rewards are excluded.')
  if v.observed_at then text(i,T.colors.muted,'Balance observed '..os.date('%m-%d %H:%M',v.observed_at)..' | Local time')end
 end
end
return M
