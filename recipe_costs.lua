-- Local ingredient estimates only: no AH queries, transactions or accounting.
local M={}
local Sources=require('ingredient_sources')
local Vendors=require('vendors')
local Purchases=require('purchase_price_observer')
local revisions=setmetatable({},{__mode='k'})
local contexts=setmetatable({},{__mode='k'})
local source_cache={}
local function integer(v,lo,hi)return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
local function tab(v)return type(v)=='table' and v or {}end
local function money(n)return string.format('%.2f',n)end
function M.touch(c) revisions[c]=(revisions[c] or 0)+1;contexts[c]=nil end
function M.price_map(c)local p=tab(tab(c.profit).prices).buy;return type(p)=='table' and p or false end
function M.revision(c)return tostring(revisions[c] or 0)..'|'..Purchases.revision(c) end
function M.ensure(c)
 c.ui=c.ui or {}
 if type(c.ui.npc_ingredients)~='table' or not integer(c.ui.npc_ingredients[1],0,2)then c.ui.npc_ingredients={0}end
end
local function conditional(s)
 local v=Vendors.data[s.name]
 return not v or v.hours~='All day (reference)' or v.holiday~='None in reference' or s.region~=nil or (s.rank~=nil and s.rank<3) or s.citizen==true or s.uncertain~=nil or s.stock=='resale' or s.stock=='limited'
