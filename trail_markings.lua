-- Passive Trail Markings observation. No game actions or guessed entry awards.
local M={pending=nil,owner=nil,zone=nil}
-- Pinned Phoenix entryInfo routes. Dreamland entrances are Hieroglyphics,
-- so this Trail Markings observer does not fabricate their interaction credit.
local routes={ [230]=185,[234]=186,[239]=187,[243]=188,[111]=134,[112]=135,
 [103]=39,[118]=40,[126]=41,[26]=42 }
local function valid(c,ctx)
 local owner=type(c)=='table' and type(c.mog_rank)=='table' and c.mog_rank.owner
 return type(owner)=='string' and owner~='' and ctx and ctx.owner==owner
  and type(ctx.zone)=='number' and ctx.zone%1==0 and ctx.zone>0 and ctx.zone<512
end
function M.reset()M.pending=nil;M.owner=nil;M.zone=nil end
local function data(c,owner)
 c.trail_markings=c.trail_markings or {}
 local d=c.trail_markings
 if d.owner~=owner then d={owner=owner,checks=0,unique={},entries=0,entered={},last_check=0};c.trail_markings=d end
 d.unique=d.unique or {};d.entered=d.entered or {}
 return d
end
function M.outgoing(c,e,ctx,now,core)
 if not valid(c,ctx) then M.reset();return false end
 local s=require('mastery').packet(e,0x01A,28)
 if not s then return false end
 local u=require('mastery').u
 if u(s,10,2)~=0 then return false end
 for offset=12,24,4 do if u(s,offset,4)~=0 then return false end end
 local id,index=u(s,4,4),u(s,8,2)
 if id%4096~=index or math.floor(id/4096)%512~=ctx.zone then return false end
 local ok,name=pcall(function()
  local ent=core:GetMemoryManager():GetEntity()
  if ent:GetServerId(index)~=id then return nil end
  return ent:GetName(index)
 end)
 if not ok or type(name)~='string' or name:lower()~='trail markings' then return false end
 local d=data(c,ctx.owner);local key=ctx.zone..':'..id
 if now-(d.last_check or 0)<3 then return false end
 d.last_check=now;d.checks=(d.checks or 0)+1;d.unique[key]=true
 -- An hourglass cannot be inferred from interaction alone.
 M.pending={owner=ctx.owner,config=c,from=ctx.zone,at=now,key=key}
 return true
end
function M.observe_zone(c,ctx,now)
 local p=M.pending
 local owner=type(c)=='table' and type(c.mog_rank)=='table' and c.mog_rank.owner
 if not p or p.owner~=owner or p.config~=c then M.reset();return false end
 if type(now)~='number' or now-p.at>120 or now<p.at then M.reset();return false end
 -- A normal zoning tick has no fame.context. Preserve only this already
 -- bound click; never credit until ready identity and destination revalidate.
 if not ctx then p.candidate=nil;return false end
 if not valid(c,ctx) then M.reset();return false end
 if ctx.loading then p.candidate=nil;return false end
 if ctx.zone==p.from then p.candidate=nil;return false end
 if routes[p.from]~=ctx.zone then M.reset();return false end
 if not p.candidate then p.candidate={zone=ctx.zone,at=now};return false end
 if now-p.candidate.at<1 then return false end
 M.pending=nil
 local d=data(c,ctx.owner)
 d.entries=(d.entries or 0)+1;d.entered[tostring(ctx.zone)]=true;d.last_entry=now
 return true
end
function M.view(c,owner)
 local current=type(c)=='table' and type(c.mog_rank)=='table' and c.mog_rank.owner
 local d=type(c)=='table' and c.trail_markings
 if type(current)=='string' and current~='' and owner==current and type(d)=='table' and d.owner==current then return d end
 return {checks=0,unique={},entries=0,entered={}}
end
return M
