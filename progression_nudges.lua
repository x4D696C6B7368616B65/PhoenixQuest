-- Small, passive progression pointers. Journal evidence is never created here.
local Missions=require('missions')
local MissionGuides=require('mission_guides')
local QuestGuides=require('quest_guides')
local M={}
local labels={subjob='Support job',cop_intro='CoP introduction',sky='Sky access',sea='Sea access (legacy)',cop_story='CoP storyline',toau_story='ToAU storyline'}
local function integer(v,a,b)return type(v)=='number' and v==v and v%1==0 and v>=a and v<=b end
local function live(ctx)return require('job_unlock_nearby').context(ctx)end
local function bit(s,kind,id,positive_history)
 local data=type(s[kind])=='table' and s[kind][112]
 if type(data)~='string' or #data~=32 then return end
 local yes=math.floor(data:byte(math.floor(id/8)+1)/2^(id%8))%2==1
 if positive_history and kind=='completed' and yes then return true end
 if not integer(s.seen and s.seen[kind=='active' and 112 or 176],1,2147483647)
  or kind=='completed' and s.saved and s.saved[112]==true then return end
 return math.floor(data:byte(math.floor(id/8)+1)/2^(id%8))%2==1
end
local function settings(c,owner,create)
 local p=c.progression_nudges
 if p~=nil and (type(p)~='table' or p.version~=1 or type(p.by_owner)~='table')then return end
 if not p and create then p={version=1,by_owner={}};c.progression_nudges=p end
 if not p then return end
 local r=p.by_owner[owner]
 if r~=nil and type(r)~='table'then return end
 if not r and create then r={};p.by_owner[owner]=r end
 return r
end
local function next_step(c,key,owner,mission)
 local guide=(mission and MissionGuides or QuestGuides)[key]
 if type(guide)~='table' then return end
 if mission and key=='toau:1' then guide=require('immortal_route_choice').guide(c,guide) end
 local records=mission and c.mission_steps or type(c.quest_steps)=='table' and c.quest_steps.progress
 local record=type(records)=='table' and records[key]
 for _,step in ipairs(guide.steps or {})do
  local checked=type(record)=='table' and type(record.done)=='table' and record.done[step.id]==true
  local proof=type(record)=='table' and type(record.detected)=='table' and record.detected[step.id]
  if mission and type(proof)=='table' and proof.owner==owner and proof.checked==true then checked=true end
  -- Optional route choices are left to the full guide; never pick one silently.
  if not checked and not step.optional and not step.route then return step end
 end
end
local function support_unlocked(c,v)
 local detector=package.loaded.support_job_detection
 if not detector or detector.config~=c or detector.owner~=v.owner then return false end
 local mastery=package.loaded.mastery
 return mastery and mastery.support_job_unlocked(c,detector.unlock,v,os.time())==true or false
end
local function mission_fresh(s,section)
 local q=s.missions
 return type(q)=='table' and type(q.current)=='table' and integer(q.seen and q.seen[section or 65535],1,2147483647) and q or nil
end
local function hidden_quest(c,key)
 local p=type(c.quest_steps)=='table' and c.quest_steps
 local hidden=p and type(p.hidden_categories)=='table' and p.hidden_categories or {}
 local uses=type(c.dismissals)=='table' and type(c.dismissals.uses)=='table' and c.dismissals.uses or {}
 local g=QuestGuides[key]
 local r=p and type(p.progress)=='table' and p.progress[key]
 return uses[key]=='hide' or hidden['region:112']==true or g and hidden['category:'..tostring(g.category)]==true
  or type(r)=='table' and r.manual_complete==true
