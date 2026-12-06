-- Presentation only: wallet observation, receipt accounting and XP stay in their owners.
local C=require('commerce');local A=require('activity_ranks');local T=require('theme');local Clock=require('rank_clock');local X=require('activity_xp');local Help=require('ui_help')
local M={views=setmetatable({},{__mode='k'})}
local order={'mail','npc_sell','guild_sell','npc_buy','guild_buy','ah_buy','ah_list','ah_denied'}
local labels={mail='Inbox gil collected',npc_sell='NPC sales',guild_sell='Guild sales',npc_buy='NPC purchases',guild_buy='Guild purchases',ah_buy='AH purchases',ah_list='AH listings / fees',ah_denied='Denied AH bids'}
local function text(i,c,s)i.PushStyleColor(0,c);i.TextWrapped(s);i.PopStyleColor()end
local function axis(v,n)
 if type(v)=='number'then return v end
 local ok,value=pcall(function()return v[n==1 and 'x' or 'y'] or v[n]end)
 return ok and type(value)=='number'and value or nil
end
local function width(i)return math.max(1,axis(i.GetContentRegionAvail(),1)or 1)end
local function metric(i,key,n,fallback)
 local ok,value=pcall(function()return axis(i.GetStyle()[key],n)end)
 return ok and value or fallback
end
local function fit(i,s,w)
 s=tostring(s):gsub('[\r\n]',' '):gsub('##','# #')
 local function measure(v)return axis(i.CalcTextSize(v),1)or #v*8 end
 if measure(s)<=w then return s end
 local suffix=measure('...')<=w and '...'or ''
 while #s>0 and measure(s..suffix)>w do
  local n=#s;while n>1 and s:byte(n)>=128 and s:byte(n)<192 do n=n-1 end;s=s:sub(1,n-1)
 end
 return s..suffix
end
local function button(i,label,id)
 local w=width(i);local shown=fit(i,label,math.max(1,w-2*metric(i,'FramePadding',1,8)))
 local pressed=i.Button(shown..'###'..id,{w,0});if shown~=label then Help.tip(i,label)end;return pressed
end
function M.number(n)
 local s=string.format('%.0f',n or 0);local sign=s:sub(1,1)=='-' and '-' or '';s=s:gsub('^-','')
 return sign..s:reverse():gsub('(%d%d%d)','%1,'):reverse():gsub('^,','')
end
local fmt=M.number
local reasons={wallet_baseline_missing='No earlier wallet observation was available.',wallet_update_missing='No matching wallet change was observed.',receipt_pair_interrupted='The confirmation sequence was interrupted.',multiple_currency_updates='Several wallet changes made the proceeds uncertain.',wallet_resync='The wallet was refreshed during this sale.',negative_wallet_delta='The observed wallet change was a decrease.',overlapping_transaction='Another trade overlapped this sale.',invalid_event='Part of the confirmation could not be verified.'}
local function npc_totals(g)
 local p=C.npc_proof(g)
 return p and p.confirmed_gil or 0,p and p.legacy_gil or (g.gil and g.gil.npc_sell or 0)
end
local function state(c)
 local owner=c.mog_rank and c.mog_rank.owner;local v=M.views[c]
 if not v or v.owner~=owner then
  v={owner=owner,pane={0},selected={activity='npc_sell'},receipt_ids=setmetatable({},{__mode='k'}),next_receipt_id=0};M.views[c]=v
 end
 return v
end
local function denied_help()
 local d=X.paths.ah_denied
 return 'Denied bids: +'..d.rate..' XP per eligible credit, up to '..d.cap..'/day within the shared '..X.caps.commerce..'/day trade allowance. One rank credit per item/stack choice every 60 seconds; all observed denials remain in totals.'
