-- New role histories attribute existing spell payouts; only airship boardings
-- own a new activity payout. No outgoing actions, destination guesses or timers.
local R=require('mog_rank');local D=require('travel_roles_data');local M={data=D}
local MAX=2147483647
local function int(v,a,b)return type(v)=='number' and v==v and v%1==0 and v>=a and v<=b end
local function add(t,key,n)t[key]=math.min(MAX,(t[key] or 0)+n)end
function M.ensure(c)
 local rank=R.ensure(c);local p=rank.travel_roles
 if type(p)~='table' or p.owner~=rank.owner then p={version=1,owner=rank.owner,tracks={},recent={}};rank.travel_roles=p end
 if type(p.tracks)~='table'then p.tracks={}end
 if type(p.recent)~='table'then p.recent={}end
 for _,key in ipairs(D.order)do
  local t=p.tracks[key];if type(t)~='table'then t={};p.tracks[key]=t end
  for _,name in ipairs({'casts','passengers','credits','xp'})do if not int(t[name],0,MAX)then t[name]=0 end end
 end
 if not int(p.airship_serial,0,MAX)then p.airship_serial=0 end
 if p.last_at~=nil and not int(p.last_at,0,4102444800)then p.last_at=nil end
 while #p.recent>12 do table.remove(p.recent)end
 return p
end
local function ready(c,now)
 local p=M.ensure(c)
 if type(p.owner)~='string' or p.owner=='' or not int(now,0,4102444800) or p.last_at and now<p.last_at then return end
 p.last_at=now;return p
end
local function remember(p,r)table.insert(p.recent,1,r);while #p.recent>12 do table.remove(p.recent)end end
function M.classify(c,a,ctx)
 local p=M.ensure(c);local own=type(p.owner)=='string' and tonumber(p.owner:match('^(%d+):'))
 if not own or type(a)~='table' or not ctx or ctx.owner~=p.owner then return end
 local self=false;local others={}
 for _,id in ipairs(a.targets or {})do
  if id==own then self=true
  elseif ctx.players and ctx.players[id]==true then others[#others+1]=id end
 end
 local tele=a.spell~=262 and require('tele_taxi').spells[a.spell]~=nil
 if a.actor==own then
  if #others>0 and (a.spell==262 or tele and self)then return tele and 'teleport_helper' or 'warp_helper',#others end
  if self and (tele or a.spell==261 or a.spell==262)then return tele and 'teleport_self' or 'warp_self',0 end
 elseif self and ctx.players and ctx.players[a.actor]==true then
  if tele then return 'teleport_receiver',0 elseif a.spell==262 then return 'warp_receiver',0 end
 end
end
-- Called only after the canonical normalized action duplicate gate and payments.
-- The raw action's existing persisted duplicate ledger remains the authority.
function M.spell(c,a,ctx,now,own_xp,taxi_receipt,receiver_proof)
 local p=ready(c,now);if not p then return false end
 local key,passengers=M.classify(c,a,ctx)
 -- Preserve current-roster precedence. Only the exact, one-shot successful
 -- result proof can fill a missing receiver role; it never changes passengers.
 local receiver=require('travel_receiver_snapshot')
 if key then receiver:discard()
 else key=receiver:consume(c,a,ctx,now,receiver_proof);passengers=0 end
 if not key then return false end
 local t=p.tracks[key];local helper=key=='teleport_helper' or key=='warp_helper'
 local eligible=helper and taxi_receipt and taxi_receipt.eligible or 0
 local taxi_xp=helper and taxi_receipt and taxi_receipt.xp or 0
 own_xp=int(own_xp,0,1000) and own_xp or 0
 eligible=int(eligible,0,15) and eligible or 0;taxi_xp=int(taxi_xp,0,1000) and taxi_xp or 0
 local paid=own_xp+taxi_xp;add(t,'casts',1);add(t,'passengers',passengers);add(t,'credits',helper and eligible or 1);add(t,'xp',paid)
 local day=require('rank_clock').day(now)
 if type(p.day)~='table' or type(p.day.key)~='string' or p.day.key<day then p.day={key=day,xp={}}end
 if p.day.key==day then p.day.xp=type(p.day.xp)=='table' and p.day.xp or {};add(p.day.xp,key,paid)end
 remember(p,{kind=key,at=now,xp=paid,credits=helper and eligible or 1,passengers=passengers,evidence='successful spell result'})
 return true
end
-- Accept only the newest receipt produced by zone_visits.observe for this
-- owner/config. A copied/forged receipt, a prior serial, or replay adds nothing.
function M.arrival(c,receipt,now)
 local p=ready(c,now);if not p or type(receipt)~='table' or receipt.owner~=p.owner or receipt.at~=now then return false end
 local zones=require('zone_visits').ensure(c)
 if zones.recent[1]~=receipt or not int(receipt.serial,1,MAX) or receipt.serial~=zones.serial or receipt.serial<=p.airship_serial then return false end
 p.airship_serial=receipt.serial
 local route=D.airships[receipt.zone]
 if not route or not route.ports[receipt.from]then return false end
 local t=p.tracks.airships;add(t,'casts',1);add(t,'credits',1)
 local paid,reason=require('activity_xp').award(c,'airships',now,receipt.event_id)
 paid=paid or 0;add(t,'xp',paid)
 -- Airship awards join the existing life total, without touching boat history.
 local life=require('life_journal').ensure(c);local ledger=require('activity_xp').ensure(c,now)
 life.day={key=ledger.day.key,xp=ledger.day.families.life or 0};life.xp=life.xp+paid
 remember(p,{kind='airships',at=now,xp=paid,credits=1,from=receipt.from,zone=receipt.zone,event_id=receipt.event_id,reason=reason,evidence='observed boarding'})
 return true
end
function M.count(c,key)local p=M.ensure(c);if type(p.owner)~='string' or p.owner==''then return 0 end;local t=p.tracks[key];return t and t.credits or 0 end
function M.xp_view(c,key,now)
 if not D.tracks[key] or key=='airships'then return end
 local p=M.ensure(c);local t=p.tracks[key];local day=require('rank_clock').day(now or os.time())
 return {xp=t.xp,today=p.day and p.day.key==day and p.day.xp and p.day.xp[key] or 0,attributed=true,uncapped=true}
end
return M