end
function M.rows(ctx,all)
 local v=live(ctx);if not v then return {}end
 local c,s=ctx.config,ctx.state
 local p=type(c.tracker)=='table' and c.tracker
 if p and type(p.progression_suggestions)=='table' and p.progression_suggestions[1]==false then return {}end
 local dismissed=settings(c,v.owner,false);local out={}
 local function add(id,row)
  local uses=type(c.dismissals)=='table' and type(c.dismissals.uses)=='table' and c.dismissals.uses or {}
  if row.mission_key and (uses[row.mission_key]=='hide' or uses['mission:'..row.mission_key]=='hide')then return end
  if not all and dismissed and (dismissed[id]==true or id=='cop_intro' and dismissed.cop_story==true or id=='cop_story' and (dismissed.sea==true or row.mission_key=='cop:110' and dismissed.cop_intro==true)) then return end
  row.id='milestone:'..id;row.nudge_id=id;row.kind='milestone';row.key=row.id
  row.owner=v.owner;row.zone=v.zone;row.automatic=true;row.compact=false;row.priority=40
  row.fingerprint=(row.quest_key or row.mission_key or '')..'|'..(row.objective or '')..'|'..(row.progress or '')..'|'..tostring(row.raw or '')
  out[#out+1]=row
 end
 -- Both routes are alternatives. A completed route or positive observed unlock
 -- suppresses advice even when the other route is absent from the journal.
 local a,b=bit(s,'active',24),bit(s,'active',10)
 local da,db=bit(s,'completed',24,true),bit(s,'completed',10,true)
 if da~=true and db~=true and not support_unlocked(c,v) then
  local key=a==true and '112:24' or b==true and '112:10'
  if key and not hidden_quest(c,key) then
   local step=next_step(c,key,v.owner,false)
   add('subjob',{title='Support job • continue',quest_key=key,objective=step and step.title or 'Check the current support-job route',
    location=step and ((step.where or '')..' | '..(step.zone or '')) or '',progress='Already started • current level does not hide this guide'})
  elseif a==false and b==false and da==false and db==false and integer(v.main_level,17,99) then
   key=v.zone==248 and '112:24' or v.zone==249 and '112:10' or nil
   if key and not hidden_quest(c,key) or not key and not(hidden_quest(c,'112:24') and hidden_quest(c,'112:10'))then
    add('subjob',{title='Support job • '..(v.main_level==17 and 'coming up' or 'check access'),quest_key=key,
     objective=key=='112:24' and 'Speak to Isacio (G-10) in Selbina' or key=='112:10' and 'Speak to Vera (G-10) in Mhaura' or 'Choose Selbina or Mhaura for the support-job quest',
     location='Isacio (G-10), Selbina / Vera (G-10), Mhaura',progress='Reference level 18 • confirm the server requirement with the NPC'})
   end
  end
 end
 local q=mission_fresh(s)
 if q then
  local cop,raw=Missions.current(s,'cop')
  local cs=cop and Missions.status(s,cop.key)
  if v.zone==126 and cop and cop.key=='cop:110' and cs and not cs.completed and not (q.saved and q.saved.cop) then
   local step=next_step(c,'cop:110',v.owner,true)
   -- An existing tower check must not send the player back for the intro.
   if step and step.id=='tower' then add('cop_intro',{title='CoP • nearby introduction',mission_key='cop:110',
    objective="Enter Lower Delkfutt's Tower from Qufim",location="Qufim Island → Lower Delkfutt's Tower",
    progress=cs.postponed and 'Story postponed • resume at Tales\' Beginning' or 'Check the opening scene; this does not mark it complete'})end
  end
  -- We use only a freshly current campaign entry and its authored next step.
  -- These are route goals, not claims that travel access is already unlocked.
  for _,goal in ipairs({{id='sky',group='zilart',last=24,label='Sky'}})do
   local row=Missions.current(s,goal.group)
   if row and row.id<=goal.last and not(q.saved and q.saved[goal.group])then
    local status=Missions.status(s,row.key)
    if status.current and not status.completed then
     local step=next_step(c,row.key,v.owner,true)
     add(goal.id,{title=goal.label..' access • next milestone',mission_key=row.key,
      objective=step and step.title or 'Check your current mission in the game journal',
      location=step and step.zone or row.name,progress=row.number..' • '..row.name})
    end
   end
  end
 end
 -- Story pointers follow only a freshly current journal entry, not guessed
 -- numeric successors. CoP continues beyond Sea; ToAU uses its own 0x80 section.
 for _,story in ipairs({{group='cop',section=65535,label='CoP'}, {group='toau',section=128,label='ToAU'}})do
  local fresh=mission_fresh(s,story.section)
  local row,raw=Missions.current(s,story.group)
  local status=row and Missions.status(s,row.key)
  if fresh and row and status.current and not status.completed and not status.saved then
   local duplicate=false
   for _,prior in ipairs(out)do if prior.mission_key==row.key then duplicate=true end end
   local guide=MissionGuides[row.key]
   -- Keep route selection and checklists as manual fallbacks. Do not mutate
   -- records just to render a reminder, or silently infer terminal completion.
   if not duplicate and type(guide)=='table' and not guide.terminal then
    local step=next_step(c,row.key,v.owner,true)
    local wait=step and require('wait_timers').status(c,'mission',row.key,step.wait_step or step.id)
    local r=type(c.mission_steps)=='table' and c.mission_steps[row.key]
    local manual=type(r)=='table' and type(r.done)=='table' and next(r.done)~=nil
    add(story.group..'_story',{title=story.label..' storyline • continue',mission_key=row.key,raw=raw,
     objective=step and step.title or 'Checklist finished; confirm the next mission in your game journal',
     location=step and step.zone or '',progress=row.number..' • '..row.name..(manual and ' | Manual checklist guidance' or ' | Current journal mission'),
     hint=step and (step.warning and 'Route / preparation caution: open guide' or 'Requirements and next steps: open guide') or nil,
     note=step and step.text,wait_label=wait and wait.compact_label})
   end
  end
 end
 return out
end
function M.current(ctx,row)
 if type(row)~='table'then return end
 for _,r in ipairs(M.rows(ctx))do if r.nudge_id==row.nudge_id and r.owner==row.owner and r.zone==row.zone and r.fingerprint==row.fingerprint then return r end end
end
function M.action(ctx,row,action)
 local r=M.current(ctx,row);if not r then return false end
 if action=='dismiss'then local p=settings(ctx.config,r.owner,true);if not p then return false end;p[r.nudge_id]=true;return true end
 return false
end
function M.suppressed(ctx)
 local v=live(ctx);if not v then return {}end
 local p=settings(ctx.config,v.owner,false);local out={}
 for _,id in ipairs({'subjob','cop_intro','sky','sea','cop_story','toau_story'})do if p and p[id]==true then out[#out+1]={nudge_id=id,title=labels[id],owner=v.owner,zone=v.zone}end end
 return out
end
function M.restore(ctx,row)
 local v=live(ctx);if not v or type(row)~='table' or row.owner~=v.owner or row.zone~=v.zone or not labels[row.nudge_id]then return false end
 local p=settings(ctx.config,v.owner,false);if not p or p[row.nudge_id]~=true then return false end;p[row.nudge_id]=nil;return true
end
return M
