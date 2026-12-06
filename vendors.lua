local M={data=require('vendor_reference')}
local Sources=require('ingredient_sources')
local Conquest=require('conquest')
function M.ensure(c) c.vendor_quotes=c.vendor_quotes or {} end
function M.key(id,source) return tostring(id)..'|'..source.name..'|'..source.zone end
function M.quote(c,id,source)
 M.ensure(c);return c.vendor_quotes[M.key(id,source)]
end
function M.save(c,id,source,value)
 M.ensure(c)
 if type(value)~='number' or value%1~=0 or value<=0 or value>999999999 then return false end
 c.vendor_quotes[M.key(id,source)]={price=value,seen=os.time()};require('recipe_costs').touch(c);return true
end
function M.clear(c,id,source) M.ensure(c);c.vendor_quotes[M.key(id,source)]=nil;require('recipe_costs').touch(c) end
function M.expand(sources)
 local rows={}
 for _,s in ipairs(sources or {}) do
  for name in s.name:gmatch('[^/]+') do
   local copy={};for k,v in pairs(s) do copy[k]=v end
   copy.name=name:match('^%s*(.-)%s*$');rows[#rows+1]=copy
  end
 end
 return rows
end
function M.location(source)
 local zone=source.zone or 'Location unmapped'
 if source.map then zone=zone..' '..source.map end
 return zone..(source.grid and (' ('..source.grid..')') or source.kind=='BUY' and ' (grid unmapped)' or '')
end
local zone_ids={['Southern San d\'Oria']=230,['Northern San d\'Oria']=231,['Port San d\'Oria']=232,
 ['Bastok Mines']=234,['Bastok Markets']=235,['Port Bastok']=236,['Metalworks']=237,
 ['Windurst Waters']=238,['Windurst Waters (North)']=238,['Windurst Waters (South)']=238,
 ['Windurst Walls']=239,['Port Windurst']=240,['Windurst Woods']=241}
function M.options(config,id,zone)
 local rows={}
 for _,source in ipairs(M.expand(Sources[id])) do
  if source.kind=='BUY' then
   local status,reason=Conquest.vendor(source,config)
   -- Known conditions first; uncertain guild stock is distinct from a locked
   -- regional shop. Resale-only stock should never displace a regular seller.
   local priority=status=='AVAILABLE' and 0 or status=='LOCKED' and 3 or source.stock=='regular' and 1 or 2
   if source.stock=='resale' or source.stock=='limited' then priority=4 end
   rows[#rows+1]={source=source,status=status,reason=reason,priority=priority,here=zone~=nil and (source.zone_id or zone_ids[source.zone])==zone}
  end
 end
 table.sort(rows,function(a,b)
  if a.priority~=b.priority then return a.priority<b.priority end
  if a.here~=b.here then return a.here end
  if a.source.name~=b.source.name then return a.source.name<b.source.name end
  return a.source.zone<b.source.zone
 end)
 return rows
end
function M.hint(option)
 local s=option.source;local d=M.data[s.name]
 return s.name..' | '..M.location(s)..' | '..option.status..'\n'..option.reason
  ..(s.location_note and ('\n'..s.location_note) or '')
  ..(s.stock_note and ('\n'..s.stock_note) or '')
  ..'\nHours: '..(d and d.hours or 'Unknown')..' | Holiday: '..(d and d.holiday or 'Unknown')
end
function M.price(c,id,source,qty)
 local q=M.quote(c,id,source);qty=qty or 1
 if q then return string.format('Saved quote: %d gil each | x%d = %d gil',q.price,qty,q.price*qty),'saved' end
 local d=M.data[source.name];local p=d and d.prices[id]
 if not p then return 'Price: unknown','unknown' end
 if p.kind=='guild' then
  return string.format('Guild reference: %d-%d gil each | x%d = %d-%d gil',p.min,p.max,qty,p.min*qty,p.max*qty),'guild'
 end
 return string.format('Reference base: %d gil each | x%d = %d gil',p.base,qty,p.base*qty),'base'
end
local edits={}
function M.draw(imgui,ctx,id,source,qty,suffix)
 local price,kind=M.price(ctx.config,id,source,qty)
 imgui.TextWrapped(price)
 local d=M.data[source.name]
 imgui.TextWrapped('Hours: '..(d and d.hours or 'Unknown')..' | Holiday: '..(d and d.holiday or 'Unknown'))
 local p=d and d.prices and d.prices[id]
 if kind=='base' and not (p and p.fixed) then imgui.TextWrapped('Fame/server settings may change this base price.')
 elseif kind=='guild' then imgui.TextWrapped('Theoretical stock-based range; actual Phoenix price/stock unknown.') end
 if d and d.note then imgui.TextWrapped(d.note) end
 local q=M.quote(ctx.config,id,source)
 if q then imgui.TextWrapped('Observed '..os.date('%Y-%m-%d %H:%M',q.seen)..' (computer time); saved manually, not a live price.') end
 local key=M.key(id,source)
 if imgui.CollapsingHeader('Save Phoenix price##'..suffix) then
  edits[key]=edits[key] or {q and q.price or 0}
  imgui.InputInt('Gil per single item##'..suffix,edits[key])
  if imgui.Button('Save quote##'..suffix) then
   if M.save(ctx.config,id,source,edits[key][1]) then ctx.save() end
  end
  imgui.SameLine()
  if imgui.Button('Clear quote##'..suffix) then M.clear(ctx.config,id,source);edits[key]={0};ctx.save() end
  imgui.TextWrapped('Enter the price for ONE item, not a stack. This quote applies only to this item and NPC; it does not change shop availability.')
  if d then imgui.TextWrapped('Reference: '..d.source) end
 end
end
return M
