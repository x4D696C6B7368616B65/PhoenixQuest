-- Read-only current-character holdings; never infer earned/spent/deposited totals.
local M={item_id=1875,max_age=60}
local Fame=require('fame')
local Inventory=require('inventory')
local function integer(n,a,b)return type(n)=='number'and n==n and n%1==0 and n>=a and n<=b end
function M.snapshot(core,settings,config,counts,observed,counter,at,now)
 if type(config)~='table'or type(config.mog_rank)~='table'or type(counts)~='table'
  or type(observed)~='table'or not integer(counter,0,4294967295)
  or not integer(at,0,4102444800)or not integer(now,0,4102444800)or now<at or now-at>M.max_age then return nil end
 local live=Fame.context(core,settings)
 if not live or live.owner~=config.mog_rank.owner or live.owner~=observed.owner or live.zone~=observed.zone then return nil end
 local ok,current=pcall(function()return core:GetMemoryManager():GetInventory():GetContainerUpdateCounter()end)
 if not ok or current~=counter then return nil end
 local after=Fame.context(core,settings)
 if not after or after.owner~=live.owner or after.zone~=live.zone or after.owner~=config.mog_rank.owner then return nil end
 return counts
end
function M.view(ctx)
 if type(ctx)~='table'or type(ctx.treasure_holdings_snapshot)~='function'then return {known=false}end
 local ok,counts=pcall(ctx.treasure_holdings_snapshot)
 if not ok or type(counts)~='table'or type(counts._unavailable)~='table'or type(counts._locations)~='table'then return {known=false}end
 local total=counts[M.item_id]or 0
 if not integer(total,0,2147483647)then return {known=false}end
 local locations=counts._locations[M.item_id]
 if locations~=nil and type(locations)~='table'then return {known=false}end
 local sum=0;local names={}
 for _,bag in ipairs(Inventory.bags)do
  local n=locations and locations[bag[1]]
  if n~=nil then
   if not integer(n,1,2147483647)then return {known=false}end
   sum=sum+n;names[#names+1]=bag[2]..':'..n
  end
 end
 if sum~=total then return {known=false}end
 return {known=true,count=total,partial=#counts._unavailable>0,locations=table.concat(names,' ')}
end
function M.draw(i,ctx)
 local v=M.view(ctx);local line='Ancient Beastcoins in bags: unknown'
 if v.known then line='Ancient Beastcoins in bags: '..tostring(v.count)..(v.partial and ' observed (partial)'or '')end
 i.TextWrapped(line)
 if i.IsItemHovered and i.BeginTooltip and i.EndTooltip and i.IsItemHovered()then
  i.BeginTooltip()
  if v.known then
   i.TextWrapped(v.locations~=''and v.locations or 'None in the currently available bags.')
   if v.partial then i.TextWrapped('Some bags are unavailable; the full total is unknown.')end
  end
  i.TextWrapped('Current character only. Deposited balance and lifetime earnings are not included.')
  i.EndTooltip()
 end
 return v
end
return M
