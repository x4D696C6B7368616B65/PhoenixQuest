-- Opt-in, session-only Chocobo diagnostics. No config writes or game actions.
-- Keep only registry NPC identities, numeric protocol metadata and booleans.
-- Never retain packet bytes, chat text or inventory contents; identity scope stays private.
local M={timeout=60,limit=40,callback_limit=2000}
local state={active=false,reason='Not started',rows={},ids={},callbacks=0}
local function integer(v,lo,hi)return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
local function number(v)return integer(v,0,2147483647) and v or 0 end
local function u(s,o,n)
 if type(s)~='string' or #s<o+n then return end
 local v=0;for i=n-1,0,-1 do v=v*256+s:byte(o+i+1)end;return v
end
local function stop(reason)state.active=false;state.reason=reason;state.attempt=nil end
local function tick(now)
 if not state.active then return false end
 if not integer(now,0,4102444800) or now<state.started then stop('Clock changed; stopped');return false end
 if now-state.started>=M.timeout then stop('Time limit reached');return false end
 return true
end
local function add(text,now)
 if not tick(now)then return end
 state.rows[#state.rows+1]=string.format('+%ds %s',now-state.started,text)
 if #state.rows>=M.limit then stop('Record limit reached')end
end
local function yn(v)return v and 'yes' or 'no'end
local function life(c)
 local rank=type(c)=='table' and c.mog_rank
 return type(rank)=='table' and type(rank.life)=='table' and rank.life or {}
end
local function tracking(g)
 if type(g.enabled)~='table' or type(g.enabled[1])~='boolean'then return 'default-on' end
 return g.enabled[1] and 'yes' or 'no'
end
local function totals(c)
 local g=life(c);return number(type(g.counts)=='table' and g.counts.chocobo_pet),number(type(g.credits)=='table' and g.credits.chocobo_pet)
end
function M.active()return state.active end
function M.clear()state={active=false,reason='Cleared',rows={},ids={},callbacks=0}end
function M.start(c,owner,now)
 M.clear()
 if type(c)~='table' or type(owner)~='string' or owner=='' or not integer(now,0,4102444800)then state.reason='Character not ready';return false end
 state.active=true;state.reason='Recording';state.started=now
 -- Identity is compared only in memory, never copied into rows or report output.
 state.config=c;state.owner=owner;state.attempts=0;state.id_count=0;state.other_ids=0
 return true
end
function M.stop(now)if tick(now)then stop('Stopped')end end
local function response_id(id)
 if not integer(id,0,511)then return end
 if state.ids[id]then state.ids[id]=state.ids[id]+1
 elseif state.id_count<16 then state.ids[id]=1;state.id_count=state.id_count+1
 else state.other_ids=state.other_ids+1 end
end
-- Called after the existing host adapter, before consumers. Rejected bytes are
-- never used as evidence; only their bounded shape is described diagnostically.
function M.ingress(c,owner,e,direction,accepted,now)
 if not tick(now)then return end
 if c~=state.config or owner~=state.owner then M.clear();state.reason='Character changed; cleared';return end
 state.callbacks=state.callbacks+1
 if state.callbacks>=M.callback_limit then stop('Callback limit reached');return end
 if type(e)~='table' then return end
 if e.id==0x00A or e.id==0x00B then add('Zone change; capture stopped.',now);stop('Zone changed');return end
 local s=type(e.data)=='string' and e.data or nil
 if direction=='out' and e.id==0x01A then
  state.attempt=nil
  local id,index=u(s,4,4),u(s,8,2);local bird=id and require('chocobo_npcs')[id]
  if not bird then add('Other action target; not a registered Chocobo.',now);return end
  local action=u(s,10,2);local zero=true
  for offset=12,24,4 do if u(s,offset,4)~=0 then zero=false end end
  local h=u(s,0,2);local header=h and h%512==0x01A and math.floor(h/512)*4==#s
  local g=life(c);local before,credits=totals(c)
  state.attempt={id=id,index=index,zone=bird.zone,at=now,before=before,credits=credits,
   accepted=accepted,action=action,zero=zero,shape=header and #s==28}
  state.attempts=state.attempts+1
  add(string.format('Bird %d:%d index=%s talk=%s zeroFields=%s shape=%s adapter=%s tracking=%s',
   bird.zone,id,tostring(index),yn(action==0),yn(zero),yn(header and #s==28),yn(accepted),tracking(g)),now)
  return
 end
 local a=state.attempt
 if direction~='in' or not a then return end
 if now-a.at>10 then add('Bird response window expired; no further responses captured.',now);state.attempt=nil;return end
 response_id(e.id)
 if e.id==0x032 or e.id==0x034 then
  local plain=e.id==0x032;local offset=plain and 8 or 40
  local p=require('chocobo_interactions').pending
  local shape=s and #s==(plain and 20 or 52)
  local match=p and u(s,4,4)==p.id and u(s,offset,2)==p.index and u(s,offset+2,2)==p.zone
   and u(s,offset+8,2)==p.zone and u(s,offset+6,2)==(plain and 0 or 8) and u(s,offset+10,2)==0
  add(string.format('Scene 0x%03X len=%d adapter=%s pending=%s fieldsMatch=%s shape=%s',
   e.id,s and #s or 0,yn(accepted),yn(p~=nil),yn(match),yn(shape)),now)
 elseif e.id==0x052 then
  local mode=u(s,4,4);if not integer(mode,0,4)then mode='other' end
  add(string.format('Release 0x052 len=%d mode=%s adapter=%s; not success proof.',s and #s or 0,tostring(mode),yn(accepted)),now)
 end
end
-- Extra entity reads happen only while explicitly recording a registered bird.
-- The existing classifier and all reward/collection code remain unchanged.
function M.outgoing_result(c,ctx,core,tracker,now)
 if not tick(now) or c~=state.config or not state.attempt then return end
 local a=state.attempt
 local ok,kind,flags,id_match,name_match=pcall(function()
  local ent=core:GetMemoryManager():GetEntity()
  if not integer(a.index,1,2047)then return end
  return ent:GetType(a.index),ent:GetSpawnFlags(a.index),ent:GetServerId(a.index)==a.id,ent:GetName(a.index)=='Chocobo'
 end)
 -- Only integral bounded enum values are printed, even if a host read misbehaves.
 kind=integer(kind,0,65535) and kind or -1;flags=integer(flags,0,65535) and flags or -1
 local context=type(ctx)=='table' and ctx.owner==state.owner and ctx.zone==a.zone
 local p=tracker.pending
 local pending=p and p.id==a.id and p.index==a.index and p.zone==a.zone
 add(string.format('Identity read=%s type=%d flags=%d idMatch=%s nameMatch=%s context=%s indexMatch=%s pending=%s',
  yn(ok),kind,flags,yn(id_match),yn(name_match),yn(context),yn(integer(a.index,1,2047) and a.id%4096==a.index),yn(pending)),now)
 if not pending then add('No pending visit: inspect talk/shape/tracking/identity above; otherwise duplicate or state rejection.',now)end
end
function M.incoming_result(c,accepted,now)
 if not tick(now) or c~=state.config or not state.attempt then return end
 local a=state.attempt;local count,credits=totals(c)
 add(string.format('Visit detector accepted=%s interactionsDelta=%d creditsDelta=%d',yn(accepted),count-a.before,credits-a.credits),now)
 a.before=count;a.credits=credits
end
function M.lines(now,page)
 tick(now)
 local all={string.format('Chocobo trace: %s | attempts=%d | %d/%d records',state.reason,state.attempts or 0,#state.rows,M.limit),
  'Local, session-only metadata. No chat/packet contents, saved settings or reward changes.'}
 local ids={};for id in pairs(state.ids)do ids[#ids+1]=id end;table.sort(ids)
 if #ids>0 then local parts={};for _,id in ipairs(ids)do parts[#parts+1]=string.format('%03X:%d',id,state.ids[id])end
  all[#all+1]='Response IDs (hex:count, 10s bird windows): '..table.concat(parts,' ')..((state.other_ids or 0)>0 and (' other='..state.other_ids) or '')end
 for _,line in ipairs(state.rows)do all[#all+1]=line end
 if (state.attempts or 0)==0 then all[#all+1]='No registered-bird request captured. Start, interact once with the bird itself, then stop/report.'end
 local pages=math.max(1,math.ceil(#all/8));page=tonumber(page) or 1
 if not integer(page,1,1000000)then page=1 end;page=math.min(page,pages)
 local out={string.format('Chocobo trace report %d/%d | /pq chocotrace report <page>',page,pages)}
 for i=(page-1)*8+1,math.min(#all,page*8)do out[#out+1]=all[i]end
 return out
end
function M.command(c,owner,action,page,now)
 if state.config and (c~=state.config or owner~=state.owner)then M.clear();state.reason='Character changed; cleared' end
 if action=='start'then
  return {M.start(c,owner,now) and 'Chocobo trace recording: 60 seconds / 40 records maximum. Interact with ONE bird, wait a few seconds, then /pq chocotrace stop and /pq chocotrace report.' or 'Chocobo trace: character not ready.'}
 elseif action=='clear'then M.clear();return {'Chocobo trace cleared.'}
 elseif action=='stop'then M.stop(now);return {'Chocobo trace stopped. Use /pq chocotrace report; clear erases it.'}
 elseif action=='report'then return M.lines(now,page)
 else tick(now);return {'Chocobo trace: '..state.reason..'. /pq chocotrace start | stop | report [page] | clear'}end
end
return M