end
local function xp(i,c,key)
 local v=X.view(c,key);if not v then return end
 text(i,T.colors.muted,fmt(v.xp)..' XP'..(v.aggregate and ' attributed'or '')..' | Today '..fmt(v.today)..' / '..fmt(v.cap)..(v.remaining==0 and ' | CAPPED'or ''))
 if v.aggregate then text(i,T.colors.muted,'Included in existing trade awards; paid once.')end
end
local function rank(i,ctx,key)
 local v=A.view(ctx.config,key);if not v then return end
 text(i,require('mog_rank').ensure(ctx.config).effects[1] and v.color or T.colors.text,A.data[key].name..' | '..v.name)
 text(i,T.colors.muted,fmt(v.count)..(key=='moneybags' and ' gross gil'or key=='npc_sell' and ' item units'or ' rank credits')..(v.remaining and (' | '..fmt(v.remaining)..' to next rank')or ' | Highest rank'))
 if key=='moneybags'then text(i,T.colors.muted,'Lifetime receipts, including legacy NPC amounts; not profit.')end
 if A.available(ctx.config,key) and button(i,'Titles and colors','commerce_title_'..key)then require('task_activity_ui').open(ctx,key)end
end
-- One bounded flat list, followed by one detail. IDs do not depend on fitted labels.
local function select_row(i,v,pane,rows)
 local selected
 for _,row in ipairs(rows)do if row.key==v.selected[pane]then selected=row end end
 if not selected then selected=rows[1];v.selected[pane]=selected and selected.key end
 if #rows==0 then return end
 local line=(i.GetTextLineHeightWithSpacing and i.GetTextLineHeightWithSpacing())or 20;local h=math.min(5,#rows)*line+2*metric(i,'WindowPadding',2,8)
 if i.BeginChild('##money_rows_'..pane,{0,h},1,0)then
  for _,row in ipairs(rows)do
   local shown=fit(i,row.label,width(i))
   if i.Selectable(shown..'###money_'..pane..'_'..tostring(row.key),row==selected)then selected=row;v.selected[pane]=row.key end
   Help.tip(i,row.label)
  end
 end
 i.EndChild()
 return selected
end
local function activity(i,ctx,g,key)
 text(i,T.colors.accent,labels[key])
 if key=='npc_sell'then
  local confirmed,legacy=npc_totals(g)
  text(i,T.colors.text,fmt(g.counts[key])..' completed NPC sales | '..fmt(confirmed)..' confirmed gil received')
  if legacy>0 then text(i,T.colors.muted,fmt(legacy)..' legacy / unverified gil | Kept in lifetime totals and ranks.')end
 else text(i,T.colors.text,fmt(g.counts[key])..' confirmed actions'..(key~='ah_denied'and (' | '..fmt(g.gil[key])..' known gil')or ''))end
 xp(i,ctx.config,key)
 if key=='npc_sell'then
  rank(i,ctx,key)
  if g.npc_unknown_units>0 then text(i,T.colors.muted,fmt(g.npc_unknown_units)..' older sales have unknown item quantities; excluded from Fence progress.')end
  if g.npc_unpriced>0 then text(i,T.colors.muted,fmt(g.npc_unpriced)..' NPC sales have unknown proceeds; excluded from gil totals.')end
 elseif key=='ah_denied'then text(i,T.colors.muted,denied_help())
 elseif key=='ah_list'then text(i,T.colors.muted,'Known gil records listing fees paid. Asking prices are not income.')
 elseif key=='mail'then text(i,T.colors.muted,'Gross receipts, not profit. Inbox gil can include gifts or returned funds.')
 end
 text(i,T.colors.muted,'Category receipts are separate from wallet flow; never added to it again. Unknown prices stay unpriced.')
end
local function transaction(i,ctx,r)
 text(i,T.colors.accent,labels[r.kind]or tostring(r.kind))
 text(i,T.colors.muted,os.date('%Y-%m-%d %H:%M',r.at)..' | Local time')
 if r.item and r.item~=65535 then text(i,T.colors.text,(ctx.item_name and ctx.item_name(r.item))or tostring(r.item))end
 if r.quantity and r.quantity>0 and r.item~=65535 then text(i,T.colors.text,fmt(r.quantity)..' item units')
 elseif r.kind~='mail' and r.kind~='ah_denied'then text(i,T.colors.muted,'Item quantity not recorded')end
 if r.kind=='npc_sell'then
  local proved=r.npc_proof=='wallet_sell_pair_v1'and type(r.amount)=='number'and r.amount>=0 and r.amount<=999999999 and r.amount%1==0
  text(i,proved and T.colors.text or T.colors.muted,r.amount~=nil and (fmt(r.amount)..(proved and ' gil confirmed'or ' gil legacy / unverified'))or 'Amount not recorded')
  if r.npc_proof=='unknown_v1'and r.amount==nil and reasons[r.npc_reason]then text(i,T.colors.muted,reasons[r.npc_reason])end
 else
  text(i,r.amount~=nil and T.colors.text or T.colors.muted,r.amount~=nil and (fmt(r.amount)..(r.kind=='ah_list'and ' gil confirmed listing fee'or ' gil confirmed'))or 'Amount not recorded')
 end
 if r.xp~=nil then text(i,T.colors.muted,fmt(r.xp)..' XP awarded for this receipt')end
 if r.kind=='ah_denied'then text(i,T.colors.muted,'Confirmed unsuccessful bid; no purchase recorded.')end
 text(i,T.colors.muted,'Receipt detail only; not added to wallet flow again.')
end
local function day_detail(i,g,key,d,today_key)
 text(i,T.colors.accent,key..(key==today_key and ' | Today'or '')..' | JP day')
 text(i,T.colors.text,'Observed inflow '..fmt(d.flow_in)..' | Outflow '..fmt(d.flow_out)..' | Net '..fmt(d.flow_in-d.flow_out))
 text(i,T.colors.muted,string.format('%.2f observed online hours',d.seconds/3600))
 if d.seconds>=60 then
  local hours=d.seconds/3600;local spend=d.flow_out/hours;local burn=math.max(0,d.flow_out-d.flow_in)/hours
  text(i,T.colors.amber,'Estimated spend '..fmt(spend)..' gil/h | Net burn '..fmt(burn)..' gil/h')
  if key==today_key and burn>0 and g.balance~=nil then text(i,T.colors.muted,string.format('Estimated wallet runway: %.1f observed hours at today\'s net burn.',g.balance/burn))end
 else text(i,T.colors.muted,'Rate estimates appear after one observed minute.')end
 local confirmed,legacy=npc_totals(d)
 text(i,T.colors.muted,'NPC proceeds: '..fmt(confirmed)..' confirmed gil'..(legacy>0 and (' | '..fmt(legacy)..' legacy / unverified')or ''))
 text(i,T.colors.muted,'Rates use observed online hours; offline gaps are excluded. Wallet flow is not profit.')
end
function M.draw(i,ctx)
 local g=C.ensure(ctx.config);local v=state(ctx.config);local today_key=Clock.day(os.time());local today=g.days[today_key]or {flow_in=0,flow_out=0,seconds=0}
 text(i,T.colors.accent,'MONEY & TRADE')
 text(i,T.colors.text,'Wallet: '..(g.balance~=nil and fmt(g.balance)..' gil observed'or 'Awaiting a loaded inventory'))
 text(i,T.colors.text,'Today: +'..fmt(today.flow_in)..' / -'..fmt(today.flow_out)..' | Net '..fmt(today.flow_in-today.flow_out))
 text(i,T.colors.muted,'All observed: +'..fmt(g.flow_in)..' / -'..fmt(g.flow_out)..' | Net '..fmt(g.flow_in-g.flow_out))
 Help.tip(i,'Wallet balance changes only. Receipt categories are separate and never added to these totals again. This is cash flow, not profit.')
 local x=X.ensure(ctx.config)
 text(i,T.colors.muted,'Trade XP today: '..fmt(x.day.families.commerce or 0)..' / '..fmt(X.caps.commerce)..' | JP midnight reset')
 if i.Checkbox('##money_tracking',g.enabled)then if not g.enabled[1]then C.reset()end;ctx.save()end
 i.SameLine();i.TextWrapped('Track gil & trades')
 if i.SetNextItemWidth then i.SetNextItemWidth(width(i))end
 i.Combo('##money_view',v.pane,'Activity\0Transactions\0Days\0Titles\0Help\0CP & GP balances\0\0')
 local pane=v.pane[1];local rows={}
 if pane==0 then
  for _,key in ipairs(order)do rows[#rows+1]={key=key,label=labels[key]..' | '..fmt(g.counts[key])}end
  local row=select_row(i,v,'activity',rows);if row then activity(i,ctx,g,row.key)end
 elseif pane==1 then
  for _,r in ipairs(g.recent)do
   if not v.receipt_ids[r]then v.next_receipt_id=v.next_receipt_id+1;v.receipt_ids[r]=v.next_receipt_id end
   rows[#rows+1]={key=v.receipt_ids[r],receipt=r,label=os.date('%H:%M',r.at)..' | '..(labels[r.kind]or tostring(r.kind))}
  end
  local row=select_row(i,v,'transactions',rows)
  if row then transaction(i,ctx,row.receipt)else text(i,T.colors.muted,'No confirmed transactions yet.')end
 elseif pane==2 then
  local keys={};for key in pairs(g.days)do keys[#keys+1]=key end;table.sort(keys,function(a,b)return a>b end)
  for n=1,math.min(#keys,14)do local key=keys[n];rows[#rows+1]={key=key,label=key..(key==today_key and ' | Today'or '')}end
  local row=select_row(i,v,'days',rows)
  if row then day_detail(i,g,row.key,g.days[row.key],today_key)else text(i,T.colors.muted,'No observed days yet.')end
  text(i,T.colors.muted,'Latest 14 days shown | 90-day journal | JP midnight reset')
 elseif pane==3 then
  for _,key in ipairs(require('commerce_data').order)do if A.available(ctx.config,key)then rows[#rows+1]={key=key,label=A.data[key].name}end end
  local row=select_row(i,v,'titles',rows)
  if row then
   rank(i,ctx,row.key);xp(i,ctx.config,row.key)
   if row.key=='bidder'then text(i,T.colors.muted,denied_help())
   elseif row.key=='npc_sell'then text(i,T.colors.muted,'Confirmed NPC item units sold. Guild sales, listings and inbox gil are excluded; unknown historical quantities are never guessed.')
   elseif row.key=='moneybags'then text(i,T.colors.muted,'Inbox gil and NPC/guild proceeds. Legacy NPC amounts remain in rank totals, separate from new confirmed proceeds. XP is per receipt, never per gil or wallet change.')
   else text(i,T.colors.muted,A.data[row.key].note)end
  else text(i,T.colors.muted,'No commerce titles earned yet. Confirmed activity unlocks them.')end
 elseif pane==5 then require('currency_ledger_ui').draw(i,ctx)
 else
  text(i,T.colors.accent,'Money & trade help')
  text(i,T.colors.muted,'Wallet flow records observed balance changes, not profit. Gross receipts are separate and never added to flow again. Inbox gil can include gifts or returned funds.')
  text(i,T.colors.muted,'New NPC proceeds require a matched wallet change and completed sale. Legacy amounts remain unverified; unknown history is never estimated.')
  text(i,T.colors.muted,'Unknown prices stay unpriced. Listing fees are spending; asking prices are not income. No transactions are automated.')
  text(i,T.colors.muted,'Rate and runway estimates use observed online hours; offline gaps are excluded. Daily totals reset at JP midnight. The journal retains 90 days; the Days view shows the latest 14.')
  text(i,T.colors.muted,denied_help())
 end
end
return M
