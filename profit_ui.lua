-- Profit presentation only. Calculations and saved accounting stay in profit.lua.
local U={}
local Fit=require('board_tile_ui').fit
local Tip=require('card_tooltip_ui')
local function x(v)return type(v)=='number' and v or type(v)=='table' and (v.x or v[1])end
local function available(i)return math.max(1,type(i.GetContentRegionAvail)=='function' and x(i.GetContentRegionAvail()) or 560)end
local function measure(i,s)return type(i.CalcTextSize)=='function' and x(i.CalcTextSize(s)) or #s*8 end
local function money(n)return n~=nil and string.format('%.2f gil',n) or 'Unknown'end
local function cost(n)return n~=nil and string.format('%.2f',n) or '-'end
local function text(i,s)i.TextWrapped(s)end
local function tip(i,s)
 if type(i.IsItemHovered)=='function' and i.IsItemHovered() and type(i.BeginTooltip)=='function' then local t=Tip.begin(i);text(i,s);Tip.finish(i,t)end
end
local function button(i,label,key)
 local pad=7;if type(i.GetStyle)=='function'then local ok,p=pcall(function()return x(i.GetStyle().FramePadding)end);if ok and p then pad=p end end
 local w=math.min(available(i),measure(i,label)+2*pad)
 local result=i.Button(Fit(i,label,math.max(0,w-2*pad))..'###profit_'..key,{w,0});tip(i,label);return result
end
local function field(i,kind,label,key,value,choices)
 text(i,label);if type(i.SetNextItemWidth)=='function'then i.SetNextItemWidth(-1)end
 if choices then return i[kind]('##profit_'..key,value,choices)end
 if kind=='InputInt'then return i.InputInt('##profit_'..key,value,0,0,0)end
 return i[kind]('##profit_'..key,value)
end
local function save(ctx,changed)if changed then ctx.save()end end
local function valid(n,lo,hi)return type(n)=='number' and n==n and n%1==0 and n>=lo and n<=hi end
local function date(n)return valid(n,0,9999999999) and os.date('!%Y-%m-%d %H:%M UTC',n) or 'time unknown'end
local function rows(i,values,offsets)
 local start=i.GetCursorPosX()
 for n,value in ipairs(values)do
  if n>1 then i.SameLine();i.SetCursorPosX(start+offsets[n])end
  (i.TextUnformatted or i.Text)(value)
 end
end
local function summary(i,r)
 local labels={'Input cost','Revenue','Est. profit'};local values={money(r.entered_cost),money(r.revenue),money(r.entered_net)}
 local widths={};local total=0;local gap=16
 for n=1,3 do widths[n]=math.max(measure(i,labels[n]),measure(i,values[n]));total=total+widths[n]end
 if total+gap*2<=available(i) and type(i.GetCursorPosX)=='function' and type(i.SetCursorPosX)=='function'then
  local offsets={0,widths[1]+gap,widths[1]+widths[2]+gap*2};rows(i,labels,offsets);rows(i,values,offsets)
 else for n=1,3 do text(i,labels[n]..': '..values[n])end end
 text(i,r.batches..' synth(s) | '..tostring(r.output_units or '?')..' NQ output units | '..(r.mode=='npc_sell' and 'NPC resale' or 'Manual AH sale'))
 text(i,'Entered-price estimate. Unsold output is not realized profit.')
end
local function ingredients(i,r)
 local gap=14;local qty=measure(i,'Qty');local amount=measure(i,'Est. cost')
 for _,row in ipairs(r.rows)do qty=math.max(qty,measure(i,tostring(row.quantity)));amount=math.max(amount,measure(i,cost(row.entered_cost)))end
 local name_width=available(i)-qty-amount-gap*2
 local columns=name_width>=measure(i,'Ingredient') and type(i.GetCursorPosX)=='function' and type(i.SetCursorPosX)=='function'
 if columns then
  local offsets={0,name_width+gap,name_width+gap+qty+gap};rows(i,{'Ingredient','Qty','Est. cost'},offsets)
  for _,row in ipairs(r.rows)do
   local label=row.name..(row.caught and ' (caught)' or '')
   local start=i.GetCursorPosX();(i.TextUnformatted or i.Text)(Fit(i,label,name_width));tip(i,label)
   i.SameLine();i.SetCursorPosX(start+offsets[2]);(i.TextUnformatted or i.Text)(tostring(row.quantity))
   i.SameLine();i.SetCursorPosX(start+offsets[3]);(i.TextUnformatted or i.Text)(cost(row.entered_cost))
  end
 else
  text(i,'Ingredients | estimated cost (gil)')
  for _,row in ipairs(r.rows)do text(i,row.name..(row.caught and ' (caught)' or ''));text(i,'x'..row.quantity..' | '..(row.entered_cost~=nil and money(row.entered_cost) or '-'))end
 end
