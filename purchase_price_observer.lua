-- Personal historical purchase references only. No queries, bids, price feeds,
-- accounting lots, inventory consumption, or writes to manual price overrides.
local M={limit=10,ttl=20}
-- Upgrade intake is bounded by the previous release; it is not a retention cap.
local legacy_limit=128
local clock_cache=setmetatable({},{__mode='k'})
local size_cache=setmetatable({},{__mode='k'})
local pending
local epoch=0
local function integer(n,a,b)return type(n)=='number'and n==n and n%1==0 and n>=a and n<=b end
local function owner(c)
 local value=type(c)=='table'and type(c.mog_rank)=='table'and c.mog_rank.owner
 if type(value)~='string'or #value>80 then return nil end
 local id,name=value:match('^(%d+):(.+)$')
 return id and integer(tonumber(id),1,4294967295)and #name>0 and value or nil
end
local function ledger(c)
 local o=owner(c);local p=type(c)=='table'and c.purchase_prices
 if not o or type(p)~='table'or p.version~=1 or p.owner~=o or type(p.items)~='table'or type(p.enabled)~='boolean'or not integer(p.revision,0,2147483647)then return nil,o end
 return p,o
end
local function create(c,o)
 local old=type(c.purchase_prices)=='table'and c.purchase_prices
 local p={version=1,owner=o,enabled=not(old and old.enabled==false),revision=0,items={}}
 c.purchase_prices=p;return p
end
local function bump(p)p.revision=p.revision>=2147483647 and 1 or p.revision+1 end
local function valid(row,id)
 return type(row)=='table'and row.item==id and integer(id,1,65534)and integer(row.total,1,999999999)and integer(row.quantity,1,99)
  and integer(row.at,0,4102444800)and row.source=='own_ah_purchase'and row.proof=='matched_bid_success_v1'
end
local function bounded(p,limit)
 local cached=size_cache[p]
 if not cached or cached.items~=p.items or cached.revision~=p.revision then
  local count=0;for _ in pairs(p.items)do count=count+1;if count>legacy_limit then break end end
  cached={items=p.items,revision=p.revision,count=count};size_cache[p]=cached
 end
 return cached.count<=(limit or M.limit)
end
function M.reset()
 pending=nil;epoch=epoch+1;clock_cache=setmetatable({},{__mode='k'});size_cache=setmetatable({},{__mode='k'})
end
function M.cancel()pending=nil end
function M.enabled(c)
 local p=ledger(c)
 if p then return p.enabled end
 local raw=type(c)=='table'and c.purchase_prices
 return not(type(raw)=='table'and raw.enabled==false)
end
local function current(now)return now==nil and os.time()or now end
local function recent(row,now)return integer(now,0,4102444800)and now>=row.at end
function M.read(c,id,now)
 now=current(now);local p=ledger(c);if not p or not p.enabled or not bounded(p)or not integer(id,1,65534)then return nil end
 local r=p.items[tostring(id)];if not valid(r,id)or not recent(r,now)then return nil end
 return {item=id,total=r.total,quantity=r.quantity,unit=r.total/r.quantity,at=r.at,source=r.source,proof=r.proof}
end
function M.revision(c,now)
 local p,o=ledger(c);now=current(now)
 local base=tostring(o or '')..'|'..tostring(p or false)..'|'..tostring(p and p.revision or 0)..'|'..tostring(M.enabled(c))..'|'..epoch
 if not p or not integer(now,0,4102444800)then return base..'|unknown-time' end
 if not bounded(p)then return base..'|oversized' end
 local cached=clock_cache[c]
 if cached and cached.base==base and now>=cached.now and now<cached.next_due then cached.now=now;return base..'|'..cached.token end
 local next_due=math.huge
 for key,row in pairs(p.items)do
  if valid(row,tonumber(key))then
   local due=now<row.at and row.at or math.huge
   if due>now and due<next_due then next_due=due end
  end
 end
 local token=cached and cached.token+1 or 1
 clock_cache[c]={base=base,now=now,next_due=next_due,token=token}
 return base..'|'..token
end
function M.set_enabled(c,value)
 if type(value)~='boolean'then return false end
 local p,o=ledger(c);if not o then return false end
 M.reset();local created=not p;if not p then p=create(c,o)end
 if p.enabled==value then return created end
 p.enabled=value;bump(p);return true
end
function M.clear(c,id)
 local p=ledger(c);if not p or not integer(id,1,65534)or p.items[tostring(id)]==nil then return false end
 M.reset();p.items[tostring(id)]=nil;bump(p);return true
