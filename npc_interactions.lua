-- Passive townfolk interaction receipts. No game actions are sent.
-- Ashita SDK enums.h: EntitySpawnFlags.Npc=2; EntityType.Npc1=1.
-- Npc2 mixes townfolk with objects, so is deliberately not inferred as friendly.
local S=require('mastery');local R=require('mog_rank');local int,u=S.integer,S.u
local M={}
function M.reset()M.owner=nil;M.zone=nil;M.pending=nil;M.seen={}end
M.reset()
function M.ensure(c)
 local g=require('life_journal').ensure(c);local owner=R.ensure(c).owner
 if type(g.npcs)~='table' or g.npcs.owner~=owner then g.npcs={owner=owner,unique={},last_credit={}}end
 local n=g.npcs
 for _,key in ipairs({'unique','last_credit'})do if type(n[key])~='table'then n[key]={}end end
 return n,g
end
local function ready(c,ctx,now)
 local n,g=M.ensure(c);local owner=R.ensure(c).owner
 if M.owner~=owner or M.zone~=(ctx and ctx.zone)then M.reset();M.owner=owner;M.zone=ctx and ctx.zone end
 if type(owner)~='string' or owner=='' or not ctx or ctx.owner~=owner or not int(ctx.zone,1,511) or not int(now,0,4102444800) or not g.enabled[1]then M.pending=nil;return end
 if M.pending and (now<M.pending.at or now-M.pending.at>10)then M.pending=nil end
 return n,g
end
function M.classify(core,id,index,zone)
 if not int(id,1,4294967295) or not int(index,1,2047) or id%4096~=index or math.floor(id/4096)%512~=zone
  or require('chocobo_npcs')[id] or require('life_moogles')[id] or require('life_doors')[id]then return false end
 local ok,result=pcall(function()
  local ent=core:GetMemoryManager():GetEntity()
  -- Fail closed: no name/color heuristic; reject player, pet/ally, monster,
  -- object and unknown flag combinations even if they also set the NPC bit.
  return ent:GetServerId(index)==id and ent:GetSpawnFlags(index)==2 and ent:GetType(index)==1
 end)
 return ok and result==true
end
local function fresh(key,now)
 local at=M.seen[key];if at and (now<at or now-at<10)then return false end
 M.seen[key]=now
 for k,t in pairs(M.seen)do if now>=t+10 then M.seen[k]=nil end end
 return true
end
function M.outgoing(c,e,ctx,now,core)
 if not ready(c,ctx,now)then return false end
 local s=S.packet(e,0x01A,28);if not s then M.pending=nil;return false end
 -- Any new action request replaces the previous attempt, including a rejected target.
 M.pending=nil
 if u(s,10,2)~=0 then return false end
 -- ActionID 0 also encodes release/check variants. Ordinary talk has four zero words.
 for offset=12,24,4 do if u(s,offset,4)~=0 then return false end end
 local id,index=u(s,4,4),u(s,8,2)
 if not M.classify(core,id,index,ctx.zone) or not fresh('out:'..s,now)then return false end
 M.pending={id=id,index=index,zone=ctx.zone,at=now}
 return false
end
function M.incoming(c,e,ctx,now)
 local n,g=ready(c,ctx,now);if not n then return false end
 if not e or (e.id~=0x032 and e.id~=0x034)then return false end
 local p=M.pending;local plain=e.id==0x032;local s=S.packet(e,e.id,plain and 20 or 52)
 if not s then M.pending=nil;return false end
 local o=plain and 8 or 40
 -- Validated event starts only. Event parameters may vary; they do not imply completion.
 local valid=not require('rental_denials').is_denial(e) and p and u(s,4,4)==p.id and u(s,o,2)==p.index and u(s,o+2,2)==p.zone
  and u(s,o+8,2)==p.zone and u(s,o+6,2)==(plain and 0 or 8) and u(s,o+10,2)==0
 M.pending=nil
 if not valid or not fresh('in:'..s,now)then return false end
 if n.last_seen and (not int(n.last_seen,0,4102444800) or now<n.last_seen+2)then return false end
 n.last_seen=now
 local key=tostring(p.zone)..':'..tostring(p.id)
 n.unique[key]=n.unique[key] or now
 g.counts.npc_talk=math.min(2147483647,g.counts.npc_talk+1)
 local last=n.last_credit[key];local credit=not last or (int(last,0,4102444800) and now>=last+60)
 local xp=0
 if credit then
  n.last_credit[key]=now;g.last_credit.npc_talk=now;g.credits.npc_talk=math.min(2147483647,g.credits.npc_talk+1)
  xp=require('activity_xp').award(c,'npc_talk',now,key..':'..now)
  local ledger=require('activity_xp').ensure(c,now)
  g.day={key=ledger.day.key,xp=ledger.day.families.life or 0};g.xp=g.xp+xp
 end
 table.insert(g.recent,1,{kind='npc_talk',at=now,xp=xp,credit=credit});while #g.recent>12 do table.remove(g.recent)end
 return true
end
function M.unique_count(c)local n=M.ensure(c);local total=0;for _ in pairs(n.unique)do total=total+1 end;return total end
return M
