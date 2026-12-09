-- Passive synthesis receipts. No inventory backfill or actions. One canonical XP path per terminal result.
local R=require('mog_rank');local Packet=require('packet_event');local Decode=require('craft_result_packet')
local M={live=setmetatable({},{__mode='k'}),history_limit=100,receipt_limit=512,timeout=120,replay_window=300}
local function u(s,o,n)local v=0;for i=n-1,0,-1 do v=v*256+s:byte(o+i+1)end;return v end
local function hex(s)return (s:gsub('.',function(c)return string.format('%02x',c:byte())end))end
local function signature(crystal,slots)
 local sorted={};for _,id in ipairs(slots)do if id>0 then sorted[#sorted+1]=id end end;table.sort(sorted)
 return tostring(crystal)..':'..table.concat(sorted,',')
end
M.signature=signature
-- Phoenix synthesis_effect.h + synthutils.cpp; standard crystal IDs only.
local crystal_effect={[4096]=18,[4097]=21,[4098]=17,[4099]=19,[4100]=20,[4101]=16,[4102]=22,[4103]=23}
local function stats()return {success=0,failed=0,hq=0,crystals=0,lost_units=0,output_units=0,desynth=0,unique=0}end
function M.ensure(c)
 local p=R.ensure(c)
 if type(p.craft_history)~='table'then p.craft_history={schema=1,serial=0,total=stats(),history={},recipes={},items={},crafts={},seen={},seen_order={}}end
 return p.craft_history
end
function M.reset()M.live=setmetatable({},{__mode='k'})end
function M.has_pending(c)
 local s=M.live[c];return s~=nil and s.pending~=nil
end
local function ready(c,ctx)
 local p=R.ensure(c);if not p.owner or not ctx or ctx.owner~=p.owner or type(ctx.zone)~='number' or ctx.zone<1 then M.live[c]=nil;return end
 local s=M.live[c]
 if not s or s.owner~=p.owner or s.zone~=ctx.zone then s={owner=p.owner,zone=ctx.zone};M.live[c]=s end
 return s,tonumber(p.owner:match('^(%d+):'))
end
local function seen(t,key,now)
 local at=t.seen[key];return at and (now<at or now-at<=M.replay_window)
end
local function remember(t,key,now)
 t.seen[key]=now;t.seen_order[#t.seen_order+1]={key=key,at=now}
 while #t.seen_order>M.receipt_limit do local e=table.remove(t.seen_order,1);if t.seen[e.key]==e.at then t.seen[e.key]=nil end end
end
function M.outgoing(c,e,ctx,now)
 local s=ready(c,ctx);if not s then return false end
 e=Packet.read(e);if not e or e.id~=0x096 or #e.data~=36 then return false end
 local raw=e.data;local crystal=u(raw,6,2);local count=raw:byte(10)
 if crystal==0 or count<1 or count>8 then return false end
 local slots={};for i=1,8 do local id=u(raw,10+(i-1)*2,2);if i<=count then if id==0 then return false end;slots[#slots+1]=id end end
 local t=M.ensure(c);local key='a:'..hex(raw)
 if seen(t,key,now)then return false end
 remember(t,key,now);t.serial=t.serial+1
 s.pending={id=t.serial,at=now,key=key,signature=signature(crystal,slots),crystal=crystal,slots=slots}
 return true -- Persist the attempt serial/replay guard before any terminal credit.
end
function M.recipe(crystal,slots,definitions)
 local want=signature(crystal,slots);local match
 for key,d in pairs(definitions or require('recipes'))do
  if d.crystal==crystal then
   local ingredients={};for id,n in pairs(d.items)do if tonumber(id)~=crystal then for _=1,n do ingredients[#ingredients+1]=tonumber(id)end end end
   if signature(crystal,ingredients)==want then if match then return nil,'ambiguous' end;match={key=key,definition=d}end
  end
 end
 return match,match and nil or 'unresolved'
end
local function add(s,r)
 if r.successful then s.success=s.success+1;s.output_units=s.output_units+r.output_count;if r.hq==true then s.hq=s.hq+1 end
 elseif r.failed then s.failed=s.failed+1;s.crystals=s.crystals+(r.crystal_break and 1 or 0);s.lost_units=s.lost_units+r.lost_units end
end
local function valid_output(d,r)
 if not r.successful then return true end
 if d.result_id==r.output_id and d.yield_count==r.output_count then return true end
 for _,o in pairs(d.hq_outputs or {})do if o.id==r.output_id and o.count==r.output_count then return true end end
 return false
end
function M.incoming(c,e,ctx,now,definitions)
 e=Packet.read(e);if not e then return false end
 if e.id==0x00A or e.id==0x00B then M.live[c]=nil;return false end
 local s,own=ready(c,ctx);if not s or not own then return false end
 if e.id==0x030 then
  local anim=Decode.animation(e,own);if not anim then return false end
  local t=M.ensure(c);local key='h:'..hex(e.data)
  if seen(t,key,now)then return false end
  remember(t,key,now) -- Persist even unmatched self animations; they cannot attach later.
  local a=s.pending
  if not a then return true end
  if now<a.at or now-a.at>M.timeout then s.pending=nil;return true end
  if crystal_effect[a.crystal]~=anim.effect then return true end
  -- Keep only the first self animation; disagreement fails closed on quality.
  if a.animation and a.animation.param~=anim.param then a.conflict=true else a.animation=anim end
  return true
 end
 local a=s.pending;if not a then return false end
 if now<a.at or now-a.at>M.timeout then s.pending=nil;return false end
 if e.id~=0x06F then return false end
 local r=Decode.parse(e);if not r then return false end
 local t=M.ensure(c);local key='r:'..hex(e.data)
 if seen(t,key,now)then return false end
 -- Cancellation replies may have no materials; they terminate, never credit.
 if not r.successful and not r.failed then s.pending=nil;remember(t,key,now);return true end
 if signature(r.crystal_id,r.material_slots)~=a.signature then s.pending=nil;return false end
 s.pending=nil;remember(t,key,now)
 r.at=now;r.receipt_id=a.id;r.hq='unknown';r.source='observed';r.owner=s.owner
 if r.successful and a.animation and not a.conflict and not a.animation.failed then r.hq=a.animation.hq end
 local found,why=M.recipe(r.crystal_id,r.material_slots,definitions)
 if found and not valid_output(found.definition,r)then found=nil;why='output_mismatch'end
 r.recipe_key=found and found.key;r.recipe_status=found and 'resolved' or why;r.craft=found and found.definition.craft
 r.recipe_name=found and found.definition.name
 if r.outcome=='desynth_success'then t.total.desynth=t.total.desynth+1
 else
  r.xp=require('activity_xp').award(c,r.successful and 'craft_success' or 'craft_failure',now,'synth:'..a.id)
  add(t.total,r)
  if found then
   local q=t.recipes[found.key];if not q then q=stats();q.first=now;t.recipes[found.key]=q end
   if r.successful and q.success==0 then t.total.unique=t.total.unique+1 end
   add(q,r);q.last=now
   local craft=r.craft;t.crafts[craft]=t.crafts[craft] or stats();add(t.crafts[craft],r)
  end
  if r.successful then
   local id=tostring(r.output_id);t.items[id]=t.items[id] or stats();local item=t.items[id];add(item,r);item.first=item.first or now;item.last=now;item.craft=r.craft or item.craft
  end
 end
 table.insert(t.history,1,r);while #t.history>M.history_limit do table.remove(t.history)end
 return true,r
end
return M
