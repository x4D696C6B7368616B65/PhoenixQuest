-- Exact-two saved-state policy. No observer, journal endpoint, or Apply authority.
local M={}
local KEY='128:16'
local rules={ekhu='die_cast_prior_ekhu',jijiroon='die_cast_prior_jijiroon'}
local binding_serial=0
local contexts=setmetatable({},{__mode='k'})
local active=setmetatable({},{__mode='k'})
local active_historical
local function raw(t,k)if type(t)=='table'then return rawget(t,k)end;return nil end
local function copy(v,seen)
 if type(v)~='table'then return v end;seen=seen or {};if seen[v]then return seen[v]end
 local n={};seen[v]=n;for k,x in next,v do n[k]=copy(x,seen)end;return n
end
local function owner(v)return type(v)=='string'and v~=''end
local function record(c)return raw(raw(raw(c,'quest_steps'),'progress'),KEY)end
local function profile(c,target)
 local o=raw(raw(c,'mog_rank'),'owner');local e=raw(c,'step_detection')
 return o,owner(o)and(target==nil or target==o)and(e==nil or type(e)=='table')and(raw(e,'evidence_owner')==nil or raw(e,'evidence_owner')==o)
end
local function owns(key,step,row)return key==KEY and rules[step]~=nil and raw(row,'rule_id')==rules[step]end
M.owns=owns
local function each(c,step,fn)
 local e=raw(c,'step_detection');local p=record(c)
 fn(raw(raw(raw(e,'observations'),KEY),step));fn(raw(raw(raw(e,'historical_steps'),KEY),step));fn(raw(raw(p,'detected'),step))
 for _,h in next,type(raw(p,'history'))=='table'and p.history or {}do fn(raw(raw(h,'detected'),step))end
end
local function state(c)
 local h=raw(c,'die_cast_step_history')
 if type(h)~='table'or raw(h,'version')~=1 then h={version=1,previous=h,steps={},manual={},archives={}};c.die_cast_step_history=h end
 for _,k in ipairs({'steps','manual','archives'})do if type(h[k])~='table'then h[k]={}end end
 return h
end
-- Denial retention is deliberately smaller than normalization: no observations,
-- ownership, manual choices or sibling state are reconstructed here.
local function denial_marker(c,step)
 local h=raw(c,'die_cast_step_history')
 if type(h)~='table'or raw(h,'version')~=1 then h={version=1,previous=h,steps={},manual={},archives={}};rawset(c,'die_cast_step_history',h)end
 local steps=raw(h,'steps')
 if type(steps)~='table'then
  if steps~=nil then rawset(h,'previous_steps',{value=steps,previous=raw(h,'previous_steps')})end
  steps={};rawset(h,'steps',steps)
 end
 rawset(steps,step,true);return h
end
function M.remember(c,key,step)
 if key==KEY and rules[step]then denial_marker(c,step)end
end
local function persisted_historical(c,key,step)
 if key~=KEY or not rules[step]then return false end
 if raw(raw(raw(c,'die_cast_step_history'),'steps'),step)==true then return true end
 local found=false;each(c,step,function(row)if owns(key,step,row)then found=true end end);return found
end
function M.historical(c,key,step)
 if key~=KEY or not rules[step]then return false end
 return persisted_historical(c,key,step)or active_historical and active_historical(c,step)or false
end
-- Capture only represented manual decisions. An opened/empty guide is not an
-- uncheck. The original rank owner is the authority, not a later generic bind.
function M.capture(c)
 if type(c)~='table'then return end
 local o,trusted=profile(c);local p=record(c);local e=raw(c,'step_detection');local h
 local saved=raw(c,'die_cast_step_history');local manual=raw(saved,'manual')
 if type(manual)=='table'then for step in pairs(rules)do local choice=raw(manual,step);if choice~=nil and(not trusted or raw(choice,'owner')~=o)then manual[step]=nil end end end
 for step in pairs(rules)do
  if persisted_historical(c,KEY,step)then h=h or state(c);h.steps[step]=true end
  if trusted then
   local explicit=raw(raw(raw(e,'manual_overrides'),KEY),step)==true
   if raw(raw(p,'done'),step)~=true then
    for _,snap in next,type(raw(p,'history'))=='table'and p.history or {}do
     if raw(raw(snap,'done'),step)==true and raw(snap,'detected')~=nil and type(raw(snap,'detected'))=='table'and raw(snap.detected,step)==nil then explicit=true end
    end
   end
   if explicit then h=h or state(c);h.manual[step]={owner=o}end
  end
 end
