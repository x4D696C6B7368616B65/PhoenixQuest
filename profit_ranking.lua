-- Read-only opportunity estimates. No transactions, history capture, or config defaults.
local M={}
local Costs=require('recipe_costs')
local RF=require('recipe_filter')
local Inventory=require('inventory')
local cache,index,index_data
local function tab(v)return type(v)=='table' and v or {}end
local function integer(v,lo,hi)return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
local function one(t,k)local v=tab(t)[k];return type(v)=='table' and v[1] or nil end
local function price(c,kind,id)
 local r=tab(tab(tab(c.profit).prices)[kind])[tostring(id)]
 if type(r)~='table' or not integer(r.total,0,999999999) or not integer(r.units,1,9999999) then return nil end
 -- Sale estimates are explicitly entered, never inferred from buy quotes/history.
 if r.origin~=nil and r.origin~='manual_price' then return nil end
 return {unit=r.total/r.units,total=r.total,units=r.units,seen=r.seen,origin='manual_price'}
end
local function level(c,craft)
 if one(c.craft_override,craft)==true then
  local n=one(c.craft_levels,craft);return integer(n,0,110) and n or nil
 end
 local n=RF.live[craft];return integer(n,0,110) and n or nil
end
local function valid_items(d)
 if type(d.items)~='table' then return false end
 local seen,any={},false
 for key,q in pairs(d.items)do local id=tonumber(key)
  if not integer(id,1,65535) or not integer(q,1,99999) or seen[id] and seen[id]~=q then return false end
  seen[id]=q;any=true
 end
 return any and (not d.crystal or seen[tonumber(d.crystal)]~=nil)
end
function M.availability(c,d,counts,valid)
 if valid==nil then valid=valid_items(d) end
 if not valid then return {eligible=false,known=false,ready=false,main_ready=false,label='Recipe ingredients invalid'}end
 local known,eligible=true,true
 for craft,cap in pairs(tab(d.skills))do
  local n=level(c,craft)
  if not integer(cap,0,110) or n==nil then known=false;eligible=false
  elseif cap>n+((craft==d.craft and one(c.craft_support,craft)==true) and 8 or 5)then eligible=false end
 end
 if next(tab(d.skills))==nil then known=false;eligible=false end
 local mode=one(c.craft_enabled_mode,d.craft) or 0;local live=RF.live[d.craft]
 local enabled=mode==1 or mode~=2 and integer(live,1,110)
 local ability=(not d.key_item or d.key_item==0) and true or RF.abilities[d.key_item]
 if ability~=true then eligible=false end
 local _,ready,main=Inventory.requirements(d.items,counts,d.mode)
 local label=not known and 'Skills unknown' or ability==nil and 'Key item unknown' or ability==false and 'Key item needed'
  or not enabled and 'Craft disabled' or not eligible and 'Outside skill range' or counts==nil and 'Inventory unknown'
  or main and 'Ready in inventory' or ready and 'Owned: move items' or 'Needs ingredients'
 return {eligible=eligible and enabled,known=known,ability=ability,ready=counts~=nil and ready or false,main_ready=counts~=nil and main or false,label=label}
