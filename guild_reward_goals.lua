-- Read-only observations and owner-bound wishlist preferences. No purchase/XP path.
local D=require('guild_rewards_data')
local L=require('currency_ledger')
local GP=require('guild_points')
local Fame=require('fame')
local Packet=require('packet_event')
local M={data=D,by_key={},live=nil,bound=nil,demand=nil,max_age=3,packet_id=0x055,packet_size=136}
local key_ids={};local key_tables={}
for _,r in ipairs(D.rewards)do if r.kind=='ki'then key_ids[r.id]=true;key_tables[math.floor(r.id/512)]=true end end
for _,r in ipairs(D.rewards)do M.by_key[r.key]=r end
local function int(n,a,b)return type(n)=='number'and n==n and n%1==0 and n>=a and n<=b end
local function owner(s)
 if type(s)~='string'or #s>128 then return false end
 local id,name=s:match('^(%d+):([%a]+)$')
 return id~=nil and int(tonumber(id),1,4294967295)and tostring(tonumber(id))==id and #name<=32
end
local function preferences(c,name)
 if type(c)~='table'or not owner(name)then return nil,'Unknown character'end
 local p=c.guild_reward_goals
 if p==nil then return nil end
 if type(p)~='table'or p.schema~=1 or type(p.owners)~='table'then return nil,'Saved wishlist unavailable'end
 local r=p.owners[name];if r==nil then return nil end
 if type(r)~='table'or r.owner~=name or type(r.wanted)~='table'or type(r.priority)~='table'
  or(r.order~='cheapest'and r.order~='custom')then return nil,'Saved wishlist unavailable'end
 return r
end
function M.clear_live()M.live=nil end
function M.reset()M.live=nil;M.bound=nil;M.demand=nil end
function M.request(c,name,guild,now)
 if type(c)=='table'and owner(name)and int(guild,0,8)and int(now,0,4102444800)then M.demand={config=c,owner=name,guild=guild,at=now}end
end
local function ready_context(core,settings)
 local ctx=Fame.context(core,settings);if not ctx or not owner(ctx.owner)then return nil end
 local ok,p=pcall(function()local p=core:GetMemoryManager():GetPlayer();if p:GetIsZoning()==0 and int(p:GetMainJobLevel(),1,99)then return p end end)
 if ok and p then return ctx,p end
end
function M.active(c,name,now)
 local s=M.live
 if s and s.config==c and s.owner==name and int(now,0,4102444800)and now>=s.at and now-s.at<=M.max_age then return s end
end
-- The ready-player level does NOT prove that KI memory is synchronized.
-- KI truth comes only from a complete, genuine 0x055 table in this bound session.
function M.incoming(c,e,core,settings,now)
 e=Packet.read(e);if not e then return false end
 if e.id==0x00A or e.id==0x00B then M.reset();return false end
 if e.id~=M.packet_id or e.size~=M.packet_size or #e.data~=M.packet_size then return false end
 local ctx=ready_context(core,settings);local b=M.bound
 if not b then return false end
 if b.config~=c or not ctx or b.owner~=ctx.owner or b.zone~=ctx.zone then M.reset();return false end
 if not int(now,0,4102444800)or now<b.armed_at or(b.at and now<b.at)then return false end
 local table_index=e.data:byte(133)+256*e.data:byte(134)
 if not key_tables[table_index]or e.data:byte(135)~=0 or e.data:byte(136)~=0 then return false end
 local seq=e.data:byte(3)+256*e.data:byte(4)
 -- Header sequence is a chunk count, not a response count. Bound only immediate replay.
 local frame=b.frames[table_index]
 if frame and now-frame.at<=30 then local forward=(seq-frame.seq)%65536;if forward==0 or forward>=32768 then return false end end
 local next_keys={};for id,value in pairs(b.keys)do next_keys[id]=value end
 for id in pairs(key_ids)do if math.floor(id/512)==table_index then
  local n=id%512;next_keys[id]=math.floor(e.data:byte(5+math.floor(n/8))/2^(n%8))%2==1
 end end
 local after=ready_context(core,settings)
 if not after or after.owner~=ctx.owner or after.zone~=ctx.zone then M.reset();return false end
 b.keys=next_keys;b.frames[table_index]={seq=seq,at=now};b.at=now
 return true