end
function M.denied(c,key,step)
 if key~=KEY or not rules[step]then return false end
 M.capture(c);local o,trusted=profile(c)
 return trusted and raw(raw(raw(raw(c,'die_cast_step_history'),'manual'),step),'owner')==o
end
function M.suppress(c,key,step)
 if key~=KEY or not rules[step]then return false end
 local o,trusted=profile(c);if not trusted then return false end
 local h=state(c);h.manual[step]={owner=o};return true
end
local function malformed(p,step)
 local proof=raw(p,'detected');local row=raw(proof,step)
 return proof~=nil and type(proof)~='table'or row~=nil and(type(row)~='table'or type(raw(row,'rule_id'))~='string'or raw(row,'rule_id')=='')
end
-- Quarantine only this pair's unsupported proof in place. Never detach and
-- replay shared history, and never normalize a sibling endpoint's evidence.
function M.normalize(c)
 M.capture(c);local o,trusted=profile(c);local p=record(c);local e=raw(c,'step_detection');local plans={}
 for step in pairs(rules)do if persisted_historical(c,KEY,step)then
  local bad=malformed(p,step)
  local live=false;local e=raw(c,'step_detection')
  for _,row in ipairs({raw(raw(raw(e,'observations'),KEY),step)or false,raw(raw(raw(e,'historical_steps'),KEY),step)or false,raw(raw(p,'detected'),step)or false})do if M.owns(KEY,step,row)and raw(row,'owner')==o then live=true end end
  if raw(raw(p,'done'),step)==true and raw(raw(p,'detected'),step)==nil and not M.denied(c,KEY,step)and not live then bad=true end
  each(c,step,function(row)if M.owns(KEY,step,row)and(not trusted or raw(row,'owner')~=o)then bad=true end end)
  for _,h in next,type(raw(p,'history'))=='table'and p.history or {}do if malformed(h,step)then bad=true end end
  if not trusted and raw(raw(p,'done'),step)==true then bad=true end
  if bad then plans[#plans+1]=step end
 end end
 if #plans==0 then return false end
 local h=state(c);h.archives[#h.archives+1]={owner=o,evidence_owner=raw(e,'evidence_owner'),record=copy(p),observations=copy(raw(raw(e,'observations'),KEY)),historical_steps=copy(raw(raw(e,'historical_steps'),KEY))}
 -- Archive once before any mutation. Unknown/malformed outer proof is not nil.
 local broken={};if type(p)=='table'then broken[p]=raw(p,'detected')~=nil and type(raw(p,'detected'))~='table'end
 for _,s in next,type(raw(p,'history'))=='table'and p.history or {}do if type(s)=='table'then broken[s]=raw(s,'detected')~=nil and type(raw(s,'detected'))~='table'end end
 for _,step in ipairs(plans)do
  h.steps[step]=true
  local function clean(s,current)
   if type(s)~='table'then return end
   local row=raw(raw(s,'detected'),step)
   if M.owns(KEY,step,row)and trusted and raw(row,'owner')==o then return end
   if row~=nil and not malformed(s,step)and not M.owns(KEY,step,row)then return end
   if row==nil and not broken[s]and trusted and(not current or M.denied(c,KEY,step))then return end
   if type(raw(s,'done'))=='table'then s.done[step]=nil end
   if broken[s]then s.detected={}elseif type(raw(s,'detected'))=='table'then s.detected[step]=nil end
  end
  clean(p,true);for _,s in next,type(raw(p,'history'))=='table'and p.history or {}do clean(s)end
  for _,field in ipairs({'observations','historical_steps'})do local rows=raw(raw(e,field),KEY);local row=raw(rows,step)
   if M.owns(KEY,step,row)and(not trusted or raw(row,'owner')~=o)then rows[step]=nil end
  end
  if not trusted then h.manual[step]=nil;local overrides=raw(raw(e,'manual_overrides'),KEY);if type(overrides)=='table'then overrides[step]=nil end end
 end
 return true
end
-- The generic cleanup skips exact rule/step rows, because this module already
-- handles those rows in place. Keep only matching-owned denial ledgers across
-- its global historical/manual container reset. This confers no fresh proof.
function M.keep(c,target)
 M.normalize(c);local o,trusted=profile(c,target);if not trusted then return nil end
 local e=raw(c,'step_detection');local out={owner=o,historical={},manual={}}
 for step in pairs(rules)do
  local row=raw(raw(raw(e,'historical_steps'),KEY),step)
  if M.owns(KEY,step,row)and raw(row,'owner')==o then out.historical[step]=row end
  if M.denied(c,KEY,step)then out.manual[step]=true end
 end
 return out
end
function M.restore(c,saved)
 if not saved then return end
 local e=raw(c,'step_detection');local o,trusted=profile(c,saved.owner)
 if not trusted or raw(e,'evidence_owner')~=o then return end
 if next(saved.historical)then e.historical_steps[KEY]=saved.historical end
 if next(saved.manual)then e.manual_overrides[KEY]=saved.manual end
end
-- Only invoked when generic sibling cleanup actually erased shared history.
-- Preserve exact-two owned evidence and genuine other manual middle rows.
-- Acceptance/reward proof and flags are never reconstructed here.
function M.project_history(c,key,history)
 if key~=KEY or type(history)~='table'then return nil end
 local o,trusted=profile(c);if not trusted then return nil end
 local has=false;for step in pairs(rules)do if M.historical(c,key,step)then has=true end end
 if not has then return nil end
 local out={}
 for i,s in ipairs(history)do local row={done={},detected={},manual_complete=false,repeat_run=false}
  for step,value in next,type(raw(s,'done'))=='table'and s.done or {}do
   local proof=raw(raw(s,'detected'),step)
   if rules[step]and(value==true and proof==nil or M.owns(key,step,proof)and raw(proof,'owner')==o)then row.done[step]=value;row.detected[step]=copy(proof)
   elseif step~='accept'and step~='reward'and not rules[step]and value==true and proof==nil and type(raw(s,'detected'))=='table'then row.done[step]=true end
  end
  out[i]=row
 end
 return out
end
function M.watch(c,watch,list)
 watch(list,M)
 local seen={}
 local function walk(v)
  if type(v)~='table'or seen[v]then return end;seen[v]=true;watch(list,v)
  for _,x in next,v do walk(x)end
 end
 walk(raw(c,'die_cast_step_history'));walk(record(c))
end
local epochs=setmetatable({},{__mode='k'})
function M.invalidate(c,key)
 if key==nil then binding_serial=binding_serial+1 end
 if key==nil or key==KEY then epochs[c]=(epochs[c]or 0)+1 end
end
-- Seal raw nested identities as well as values. Equal-content replacement is
-- still replacement; no saved copy can authorize a different history/proof tree.
local function seal_tree(root)
 local rows,seen={},{}
 local function visit(value)
  if type(value)~='table'or seen[value]then return end;seen[value]=true
  local row={value=value,fields={},count=0,meta=getmetatable(value)};rows[#rows+1]=row
  for k,v in next,value do row.fields[k]=v;row.count=row.count+1;visit(v)end
 end
 visit(root);return rows
end
local function tree_intact(rows)
 for _,row in ipairs(rows)do
  local value=row.value;if getmetatable(value)~=row.meta then return false end
  local n=0;for k,v in next,value do
   local old=raw(row.fields,k)
   if not rawequal(v,old)and not(type(v)=='number'and type(old)=='number'and v~=v and old~=old)then return false end
   n=n+1
  end
  if n~=row.count then return false end
 end
 return true
end
local function refs(c)
 return {rank=raw(c,'mog_rank'),detector=raw(c,'step_detection'),quest=raw(c,'quest_steps'),progress=raw(raw(c,'quest_steps'),'progress'),record=record(c)}
end
local tokens=setmetatable({},{__mode='k'})
local function path_current(d)
 if d.revoked or d.serial~=binding_serial then return false end
 local c=d.config;local r=refs(c);local expected=d.manual or d.refs
 if not rawequal(raw(c,'mog_rank'),d.rank)or raw(d.rank,'owner')~=d.owner or
  not rawequal(raw(c,'step_detection'),d.detector)or raw(d.detector,'evidence_owner')~=d.evidence then return false end
 for _,field in ipairs({'quest','progress','record'})do if not rawequal(r[field],expected[field])then return false end end
 return true
end
local function context_current(d)
 if not path_current(d)then d.revoked=true;return false end;return true
end
active_historical=function(c,step)
 for handle in pairs(active[c]or {})do local d=contexts[handle]
  if d and d.step==step and context_current(d)then return true end
 end
 return false
end
local function valid_state(c,t)
 if not t or t.blocked or t.used or t.config~=c then return false end
 local r=refs(c)
 local identity=t.serial==binding_serial and getmetatable(c)==t.config_meta
 for _,k in ipairs({'rank','detector','quest','progress','record'})do
  if not rawequal(r[k],t[k])or type(r[k])=='table'and getmetatable(r[k])~=t.metas[k]then identity=false end
 end
 if raw(r.rank,'owner')~=t.owner or raw(r.detector,'evidence_owner')~=t.evidence then identity=false end
 if not identity then t.blocked=true;if t.context then t.context.revoked=true end;return false end
 if t.epoch~=epochs[c]or not tree_intact(t.entry)then t.blocked=true;return false end
 return true
end
function M.begin(c,key,step,done,source)
 if key==KEY then epochs[c]=(epochs[c]or 0)+1 end
 if key~=KEY or not rules[step]then return nil,nil,false end
 local o,trusted=profile(c);local t=refs(c);t.config=c;t.owner=o;t.evidence=raw(t.detector,'evidence_owner');t.epoch=epochs[c];t.step=step;t.done=done;t.metas={};t.config_meta=getmetatable(c);t.entry=seal_tree(t.record);t.serial=binding_serial
 for _,field in ipairs({'rank','detector','quest','progress','record'})do if type(t[field])=='table'then t.metas[field]=getmetatable(t[field])end end
 -- This eligibility read is private and raw. No callback runs before the
 -- record entry tree and the historical classification have both been captured.
 local known=persisted_historical(c,key,step)or active_historical(c,step)
 if not known then return nil,nil,false end
 local token,handle,d
 if trusted then
  handle={};d={config=c,step=step,owner=o,rank=t.rank,detector=t.detector,evidence=t.evidence,serial=binding_serial,epoch=t.epoch,refs=t};contexts[handle]=d
  active[c]=active[c]or {};active[c][handle]=true
 end
 if source==nil or source=='manual checkpoint'then
  token={};tokens[token]=t;t.context=d
  if d then d.manual=t;d.token=token end
  t.blocked=not trusted or malformed(t.record,step)
  for _,v in ipairs({{t.quest},{t.progress},{t.record},{raw(t.record,'done')},{raw(t.record,'history')}})do if v[1]~=nil and type(v[1])~='table'then t.blocked=true end end
  each(c,step,function(row)if owns(key,step,row)and raw(row,'owner')~=o then t.blocked=true end end)
 end
 return token,handle,true
end
function M.valid(c,token)
 if not token then return true end
 return valid_state(c,tokens[token])
end
function M.allocate(c,token,field,parent,key)
 local t=tokens[token]
 if not t or t.sealed or not valid_state(c,t)then if t then t.blocked=true end;return false end
 local outer=field=='quest'or field=='progress'or field=='record'
 local expected_parent,expected_key
 if field=='quest'then expected_parent=c;expected_key='quest_steps'
 elseif field=='progress'then expected_parent=t.quest;expected_key='progress'
 elseif field=='record'then expected_parent=t.progress;expected_key=KEY
 elseif field=='done'or field=='history'or field=='detected'then expected_parent=t.record;expected_key=field
 else t.blocked=true;return false end
 if not rawequal(parent,expected_parent)or key~=expected_key or type(parent)~='table'or raw(parent,key)~=nil then t.blocked=true;return false end
 if outer and t[field]~=nil then t.blocked=true;return false end
 local value=field=='record'and {done={},history={},manual_complete=false}or {}
 rawset(parent,key,value)
 if outer then t[field]=value;t.metas[field]=nil end
 t.entry=seal_tree(record(c));return valid_state(c,t)
end
function M.seal(c,token)
 if not token then return true end
 local t=tokens[token];if not valid_state(c,t)then return false end;t.sealed=true;return true
end
local function manual_denial(c,t)
 local h=denial_marker(c,t.step);local manual=raw(h,'manual')
 if type(manual)~='table'then
  if manual~=nil then rawset(h,'previous_manual',{value=manual,previous=raw(h,'previous_manual')})end
  manual={};rawset(h,'manual',manual)
 end
 rawset(manual,t.step,{owner=t.owner})
 local e=t.detector;local overrides=raw(e,'manual_overrides')
 if type(e)=='table'and raw(e,'evidence_owner')==t.owner then
  if overrides==nil then overrides={};rawset(e,'manual_overrides',overrides)end
  if type(overrides)=='table'then local rows=raw(overrides,KEY)
   if rows==nil then rows={};rawset(overrides,KEY,rows)end
   if type(rows)=='table'then rawset(rows,t.step,true)end
  end
  if not t.done then local row=raw(raw(raw(e,'observations'),KEY),t.step)
   if owns(KEY,t.step,row)and raw(row,'owner')==t.owner then rawset(row,'status','dismissed')end
  end
 end
end
function M.commit(c,token)
 local t=tokens[token];if not valid_state(c,t)or not t.sealed then return false end
 local r=t.record
 -- The callback-bearing preparation is inside the transaction. The final
 -- validator is private; an exported guard returning true cannot bypass it.
 local timers=require('wait_timers').copy(raw(r,'timers'))
 local done,detected={},{}
 for k,v in next,raw(r,'done')do if v==true then done[k]=true end end
 for k,v in next,raw(r,'detected')do if type(v)=='table'then detected[k]={rule_id=raw(v,'rule_id'),seen_at=raw(v,'seen_at'),owner=raw(v,'owner')}end end
 local prepared={timers=timers,done=done,detected=detected,manual_complete=raw(r,'manual_complete')==true,repeat_run=raw(r,'repeat_run')==true}
 local history=raw(r,'history');local checked=raw(r,'done');local proof=raw(r,'detected');local n=type(history)=='table'and #history or 0
 if not valid_state(c,t)then return false end
 -- No replaceable helper intervenes between this guard and protected writes.
 rawset(history,n+1,prepared)
 if n+1>20 then local drop=n+1-20;for i=1,20 do rawset(history,i,raw(history,i+drop))end;for i=21,n+1 do rawset(history,i,nil)end end
 rawset(checked,t.step,t.done or nil);rawset(proof,t.step,nil)
 if not t.done then rawset(r,'manual_complete',false)else rawset(t.quest,'focus_key',KEY)end
 manual_denial(c,t)
 t.used=true;t.committed=true;epochs[c]=(epochs[c]or 0)+1;t.exit_epoch=epochs[c]
 return true
end
local function end_denial(handle)
 local d=contexts[handle];if not d then return end
 -- Retain only the denial bit on the same currently identified target. Reset
 -- may change checkbox values, but detached paths/rebinds revoke retention.
 local t=d.manual
 if context_current(d)and epochs[d.config]==(t and(t.exit_epoch or t.epoch)or d.epoch)then denial_marker(d.config,d.step)end
 local rows=active[d.config];if rows then rows[handle]=nil;if next(rows)==nil then active[d.config]=nil end end
 if d.token then tokens[d.token]=nil end;contexts[handle]=nil
end
-- Context closure is private too: no replaceable exit callback can leave an
-- active denial behind or turn an earlier success into a later state write.
local begin=M.begin
function M.run(c,key,step,done,now,source,action)
 local token,denial,known=begin(c,key,step,done,source)
 if not token and not denial then return action(c,key,step,done,now,source,nil,known)end
 local ok,result=pcall(action,c,key,step,done,now,source,token,known)
 if denial then end_denial(denial)end
 if not ok then error(result,0)end
 return result
end
function M.finished(c,key,step,token)
 -- Guarded manual commits finish internally. Other scopes retain their path.
 if token then return end
 M.invalidate(c,key)
end
function M.after_undo(c,key,snap)
 M.invalidate(c,key);if key~=KEY then return end
 for step in pairs(rules)do if raw(raw(record(c),'done'),step)==true and raw(raw(snap,'done'),step)==true and type(raw(snap,'detected'))=='table'and raw(snap.detected,step)==nil and M.historical(c,key,step)then M.suppress(c,key,step)end end
end
return M
