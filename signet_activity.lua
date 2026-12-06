-- Guard grants only: pinned conquest.bestowSignet emits CONQUEST+1, even on refresh.
-- Never infer an application from buff possession, snapshots, chat or requests.
local Packet=require('packet_event')
local M={}
local function integer(v,lo,hi)return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
local function u16(s,o)local a,b=s:byte(o+1,o+2);return a+b*256 end
local function u32(s,o)local a,b,c,d=s:byte(o+1,o+4);return a+b*256+c*65536+d*16777216 end
function M.count(c)
 local p=type(c)=='table' and c.mog_rank
 local g=type(p)=='table' and p.signet
 return type(g)=='table' and type(p.owner)=='string' and p.owner~='' and g.owner==p.owner and integer(g.applications,0,2147483647) and g.applications or 0
end
function M.incoming(c,event,core,ctx,now)
 local e=Packet.read(event)
 if not e or e.id~=0x02A or e.size~=64 or type(ctx)~='table' or type(ctx.owner)~='string' or ctx.owner=='' or not integer(ctx.zone,1,511) or not integer(now,0,4102444800)then return false end
 local p=type(c)=='table' and c.mog_rank
 if type(p)~='table' or p.owner~=ctx.owner then return false end
 local message=require('signet_messages')[ctx.zone]
 if not message then return false end
 local ok,self=pcall(function()
  local mem=core:GetMemoryManager();local party=mem:GetParty();local player=mem:GetPlayer()
  local id,index=party:GetMemberServerId(0),party:GetMemberTargetIndex(0)
  local name=party:GetMemberName(0)
  if type(name)~='string' or not integer(id,1,4294967295) or not integer(index,1,2047) or tostring(id)..':'..name~=ctx.owner or party:GetMemberZone(0)~=ctx.zone or player:GetIsZoning()~=0 or not integer(player:GetMainJobLevel(),1,99) or mem:GetEntity():GetServerId(index)~=id then return nil end
  return {id=id,index=index}
 end)
 if not ok or not self then return false end
 local s=e.data
 if u32(s,4)~=self.id or u16(s,24)~=self.index or u16(s,26)~=message+32768 or s:byte(29)~=0 or s:byte(30)~=0 then return false end
 for offset=8,20,4 do if u32(s,offset)~=0 then return false end end
 -- Exact packet identity includes the server sequence, preserving real repeat grants.
 -- Keep a small persisted window so a reload cannot replay the same observation.
 local fingerprint=s:gsub('.',function(b)return string.format('%02x',b:byte())end)
 local old=type(p.signet)=='table' and p.signet.owner==ctx.owner and p.signet or nil
 local recent={}
 for _,r in ipairs(old and type(old.recent)=='table' and old.recent or {})do
  if type(r)=='table' and integer(r.at,0,4102444800) and (now<r.at or now-r.at<=180) and type(r.packet)=='string' and #r.packet==128 then
   if r.packet==fingerprint then return false end
   recent[#recent+1]={at=r.at,packet=r.packet}
  end
 end
 while #recent>=64 do table.remove(recent,1)end
 recent[#recent+1]={at=now,packet=fingerprint}
 p.signet={owner=ctx.owner,applications=math.min(2147483647,M.count(c)+1),recent=recent}
 return true
end
return M
