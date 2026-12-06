local R=require('mog_rank');local S=require('mastery');local Clock=require('rank_clock');local P=require('packet_event')
local Prices=require('purchase_price_observer')
local M={};local int,u=S.integer,S.u
local kinds={'mail','npc_sell','npc_buy','guild_sell','guild_buy','ah_buy','ah_list','ah_denied'}
local function add(t,k,n)t[k]=math.min(9007199254740991,(t[k] or 0)+(n or 1))end
function M.reset()Prices.reset();M.owner=nil;M.zone=nil;M.config=nil;M.account=nil;M.pending={};M.shop={};M.guild_buy={};M.guild_sell={};M.seen={};M.wallet=nil;M.wire=nil;M.ordinal=0;M.generation=0;M.time=nil;M.tick=nil;M.flush=nil end
-- Receipt counts and amount evidence have independent lifetimes. A failed amount
-- witness must not discard a later valid Sell receipt or pay its XP twice.
local function taint(reason)
 for _,key in ipairs({'npc_sell','appraisal'})do local p=M.pending[key];if p and not p.reason then p.reason=reason end end
end
function M.ingress_begin()
 M.ordinal=M.ordinal+1
 local p=M.pending.npc_sell
 if p and p.witness and not p.reason and M.ordinal>p.witness.ordinal+1 then p.reason='receipt_pair_interrupted'end
end
function M.rejected(direction,snapshot,reason)
 -- A captured flagged chat cannot write the wallet. Revalidate a new plain
 -- copy, keeping modified bytes intact; never reread or dispatch the host event.
 if direction=='in'and reason=='injected/blocked'and type(snapshot)=='table'and (snapshot.injected==true or snapshot.blocked==true)then
  local chat=P.read({id=snapshot.id,size=snapshot.size,data=snapshot.data,data_modified=snapshot.data_modified,injected=false,blocked=false})
  if chat and chat.id==0x017 and chat.size>=24 and chat.size<=176 then
   local p=M.pending.npc_sell
   if p and p.witness and not p.reason then p.reason='receipt_pair_interrupted'end
   return
  end
 end
 Prices.cancel()
 taint('invalid_event');M.wire=nil
 if direction=='out'then M.pending.appraisal=nil end
end
local migrated=setmetatable({},{__mode='k'})
local function migrate(row)
 if row.npc_sale_proof==nil then
  local old=type(row.gil)=='table' and row.gil.npc_sell
  row.npc_sale_proof={version=1,legacy_gil=int(old,0,9007199254740991)and old or 0,confirmed_gil=0}
 end
end
function M.npc_proof(row)
 local p=type(row)=='table'and row.npc_sale_proof
 local total=type(row)=='table'and type(row.gil)=='table'and row.gil.npc_sell;if total==nil then total=0 end
 if type(p)=='table'and p.version==1 and int(p.legacy_gil,0,9007199254740991)and int(p.confirmed_gil,0,9007199254740991)and int(total,0,9007199254740991)and total==math.min(9007199254740991,p.legacy_gil+p.confirmed_gil)then return p end
