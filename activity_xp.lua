-- Canonical repeatable activity payouts. Aggregate views never mint XP.
local R=require('mog_rank');local M={}
M.paths={}
local function add(key,family,rate,cap)M.paths[key]={family=family,rate=rate,cap=cap}end
for key,cap in pairs({charmed_death=10,rental_denied=5,chocobo_pet=20,npc_talk=20,moogle=20,delivery_send=10,delivery_receive=10,jobchange=10,doors=20,decor=10,storage=50})do add(key,'life',1,cap)end
add('boats','life',5,20);add('airships','life',5,20)
for _,key in ipairs({'npc_sell','guild_sell','npc_buy','guild_buy','ah_buy','ah_list'})do add(key,'commerce',1,20)end
add('mail','commerce',1,10);add('ah_denied','commerce',1,20);add('zoning','travel',1,20)
add('craft_success','craft',1,30);add('craft_failure','craft',1,10)
M.caps={life=50,commerce=50,travel=50,craft=50}
local function valid(n)return type(n)=='number' and n==n and n>=0 and n%1==0 and n<=2147483647 end
function M.ensure(c,now)
 local p=R.ensure(c);local x=p.activity_xp
 if type(x)~='table' or x.owner~=p.owner then x={version=1,owner=p.owner,paths={},families={},seen={},legacy={life=p.life and p.life.xp or 0}};p.activity_xp=x end
 local key=R.period(c,now).key
 if type(x.day)~='table' or type(x.day.key)~='string' or x.day.key<key then
  local used=p.life and p.life.day and p.life.day.key==key and p.life.day.xp or 0
  x.day={key=key,paths={},families={life=valid(used) and used or 0}}
 end
 x.legacy=type(x.legacy)=='table' and x.legacy or {life=0}
 x.paths=type(x.paths)=='table' and x.paths or {};x.seen=type(x.seen)=='table' and x.seen or {}
 x.day.paths=type(x.day.paths)=='table' and x.day.paths or {};x.day.families=type(x.day.families)=='table' and x.day.families or {}
 return x,key
end
function M.award(c,path,now,event_id)
 local d=M.paths[path];if not d or not valid(now) then return 0,'Unknown activity' end
 local x,key=M.ensure(c,now)
 if type(x.owner)~='string' or x.owner=='' then return 0,'No character' end
 -- R.period does not rewind; compare the actual JP date too.
 if x.day.key~=require('rank_clock').day(now) then return 0,'Clock rollback' end
 local id=event_id and path..':'..event_id
 if id and x.seen[id] then return 0,'Already recorded' end
 if id then x.seen[id]=now end
 local n=0;local oldest,at
 for k,t in pairs(x.seen)do if type(t)~='number' or now-t>86400 then x.seen[k]=nil else n=n+1;if not at or t<at then oldest,at=k,t end end end
 if n>512 then x.seen[oldest]=nil end
 local used=x.day.paths[path] or 0;local family=x.day.families[d.family] or 0
 local amount=math.max(0,math.min(d.rate,d.cap-used,M.caps[d.family]-family))
 if amount==0 then return 0,used>=d.cap and 'Activity daily cap' or 'Shared daily cap' end
 -- New airship / charmed-death awards cannot claim XP that no longer fits the
 -- global rank counter. Preserve every established path's payout policy.
 if path=='airships' or path=='charmed_death'then
  amount=math.min(amount,math.max(0,2147483647-(R.ensure(c).xp or 0)))
  if amount==0 then return 0,'Rank XP limit' end
 end
 if R.fixed_award(c,amount,'life',path,now,false)==false then return 0,'Award unavailable' end
 x.paths[path]=(x.paths[path] or 0)+amount;x.day.paths[path]=used+amount;x.day.families[d.family]=family+amount
 return amount,'Awarded'
end
function M.attribute(c,key,amount,now)
 if amount<=0 then return end
 local x=M.ensure(c,now);x.aliases=x.aliases or {};x.day.aliases=x.day.aliases or {}
 x.aliases[key]=(x.aliases[key] or 0)+amount;x.day.aliases[key]=(x.day.aliases[key] or 0)+amount
end
function M.view(c,path,now)
 local role=require('travel_roles').xp_view(c,path,now);if role then return role end
 local d=M.paths[path]
 if not d then
  local x=M.ensure(c,now);local family=path=='delivery' and 'life' or ({moneybags=true,merchant=true,stockbuyer=true,supplier=true,afterhours=true,bidder=true})[path] and 'commerce'
  if not family then return end
  if path=='bidder' then return M.view(c,'ah_denied',now) end
  local xp,today
  if path=='delivery' then xp=(x.paths.delivery_send or 0)+(x.paths.delivery_receive or 0);today=(x.day.paths.delivery_send or 0)+(x.day.paths.delivery_receive or 0)
  else xp=x.aliases and x.aliases[path] or 0;today=x.day.aliases and x.day.aliases[path] or 0 end
  local used=x.day.families[family] or 0;local cap=path=='delivery' and 20 or M.caps[family]
  return {xp=xp,today=today,cap=cap,family=family,shared=used,shared_cap=M.caps[family],remaining=math.max(0,math.min(cap-today,M.caps[family]-used)),fraction=math.min(1,today/cap),aggregate=true}
 end
 local x=M.ensure(c,now);local today=x.day.paths[path] or 0;local used=x.day.families[d.family] or 0
 return {xp=x.paths[path] or 0,today=today,cap=d.cap,family=d.family,shared=used,shared_cap=M.caps[d.family],remaining=math.max(0,math.min(d.cap-today,M.caps[d.family]-used)),fraction=math.min(1,today/d.cap)}
end
return M