end
-- Existing readiness scan only. Zero KI memory calls. Rank/item reads are demand-bound.
function M.refresh(c,core,settings,counts,now)
 M.clear_live()
 local ctx,p=ready_context(core,settings)
 if type(c)~='table'or not ctx or not int(now,0,4102444800)then M.reset();return false end
 local b=M.bound
 if not b or b.config~=c or b.owner~=ctx.owner or b.zone~=ctx.zone or now<b.armed_at then
  b={config=c,owner=ctx.owner,zone=ctx.zone,armed_at=now,keys={},frames={}};M.bound=b
 end
 local s={config=c,owner=ctx.owner,zone=ctx.zone,at=now,keys=b.keys,items={},ranks={}}
 local wanted=preferences(c,ctx.owner);wanted=wanted and wanted.wanted or {}
 local demand=M.demand
 local visible=demand and demand.config==c and demand.owner==ctx.owner and now>=demand.at and now-demand.at<=M.max_age and demand.guild or nil
 local needed,guilds={},{}
 for _,r in ipairs(D.rewards)do if wanted[r.key]==true or r.guild==visible then needed[#needed+1]=r;guilds[r.guild]=true end end
 for guild in pairs(guilds)do
  local valid,n=pcall(function()return p:GetCraftSkill(guild):GetRank()end)
  if valid and int(n,0,9)then s.ranks[guild]=n end
 end
 local inventory=type(counts)=='table'and type(counts._main)=='table'and type(counts._locations)=='table'and type(counts._unavailable)=='table'
 for _,r in ipairs(needed)do if r.kind=='item'and inventory then
  local n=counts[r.id]
  if int(n,1,2147483647)then s.items[r.id]=true
  elseif (n==nil or n==0)and next(counts._unavailable)==nil then s.items[r.id]=false end
 end end
 local after=ready_context(core,settings)
 if not after or after.owner~=ctx.owner or after.zone~=ctx.zone then M.reset();return false end
 M.live=s;return true
end
local function edit(c,name,now)
 if not M.active(c,name,now)then return nil end
 local r,err=preferences(c,name);if err then return nil end
 if not r then
  if c.guild_reward_goals==nil then c.guild_reward_goals={schema=1,owners={}}end
  r={owner=name,wanted={},priority={},order='cheapest'};c.guild_reward_goals.owners[name]=r
 end
 return r
end
function M.want(c,name,key,wanted,now)
 if not M.by_key[key]or type(wanted)~='boolean'then return false end
 local old,err=preferences(c,name);if err or (old and old.wanted[key]==true or false)==wanted then return false end
 local r=edit(c,name,now);if not r then return false end
 r.wanted[key]=wanted or nil
 if wanted then
  local found=false;for _,k in ipairs(r.priority)do if k==key then found=true end end
  if not found then r.priority[#r.priority+1]=key end
 end
 return true
end
function M.cooking_plan(c,name,now)
 local old,err=preferences(c,name);if err then return false end
 local wanted={};for _,k in ipairs(D.cooking_plan)do wanted[k]=true end
 local changed=not old or old.order~='cheapest'
 for _,r in ipairs(D.rewards)do if r.guild==8 and not r.external and ((old and old.wanted[r.key]==true or false)~=(wanted[r.key]==true))then changed=true end end
 if not changed then return false end
 local p=edit(c,name,now);if not p then return false end
 for _,r in ipairs(D.rewards)do if r.guild==8 and not r.external then p.wanted[r.key]=wanted[r.key]end end
 local priority={};for _,k in ipairs(p.priority)do if M.by_key[k]and M.by_key[k].guild~=8 then priority[#priority+1]=k end end
 for _,k in ipairs(D.cooking_plan)do priority[#priority+1]=k end;p.priority=priority;p.order='cheapest'
 return true
end
function M.order(c,name,value,now)
 if value~='cheapest'and value~='custom'then return false end
 local old,err=preferences(c,name);if err or (old and old.order or 'cheapest')==value then return false end
 local r=edit(c,name,now);if not r then return false end;r.order=value;return true
end
local function ordered(c,name,guild)
 local p,err=preferences(c,name);local rows={};local positions={}
 for n,key in ipairs(p and p.priority or {})do if positions[key]==nil then positions[key]=n end end
 for _,r in ipairs(D.rewards)do if r.guild==guild then rows[#rows+1]=r end end
 table.sort(rows,function(a,b)
  -- Special gear is separate from GP purchases, including in custom order.
  if (a.external==true)~=(b.external==true)then return b.external==true end
  if p and p.order=='custom'then
   local aa,bb=positions[a.key]or 999,positions[b.key]or 999
   if aa~=bb then return aa<bb end
  end
  local ac,bc=a.cost or 0,b.cost or 0
  return ac~=bc and ac<bc or ac==bc and a.key<b.key
 end)
 return rows,p,err
end
function M.move(c,name,key,step,now)
 local reward=M.by_key[key];if not reward or reward.external or(step~=-1 and step~=1)then return false end
 local rows,p=ordered(c,name,reward.guild);if not p or p.wanted[key]~=true then return false end
 local wants={};local index
 for _,r in ipairs(rows)do if not r.external and p.wanted[r.key]==true then wants[#wants+1]=r.key;if r.key==key then index=#wants end end end
 local dest=index and index+step;if not dest or dest<1 or dest>#wants then return false end
 local e=edit(c,name,now);if not e then return false end
 wants[index],wants[dest]=wants[dest],wants[index];local priority={}
 for _,k in ipairs(e.priority)do if M.by_key[k]and M.by_key[k].guild~=reward.guild then priority[#priority+1]=k end end
 for _,k in ipairs(wants)do priority[#priority+1]=k end;e.priority=priority;e.order='custom';return true
end
-- Prefer the newest exact owner-bound observation, never subtract a detected KI.
-- A purchase/menu action invalidates older balances until another actual reading.
local function balance(c,name,guild,now,ledger)
 local n=ledger.current and ledger.current[guild+4]
 local at=ledger.observed_at;local fresh=ledger.fresh==true;local source='currency menu'
 local p=type(c)=='table'and c.guild_points
 local r=type(p)=='table'and p.owner==name and type(p.records)=='table'and p.records['g'..guild]
 if type(r)=='table'and GP.by_npc[r.npc]and GP.by_npc[r.npc].guild==guild then
  local invalid=r.balance_invalidated_at;local conflict=false
  if r.balance_valid==false and not int(invalid,0,4102444800)then invalid=r.seen_at end
  if int(invalid,0,4102444800)and int(now,0,4102444800)and invalid<=now and (not at or at<=invalid)then
   n=nil;fresh=false
  end
  -- Whole-second timestamps cannot order conflicting observations in the same second.
  if r.balance_valid==true and (r.balance_source=='NPC check'or r.balance_source=='NPC update')
   and int(r.balance,0,2147483647)and at~=nil and r.balance_at==at and n~=nil and n~=r.balance then
   n=nil;fresh=false;conflict=true
  end
  if r.balance_valid==true and (r.balance_source=='NPC check'or r.balance_source=='NPC update')
   and int(r.balance,0,2147483647)and int(r.balance_at,0,4102444800)
   and r.balance_at<=now and (not at or r.balance_at>at)then
   n=r.balance;at=r.balance_at;source=r.balance_source or 'guild NPC'
   local live=GP.balances['g'..guild]
   fresh=live~=nil and live.config==c and live.owner==name
  end
  return n,at,fresh,source,n==nil and (invalid~=nil or conflict)
 end
 return n,at,fresh,source,false
end
function M.view(c,name,guild,now)
 if not int(guild,0,8)then guild=8 end
 local defs,p,err=ordered(c,name,guild);local live=M.active(c,name,now);local ledger=L.view(c,name,now)
 local amount,at,fresh,source,needs_refresh=balance(c,name,guild,now,ledger)
 local v={guild=guild,craft=D.crafts[guild+1],rows={},order=p and p.order or 'cheapest',error=err,
  can_edit=live~=nil and err==nil,balance=amount,balance_fresh=fresh,balance_source=source,balance_needs_refresh=needs_refresh,
  observed_at=at,balance_status=ledger.status,total=0,planned=0,unknown=0,owned=0,rank=live and live.ranks[guild]}
 for _,r in ipairs(defs)do
  local owned
  if live then if r.kind=='ki'then owned=live.keys[r.id]else owned=live.items[r.id]end end
  local wanted=p~=nil and p.wanted[r.key]==true
  local row={reward=r,key=r.key,wanted=wanted,owned=owned,ownership=owned==true and 'Owned'or owned==false and 'Not owned'or 'Unknown',
   status=owned==true and 'Owned'or wanted and 'Wanted'or 'Not tracked',rank_met=not r.external and v.rank~=nil and v.rank>=r.rank or nil}
  if not r.external and v.rank~=nil then row.rank_met=v.rank>=r.rank end
  if owned==true then v.owned=v.owned+1 end
  if wanted and owned~=true and not r.external then
   v.planned=v.planned+1;row.position=v.planned;row.before=v.total;v.total=v.total+r.cost;row.target=v.total
   if owned==nil then v.unknown=v.unknown+1 end
   if v.balance~=nil then
    row.allocated=math.min(r.cost,math.max(0,v.balance-row.before));row.gap=math.max(0,row.target-v.balance)
    row.budget_met=row.gap==0;row.remaining=math.max(0,v.balance-row.target)
   end
  end
  v.rows[#v.rows+1]=row
 end
 if v.balance~=nil then v.gap=math.max(0,v.total-v.balance);v.remaining=math.max(0,v.balance-v.total)end
 return v
end
return M
