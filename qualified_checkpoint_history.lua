-- Fixed three-checkpoint negative migration. Dependency-free original capture.
-- Handles convey identity only. No public fields, configurable targets or callbacks.
local M={}
local rawget,rawset,type,rawequal=rawget,rawset,type,rawequal
local names={'sorcery','oath','mini'}
local specs={sorcery={key='80:83',step='step1'},oath={key='80:92',step='step1'},mini={key='80:107',step='step1',negative_record=true}}
local tickets=setmetatable({},{__mode='k'})
local denied=setmetatable({},{__mode='k'})
local generation,latest=0,nil
local function scalar(a,b)return type(a)==type(b) and type(a)~='table' and type(a)~='userdata' and rawequal(a,b)end
local function block(c,name)
 local row=denied[c] or {};denied[c]=row
 if name then row[name]=true else for i=1,3 do row[names[i]]=true end end
end
local function path(progress,spec)
 local r=type(progress)=='table' and rawget(progress,spec.key)
 local p={record=r,explicit=false}
 if type(r)~='table' then return p end
 p.done=rawget(r,'done');p.history=rawget(r,'history')
 if spec.negative_record then
  p.current=type(p.done)=='table' and rawget(p.done,spec.step) or nil
  local dt=type(p.done)
  p.explicit=(p.done==nil or dt=='boolean' or dt=='number' or dt=='string' or dt=='table') and not(dt=='table' and rawget(p.done,spec.step)==true)
  return p
 end
 if type(p.done)~='table' then return p end
 p.current=rawget(p.done,spec.step)
 if p.current~=nil and p.current~=false then return p end
 if type(p.history)~='table' then return p end
 local i=1
 while rawget(p.history,i)~=nil do
  local entry=rawget(p.history,i);local proof=type(entry)=='table' and rawget(entry,'done')
  if type(proof)=='table' and rawget(proof,spec.step)==true then p.index=i;p.entry=entry;p.proof=proof;p.explicit=true;break end
  i=i+1
 end
 return p
end
local function intent_field(name)return name=='mini' and 'existing_negative_record' or 'explicit_uncheck'end
local function valid_store(store)
 if type(store)~='table' or rawget(store,'invalid') then return false end
 for i=1,3 do
  local name=names[i];local m=rawget(store,name);local spec=specs[name]
  if type(m)~='table' or not scalar(rawget(m,'version'),1) or not scalar(rawget(m,'target'),spec.key..'/'..spec.step) or rawequal(m,store) then return false end
  for j=1,i-1 do if rawequal(m,rawget(store,names[j])) then return false end end
 end
 return true
end
function M.capture(c,owner,public_boundary)
 if public_boundary then generation=generation+1;latest={config=c,owner=owner,admitted=false};if type(c)=='table' then denied[c]=nil end end
 if type(c)~='table' then return end
 if not public_boundary and latest then
  if not rawequal(latest.config,c) or not scalar(latest.owner,owner) then block(c);return end
  if not latest.admitted then return end
 end
 if denied[c] then return end
 local rank=rawget(c,'mog_rank');local detector=rawget(c,'step_detection');local root=rawget(c,'quest_steps')
 local progress=type(root)=='table' and rawget(root,'progress')
 local rank_owner=type(rank)=='table' and rawget(rank,'owner')
 local evidence;if type(detector)=='table' then evidence=rawget(detector,'evidence_owner') end
 local original_ok=type(owner)=='string' and owner~='' and scalar(rank_owner,owner) and
  (detector==nil or type(detector)=='table') and (evidence==nil or scalar(evidence,owner))
 local paths={};for i=1,3 do local name=names[i];paths[name]=path(progress,specs[name]) end
 local store=rawget(c,'qualified_checkpoint_legacy')
 if store==nil then
  store={};rawset(c,'qualified_checkpoint_legacy',store)
  for i=1,3 do local name=names[i];local s=specs[name]
   local marker={version=1,target=s.key..'/'..s.step,owner=type(rank_owner)=='string' and rank_owner or false,evidence_owner=evidence,rejected=not original_ok}
   rawset(marker,intent_field(name),paths[name].explicit);rawset(store,name,marker)
  end
 elseif not valid_store(store) then
  if type(store)=='table' then rawset(store,'invalid',true) end
  block(c);return
 end
 local t={config=c,owner=owner,generation=generation,store=store,rank=rank,detector=detector,root=root,progress=progress,
  rank_owner=rank_owner,evidence=evidence,paths=paths,markers={},eligible={},used={},host=latest~=nil}
 for i=1,3 do local name=names[i];local m=rawget(store,name)
  local intent=rawget(m,intent_field(name));local mo=rawget(m,'owner');local me=rawget(m,'evidence_owner')
  if not rawget(m,'applied') and not rawget(m,'rejected') and
   (not original_ok or not scalar(mo,owner) or me~=nil and not scalar(me,owner) or type(intent)~='boolean' or intent and not paths[name].explicit) then rawset(m,'rejected',true) end
  t.markers[name]={ref=m,owner=mo,evidence=me,intent=intent}
  t.eligible[name]=original_ok and intent==true and paths[name].explicit and not rawget(m,'applied') and not rawget(m,'rejected')
 end
 local handle={};tickets[handle]=t;if public_boundary then latest.handle=handle end
 return handle