end
local function context(c,ctx,now)
 local o=owner(c)
 if not o or type(ctx)~='table'or ctx.owner~=o or not integer(ctx.zone,1,65535)or not integer(now,0,4102444800)then return nil end
 return o
end
-- Cleanup is called from the existing observation tick, never from drawing.
function M.prune(c,ctx,now)
 if not context(c,ctx,now)then return false end
 local p=ledger(c);if not p then return false end
 -- Preserve the ten newest valid references from a previous <=128-entry
 -- cache. Reads stay fail-closed until this trusted observation migrates it.
 -- Larger malformed maps are discarded after at most129 size probes; neither
 -- migration nor cleanup touches manual prices or accounting elsewhere.
 if not bounded(p,legacy_limit)then p.items={};bump(p);return true end
 local changed=false;local rows={}
 for key,row in pairs(p.items)do
  if type(key)~='string'or not valid(row,tonumber(key))or not recent(row,now)then p.items[key]=nil;changed=true
  else rows[#rows+1]={key=key,at=row.at}end
 end
 if #rows>M.limit then
  -- Equal timestamps retain the lexically greatest keys, matching receipt
  -- eviction's deterministic lexically-smallest oldest entry.
  table.sort(rows,function(a,b)if a.at~=b.at then return a.at>b.at end;return a.key>b.key end)
  for i=M.limit+1,#rows do p.items[rows[i].key]=nil end
  changed=true
 end
 if changed then bump(p)end
 return changed
end
local function u(s,o,n)local v=0;for i=n-1,0,-1 do v=v*256+s:byte(o+i+1)end;return v end
-- Called only after the existing canonical outgoing parser has accepted this
-- request. Extra c2s validation affects price proof, never commerce counters.
function M.begin(c,request,s,ctx,now)
 M.cancel();local o=context(c,ctx,now)
 if not o or not M.enabled(c)or type(request)~='table'or type(s)~='string'or #s~=60 then return false end
 if u(s,0,2)%512~=0x04E or math.floor(u(s,0,2)/512)*4~=60 or s:byte(5)~=14 or not integer(s:byte(6),0,6)or s:byte(7)~=0 or s:byte(8)~=0 then return false end
 local id,total,choice=u(s,12,2),u(s,8,4),u(s,16,4)
 if not integer(id,1,65534)or not integer(total,1,999999999)or not integer(choice,0,1)
  or request.kind~='ah_buy'or request.item~=id or request.price~=total or request.choice~=choice then return false end
 pending={config=c,account=c.mog_rank,owner=o,zone=ctx.zone,at=now,request=request,item=id,total=total,choice=choice,ledger=c.purchase_prices}
 return true
end
-- Called for a fresh bid response. A receipt always consumes this
-- transient generation, including mismatches/failures. Saved rows never rearm it.
function M.receipt(c,request,s,ctx,now,ingredient)
 local p=pending;pending=nil;local o=context(c,ctx,now)
 if not p or not o or p.config~=c or p.account~=c.mog_rank or p.owner~=o or p.zone~=ctx.zone or p.request~=request
  or p.ledger~=c.purchase_prices or now<p.at or now-p.at>M.ttl or not M.enabled(c)or type(s)~='string'or #s~=60 then return false end
 local id,total,quantity=u(s,12,2),u(s,8,4),u(s,16,4)
 if u(s,0,2)%512~=0x04C or math.floor(u(s,0,2)/512)*4~=60 or s:byte(5)~=14 or s:byte(7)~=1 or s:byte(8)~=0 or id~=p.item or total~=p.total or not integer(quantity,1,99)or(p.choice==1 and quantity~=1)then return false end
 if type(ingredient)~='function'or ingredient(id)~=true then return false end
 M.prune(c,ctx,now)
 local store=ledger(c);if not store then store=create(c,o)end
 if not store.enabled then return false end
 local key=tostring(id);local count,oldest,oldtime=0,nil,nil
 for k,row in pairs(store.items)do
  count=count+1;local at=type(row)=='table'and integer(row.at,0,4102444800)and row.at or -1
  if k~=key and (oldest==nil or at<oldtime or at==oldtime and tostring(k)<tostring(oldest))then oldest,oldtime=k,at end
 end
 if count>=M.limit and store.items[key]==nil and oldest~=nil then store.items[oldest]=nil end
 store.items[key]={item=id,total=total,quantity=quantity,at=now,source='own_ah_purchase',proof='matched_bid_success_v1'};bump(store)
 return true
end
return M