end
local function prices_needed(i,r,P,c,def)
 local missing=0;for _,row in ipairs(r.rows)do if row.entered_cost==nil then missing=missing+1 end end
 if not P.price(c,r.mode,def.result_id)then missing=missing+1 end
 if missing>0 or r.fees==nil then
  local label='Prices needed: '..missing
  if r.fees==nil then label=label..' | AH fees needed'end
  if missing>0 then label=label..' (- = unpriced)'end
  text(i,label)
 end
 for _,warning in ipairs(r.warnings)do text(i,warning)end
 if not r.output_units then text(i,'Output quantity unknown; check the recipe yield.')end
end
local function price_editor(i,ctx,P,kind,id,label,key)
 local p=P.price(ctx.config,kind,id);local editkey=kind..'|'..id;local e=P.edits[editkey]
 if not e then e={total={p and p.total or -1},units={p and p.units or 1}};P.edits[editkey]=e end
 text(i,label..': '..(p and money(p.unit)..' each' or 'Unknown'))
 if p then text(i,(p.label or p.origin or 'manual_price')..' | '..date(p.seen))end
 field(i,'InputInt','Total gil (-1 unset)',key..'_total',e.total)
 field(i,'InputInt','Items covered',key..'_units',e.units)
 if button(i,'Save price','save_'..key)then
  if valid(e.total[1],0,999999999) and valid(e.units[1],1,9999999)then save(ctx,P.set_price(ctx.config,kind,id,e.total[1],e.units[1],os.time()));e.error=nil
  else e.error='Enter a nonnegative total and a positive whole item quantity.'end
 end
 if button(i,'Clear price','clear_'..key)then save(ctx,P.clear_price(ctx.config,kind,id));P.edits[editkey]=nil end
 if e.error then text(i,e.error)end
 if kind=='buy'then
  local observer=require('purchase_price_observer');local enabled={observer.enabled(ctx.config)}
  if field(i,'Checkbox','Use prices you last paid',key..'_recent',enabled)then save(ctx,observer.set_enabled(ctx.config,enabled[1]))end
  local last=observer.read(ctx.config,id)
  if last then
   text(i,'You last paid: '..last.total..' gil for '..last.quantity..' items ('..money(last.unit)..' each) | '..date(last.at))
   if button(i,'Clear last-paid reference','clear_observed_'..key)then save(ctx,observer.clear(ctx.config,id))end
  else text(i,'No saved purchase reference for this item.')end
  text(i,'Your successful AH purchases only; latest per ingredient, up to 10 ingredients. New entries replace the oldest. These are past prices, not current quotes. No AH history/lookups. Manual prices take priority.')
  for _,q in ipairs(P.vendor_quotes(ctx.config,id))do
   if button(i,'Use quote: '..q.label..' ('..q.price..' each)','quote_'..key..'_'..q.key)then save(ctx,P.use_vendor_quote(ctx.config,id,q.key));P.edits[editkey]=nil end
  end
 end
 text(i,'Stack example: total 600, items 12 = 50 gil each. Clearing an entered buy price restores an enabled last-paid reference or available NPC reference in the ingredient estimate. Explicit 0 is a known free price. Vendor quotes are buy costs, never NPC resale values.')
