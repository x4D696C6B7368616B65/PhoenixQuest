-- Separate reminder/condition provenance. Legacy timer records are never migrated.
-- Positive writes require a fresh host validator; denial never needs an owner.
local Rules=require('wait_rules')
local M={}
local bindings=setmetatable({},{__mode='k'})
function M.finite(n)return type(n)=='number' and n==n and n~=math.huge and n~=-math.huge end
function M.id(kind,key,step)return kind..'/'..key..'/'..step end
function M.rule(kind,key,step)return Rules[kind] and Rules[kind][key] and Rules[kind][key][step] end
function M.timer(c,kind,key,step)
 local rows=kind=='quest' and c.quest_steps and c.quest_steps.progress or kind=='mission' and c.mission_steps
 local r=rows and rows[key];return type(r)=='table' and type(r.timers)=='table' and r.timers[step] or nil
end
function M.fingerprint(t)
 if type(t)~='table' or not M.finite(t.started) or not ({jst=true,vana=true,duration=true})[t.clock] or t.custom==true then return nil end
 if t.source~=nil and type(t.source)~='string' then return nil end
 for _,k in ipairs({'custom','zone_required','zone_after'})do if t[k]~=nil and type(t[k])~='boolean'then return nil end end
 local out={}
 for _,key in ipairs({'started','due','clock','source','custom','zone_required','zone_after','start_zone','return_zone'})do
  local v=t[key];local typ=type(v)
  if typ=='number' and not M.finite(v) or typ~='nil' and typ~='number' and typ~='boolean' and typ~='string' or typ=='string' and #v>512 then return nil end
  if (key=='due' or key=='start_zone' or key=='return_zone') and v~=nil and typ~='number' then return nil end
  out[#out+1]=key..':'..typ..':'..(typ=='string' and string.format('%q',v) or tostring(v))
 end
 return table.concat(out,'|')
end
function M.ledger(c)
 local q=c.wait_notice_state
 return type(q)=='table' and q.schema==1 and type(q.owner)=='string' and type(q.entries)=='table' and q or nil
end
function M.entry(c,kind,key,step)local q=M.ledger(c);return q and q.entries[M.id(kind,key,step)] end
function M.reset(c)if c then bindings[c]=nil else bindings=setmetatable({},{__mode='k'})end end
function M.bind(c,state,owner,validate)
 local b=bindings[c]
 if not b or b.state~=state or b.owner~=owner then b={state=state,owner=owner,token={},refs={}};bindings[c]=b end
 b.validate=validate;return b
end
function M.binding(c)return bindings[c] end
function M.context(c)
 local b=bindings[c];if not b or type(b.validate)~='function'then return nil end
 local ok,ctx=pcall(b.validate)
 if not ok or type(ctx)~='table' or ctx.ready~=true or ctx.owner~=b.owner or b.state.owner~=b.owner or b.state.bound_config~=c then return nil end
 return ctx,b
end
local function owned(c)
 local ctx,b=M.context(c);if not ctx then return nil end
 local q=M.ledger(c)
 if not q or q.owner~=ctx.owner then q={schema=1,owner=ctx.owner,serial=0,entries={}};c.wait_notice_state=q end
 return q,b
end
local function create(q,kind,key,step)
 local id=M.id(kind,key,step);local e=q.entries[id]
 if type(e)~='table'then e={kind=kind,key=key,step=step,revision=0,attempt=0,cancel=0,state='silent'};q.entries[id]=e end
 return e
end
-- Retain an immutable summary only for redundant same-deadline writes.
function M.retire(c,kind,key,step,new_attempt)
 local e=M.entry(c,kind,key,step);if not e then return nil end
 local prior={owner=M.ledger(c).owner,fingerprint=e.fingerprint,state=e.state,revision=e.revision,attempt=e.attempt,blocked_since=e.blocked_since,blocked_reason=e.blocked_reason,witnessed=e.witnessed}
 e.cancel=(e.cancel or 0)+1;e.state='retired'
 if new_attempt then e.attempt=(e.attempt or 0)+1;e.zone=nil end
 return prior
end
function M.invalidate_key(c,kind,key)
 local changed=false
 for target,slots in pairs(Rules[kind] or {})do for step,rule in pairs(slots)do
  if target==key or rule.trigger_key==key then changed=M.retire(c,kind,target,step,true)~=nil or changed end
 end end
 return changed
end
function M.completed(c,kind,key,step)
 if M.rule(kind,key,step) then return M.retire(c,kind,key,step,false)~=nil end
 -- An authored alias completing the actual objective also retires its wait.
 local guides=kind=='mission' and require('mission_guides') or kind=='quest' and require('quest_guides')
 for _,s in ipairs(guides and guides[key] and guides[key].steps or {})do
  if s.id==step and s.wait_step and M.rule(kind,key,s.wait_step)then return M.retire(c,kind,key,s.wait_step,false)~=nil end
 end
 return false
end
function M.commit(c,kind,key,step,t,now,mode,prior)
 if not M.rule(kind,key,step) or not M.finite(now)then return false end
 local fp=M.fingerprint(t);if not fp then return false end
 local q,b=owned(c);if not q then return false end
 local e=create(q,kind,key,step)
 local same=mode=='correct' and prior and prior.owner==q.owner and prior.fingerprint==fp
 if same then
  e.state=prior.state;e.blocked_since=prior.blocked_since;e.blocked_reason=prior.blocked_reason;e.witnessed=prior.witnessed
 else
  q.serial=(q.serial or 0)+1;e.revision=q.serial;e.fingerprint=fp;e.state=M.finite(t.due) and t.due>now and 'armed' or 'silent'
  e.source=mode=='adopt' and 'explicit recorded-clock adoption' or t.source or 'recorded estimate'
  e.owned_at=now;e.blocked_since=nil;e.blocked_reason=nil;e.witnessed=nil
 end
 if mode=='start' then e.attempt=math.max(e.attempt or 0,prior and prior.owner==q.owner and (prior.attempt or 0)+1 or (e.attempt or 0)+1);e.zone=nil end
 e.due=t.due;e.cancel=e.cancel or 0
 b.refs[M.id(kind,key,step)]=t
 return true
end
function M.matches(c,e)
 local q=M.ledger(c);local b=bindings[c]
 if not q or not b or q.owner~=b.owner or type(e)~='table' or type(e.fingerprint)~='string' or not M.rule(e.kind,e.key,e.step)then return false end
 local t=M.timer(c,e.kind,e.key,e.step)
 if not t or M.fingerprint(t)~=e.fingerprint then return false end
 local id=M.id(e.kind,e.key,e.step)
 if b.refs[id] and b.refs[id]~=t then return false end
 return true
end
function M.adopt(c,kind,key,step,now)
 local t=M.timer(c,kind,key,step);if not t or not M.finite(t.due) or not M.context(c)then return false end
 local e=M.entry(c,kind,key,step)
 if e and e.state~='retired' and M.matches(c,e)then return false end
 local prior=M.retire(c,kind,key,step,false)
 return M.commit(c,kind,key,step,t,now or os.time(),'adopt',prior)
end
function M.zone(c,kind,key,step)
 local q=M.ledger(c);local e=M.entry(c,kind,key,step);local ctx=M.context(c)
 local z=e and e.zone
 return ctx and q and q.owner==ctx.owner and z and z.owner==ctx.owner and z.attempt==e.attempt and z or nil
end
function M.confirm_zone(c,kind,key,step,now)
 now=now or os.time();if not M.finite(now)then return false end
 if kind~='mission' or key~='toau:2' or step~='wait' or not require('wait_reminders').can_confirm(c,kind,key)then return false end
 local q=owned(c);if not q then return false end
 local e=create(q,kind,key,step)
 e.zone={owner=q.owner,attempt=e.attempt,source='manual zone confirmation',at=now or os.time(),kind=kind,key=key,step=step}
 return true
end
function M.clear_zone(c,kind,key,step)
 local e=M.entry(c,kind,key,step);if not e or not e.zone then return false end
 e.zone=nil;return true
end
return M
