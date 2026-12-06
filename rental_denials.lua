-- Passive server-confirmed low-level refusals. No packet/chat injection or game actions.
local S=require('mastery');local R=require('mog_rank');local D=require('rental_denial_data')
local int,u=S.integer,S.u;local M={}
function M.reset()M.pending=nil;M.owner=nil;M.zone=nil end
M.reset()
local function ready(c,ctx,now)
 local g=require('life_journal').ensure(c);local owner=R.ensure(c).owner
 if M.owner~=owner or M.zone~=(ctx and ctx.zone)then M.reset();M.owner=owner;M.zone=ctx and ctx.zone end
 if type(owner)~='string' or owner=='' or not ctx or ctx.owner~=owner or not int(ctx.zone,1,511) or not int(now,0,2147483647) or not g.enabled[1]then M.pending=nil;return end
 if M.pending and (now<M.pending.at or now-M.pending.at>10)then M.pending=nil end
 if type(g.rental_denials)~='table' or g.rental_denials.owner~=owner then g.rental_denials={owner=owner,seen={}}end
 local n=g.rental_denials;if type(n.seen)~='table'then n.seen={}end
 return g,n
end
local function fresh(n,key,now)
 if n.seen[key]then return false end
 n.seen[key]=now
 local total,old,at=0
 for k,t in pairs(n.seen)do
  if not int(t,0,2147483647) or now>=t+86400 then n.seen[k]=nil
  else total=total+1;if not at or t<at then old,at=k,t end end
 end
 if total>256 then n.seen[old]=nil end
 return true
end
local function eligible(core,d,ctx)
 local ok,result=pcall(function()
  local m=core:GetMemoryManager();local p=m:GetPlayer();local party=m:GetParty()
  local level=p:GetMainJobLevel()
  return p:GetIsZoning()==0 and tostring(party:GetMemberServerId(0))..':'..party:GetMemberName(0)==ctx.owner
   and party:GetMemberZone(0)==ctx.zone and int(level,1,99) and level<d.level
   and p:HasKeyItem(138)==true and p:HasKeyItem(2351)==false
 end)
 return ok and result==true
end
function M.outgoing(c,e,ctx,now,core)
 local g,n=ready(c,ctx,now);if not g then return false end
 M.pending=nil
 local s=S.packet(e,0x01A,28);if not s or u(s,10,2)~=0 then return false end
 for o=12,24,4 do if u(s,o,4)~=0 then return false end end
 local id,index=u(s,4,4),u(s,8,2);local d=D[id]
 if not d or d.zone~=ctx.zone or d.index~=index or not eligible(core,d,ctx)then return false end
 local ok,match=pcall(function()
  local ent=core:GetMemoryManager():GetEntity()
  return ent:GetServerId(index)==id and ent:GetSpawnFlags(index)==2 and ent:GetType(index)==1 and ent:GetName(index)==d.name
 end)
 if not ok or not match or not fresh(n,'out:'..s,now)then return false end
 M.pending={id=id,at=now};return false
end
local function receipt(e)
 if not e or (e.id~=0x032 and e.id~=0x034)then return end
 local plain=e.id==0x032;local s=S.packet(e,e.id,plain and 20 or 52);if not s then return end
 local o=plain and 8 or 40;local id=u(s,4,4);local d=D[id]
 if not d or u(s,o,2)~=d.index or u(s,o+2,2)~=d.zone or u(s,o+4,2)~=d.event
  or u(s,o+6,2)~=(plain and 0 or 8) or u(s,o+8,2)~=d.zone or u(s,o+10,2)~=0 then return end
 if not plain then for p=8,36,4 do if u(s,p,4)~=0 then return end end end
 return d,id,s
end
function M.is_denial(e)return receipt(e)~=nil end
function M.incoming(c,e,ctx,now,core)
 local g,n=ready(c,ctx,now);if not g then return false end
 local pending=M.pending;M.pending=nil
 local d,id,s=receipt(e)
 if not pending or not d or pending.id~=id or d.zone~=ctx.zone or not eligible(core,d,ctx) or not fresh(n,'in:'..s,now)then return false end
 local last=g.last_credit.rental_denied
 if last and now<last+60 then return false end
 g.last_credit.rental_denied=now
 g.counts.rental_denied=math.min(2147483647,g.counts.rental_denied+1)
 g.credits.rental_denied=math.min(2147483647,g.credits.rental_denied+1)
 local xp=require('activity_xp').award(c,'rental_denied',now,tostring(id)..':'..now)
 local ledger=require('activity_xp').ensure(c,now);g.day={key=ledger.day.key,xp=ledger.day.families.life or 0};g.xp=g.xp+xp
 table.insert(g.recent,1,{kind='rental_denied',at=now,xp=xp,credit=true});while #g.recent>12 do table.remove(g.recent)end
 return true
end
return M
