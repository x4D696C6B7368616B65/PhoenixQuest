-- Reviewed availability advice, not acceptance, checklists, pins or unlocks.
-- Every rule covers the entire start path, including NPC callback gates.
local D=require('detector')
local Packet=require('packet_event')
local Guides=require('quest_guides')
local Catalog=require('catalog')
local M={revision='21dff3a01128c1905fd794ae667429beeae30cb4'}
M.rules={
 -- Complete prerequisite + available target are the entire source offer gates.
 -- No implicit acceptance/pin, and no guessed conquest-tally or fame gates.
 ['112:75']={revision='197a6cf3092fa21bb08c41b8a24c1358b875bed0',zone=26,from='112:73',label='Ready to continue',action='Speak to Despachiaire for Elderly Pursuits',
  location='Tavnazian Safehold (K-10, 3rd/top floor) | Despachiaire',source='scripts/quests/otherAreas/Elderly_Pursuits.lua'},
 ['112:77']={revision='197a6cf3092fa21bb08c41b8a24c1358b875bed0',zone=26,from='112:29',label='Ready to continue',action='Speak to Enaremand for Behind the Smile',
  location='Tavnazian Safehold (J-7, 3rd/top floor) | Enaremand',source='scripts/quests/otherAreas/Behind_the_Smile.lua'},
 ['112:78']={revision='197a6cf3092fa21bb08c41b8a24c1358b875bed0',zone=26,from='112:77',label='Ready to continue',action='Speak to Enaremand for Knocking on Forbidden Doors',
  location='Tavnazian Safehold (J-7, 3rd/top floor) | Enaremand',source='scripts/quests/otherAreas/Knocking_on_Forbidden_Doors.lua'},

 ['104:12']={from='104:11',label='Ready to continue',action='Trade Poetic Parchment to Mertaire',
  location='Lower Jeuno (I-8) | Mertaire, Merry Minstrel Meadhouse',source='scripts/quests/jeuno/A_Minstrel_In_Despair.lua',parchment=true},
 ['104:20']={from='104:12',label='Ready to continue',action='Examine the Valkurm Song Runes',
  location='Valkurm Dunes (B-7) | Song Runes',source='scripts/quests/jeuno/Path_of_the_Bard.lua'},
 ['80:19']={from='80:10',label='Ready to start',minimum=10,action="Speak to Balasiel for A Squire's Test II",
  location="Southern San d'Oria (F-7) | Balasiel",source='scripts/quests/sandoria/A_Squires_Test_II.lua'},
 ['80:29']={from='80:19',label='Ready to start',configured_level=true,action="Speak to Balasiel and agree to undertake A Knight's Test",
  location="Southern San d'Oria (F-7) | Balasiel",source='scripts/quests/sandoria/A_Knights_Test.lua'},
 ['104:19']={from='104:5',label='Ready to continue',configured_level=true,action='Speak to Brutus and finish the Beastmaster scene',
  location='Upper Jeuno (G-7) | Brutus, chocobo stables',source='scripts/quests/jeuno/Path_of_the_Beastmaster.lua'},
}
local runs=setmetatable({},{__mode='k'})
local keys={};for key in pairs(M.rules)do keys[#keys+1]=key end;table.sort(keys)
local function integer(v,a,b)return type(v)=='number' and v==v and v%1==0 and v>=a and v<=b end
local function owner(v)return type(v)=='string' and v~=''end
local function split(key)local p,id=key:match('^(%d+):(%d+)$');return tonumber(p),tonumber(id)end
local function record(c,id,create)
 local q=type(c.quest_successors)=='table' and c.quest_successors
 if create and not q then q={version=1,by_owner={}};c.quest_successors=q end
 if not q then return end
 if create and type(q.by_owner)~='table'then q.by_owner={}end
 local all=type(q.by_owner)=='table' and q.by_owner
 if not all then return end
 local r=type(all[id])=='table' and all[id]
 if create and not r then r={dismissed={},muted={}};all[id]=r end
 if r and create then
  if type(r.dismissed)~='table'then r.dismissed={}end
  if type(r.muted)~='table'then r.muted={}end
 end
 return r
end
function M.reset(c)if c then runs[c]=nil else runs=setmetatable({},{__mode='k'})end end
function M.bind(c,id)
 if not owner(id)then M.reset(c);return false end
 local run=runs[c]
 if not run or run.owner~=id then runs[c]={owner=id,token={},receipts={active={},completed={}},epochs={},pending={}}end
 record(c,id,true)
 return true
end
local function bound(c,state)
 local run=runs[c]
 return run and state and state.owner==run.owner and state.bound_config==c and run.state==state and run or nil
end
local function actual_section(state,kind,p)
 local log=D.logs[p];local data=state and state[kind] and state[kind][p]
 local number=kind=='completed' and log and log.completed or p
 if not log or type(data)~='string' or #data~=(log.limit or 256)/8 or
  not integer(state.seen and state.seen[number],1,2147483647) or
  kind=='completed' and state.saved and state.saved[p]==true then return end
 return data
end
local function section(run,state,kind,p)
 local data=actual_section(state,kind,p)
 return run and run.receipts[kind][p]==data and data or nil
end
local function flag(data,id)return math.floor(data:byte(math.floor(id/8)+1)/2^(id%8))%2==1 end
function M.refresh(c,state,context)
 local run=runs[c]
 if not run or not state or state.owner~=run.owner or state.bound_config~=c then M.reset(c);return false end
 if run.state~=state then run.state=state;run.token={};run.receipts={active={},completed={}};run.epochs={};run.pending={}end
 run.context=nil
 if type(context)=='table' and owner(context.owner) and context.owner~=run.owner then M.reset(c);return false end
 if type(context)=='table' and context.owner==run.owner and context.ready==true and integer(context.zone,1,1023)then
  run.context={owner=context.owner,zone=context.zone,
   main_job=integer(context.main_job,1,22) and context.main_job or nil,
   main_level=integer(context.main_level,1,99) and context.main_level or nil}
 end
 -- Only accepted incoming section receipts establish this run's evidence.
 return run.context~=nil
end
local function enabled(c)
 local p=type(c.tracker)=='table' and c.tracker or {}
 return not(type(p.successors)=='table' and p.successors[1]==false)
end
function M.evaluate(c,state,key)
 local rule=M.rules[key];if not rule then return 'unknown','Successor not reviewed' end
 local run=bound(c,state)
 if not run then return 'unknown','Waiting for this character\'s journal session' end
 local p,id=split(key);local a,d=section(run,state,'active',p),section(run,state,'completed',p)
 if d and flag(d,id)then return 'blocked','Already completed' end
 if a and flag(a,id)then return 'blocked','Already accepted' end
 local fp,fi=split(rule.from);local before=section(run,state,'completed',fp)
 if before and not flag(before,fi)then return 'blocked','Prerequisite is not completed' end
 if not a or not d then return 'unknown','Waiting for fresh active and completed quest sections' end
 if not before then return 'unknown','Prerequisite journal is unconfirmed' end
 if not run.context then return 'unknown','Waiting for current character context' end
 if rule.zone and run.context.zone~=rule.zone then return 'unknown','Visit Tavnazian Safehold to verify access' end
 if rule.configured_level then
  -- There is no verified deployed-config provider in this client. A displayed
  -- minimum, manual override or public default cannot fill this evidence gap.
  return 'unknown','Effective advanced-job level requirement is unverified'
 end
 if rule.minimum then
  local level=run.context.main_level
  if not level or not run.context.main_job then return 'unknown','Current main-job level is unknown' end
  if level<rule.minimum then return 'blocked','Requires current main-job level '..rule.minimum end
 end
 return 'ready',rule.label
end
local function suppressed(c,state,key)
 if not enabled(c)then return true end
 local run=bound(c,state);if not run then return true end
 local r=record(c,run.owner,false)
 if r and (type(r.dismissed)=='table' and r.dismissed[key] or type(r.muted)=='table' and r.muted[key])then return true end
 local uses=type(c.dismissals)=='table' and c.dismissals.uses
 if type(uses)=='table' and uses[key]~=nil then return true end
 local q=type(c.quest_steps)=='table' and c.quest_steps or {}
 local own=type(q.progress)=='table' and q.progress[key]
 if type(own)=='table' and (own.manual_complete or own.repeat_run)then return true end
 local hidden=type(q.hidden_categories)=='table' and q.hidden_categories or {}
 local p=split(key);local g=Guides[key];local ref=require('journal').data[key]
 if hidden['region:'..p] or g and hidden['category:'..tostring(g.category)] or
  not g and hidden['guide:unmapped'] or ref and hidden['activity:'..tostring(ref.activity)] or
  g and g.repeatable and hidden['repeat:repeatable']then return true end
 -- Accepted-share visibility must never override these existing travel choices.
 local reminders=require('travel_suggestions')
 for _,travel in ipairs(require('travel').rows)do if travel.quest==key then
  local dismissed,muted=reminders.status(c,state,travel.id)
  if dismissed or muted then return true end
 end end
 return false
end
function M.valid(c,state,event)
 local run=bound(c,state)
 if type(event)~='table' or event.kind~='quest_successor' or not run or
  event.owner~=run.owner or event.session~=run.token or M.rules[event.key]==nil or
  event.epoch~=(run.epochs[event.key] or 0) or suppressed(c,state,event.key)then return false end
 local status=M.evaluate(c,state,event.key)
 if status=='unknown' then return nil end -- Defer queued presentation while loading.
 return status=='ready'
end
local function event_for(c,state,key)
 local run=bound(c,state);if not run then return end
 return {kind='quest_successor',key=key,owner=run.owner,session=run.token,epoch=run.epochs[key] or 0,label=M.rules[key].label}
end
function M.describe(c,state,event,counts)
 if not M.valid(c,state,event)then return end
 local rule=M.rules[event.key]
 local row={kind='quest_successor',id='quest_successor:'..event.key,key=event.key,owner=event.owner,session=event.session,epoch=event.epoch,
  title=Catalog[event.key] or event.key,label=rule.label,
  objective=rule.action,location=rule.location,source_revision=rule.revision or M.revision}
 if rule.parchment then
  -- Flat totals may include storage; only the coherent own Inventory scan can
  -- establish that a trade item is carried. Cached alt stock is never consulted.
  local main=type(counts)=='table' and type(counts._main)=='table' and counts._main or nil
  if not main then row.objective='Check for Poetic Parchment before visiting Mertaire';row.hint='Inventory unknown. With the parchment in Inventory, trade it to Mertaire; otherwise review the recovery route.'
  elseif (main[634] or 0)>0 then row.hint='Poetic Parchment is in Inventory; finish Mertaire\'s scene.'
  elseif counts and (counts[634] or 0)>0 then row.objective='Move Poetic Parchment to Inventory, then trade it to Mertaire'
  elseif counts and type(counts._unavailable)=='table' and #counts._unavailable>0 then
   row.hint='Poetic Parchment was not in scanned bags; some bags are unread. Check before recovering a copy.'
  else
   row.objective='Recover Poetic Parchment at the Buburimu Song Runes'
   row.location='Buburimu Peninsula (G-9, via G-10 shallows) | Song Runes'
   row.hint='Trade one Sheet of Parchment there, then return the Poetic Parchment to Mertaire in Lower Jeuno.'
  end
 end
 return row
end
function M.rows(c,state,counts)
 local out={}
 for _,key in ipairs(keys)do local row=M.describe(c,state,event_for(c,state,key),counts);if row then out[#out+1]=row end end
 return out
end
function M.incoming(c,state,event,context)
 local run=runs[c];if not run then return false end
 local e=Packet.read(event)
 if not e then M.reset(c);return false end
 if e.id==0x00A or e.id==0x00B then run.context=nil;run.receipts.active={};return false end
 if e.id~=0x056 or e.size~=40 then return false end
 if not state or state.owner~=run.owner or state.bound_config~=c then M.reset(c);return false end
 local lo,hi=e.data:byte(37,38);local port=lo+hi*256
 local p,kind
 for base,log in pairs(D.logs)do if port==base then p,kind=base,'active'elseif port==log.completed then p,kind=base,'completed'end end
 if not p then return false end
 local data=actual_section(state,kind,p)
 if not data or data~=e.data:sub(5,4+(D.logs[p].limit or 256)/8)then M.reset(c);return false end
 M.refresh(c,state,context);run=bound(c,state);if not run then return false end
 local prior=run.receipts[kind][p]
 run.receipts[kind][p]=data
 if kind=='completed' then
  for _,key in ipairs(keys)do
   local fp,fi=split(M.rules[key].from)
   if fp==p then
    if not flag(data,fi) then
     run.epochs[key]=(run.epochs[key] or 0)+1;run.pending[key]=nil
    elseif prior and not flag(prior,fi)then
     run.epochs[key]=(run.epochs[key] or 0)+1;run.pending[key]=event_for(c,state,key)
    end
   end
  end
 end
 for _,key in ipairs(keys)do
  local tp,ti=split(key);local active,done=section(run,state,'active',tp),section(run,state,'completed',tp)
  if done and flag(done,ti) or active and flag(active,ti)then
   run.epochs[key]=(run.epochs[key] or 0)+1;run.pending[key]=nil
  end
 end
 return true
end
function M.take_notice(c,state,counts)
 local run=bound(c,state);if not run then return end
 for _,key in ipairs(keys)do
  local event=run.pending[key]
  if event then
   if suppressed(c,state,key)then run.pending[key]=nil
   elseif M.evaluate(c,state,key)=='ready' then
    run.pending[key]=nil;return M.describe(c,state,event,counts)
   end
  end
 end
end
function M.dismiss(c,state,event)
 if not M.valid(c,state,event)then return false end
 local run=bound(c,state);record(c,run.owner,true).dismissed[event.key]=true;run.pending[event.key]=nil
 run.epochs[event.key]=(run.epochs[event.key] or 0)+1;return true
end
function M.mute(c,state,event)
 if not M.valid(c,state,event)then return false end
 local run=bound(c,state);record(c,run.owner,true).muted[event.key]=true;run.pending[event.key]=nil
 run.epochs[event.key]=(run.epochs[event.key] or 0)+1;return true
end
function M.restore(c,state,receipt)
 local run=bound(c,state)
 if not run or type(receipt)~='table' or receipt.owner~=run.owner or receipt.session~=run.token or not M.rules[receipt.key]then return false end
 local key=receipt.key
 local r=record(c,run.owner,true)
 if not r.dismissed[key] and not r.muted[key]then return false end
 r.dismissed[key]=nil;r.muted[key]=nil;return true
end
function M.suppressed_rows(c,state)
 local run=bound(c,state);local out={};if not run then return out end
 local r=record(c,run.owner,false)
 for _,key in ipairs(keys)do if r and (type(r.dismissed)=='table' and r.dismissed[key] or type(r.muted)=='table' and r.muted[key])then
  out[#out+1]={key=key,name=Catalog[key] or key,owner=run.owner,session=run.token}
 end end
 return out
end
return M