end
function M.sources(id)
 local raw=Sources[id];local cached=source_cache[id]
 if cached and cached.raw==raw then return cached end
 local result={raw=raw,buy={},other={},classification='unknown'}
 for _,s in ipairs(Vendors.expand(raw))do
  if s.kind=='BUY' then
   local kind=conditional(s) and 'conditional' or 'regular'
   result.buy[#result.buy+1]={source=s,classification=kind}
   if kind=='regular' then result.classification='regular' elseif result.classification=='unknown' then result.classification='conditional' end
  else result.other[#result.other+1]=s end
 end
 table.sort(result.buy,function(a,b)
  if a.classification~=b.classification then return a.classification=='regular' end
  if a.source.name~=b.source.name then return a.source.name<b.source.name end
  return a.source.zone<b.source.zone
 end)
 source_cache[id]=result;return result
end
local function manual(c,id)
 local r=tab(tab(tab(c.profit).prices).buy)[tostring(id)]
 if type(r)~='table' or not integer(r.total,0,999999999) or not integer(r.units,1,9999999)then return nil end
 return {unit=r.total/r.units,origin=type(r.origin)=='string' and r.origin or 'manual_price',label=type(r.label)=='string' and r.label or 'Entered buy price',seen=r.seen,reference=r.origin=='saved_vendor_quote' or r.origin=='npc_reference_base'}
end
local function estimate(c,id,sources)
 local p=manual(c,id);if p then return p end
 local last=Purchases.read(c,id)
 if last then return {unit=last.unit,origin='own_ah_purchase',label='You last paid',seen=last.at,total=last.total,quantity=last.quantity,reference=true} end
 -- Stable regular-supplier order, not cheapest-price or current-availability ranking.
 for _,row in ipairs(sources.buy)do if row.classification=='regular' then
  local s=row.source;local key=Vendors.key(id,s);local q=tab(c.vendor_quotes)[key]
  if type(q)=='table' and integer(q.price,0,999999999)then return {unit=q.price,origin='saved_vendor_quote',label=s.name..' / '..s.zone,seen=q.seen,reference=true}end
 end end
 for _,row in ipairs(sources.buy)do if row.classification=='regular' then
  local s=row.source;local v=Vendors.data[s.name];local ref=tab(tab(v).prices)[id]
  if ref and ref.kind~='guild' and integer(ref.base,0,999999999)then return {unit=ref.base,origin='npc_reference_base',label=s.name..' / '..s.zone,reference=true}end
 end end
end
local function build(c,d)
 local out={known=0,priced=0,total=0,missing=0,rows={},classification='regular',valid=true,reference=false}
 local ids,used={},{}
 if type(d.items)~='table' then out.valid=false else
  for key,qty in pairs(d.items)do
   local id=tonumber(key)
   if not integer(id,1,65535) or not integer(qty,1,99999) or (used[id] and used[id]~=qty)then out.valid=false
   elseif not used[id]then ids[#ids+1]=id;used[id]=qty end
  end
 end
 if #ids==0 then out.valid=false end
 table.sort(ids);local noncrystal=0
 for _,id in ipairs(ids)do
  local source=M.sources(id);local price=estimate(c,id,source);local qty=used[id];local crystal=id==tonumber(d.crystal)
  local row={id=id,name=d.names and (d.names[id] or d.names[tostring(id)]) or ('Item #'..id),quantity=qty,sources=source,price=price,crystal=crystal,cost=price and price.unit*qty or nil}
  out.rows[#out.rows+1]=row;out.total=out.total+1
  if price then out.known=out.known+row.cost;out.priced=out.priced+1;out.reference=out.reference or price.reference else out.missing=out.missing+1 end
  if crystal then out.crystal_cost=row.cost else
   noncrystal=noncrystal+1
   if source.classification=='unknown' then out.classification='unknown'
   elseif source.classification=='conditional' and out.classification~='unknown' then out.classification='conditional' end
  end
 end
 -- A missing crystal ingredient cannot silently become a complete recipe estimate.
 if d.crystal and not used[tonumber(d.crystal)]then out.valid=false end
 if noncrystal==0 then out.classification='unknown' end
 out.complete=out.valid and out.missing==0
 if not out.valid then out.classification='unknown';out.complete=false end
 out.cost=out.complete and out.known or nil
 out.per_output=out.cost and integer(d.yield_count,1,99999) and out.cost/d.yield_count or nil
 return out
end
function M.summary(c,d)
 local owner=tab(c.mog_rank).owner or false
 local prices=M.price_map(c)
 local quotes=c.vendor_quotes or false
 local purchase_revision=Purchases.revision(c)
 local cache=contexts[c]
 if not cache or cache.owner~=owner or cache.prices~=prices or cache.quotes~=quotes or cache.purchase_revision~=purchase_revision then
  cache={owner=owner,prices=prices,quotes=quotes,purchase_revision=purchase_revision,rows=setmetatable({},{__mode='k'})};contexts[c]=cache
 end
 local r=cache.rows[d]
 if not r or r.items~=d.items or r.names~=d.names or r.crystal~=d.crystal or r.yield_count~=d.yield_count then
  r={items=d.items,names=d.names,crystal=d.crystal,yield_count=d.yield_count,value=build(c,d)};cache.rows[d]=r
 end
 return r.value
end
function M.visible(c,d,mode)
 if d.kind~='craft' or mode==nil or mode==0 then return true end
 local k=M.summary(c,d).classification
 return k=='regular' or mode==1 and k=='conditional'
end
function M.label(r)
 if not r.valid then return 'Ingredient cost unknown' end
 if r.complete then return 'Est. '..money(r.cost)..' gil/synth' end
 if r.priced==0 then return 'Cost unknown · '..r.missing..' unpriced' end
 return 'Est. '..money(r.known)..' gil + '..r.missing..' unpriced'
end
function M.source_label(r)
 return r.classification=='regular' and 'Regular NPC routes' or r.classification=='conditional' and 'Conditional NPC routes' or 'NPC sources incomplete'
end
function M.less(c,a,b,values)
 local ar=values and values[a] or a.definition.kind=='craft' and M.summary(c,a.definition) or nil
 local br=values and values[b] or b.definition.kind=='craft' and M.summary(c,b.definition) or nil
 local ac=ar and (ar.complete and 0 or ar.priced>0 and ar.valid and 1 or 2) or 3
 local bc=br and (br.complete and 0 or br.priced>0 and br.valid and 1 or 2) or 3
 if ac~=bc then return ac<bc end
 if ac==0 and ar.cost~=br.cost then return ar.cost<br.cost end
 local an,bn=a.definition.name:lower(),b.definition.name:lower()
 if an==bn then return a.key<b.key end;return an<bn
end
local origins={manual_price='Manual entry',manual_purchase_price='Recorded purchase (manual)',saved_vendor_quote='Saved NPC quote',npc_reference_base='NPC reference',own_ah_purchase='Own AH purchase'}
local function date(n)return integer(n,0,9999999999) and os.date('!%Y-%m-%d',n) or 'date unknown' end
function M.details(i,c,d,key)
 local r=M.summary(c,d)
 i.TextWrapped(M.label(r)..' | '..M.source_label(r))
 if not i.CollapsingHeader('Ingredient costs / sources##cost_'..key)then return end
 i.TextWrapped('Per successful NQ synth. Estimates only; no AH lookup. Crystal included in cost, excluded from NPC-route filter. Hours, stock and access are not guaranteed.')
 for _,row in ipairs(r.rows)do
  i.TextWrapped(row.name..' x'..row.quantity..': '..(row.cost and money(row.cost)..' gil' or 'Unpriced')..(row.crystal and ' (crystal)' or ''))
  if row.price then
   local p=row.price;i.TextWrapped((p.reference and 'Reference: ' or 'Selected price: ')..p.label..' | '..(origins[p.origin] or 'Entered price')..(p.seen and ' | '..date(p.seen) or ''))
  end
  local options=Vendors.options(c,row.id);local first=options[1]
  if first then
   local reason=first.reason;local classification=conditional(first.source) and 'conditional' or 'regular'
   i.TextWrapped('NPC: '..first.source.name..' | '..Vendors.location(first.source)..' | '..classification)
   local v=Vendors.data[first.source.name];i.TextWrapped('Hours: '..(v and v.hours or 'Unknown')..' | Holiday: '..(v and v.holiday or 'Unknown'))
   i.TextWrapped(reason..' | '..(#row.sources.buy>1 and tostring(#row.sources.buy-1)..' more in Vendors' or 'See Vendors for hours/prices'))
  elseif #row.sources.other>0 then
   local s=row.sources.other[1];i.TextWrapped(tostring(s.kind)..': '..s.name..' | '..Vendors.location(s))
  else i.TextWrapped('Obtain source unknown. Enter a known buy price in Profit.') end
 end
 if r.per_output then i.TextWrapped('Est. '..money(r.per_output)..' gil per NQ output item.')end
 i.TextWrapped('Price entry: Profit > Details > Price / purchase record. For crystals, enter stack total and items covered. Saved prices are historical; failure/HQ/time costs excluded.')
end
return M
