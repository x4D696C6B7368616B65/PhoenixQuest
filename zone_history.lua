-- Passive incoming-only history. Must receive raw ingress before any early return.
-- 0x008 carries NO owner or session nonce. Association relies on trusted ordered
-- host callbacks, a fresh 0x00A, authenticated party/settings and config identity.
-- No pending mask, packet injection, prior-packet cache or guessed memory layout.
local Packet=require('packet_event')
local Store=require('zone_history_store')
local M={window=120}
local function integer(v,a,b)return type(v)=='number' and v==v and v%1==0 and v>=a and v<=b end
local function u16(s,o)local a,b=s:byte(o+1,o+2);return a+b*256 end
local function u32(s,o)local a,b,c,d=s:byte(o+1,o+4);return a+b*256+c*65536+d*16777216 end
local function name_ok(name)return type(name)=='string' and #name>=1 and #name<=16 and name:match('^[A-Za-z]+$')~=nil end
local function owner_of(id,name)return tostring(id)..':'..name end
local function authenticated(c,ctx)
 local rank=type(c)=='table' and c.mog_rank
 return type(ctx)=='table' and ctx.authenticated==true and integer(ctx.id,1,4294967295) and name_ok(ctx.name)
  and ctx.owner==owner_of(ctx.id,ctx.name) and type(rank)=='table' and rank.owner==ctx.owner
end
function M.context(core,settings)
 local ok,ctx=pcall(function()
  local mem=core:GetMemoryManager();local party=mem:GetParty();local player=mem:GetPlayer()
  local id,name=party:GetMemberServerId(0),party:GetMemberName(0)
  local loading=player:GetIsZoning()
  if not settings or id~=settings.server_id or name~=settings.name or not integer(id,1,4294967295) or not name_ok(name)
    or (loading~=0 and loading~=1)then return nil end
  return {id=id,name=name,owner=owner_of(id,name),authenticated=true,loading=loading==1}
 end)
 return ok and ctx or nil
end
function M.reset(reason)
 M.session=nil;M.config=nil;M.owner=nil;M.last_at=nil;M.reason=reason or 'awaiting history sync'
end
M.reset()
function M.poll(c,ctx,now)
 if not integer(now,0,4102444800) or not authenticated(c,ctx)then M.reset('awaiting authenticated session');return false end
 if M.config~=c or M.owner~=ctx.owner then M.reset('awaiting new session');M.config=c;M.owner=ctx.owner end
 if M.last_at and now<M.last_at then M.reset('clock rollback; awaiting new session');M.config=c;M.owner=ctx.owner end
 M.last_at=now
 if M.session and now-M.session.at>M.window then M.session=nil;M.reason='history window expired; awaiting new session' end
 return true
end
local function shape(e,id,size)
 local r=Packet.read(e)
 if not r or r.id~=id or r.size~=size or #r.data~=size then return nil end
 return r
end
function M.parse_login(e)
 local r=shape(e,0x00A,260);if not r then return nil end
 local s=r.data;local id=u32(s,4);local zone=u32(s,48);local login=u32(s,128)
 local raw=s:sub(133,148);local zero=raw:find('\0',1,true);local name=zero and raw:sub(1,zero-1) or raw
 if zero and raw:sub(zero):find('[^%z]')then return nil end
 if not integer(id,1,4294967295) or not name_ok(name) or not integer(zone,0,303) or (login~=1 and login~=2)then return nil end
 return {id=id,name=name,zone=zone,sync=u16(s,2),packet=s}
end
function M.parse_history(e)
 local r=shape(e,0x008,52);if not r then return nil end
 local flags={};local s=r.data
 -- Full packet required, but only source storage's 38 bytes are trustworthy.
 -- Bytes at offsets 42..51 are a source over-read, never history.
 for index=0,37 do
  local byte=s:byte(5+index)
  for bit=0,7 do if math.floor(byte/2^bit)%2==1 then flags[string.format('%d',index*8+bit)]=true end end
 end
 return flags,u16(s,2)
end
-- Keep per-packet continuity for an unconsumed login receipt. Outside
-- that window, only the three history-related packets need a live sample;
-- the original once-per-second identity/expiry poll is unchanged.
function M.wants(e)
 return e.id==0x008 or e.id==0x00A or e.id==0x00B or (M.session~=nil and not M.session.consumed)
end
function M.incoming(c,e,ctx,now)
 local valid=M.poll(c,ctx,now)
 local r=Packet.read(e)
 if not r then M.session=nil;M.reason='invalid ingress; awaiting new session';return false,nil,M.reason end
 if r.id==0x00B then M.reset('zone/logout boundary; awaiting new session');return false end
 if r.id==0x00A then
  local previous=M.session;M.session=nil
  if not valid then return false,nil,'owner unavailable at initialization' end
  local login=M.parse_login(r)
  if not login or login.id~=ctx.id or login.name~=ctx.name then M.reason='login identity mismatch';return false,nil,M.reason end
  -- Retransmitted identical initialization must not reopen a consumed window.
  if previous and previous.login==login.packet then M.session=previous;return false,nil,'duplicate initialization' end
  M.session={id=ctx.id,name=ctx.name,owner=ctx.owner,config=c,at=now,sync=login.sync,login=login.packet,consumed=false}
  M.reason='awaiting history sync';return false
 end
 if r.id~=0x008 then return false end
 local session=M.session
 if not valid or not session or session.consumed or session.config~=c or session.owner~=ctx.owner or session.id~=ctx.id or session.name~=ctx.name then
  return false,nil,'no fresh authenticated initialization'
 end
 local flags,sync=M.parse_history(r)
 if not flags then M.session=nil;M.reason='invalid history; awaiting new session';return false,nil,M.reason end
 -- sync is a wrapping datagram sequence shared by multiple small packets,
 -- not a transaction/owner nonce. Equality is valid within the same datagram.
 -- Half-range comparison only rejects clearly backward traffic in this window.
 if (sync-session.sync)%65536>=32768 then M.session=nil;M.reason='backward history sequence';return false,nil,M.reason end
 session.consumed=true
 local changed,delta,reason=Store.merge(c,ctx.owner,flags,now)
 M.reason=reason or 'history synced'
 return changed,delta,reason
end
function M.status(c)
 local rank=type(c)=='table' and c.mog_rank;local p=type(rank)=='table' and rank.zone_visits
 local h=type(p)=='table' and p.owner==rank.owner and p.history
 return {awaiting=not (type(rank)=='table' and M.config==c and M.owner==rank.owner and M.session and M.session.consumed and M.reason=='history synced'),
  reason=M.config==c and M.reason or 'awaiting history sync',recorded=type(h)=='table' and h.synced==true,counts=Store.counts(p)}
end
return M