end
local function copy(t)local r={};for _,v in ipairs(t)do r[#r+1]=v end;return r end
local function append(t,v)t[#t+1]=v end
local function value(revenue,fee,cost)
 if revenue==nil or fee==nil or cost==nil then return nil end
 return revenue-fee-cost
end
function M.calculate(c,d,key,counts)
 local costs=Costs.summary(c,d)
 local opts=tab(tab(tab(c.profit).recipes)[key])
 local candidates={};local by_id={}
 for _,r in ipairs(costs.rows)do by_id[r.id]=r;if not r.crystal then candidates[#candidates+1]=r.id end end
 local raw=one(opts,'raw_item')
 if raw==nil and #candidates==1 then raw=candidates[1] end
 if not integer(raw,1,65535) or not by_id[raw] or by_id[raw].crystal then raw=nil end
 local rawrow=raw and by_id[raw]
 local rawprice=raw and price(c,'npc_sell',raw)
 local other=costs.valid and 0 or nil
 local input_missing,other_missing={},{}
 for _,r in ipairs(costs.rows)do
  if r.cost==nil then append(input_missing,'Buy: '..r.name) end
  if r.id~=raw then
   if r.cost==nil then other=nil;append(other_missing,'Buy: '..r.name)
   elseif other~=nil then other=other+r.cost end
  end
 end
 if not costs.valid then append(input_missing,'Recipe ingredients invalid');append(other_missing,'Recipe ingredients invalid')end
 local result={key=key,definition=d,costs=costs,cost=costs.cost,raw_id=raw,raw_name=rawrow and rawrow.name,
  raw_quantity=rawrow and rawrow.quantity,raw_npc_price=rawprice,
  raw_npc=rawprice and rawrow and rawprice.unit*rawrow.quantity or nil,other_cost=raw and other or nil,
  availability=M.availability(c,d,counts,costs.valid),channels={}}
 local yield=integer(d.yield_count,1,99999) and d.yield_count or nil
 result.output_units=yield
 for _,channel in ipairs({'npc','ah'})do
  local output=price(c,channel=='npc' and 'npc_sell' or 'ah_sell',d.result_id)
  local fee=0
  if channel=='ah' then
   local total,n=one(opts,'ah_fee'),one(opts,'ah_fee_synths');if n==nil then n=1 end
   fee=integer(total,0,999999999) and integer(n,1,999) and total/n or nil
  end
  local revenue=output and yield and output.unit*yield or nil
  local net_missing=copy(input_missing);local extra_missing=copy(other_missing)
  local common={}
  if not output then append(common,channel=='npc' and 'NPC output sale price' or 'AH output sale estimate')end
  if not yield then append(common,'NQ output quantity')end
  if fee==nil then append(common,'AH listing fee')end
  for _,s in ipairs(common)do append(net_missing,s);append(extra_missing,s)end
  if not raw then append(extra_missing,'Choose raw input in recipe details')
  elseif not rawprice then append(extra_missing,'Raw NPC sale price: '..rawrow.name)end
  local retained=raw and value(revenue,fee,other) or nil
  result.channels[channel]={output=output,revenue=revenue,fee=fee,net=value(revenue,fee,costs.cost),
   retained=retained,extra=retained~=nil and result.raw_npc~=nil and retained-result.raw_npc or nil,
   missing_net=net_missing,missing_extra=extra_missing}
 end
 return result
end
local function scalars(c,ctx,data)
 local p=tab(c.profit);local out={c,ctx.state and ctx.state.owner or false,tab(c.mog_rank).owner or false,data,
  Costs.revision(c),Costs.price_map(c),c.vendor_quotes or false,p.prices or false,tab(p.prices).npc_sell or false,
  tab(p.prices).ah_sell or false,p.recipes or false}
 for _,craft in ipairs(RF.crafts)do
  out[#out+1]=RF.live[craft] or false
  for _,key in ipairs({'craft_override','craft_levels','craft_support','craft_enabled_mode'})do out[#out+1]=one(c[key],craft) or false end
 end
 return out
end
local function same(a,b)if not b or #a~=#b then return false end;for n,v in ipairs(a)do if v~=b[n]then return false end end;return true end
local function map(t)local r={};for k,v in pairs(t or {})do if type(v)=='number' or type(v)=='boolean'then r[k]=v end end;return r end
local function eqmap(a,b)if not b then return false end;for k,v in pairs(a or {})do if (type(v)=='number' or type(v)=='boolean') and b[k]~=v then return false end end;for k,v in pairs(b)do if not a or a[k]~=v then return false end end;return true end
function M.reset()cache=nil;index=nil;index_data=nil end
function M.rows(ctx,options,data)
 options=options or {};data=data or require('recipes');local c=ctx.config
 local who=tab(c.mog_rank).owner
 local host_context=ctx.state~=nil or ctx.recommendation_ready~=nil
 if host_context and (ctx.recommendation_ready==false or type(ctx.state)~='table' or type(ctx.state.owner)~='string' or ctx.state.owner=='' or ctx.state.owner~=who) then
  cache=nil;return {ranked={},unpriced={},by_key={},max_abs=0,excluded=0,blocked='Waiting for current character context.'}
 end
 local key=scalars(c,ctx,data);local counts=ctx.counts;local main=Inventory.main(counts)
 if not cache or not same(key,cache.key) or cache.have_counts~=(counts~=nil) or not eqmap(counts,cache.counts)
  or not eqmap(main,cache.main) or not eqmap(RF.abilities,cache.abilities)then
  if index_data~=data then
   index={};index_data=data
   for id,d in pairs(data)do if type(d)=='table' and d.kind=='craft' then index[#index+1]={key=id,definition=d}end end
  end
  cache={key=key,rows={},counts=map(counts),main=map(main),have_counts=counts~=nil,abilities=map(RF.abilities),views={}}
 end
 local channel=options.channel=='ah' and 'ah' or 'npc';local metric=options.metric=='extra' and 'extra' or 'net'
 local craft=options.craft or 'All crafts';local availability=integer(options.availability,0,3) and options.availability or 0
 local viewkey=channel..'|'..metric..'|'..craft..'|'..availability
 if cache.views[viewkey]then return cache.views[viewkey]end
 local result={ranked={},unpriced={},by_key={},max_abs=0,excluded=0,channel=channel,metric=metric}
 for _,item in ipairs(index)do
  if craft=='All crafts' or item.definition.craft==craft then
   local r=cache.rows[item.key];local a=r and r.availability or M.availability(c,item.definition,counts)
   local show=availability==3 or a.eligible and (availability==0 or availability==1 and a.main_ready or availability==2 and a.ready)
   if show then
    if not r then r=M.calculate(c,item.definition,item.key,counts);cache.rows[item.key]=r end
    local entry={row=r,value=r.channels[channel][metric],missing=r.channels[channel]['missing_'..metric]}
    append(entry.value~=nil and result.ranked or result.unpriced,entry);result.by_key[r.key]=r
    if entry.value~=nil then result.max_abs=math.max(result.max_abs,math.abs(entry.value))end
   else result.excluded=result.excluded+1 end
  end
 end
 local function name(a,b)
  local an,bn=tostring(a.row.definition.name):lower(),tostring(b.row.definition.name):lower()
  if an~=bn then return an<bn end;return tostring(a.row.key)<tostring(b.row.key)
 end
 table.sort(result.ranked,function(a,b)if a.value~=b.value then return a.value>b.value end;return name(a,b)end)
 table.sort(result.unpriced,name)
 cache.views[viewkey]=result;return result
end
return M