end
local function lots_editor(i,ctx,P,id,key)
 local p=P.ensure(ctx.config);local editkey='lot|'..id;local e=P.edits[editkey] or {quantity={0},total={-1}};P.edits[editkey]=e
 text(i,'Recorded purchases')
 text(i,'Actual purchase records, separate from entered price estimates. Remaining quantities are maintained manually.')
 field(i,'InputInt','Items purchased',key..'_lot_qty',e.quantity)
 field(i,'InputInt','Total actually paid',key..'_lot_paid',e.total)
 if button(i,'Record purchase','lot_add_'..key)then
  if P.record_purchase(ctx.config,id,e.quantity[1],e.total[1],os.time())then ctx.save();e.quantity={0};e.total={-1};e.error=nil
  else e.error='Enter a positive quantity and a nonnegative total actually paid.'end
 end
 if e.error then text(i,e.error)end
 for _,lot in ipairs(type(p.lots[tostring(id)])=='table' and p.lots[tostring(id)] or {})do
  if type(lot)=='table' and valid(lot.id,1,2147483647) and valid(lot.quantity,1,9999999) and valid(lot.remaining,0,lot.quantity) and valid(lot.total,0,999999999)then
   text(i,'Lot '..lot.id..': '..lot.quantity..' for '..lot.total..' gil | '..money(lot.total/lot.quantity)..' each | '..date(lot.seen))
   if button(i,'Use lot price as buy estimate','lot_price_'..key..'_'..lot.id)then save(ctx,P.set_price(ctx.config,'buy',id,lot.total,lot.quantity,lot.seen,'manual_purchase_price','Recorded lot '..lot.id));P.edits['buy|'..id]=nil end
   local remaining={lot.remaining}
   if field(i,'InputInt','Recorded quantity remaining',key..'_remain_'..lot.id,remaining)then save(ctx,P.set_remaining(ctx.config,id,lot.id,remaining[1]))end
  else text(i,'An invalid saved lot was ignored; its cost is unknown.')end
 end
 if type(p.lot_history[tostring(id)])=='table' and #p.lot_history[tostring(id)]>0 and button(i,'Undo last lot edit','lot_undo_'..key)then save(ctx,P.undo_lots(ctx.config,id))end
end
local function calculations(i,r,P,c)
 i.Separator();text(i,'Calculation details')
 text(i,'Potential revenue: '..money(r.revenue)..' | allocated selling fees: '..money(r.fees))
 for _,scenario in ipairs({{'Entered-price',r.entered_cost,r.entered_net},{'Recorded-lot',r.lot_cost,r.lot_net},{'Buy-everything restock',r.restock_cost,r.restock_net}})do
  text(i,scenario[1]..' cost: '..money(scenario[2])..' | net: '..money(scenario[3])..' | per synth: '..money(scenario[3] and scenario[3]/r.batches))
 end
 for _,row in ipairs(r.rows)do text(i,row.name..' x'..row.quantity..' | entered cost '..money(row.entered_cost)..' | lot basis '..money(row.lot_cost)..' | recorded units '..row.lots.units..' / '..row.quantity..(row.caught and ' | caught: zero cash outlay' or ''))end
 if r.raw_id then
  text(i,'Sell selected input raw: '..money(r.raw_proceeds)..' net for '..tostring(r.raw_units)..' units')
  text(i,'Crafting gain over raw sale: '..money(r.vs_raw_entered)..' at entered prices | '..money(r.vs_raw_lots)..' at recorded lot basis')
  text(i,'Raw acquisition cost is common to both choices and cancels. Zero cash outlay can still be worse than selling raw. Buy-everything restock includes the raw input buy price.')
 end
 text(i,'Unknown prices, fees or insufficient lot coverage keep dependent results unknown. Explicit zero is allowed. NQ-only successful synths; failures, HQ, travel and time are not modeled. No AH import, inventory reconciliation, automatic consumption or realized-profit claims.')
