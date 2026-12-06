-- Passive balance snapshots only. No requests, gameplay receipts, XP or daily GP state.
-- Layout: Phoenix 21dff3a01128c1905fd794ae667429beeae30cb4,
-- src/map/packets/s2c/0x113_currencies_1.h (packed body 248 + header 4).
-- The response has no owner ID: host context and injection flags are safeguards,
-- not authentication against a hostile client capable of fabricating host events.
local Packet=require('packet_event')
local M={packet_id=0x113,packet_size=252,history_limit=24,reorder_window=30,source='Currency response 0x113'}
M.fields={
 {key='cp_sandoria',name="San d'Oria",unit='CP',offset=0x04},
 {key='cp_bastok',name='Bastok',unit='CP',offset=0x08},
 {key='cp_windurst',name='Windurst',unit='CP',offset=0x0C},
 {key='gp_fishing',name='Fishing',unit='GP',offset=0x20},
 {key='gp_woodworking',name='Woodworking',unit='GP',offset=0x24},
 {key='gp_smithing',name='Smithing',unit='GP',offset=0x28},
 {key='gp_goldsmithing',name='Goldsmithing',unit='GP',offset=0x2C},
 {key='gp_clothcraft',name='Clothcraft',unit='GP',offset=0x30},
 {key='gp_leathercraft',name='Leathercraft',unit='GP',offset=0x34},
 {key='gp_bonecraft',name='Bonecraft',unit='GP',offset=0x38},
 {key='gp_alchemy',name='Alchemy',unit='GP',offset=0x3C},
 {key='gp_cooking',name='Cooking',unit='GP',offset=0x40},
}
local live=nil
local function integer(n,a,b)return type(n)=='number'and n==n and n%1==0 and n>=a and n<=b end
local function stamp(n)return integer(n,0,4102444800)end
local function owner(s)
 if type(s)~='string'or #s>128 then return false end
 local id,name=s:match('^(%d+):([%a]+)$')
 return id~=nil and integer(tonumber(id),1,4294967295)and tostring(tonumber(id))==id and #name<=32
end
local function context(ctx)
 return type(ctx)=='table'and owner(ctx.owner)and integer(ctx.zone,1,65535)and integer(ctx.session,1,2147483647)
end
local function matches(c,ctx)
 return live and live.config==c and context(ctx)and live.owner==ctx.owner and live.zone==ctx.zone and live.session==ctx.session
end
local function values(v)
 if type(v)~='table'or #v~=12 then return false end
 for n=1,12 do if not integer(v[n],0,2147483647)then return false end end
 return true
end
local function clone(v)local out={};for n=1,12 do out[n]=v[n]end;return out end
local function record(c,name)
 if type(c)~='table'then return nil,'invalid config'end
 local p=c.currency_ledger
 if p==nil then return nil end
 if type(p)~='table'or p.schema~=1 or type(p.owners)~='table'then return nil,'invalid ledger'end
 local r=p.owners[name];if r==nil then return nil end
 if type(r)~='table'or r.owner~=name or not values(r.baseline)or not values(r.current)
  or not stamp(r.first_at)or not stamp(r.saved_at)or r.saved_at<r.first_at
  or r.source~=M.source or type(r.history)~='table'or #r.history>M.history_limit then return nil,'invalid record'end
 return r
end
function M.reset()live=nil end
-- Arm from an independently observed, ready player context before any response.
-- This does not initialize or mutate saved settings.
function M.bind(c,ctx,now)
 if type(c)~='table'or not context(ctx)or not stamp(now)then M.reset();return false end
 if matches(c,ctx)and now>=live.armed_at then return true end
 live={config=c,owner=ctx.owner,zone=ctx.zone,session=ctx.session,armed_at=now}
 return true
end
local function u16(s,o)local a,b=s:byte(o+1,o+2);return a+b*256 end
local function u32(s,o)local a,b,c,d=s:byte(o+1,o+4);return a+b*256+c*65536+d*16777216 end
function M.parse(e)
 e=Packet.read(e)
 if not e or e.id~=M.packet_id or e.size~=M.packet_size or #e.data~=M.packet_size then return nil end
 -- Canonical packet_event intentionally permits a padded host backing buffer.
 -- Only the exact declared individual packet is decoded and compared.
 local out={}
 for n,f in ipairs(M.fields)do
  local value=u32(e.data,f.offset)
  if not integer(value,0,2147483647)then return nil end
  out[n]=value
 end
 return out,u16(e.data,2)
end
function M.incoming(c,e,ctx,now)
 if not matches(c,ctx)or not stamp(now)or now<live.armed_at or (live.at and now<live.at)then return false end
 local balances,seq=M.parse(e);if not balances then return false end
 -- Header sync is a wrapping transport/chunk count, not a response counter.
 -- Only use it as a bounded immediate-replay safeguard. Across longer gaps,
 -- reacquire from genuine ingress and current owner/session; no ordering proof
 -- or hostile-client authentication is claimed. Never permanently lock out a
 -- currency menu refresh after unrelated traffic advances the global count.
 if live.seq~=nil and now-live.at<=M.reorder_window then
  local forward=(seq-live.seq)%65536
  if forward==0 or forward>=32768 then return false end
 end
 local r,err=record(c,ctx.owner)
 if err or (r and now<r.saved_at)then return false end
 local previous_at=live.at or (r and r.saved_at)
 local delta,changed={},not r
 if r then
  for n=1,12 do delta[n]=balances[n]-r.current[n];if delta[n]~=0 then changed=true end end
 end
 -- Identical successful responses refresh only transient receipt metadata.
 -- Their timestamp is never written into the durable record as a side effect.
 live.seq=seq;live.at=now
 if not changed then return false end
 if not r then
  if c.currency_ledger==nil then c.currency_ledger={schema=1,owners={}}end
  r={owner=ctx.owner,baseline=clone(balances),current=clone(balances),first_at=now,saved_at=now,source=M.source,history={}}
  c.currency_ledger.owners[ctx.owner]=r
  return true,{kind='baseline',owner=ctx.owner,at=now}
 end
 local h={from_at=previous_at,at=now,delta=delta,kind='net_change',source=M.source}
 table.insert(r.history,1,h);while #r.history>M.history_limit do table.remove(r.history)end
 r.current=clone(balances);r.saved_at=now
 return true,{kind='net_change',owner=ctx.owner,at=now}
end
function M.view(c,name,now)
 local out={status='Not synced',source=M.source,fields=M.fields,history={}}
 if not owner(name)then return out end
 local r,err=record(c,name)
 if err then out.status='Saved record unavailable';return out end
 if not r then return out end
 local fresh=live and live.config==c and live.owner==name and live.at~=nil and stamp(now)and now>=live.at
 out.status=fresh and 'Observed this session'or 'Saved reading; session not synced'
 out.current=r.current;out.baseline=r.baseline;out.first_at=r.first_at;out.saved_at=r.saved_at;out.observed_at=fresh and live.at or r.saved_at
 out.age=stamp(now)and now>=out.observed_at and now-out.observed_at or nil
 out.history=r.history;out.fresh=fresh==true
 return out
end
return M