end
function M.block_context(c,handle)
 local t=tickets[handle]
 if type(c)=='table' and (t and rawequal(t.config,c) and t.host or latest and rawequal(latest.config,c)) then block(c) end
end
function M.validate(c,owner,handle,name)
 local t=tickets[handle];local spec=specs[name]
 if not t or not spec or not rawequal(t.config,c) or denied[c] and denied[c][name] then return end
 local store=rawget(c,'qualified_checkpoint_legacy');local rank=rawget(c,'mog_rank');local q=rawget(c,'step_detection');local root=rawget(c,'quest_steps')
 local progress=type(root)=='table' and rawget(root,'progress')
 if not scalar(owner,t.owner) or type(owner)~='string' or owner=='' or t.generation~=generation or
  t.host and (not latest or not rawequal(latest.config,c) or not scalar(latest.owner,owner)) or
  not rawequal(store,t.store) or not rawequal(rank,t.rank) or not rawequal(root,t.root) or not rawequal(progress,t.progress) or
  type(t.detector)=='table' and not rawequal(q,t.detector) or not valid_store(store) or
  type(rank)~='table' or not scalar(rawget(rank,'owner'),t.rank_owner) or not scalar(t.rank_owner,owner) or
  type(q)~='table' or not scalar(rawget(q,'evidence_owner'),owner) then block(c);return end
 if latest and not latest.admitted then if not rawequal(latest.handle,handle) then return end;latest.admitted=true end
 if t.used[name] or not t.eligible[name] then return end
 local snapshot=t.markers[name];local m=rawget(store,name);local p=t.paths[name]
 if not rawequal(m,snapshot.ref) or not scalar(rawget(m,'owner'),snapshot.owner) or not scalar(rawget(m,'evidence_owner'),snapshot.evidence) or
  not scalar(rawget(m,intent_field(name)),snapshot.intent) or type(progress)~='table' or not rawequal(rawget(progress,spec.key),p.record) or
  type(p.record)~='table' then block(c,name);return end
 if spec.negative_record then
  -- A preexisting negative record is conservative manual intent, not a claim
  -- that a historical checked snapshot existed. Missing/scalar done can be
  -- normalized by existing preparation; it never creates positive authority.
  local current_done=rawget(p.record,'done')
  if type(p.done)=='table' and not rawequal(current_done,p.done) or
   type(p.done)~='table' and type(current_done)~='table' and not scalar(current_done,p.done) or
   type(current_done)=='table' and rawget(current_done,spec.step)==true then block(c,name);return end
 else
  if not rawequal(rawget(p.record,'done'),p.done) or not rawequal(rawget(p.record,'history'),p.history) or
   type(p.done)~='table' or not scalar(rawget(p.done,spec.step),p.current) or
   type(p.history)~='table' or not rawequal(rawget(p.history,p.index),p.entry) or type(p.entry)~='table' or
   not rawequal(rawget(p.entry,'done'),p.proof) or type(p.proof)~='table' or rawget(p.proof,spec.step)~=true then block(c,name);return end
 end
 if rawget(m,'applied') or rawget(m,'rejected') then return end
 t.used[name]=true;return q,m
end
return M