end
function U.draw(i,ctx,def,key,open,P)
 local owner=tostring(type(ctx.config.mog_rank)=='table' and ctx.config.mog_rank.owner or '')
 if P.config~=ctx.config or P.owner~=owner then P.reset();P.config=ctx.config;P.owner=owner end
 if not open and not i.CollapsingHeader('Profit preview##'..key,0)then return end
 P.views=P.views or {};local s=P.views[key] or {price={0}};P.views[key]=s
 local scoped=type(i.PushID)=='function' and type(i.PopID)=='function';if scoped then i.PushID('profit:'..owner..':'..key)end
 require('recipe_costs').details(i,ctx.config,def,key..'_profit')
 local r=P.calculate(ctx.config,def,key);summary(i,r);prices_needed(i,r,P,ctx.config,def);i.Separator();ingredients(i,r)
 if ctx.open_profit_ranking and button(i,'Ranked opportunities','ranked_'..key)then ctx.open_profit_ranking()end
 if button(i,s.details and 'Hide details' or 'Details','details_'..key)then s.details=not s.details end
 if s.details then
  i.Separator();local o=P.options(ctx.config,key,def)
  if field(i,'InputInt','Synth batches (1-999)',key..'_batches',o.batches)then o.batches[1]=math.max(1,math.min(999,o.batches[1]));ctx.save()end
  if field(i,'Combo','Sell output via',key..'_mode',o.sale_mode,'NPC resale price\0Manual AH sale price\0\0')then ctx.save()end
  local candidates={};local labels={'No raw-item comparison'};local selected={0}
  for _,row in ipairs(r.rows)do if row.id~=tonumber(def.crystal)then candidates[#candidates+1]=row.id;labels[#labels+1]=row.name;if o.raw_item[1]==row.id then selected[1]=#candidates end end end
  if field(i,'Combo','Compare selling this input raw',key..'_raw',selected,table.concat(labels,'\0')..'\0\0')then o.raw_item[1]=candidates[selected[1]] or 0;o.caught[1]=false;require('recipe_costs').touch(ctx.config);ctx.save()end
  if o.raw_item[1]~=0 then if field(i,'Checkbox','I caught / obtained this raw input with zero gil outlay',key..'_caught',o.caught)then ctx.save()end end
  if o.sale_mode[1]==1 then
   if field(i,'InputInt','Output AH fee total (-1 unknown)',key..'_fee',o.ah_fee)then o.ah_fee[1]=math.max(-1,o.ah_fee[1]);require('recipe_costs').touch(ctx.config);ctx.save()end
   if field(i,'InputInt','Synths covered by output fees',key..'_fee_synths',o.ah_fee_synths)then o.ah_fee_synths[1]=math.max(1,math.min(999,o.ah_fee_synths[1]));require('recipe_costs').touch(ctx.config);ctx.save()end
   if o.raw_item[1]~=0 then
    if field(i,'InputInt','Raw-input AH fee total (-1 unknown)',key..'_raw_fee',o.raw_ah_fee)then o.raw_ah_fee[1]=math.max(-1,o.raw_ah_fee[1]);ctx.save()end
    if field(i,'InputInt','Synths covered by raw-input fees',key..'_raw_fee_synths',o.raw_fee_synths)then o.raw_fee_synths[1]=math.max(1,math.min(999,o.raw_fee_synths[1]));ctx.save()end
   end
   text(i,'Fees are prorated by synths covered. AH prices are estimates, not sale guarantees.')
  end
  i.Separator()
  local mode=o.sale_mode[1]==1 and 'ah_sell' or 'npc_sell'
  local editors={{kind=mode,id=def.result_id,label='Output sale price',choice='output'}}
  if o.raw_item[1]~=0 then editors[#editors+1]={kind=mode,id=o.raw_item[1],label='Raw input sale price',choice='raw'}end
  for _,row in ipairs(r.rows)do editors[#editors+1]={kind='buy',id=row.id,label=row.name..' buy price',choice='buy:'..row.id}end
  local names={};for _,e in ipairs(editors)do names[#names+1]=e.label end
  if s.price_choice then
   s.price[1]=0;for n,e in ipairs(editors)do if e.choice==s.price_choice then s.price[1]=n-1;break end end
  else s.price[1]=math.max(0,math.min(#editors-1,s.price[1]))end
  field(i,'Combo','Price / purchase record',key..'_editor',s.price,table.concat(names,'\0')..'\0\0')
  local e=editors[s.price[1]+1];s.price_choice=e.choice;tip(i,e.label)
  local editor_key=key..'_'..e.kind..'_'..e.id
  price_editor(i,ctx,P,e.kind,e.id,e.label,editor_key)
  if e.kind=='buy'then i.Separator();lots_editor(i,ctx,P,e.id,editor_key)end
  calculations(i,P.calculate(ctx.config,def,key),P,ctx.config)
 end
 if scoped then i.PopID()end
end
return U
