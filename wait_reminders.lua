-- Registry-bounded, check-only reminders. No journal/checklist/pin/XP writes.
local Meta=require('wait_notice_state')
local Rules=require('wait_rules')
local M={clock=os.time}
local runs=setmetatable({},{__mode='k'})
local dirty=setmetatable({},{__mode='k'})
local function record(c,kind,key)
 local rows=kind=='quest' and c.quest_steps and c.quest_steps.progress or kind=='mission' and c.mission_steps
 return rows and rows[key] or {}
end
local function guide(kind,key)return (kind=='mission' and require('mission_guides') or require('quest_guides'))[key] end
local function checked(c,kind,key,step,owner)
 local r=record(c,kind,key);local e=r.detected and r.detected[step]
 return r.done and r.done[step]==true or type(e)=='table' and e.owner==owner and (kind=='quest' or e.checked==true)
end
local function finished(c,e,owner)
 if checked(c,e.kind,e.key,e.step,owner)then return true end
 for _,s in ipairs((guide(e.kind,e.key) or {}).steps or {})do
  if s.wait_step==e.step and checked(c,e.kind,e.key,s.id,owner)then return true end
 end
 return false
end
local function suppression(c,e)
 local p=c.quest_progress_popup
 if type(p)=='table' and type(p.enabled)=='table' and p.enabled[1]==false then return 'Progress popups off' end
 local tracked=e.kind=='mission' and c.mission_pins or c.goals
 if not tracked or not tracked[e.key]then return 'Not personally tracked' end
 local shares=c.quest_shares;local sessions=shares and (e.kind=='mission' and shares.mission_sessions or shares.sessions)
 local session=sessions and sessions[e.key]
 if type(session)=='table' and session.active==true and session.mode=='help' and not session.cancelled and not session.declined then return 'Helper context' end
 local uses=c.dismissals and c.dismissals.uses
 if uses and uses[e.key]~=nil then return 'Hidden or silent' end
 if e.kind=='quest'then
  local q=c.quest_steps or {};local hidden=q.hidden_categories or {};local g=guide('quest',e.key);local port=e.key:match('^(%d+):')
  local ref=require('journal').data[e.key]
  if hidden['region:'..tostring(port)] or g and hidden['category:'..tostring(g.category)] or not g and hidden['guide:unmapped'] or
   ref and hidden['activity:'..tostring(ref.activity)] or (g and g.repeatable or ref and ref.repeat_status=='Repeatable (conditions)') and hidden['repeat:repeatable']then return 'Hidden quest category' end
 end
end
local function evidence(c,state,e)
 local ctx=Meta.context(c);if not ctx or not state or state.bound_config~=c or state.owner~=ctx.owner then return 'unknown','Waiting for current character context' end
 local r=record(c,e.kind,e.key)
 if r.manual_complete==true or r.repeat_run==true or finished(c,e,ctx.owner)then return 'obsolete','Wait already checked, completed, or repeat run' end
 if e.kind=='quest'then
  local p,id=e.key:match('^(%d+):(%d+)$');p,id=tonumber(p),tonumber(id)
  local D=require('detector');local log=D.logs[p];local data=state.completed and state.completed[p]
  if not log or type(data)~='string' or #data~=(log.limit or 256)/8 or not (state.seen and (state.seen[log.completed] or 0)>0) or state.saved and state.saved[p]then return 'unknown','Waiting for fresh completion evidence' end
  if D.flag(state,'completed',p,id)==true then return 'obsolete','Quest completed' end
  return 'ready'
 end
 local missions=state.missions;local group=e.key:match('^([^:]+):');local section=group=='toau' and 0x80 or 0xFFFF
 if not missions or not missions.seen or not (missions.seen[section] and missions.seen[section]>0) then return 'unknown','Waiting for current mission' end
 local actual,raw=require('missions').current(state,group)
 if raw==nil then return 'unknown','Waiting for current mission' end
 -- Only a fresh explicit completion bit is completion proof. No order inference.
 local completed_section=group=='toau' and 0xD8 or 0xD0
 local bits=missions.completed and missions.completed[group];local id=tonumber(e.key:match(':(%d+)$'))
 if group~='cop' and type(bits)=='string' and #bits==8 and id and id<64 and (missions.seen[completed_section] or 0)>0 and not (missions.saved and missions.saved[group])then
  if math.floor(bits:byte(math.floor(id/8)+1)/2^(id%8))%2==1 then return 'obsolete','Mission completed' end
 end
 if not actual or actual.key~=e.key then return e.witnessed and 'obsolete' or 'pending','Target mission is not current' end
 return 'ready'
end
local function settle(c,e,reason)
 if e.state=='retired' or e.state=='silent'then return false end
 e.state='silent';e.cancel=(e.cancel or 0)+1;e.reason=reason;dirty[c]=true;return true
end
local function negative(c,e,now)
 local reason=suppression(c,e)
 if reason then
  if e.blocked_since==nil then e.blocked_since=now;e.blocked_reason=reason;dirty[c]=true end
  if Meta.finite(e.due) and now>=e.due then settle(c,e,reason) end
 elseif e.blocked_since~=nil and Meta.finite(e.due) and now>=e.due then
  settle(c,e,'Suppression interval crossed the deadline')
 elseif not reason and e.blocked_since~=nil and Meta.finite(e.due) and now<e.due then
  local b=Meta.binding(c);local q=Meta.ledger(c)
  if b and q.owner==b.owner and evidence(c,b.state,e)=='ready'then e.blocked_since=nil;e.blocked_reason=nil;dirty[c]=true end
 end
 return reason
end
function M.reset(c)
 if c then runs[c]=nil;dirty[c]=nil else runs=setmetatable({},{__mode='k'});dirty=setmetatable({},{__mode='k'})end
 Meta.reset(c)