end
M.reset()
function M.ensure(c)
 local p=R.ensure(c);if type(p.commerce)~='table'then p.commerce={}end;local g=p.commerce
 for _,k in ipairs({'counts','gil','units','credits','denied','days','recent'})do if type(g[k])~='table'then g[k]={}end end
 -- Old transaction counts are not item quantities. Preserve verified units only.
 if not int(g.npc_unknown_units,0,9007199254740991)then
  g.npc_unknown_units=not int(g.units.npc_sell,0,9007199254740991) and (int(g.counts.npc_sell,0,9007199254740991) and g.counts.npc_sell or 0) or 0
 end
 if not int(g.npc_unpriced,0,9007199254740991)then g.npc_unpriced=0 end
 for _,k in ipairs(kinds)do for _,map in ipairs({g.counts,g.gil,g.units})do if not int(map[k],0,9007199254740991)then map[k]=0 end end end
 for _,k in ipairs({'flow_in','flow_out','seconds','successful'})do if not int(g[k],0,9007199254740991)then g[k]=0 end end
 if not migrated[g]then
  migrate(g)
  local keys={};for key in pairs(g.days)do keys[#keys+1]=key end;table.sort(keys)
  while #keys>90 do g.days[table.remove(keys,1)]=nil end
  for _,key in ipairs(keys)do if type(g.days[key])=='table'then migrate(g.days[key])end end
  migrated[g]=true
 end
 if type(g.enabled)~='table' or type(g.enabled[1])~='boolean'then g.enabled={true}end
 return g
end
local function ready(c,ctx,now)
 local account=R.ensure(c);local owner=account.owner
 if c~=M.config or account~=M.account or owner~=M.owner or ctx and ctx.zone~=M.zone or M.time and int(now,0,4102444800)and now<M.time then
  M.reset();M.config=c;M.account=account;M.owner=owner;M.zone=ctx and ctx.zone
 end
 if not ctx or type(owner)~='string' or ctx.owner~=owner or not int(now,0,4102444800) or not M.ensure(c).enabled[1]then M.reset();return false end
 M.time=now;return true
end
local function day(g,now)
 local key=Clock.day(now);local d=g.days[key]
 if not d then d={counts={},gil={},flow_in=0,flow_out=0,seconds=0};g.days[key]=d end
 migrate(d)
 local keys={};for k in pairs(g.days)do keys[#keys+1]=k end;table.sort(keys)
 while #keys>90 do g.days[table.remove(keys,1)]=nil end
 return d
end
local ingredients
function M.ingredient(id)
 if not ingredients then ingredients={};for _,r in pairs(require('recipes'))do for item in pairs(r.items or {})do ingredients[tonumber(item)]=true end end end
 return ingredients[id]==true
end
local function record(c,kind,id,quantity,amount,now,choice,reason)
 local g=M.ensure(c);local d=day(g,now);g.since=g.since or now
 add(g.counts,kind);add(d.counts,kind);add(g.units,kind,quantity or 0)
 if amount~=nil then
  local gp,dp=kind=='npc_sell'and M.npc_proof(g),kind=='npc_sell'and M.npc_proof(d)
  add(g.gil,kind,amount);add(d.gil,kind,amount)
  if gp then add(gp,'confirmed_gil',amount)end;if dp then add(dp,'confirmed_gil',amount)end
 elseif kind=='npc_sell'then add(g,'npc_unpriced')end
 local eligible=true
 if kind=='ah_denied'then
  local key=tostring(id)..':'..tostring(choice);local last=g.denied[key]
  eligible=not last or now-last>=60
  if eligible then add(g.credits,'bidder');g.denied[key]=now end
  for k,at in pairs(g.denied)do if now-at>=60 then g.denied[k]=nil end end
 else
  g.successful=g.successful+1
  if kind=='ah_list' or kind=='npc_sell' or kind=='guild_sell'then add(g.credits,'merchant')end
  if kind=='ah_buy'then add(g.credits,'stockbuyer')end
  if (kind=='ah_buy' or kind=='npc_buy' or kind=='guild_buy') and M.ingredient(id)then add(g.credits,'supplier')end
 end
 g.xp_sequence=(g.xp_sequence or 0)+1
 local xp=eligible and require('activity_xp').award(c,kind,now,'receipt:'..g.xp_sequence) or 0
 local X=require('activity_xp')
 if kind~='ah_denied' then X.attribute(c,'afterhours',xp,now) end
 if kind=='mail' or kind=='npc_sell' or kind=='guild_sell' then X.attribute(c,'moneybags',xp,now) end
 if kind=='ah_list' or kind=='npc_sell' or kind=='guild_sell' then X.attribute(c,'merchant',xp,now) end
 if kind=='ah_buy' then X.attribute(c,'stockbuyer',xp,now) end
 if (kind=='ah_buy' or kind=='npc_buy' or kind=='guild_buy') and M.ingredient(id) then X.attribute(c,'supplier',xp,now) end
 local row={kind=kind,item=id,quantity=quantity,amount=amount,at=now,xp=xp}
 if kind=='npc_sell'then row.npc_proof=amount~=nil and 'wallet_sell_pair_v1'or 'unknown_v1';row.npc_reason=amount==nil and reason or nil end
 table.insert(g.recent,1,row);while #g.recent>32 do table.remove(g.recent)end
 return true
end
function M.count(c,key)
 local g=M.ensure(c)
 if key=='npc_sell'then return g.units.npc_sell end
 if key=='moneybags'then return g.gil.mail+g.gil.npc_sell+g.gil.guild_sell end
 if key=='afterhours'then return g.successful end
 return g.credits[key] or 0
end
function M.balance(inv)
 local ok,n=pcall(function()local item=inv:GetContainerItem(0,0);if item and item.Id==65535 and int(item.Count,0,999999999)then return item.Count end end)
 return ok and n or nil
end
function M.sample(c,amount,now)
 if not int(amount,0,999999999)then return false end
 local g=M.ensure(c);local prior=M.wallet;M.wallet=amount
 local changed=g.balance~=amount;g.balance=amount;g.balance_at=now
 if prior and amount~=prior then
  local key=amount>prior and 'flow_in' or 'flow_out';local delta=math.abs(amount-prior);add(g,key,delta);add(day(g,now),key,delta);changed=true
 end
 return changed
end
function M.refresh(c,ctx,inv,now)
 local price_changed=Prices.prune(c,ctx,now)
 if not ready(c,ctx,now)then return price_changed end
 local amount=M.balance(inv);if amount==nil then M.tick=nil;return price_changed end
 local changed=M.wallet==nil and M.sample(c,amount,now) or false;changed=changed or price_changed;local elapsed=M.tick and now-M.tick or 0;M.tick=now
 if elapsed>0 and elapsed<=15 then
  local g=M.ensure(c);add(g,'seconds',elapsed);add(day(g,now),'seconds',elapsed)
  if not M.flush or now-M.flush>=30 then changed=true;M.flush=now end
 end
 for k,p in pairs(M.pending)do if now<p.at or now-p.at>20 then M.pending[k]=nil end end
 return changed
end
local function packet(e,size)
 e=P.read(e);if not e or type(e.data)~='string' or #e.data<4 or #e.data>1020 or #e.data%4~=0 then return end
 return S.packet(e,e.id,size or #e.data)
end
-- Keep the existing ten-second complete-packet replay guard for receipts.
-- Only appraisal diagnostics are request-scoped; identical legitimate receipts
-- inside that bounded window can conservatively be suppressed.
local function fresh(e,s,now,scope)
 local key=e.id..':'..(scope or '')..':'..s;local old=M.seen[key]
 if old and now-old<10 then return false end
 M.seen[key]=now;for k,t in pairs(M.seen)do if now-t>=10 then M.seen[k]=nil end end
 return true
end
local function pending(kind,now)return M.pending[kind] and now>=M.pending[kind].at and now-M.pending[kind].at<=20 and M.pending[kind]end
function M.outgoing(c,e,ctx,now,inv)
 if not ready(c,ctx,now)then return false end;local s=packet(e);if not s then M.rejected('out');return false end
 -- New transaction/navigation requests invalidate only the passive price proof.
 if e.id==0x01A or e.id==0x04E or e.id==0x04D or e.id==0x083 or e.id==0x084 or e.id==0x085 or e.id==0x0AA or e.id==0x0AC then Prices.cancel()end
 -- NPC request generations consume their appraisal exactly once. Identical
 -- headers in one transport chunk are legal, not a transaction identifier.
 if e.id==0x084 or e.id==0x083 or e.id==0x04E or e.id==0x04D or e.id==0x0AA or e.id==0x0AC then taint('overlapping_transaction')end
 if e.id~=0x084 and e.id~=0x085 and not fresh(e,s,now)then return false end
 local n=#s;local p
 if e.id==0x01A and n==28 and u(s,10,2)==0 then M.shop={};M.guild_buy={};M.guild_sell={};M.pending={};return false
 elseif e.id==0x04E and n==60 then
  local command=s:byte(5)
  if command==14 and int(u(s,8,4),1,999999999) and int(u(s,12,2),1,65534) and u(s,16,4)<=1 then
   p={kind='ah_buy',item=u(s,12,2),price=u(s,8,4),choice=u(s,16,4)}
  elseif command==4 then M.pending.quote_request={at=now,slot=u(s,12,2),price=u(s,8,4),choice=u(s,16,4)}
  elseif command==11 and int(u(s,8,4),1,999999999) and u(s,16,4)<=1 then
   local quote=pending('quote',now);p={kind='ah_list',slot=u(s,12,2),choice=u(s,16,4)}
   if quote and quote.slot==p.slot and quote.choice==p.choice and quote.price==u(s,8,4)then p.item=quote.item;p.fee=quote.fee end
  end
 elseif e.id==0x04D and n==32 and s:byte(5)==10 and s:byte(6)==1 and s:byte(7)<8 then p={kind='mail',slot=s:byte(7)}
 elseif e.id==0x083 and n==16 and int(u(s,4,4),1,99)then
  local row=M.shop[u(s,10,2)];p={kind='npc_buy',slot=u(s,10,2),quantity=u(s,4,4),item=row and row.item,price=row and now-row.at<=300 and row.price or nil}
 elseif e.id==0x084 and n==12 and int(u(s,4,4),1,99) and int(u(s,8,2),1,65534)then
  local overlap=pending('npc_sell',now)
  for _,key in ipairs({'npc_buy','guild_buy','guild_sell','mail','ah_buy','ah_list','quote_request'})do overlap=overlap or pending(key,now)end
  M.generation=M.generation+1
  M.pending.appraisal={at=now,item=u(s,8,2),quantity=u(s,4,4),slot=s:byte(11),generation=M.generation,reason=overlap and 'overlapping_transaction'or nil}
 elseif e.id==0x084 then taint('invalid_event');M.pending.appraisal=nil
 elseif e.id==0x085 and n==8 and u(s,4,2)==1 then
  local quote=pending('appraisal',now);M.pending.appraisal=nil
  if quote then
   p={kind='npc_sell',item=quote.item,quantity=quote.quantity,slot=quote.slot,generation=quote.generation,price=quote.price,reason=quote.reason,currency_updates=0}
   if pending('npc_sell',now)then p.reason=p.reason or 'overlapping_transaction'end
  else taint('overlapping_transaction')end
 elseif e.id==0x085 then taint('invalid_event');M.pending.appraisal=nil
 elseif (e.id==0x0AA or e.id==0x0AC) and n==8 and int(s:byte(8),1,99)then
  local buy=e.id==0x0AA;local row=(buy and M.guild_buy or M.guild_sell)[u(s,4,2)]
  p={kind=buy and 'guild_buy' or 'guild_sell',item=u(s,4,2),quantity=s:byte(8),price=row and now-row.at<=300 and row.price or nil}
 end
 if p then p.at=now;if p.kind~='npc_sell'then p.before=M.balance(inv)end;M.pending[p.kind]=p
  if p.kind=='ah_buy'then Prices.begin(c,p,s,ctx,now)end
 end
 return false
end
local function sale_amount(p,q)
 if not p.price then return end
 local n=p.price*q;if p.before then n=math.min(n,999999999-p.before)end;return n
end
-- Exact pinned inventory layouts; ordinary nongil item updates are not wallet
-- resets. Resync wallet observations seed the next sale, never settle this one.
local function wallet(c,e,s,now)
 local n=#s;local id=e.id;local size=id==0x01E and 12 or id==0x01F and 16 or 44
 if n~=size then M.rejected('in');return false end
 local bag,slot,item
 if id==0x01E then bag,slot=s:byte(9),s:byte(10)
 elseif id==0x01F then item,bag,slot=u(s,8,2),s:byte(11),s:byte(12)
 else item,bag,slot=u(s,12,2),s:byte(15),s:byte(16)end
 if bag~=0 or slot~=0 then return false end
 local amount=u(s,4,4)
 if item and item~=65535 or not int(amount,0,999999999)then M.rejected('in');return false end
 local before=M.wire;M.wire=amount
 local p=pending('npc_sell',now)
 if p then
  p.currency_updates=p.currency_updates+1
  if p.currency_updates>1 then taint('multiple_currency_updates')end
  if id~=0x01E then taint('wallet_resync')
  elseif p.currency_updates==1 then
   p.witness={ordinal=M.ordinal,delta=before~=nil and amount-before or nil}
   if before==nil then taint('wallet_baseline_missing')elseif amount<before then taint('negative_wallet_delta')end
  end
 end
 return M.sample(c,amount,now)
end
-- Ordinary FIFO correlation, not an authenticated transaction identifier.
-- Unobserved packet loss or a different server ordering cannot be diagnosed here.
local function npc_amount(p)
 if p.reason then return nil,p.reason end
 if not p.witness then return nil,'wallet_update_missing'end
 if M.ordinal~=p.witness.ordinal+1 then return nil,'receipt_pair_interrupted'end
 return p.witness.delta,p.witness.delta==nil and 'wallet_baseline_missing'or nil
end
function M.incoming(c,e,ctx,now)
 if not ready(c,ctx,now)then return false end;local s=packet(e);if not s then M.rejected('in');return false end
 local n=#s
 if e.id==0x04C and n==60 and s:byte(5)~=14 then Prices.cancel()end
 if e.id==0x01E or e.id==0x01F or e.id==0x020 then return wallet(c,e,s,now)end
 local scope=e.id==0x03D and tostring(M.generation)or nil
 if not fresh(e,s,now,scope)then return false end
 if e.id==0x03C and n>=8 and (n-8)%12==0 then
  if u(s,4,2)==0 then M.shop={}end
  for o=8,n-12,12 do local price,id=u(s,o,4),u(s,o+4,2);if int(price,0,999999999) and id>0 then M.shop[s:byte(o+7)]={item=id,price=price,at=now}end end
 elseif (e.id==0x083 or e.id==0x085) and n==248 and s:byte(245)<=30 then
  local rows=e.id==0x083 and M.guild_buy or M.guild_sell
  for index=0,s:byte(245)-1 do local o=4+index*8;local id,price=u(s,o,2),u(s,o+4,4)
   if id>0 and int(price,0,999999999)then rows[id]={price=price,at=now}end end
 elseif e.id==0x03D and n==16 and s:byte(10)==0 then
  local p=pending('appraisal',now);if p and p.slot==s:byte(9) and int(u(s,4,4),0,999999999)then p.price=u(s,4,4)end
 elseif e.id==0x04C and n==60 then
  local cmd,result=s:byte(5),s:byte(7)
  if cmd==4 and result==1 then
   local q=pending('quote_request',now)
   if q and q.slot==u(s,12,2) and q.choice==u(s,16,4) and int(u(s,8,4),0,999999999)then M.pending.quote={at=now,item=u(s,14,2),slot=q.slot,choice=q.choice,price=q.price,fee=u(s,8,4)}end
  elseif cmd==11 then
   local p=pending('ah_list',now);M.pending.ah_list=nil
   if p and result==1 then return record(c,'ah_list',p.item,nil,p.fee,now)end
  elseif cmd==14 then
   local p=pending('ah_buy',now);M.pending.ah_buy=nil
   Prices.receipt(c,p,s,ctx,now,M.ingredient)
   if p and result==229 and u(s,12,2)==0 and u(s,8,4)==0 and u(s,16,4)==0 then return record(c,'ah_denied',p.item,0,nil,now,p.choice)end
   if not p or u(s,12,2)~=p.item or u(s,8,4)~=p.price then return false end
   if result==1 and int(u(s,16,4),1,99) and (p.choice==0 or u(s,16,4)==1)then return record(c,'ah_buy',p.item,u(s,16,4),p.price,now)
   elseif result==197 then return record(c,'ah_denied',p.item,0,nil,now,p.choice)end
  end
 elseif e.id==0x04B and n==88 and s:byte(5)==10 and s:byte(6)==1 then
  local p=pending('mail',now);M.pending.mail=nil
  if p and p.slot==s:byte(7) and s:byte(13)==1 and u(s,48,2)==65535 and int(u(s,56,4),1,999999999)then return record(c,'mail',65535,1,u(s,56,4),now)end
 elseif e.id==0x03F and n==12 then
  local p=pending('npc_buy',now);M.pending.npc_buy=nil;local quantity=u(s,8,4)
  if p and u(s,4,2)==p.slot and s:byte(7)==0 and int(quantity,1,p.quantity)then return record(c,'npc_buy',p.item,quantity,p.price and p.price*quantity,now)end
 elseif e.id==0x009 and n==36 and u(s,10,2)==232 and u(s,4,4)==0 then
  local p=pending('npc_sell',now);local id,q=s:sub(14):match('^Para0 (%d+) Para1 (%d+)%z*$');id,q=tonumber(id),tonumber(q)
  if p and p.item==id and int(q,1,p.quantity)then
   local amount,reason=npc_amount(p);M.pending.npc_sell=nil;M.pending.appraisal=nil
   return record(c,'npc_sell',id,q,amount,now,nil,reason)
  end
 elseif (e.id==0x082 or e.id==0x084) and n==8 then
  local kind=e.id==0x082 and 'guild_buy' or 'guild_sell';local p=pending(kind,now);M.pending[kind]=nil;local q=s:byte(8)
  if p and p.item==u(s,4,2) and int(q,1,p.quantity)then
   return record(c,kind,p.item,q,kind=='guild_sell' and sale_amount(p,q) or p.price and p.price*q,now)
  end
 end
 return false
end
return M