end
function M.bind(c,state,owner,validator)
 local b=Meta.bind(c,state,owner,validator);local run=runs[c]
 if not run or run.token~=b.token then run={token=b.token,state=state,queue={}};runs[c]=run end
 return run
end
-- Called by the normal save funnel after supported UI controls mutate config.
-- No positive ownership, fresh evidence fabrication, settings.save, or recursion.
function M.control_saved(c,now)
 local q=Meta.ledger(c);now=now or M.clock();if not q or not Meta.finite(now)then return false end
 for _,e in pairs(q.entries)do
  if type(e)=='table' and Meta.rule(e.kind,e.key,e.step) and (e.state=='armed' or e.state=='consumed')then negative(c,e,now)end
 end
 local changed=dirty[c]==true;dirty[c]=nil;return changed
end
function M.poll(c,state,now)
 now=now or M.clock();local q=Meta.ledger(c);local run=runs[c];local b=Meta.binding(c)
 if not q or not run or not b or not Meta.finite(now)then return false end
 local rollback=run.high_water and now<run.high_water
 run.high_water=math.max(run.high_water or now,now)
 for _,e in pairs(q.entries)do
  if type(e)=='table' and Meta.rule(e.kind,e.key,e.step) and (e.state=='armed' or e.state=='consumed')then
   local blocked=negative(c,e,now)
   if q.owner==b.owner then
    if not Meta.matches(c,e)then Meta.retire(c,e.kind,e.key,e.step,true);dirty[c]=true
    else
     b.refs[Meta.id(e.kind,e.key,e.step)]=Meta.timer(c,e.kind,e.key,e.step)
     local status,reason=evidence(c,state,e)
     if status=='obsolete'then settle(c,e,reason)
     elseif status=='ready'then
      if e.kind=='mission' and not e.witnessed then e.witnessed=true;dirty[c]=true end
      if not blocked and e.blocked_since~=nil and Meta.finite(e.due) and now<e.due then e.blocked_since=nil;e.blocked_reason=nil;dirty[c]=true end
      if e.state=='armed' and not blocked and not rollback and Meta.finite(e.due) and now>=e.due then
       e.state='consumed';dirty[c]=true
       run.queue[#run.queue+1]={kind='wait_ready',target_kind=e.kind,key=e.key,wait_step=e.step,owner=q.owner,session=run.token,
        revision=e.revision,attempt=e.attempt,cancel=e.cancel,due=e.due,fingerprint=e.fingerprint}
      end
     elseif status=='pending' and not rollback and Meta.finite(e.due) and now>=e.due then settle(c,e,reason)end
    end
   end
  end
 end
 local changed=dirty[c]==true;dirty[c]=nil;return changed
end
function M.take_notice(c)
 local run=runs[c];return run and table.remove(run.queue,1)
end
function M.valid(c,state,row)
 local run=runs[c];local b=Meta.binding(c);local q=Meta.ledger(c)
 if not run or not b or not q or type(row)~='table' or row.kind~='wait_ready' or type(row.target_kind)~='string' or type(row.key)~='string' or type(row.wait_step)~='string' or row.session~=run.token or row.owner~=q.owner or row.owner~=b.owner or run.state~=state then return false end
 local e=Meta.entry(c,row.target_kind,row.key,row.wait_step)
 if not e or e.state~='consumed' or e.revision~=row.revision or e.attempt~=row.attempt or e.cancel~=row.cancel or e.due~=row.due or e.fingerprint~=row.fingerprint or not Meta.matches(c,e)then return false end
 local now=M.clock();if negative(c,e,now) or e.state~='consumed'then return false end
 local status,reason=evidence(c,state,e)
 if status=='unknown'then return nil end
 if status~='ready'then settle(c,e,reason);return false end
 if not Meta.finite(now) or now<row.due or run.high_water and now<run.high_water then return nil end
 return true
end
function M.can_confirm(c,kind,key)
 local b=Meta.binding(c);local tracked=kind=='mission' and c.mission_pins or c.goals
 if not b or not tracked or not tracked[key] then return false end
 local shares=c.quest_shares;local sessions=shares and (kind=='mission' and shares.mission_sessions or shares.sessions)
 if sessions and sessions[key] and sessions[key].active==true and sessions[key].mode=='help'then return false end
 return evidence(c,b.state,{kind=kind,key=key,step='wait'})=='ready'
end
function M.info(c,kind,key,step)
 local e=Meta.entry(c,kind,key,step);local b=Meta.binding(c)
 if not e or not Meta.matches(c,e) or e.state=='retired'then return 'Reminder unconfirmed - use this recorded clock for your reminder' end
 local blocked=suppression(c,e);if blocked then return 'Reminder quiet: '..blocked end
 local status,reason=evidence(c,b and b.state,e)
 if status~='ready'then return 'Reminder: '..(reason or status)end
 return e.state=='armed' and 'One reminder when the recorded time elapses' or 'Reminder settled; check the NPC'
end
function M.describe(c,state,row)
 if M.valid(c,state,row)~=true then return nil end
 local st=require('wait_timers').status(c,row.target_kind,row.key,row.wait_step,M.clock());if not st then return nil end
 local g=guide(row.target_kind,row.key);local target
 for _,s in ipairs(g and g.steps or {})do if s.id==row.wait_step then target=s;break end end
 local name=row.target_kind=='mission' and require('missions').data.by_key[row.key]
 return {label='Time elapsed - ready to check',title=name and name.name or require('catalog')[row.key] or row.key,
  detail=st.label..'\n'..(st.check_label or 'Check the NPC; this is not completion proof.'),
  location=target and target.zone,open=row.target_kind=='mission' and 'Open mission' or 'Open quest'}
end
return M
