-- Passive job-unlock advice. Suggestions are not acceptance or proof of eligibility.
local D=require('detector')
local Jobs=require('jobs')
local Steps=require('quest_steps')
local Catalog=require('catalog')
local R=require('travel').routes
local Availability=require('phoenix_availability')
local M={}
local function integer(v,a,b)return type(v)=='number' and v==v and v%1==0 and v>=a and v<=b end
local function split(k)local p,id=k:match('^(%d+):(%d+)$');return tonumber(p),tonumber(id)end
local by_id={};for _,j in ipairs(Jobs.rows)do if not j.base then by_id[j.id]=j end end
-- Explicit starter overrides avoid presenting a prerequisite/farming step as
-- the acceptance NPC. These reuse shipped job/goal/successor reference data.
local starters={
 ['80:10']={zone=230,where='Balasiel (F-7)'},['80:19']={zone=230,where='Balasiel (F-7)'},['80:29']={zone=230,where='Balasiel (F-7)'},
 ['104:5']={zone=245,where="Dietmund's door (G-11)"},
 ['104:19']={zone=244,where='Brutus (source x -55, z 95)',action='Speak to Brutus'},
 ['104:11']={zone=245,where='Mertaire (I-8)'},['104:12']={zone=245,where='Mertaire (I-8)',action='Bring Poetic Parchment to Mertaire'},
 ['104:20']={zone=103,where='Song Runes (source x -721, z 102)',action='Examine the Valkurm Song Runes'},
 ['80:93']={zone=232,where='Arminibit (Cargo Room A; map grid unverified)'},
 ['96:75']={zone=239,where='House of the Hero door (map grid unverified)'},
}
local function live(ctx)
 if type(ctx)~='table' or ctx.recommendation_ready~=true or type(ctx.job_nearby_context)~='function' then return end
 local c,s=ctx.config,ctx.state
 if type(c)~='table' or type(s)~='table' or s.bound_config~=c or type(c.mog_rank)~='table' then return end
 local ok,v=pcall(ctx.job_nearby_context)
 if not ok or type(v)~='table' or type(v.owner)~='string' or v.owner=='' or v.owner~=s.owner or v.owner~=c.mog_rank.owner or not integer(v.zone,1,1023)then return end
 return v
end
M.context=live
local function flag(s,kind,key,fresh)
 local p,id=split(key);local log=D.logs[p];local data=type(s[kind])=='table' and s[kind][p]
 if not log or type(data)~='string' or #data~=(log.limit or 256)/8 then return end
 if fresh and (not integer(s.seen and s.seen[kind=='completed' and log.completed or p],1,2147483647)
  or kind=='completed' and s.saved and s.saved[p]==true)then return end
 return math.floor(data:byte(math.floor(id/8)+1)/2^(id%8))%2==1
end
local function saved(c,owner)
 local all=type(c.job_nearby)=='table' and c.job_nearby
 return all and all.version==1 and type(all.by_owner)=='table' and type(all.by_owner[owner])=='table' and all.by_owner[owner] or nil
end
local function write(c,owner)
 if c.job_nearby~=nil and (type(c.job_nearby)~='table' or c.job_nearby.version~=1 or type(c.job_nearby.by_owner)~='table')then return end
 if c.job_nearby==nil then c.job_nearby={version=1,by_owner={}}end
 local all=c.job_nearby.by_owner
 if all[owner]~=nil and type(all[owner])~='table'then return end
 if not all[owner]then all[owner]={}end
 return all[owner]
end
local function disabled(c)
 local p=type(c.tracker)=='table' and c.tracker or {}
 return type(p.job_suggestions)=='table' and p.job_suggestions[1]==false
end
local function raw_progress(c,key)
 local q=type(c.quest_steps)=='table' and c.quest_steps
 local r=q and type(q.progress)=='table' and q.progress[key]
 if type(r)~='table'then return false end
 for _,yes in pairs(type(r.done)=='table' and r.done or {})do if yes==true then return true end end
 return false
end
local function starter(j,key,s)
 local v=starters[key]
 if v then return v.zone,v.where,v.action end
 local first=s.guide and s.guide.steps and s.guide.steps[1]
 return j.zone or first and first.zone_id,first and first.where or (j.npc and (j.npc..' (map grid unverified)')),
  'Check with '..(j.npc or first and first.where or 'the starting NPC')
end
local function zone_scope(c,from,to)
 if from==to then return 0,'HERE' end
 local wide=c.travel and type(c.travel.region)=='table' and c.travel.region[1]==true
 if wide and R.city_by_zone[from] and R.city_by_zone[from]==R.city_by_zone[to]then return 1,'SAME CITY' end
end
-- One verified character snapshot for a synchronous read-only list build.
-- Click handlers enter through M.evaluate again and always re-read identity.
local function evaluate(ctx,v,id,include_dismissed,statuses)
 local j=by_id[id];if not v or not j or not Availability.job(id) then return end
 local c,s=ctx.config,ctx.state
 if disabled(c)then return end
 local store=saved(c,v.owner)
 if not include_dismissed and store and store[tostring(id)]==true then return end
 local note=type(c.job_notes)=='table' and c.job_notes[tostring(id)]
 if type(note)=='table' and note.unlocked==true or v.main_job==id then return end
 local function status(key)
  local q=statuses[key]
  if not q then q=Steps.status(c,s,key);statuses[key]=q end
  return q
 end
 local final=status(j.final_key)
 if final.completed or flag(s,'completed',j.final_key,false)==true then return end
 local key,st,index
 -- Preserve an actual in-progress quest even if an earlier journal section is
 -- loading. Never infer acceptance from manually checked preparatory steps.
 for i=#j.keys,1,-1 do
  local k=j.keys[i];local q=status(k)
  if not q.completed and flag(s,'active',k,true)==true then key,st,index=k,q,i;break end
 end
 if not key then
  for i,k in ipairs(j.keys)do
   local q=status(k)
   if not q.completed then key,st,index=k,q,i;break end
  end
 end
 if not key or Steps.hidden(c,s,key)then return end
 local active=flag(s,'active',key,true)==true
 local guide_progress=raw_progress(c,key)
 local ongoing=active or guide_progress
 local level=integer(v.main_level,1,99) and v.main_level or nil
 if not ongoing and (not level or level<29)then return end
 -- A fresh negative active AND completed snapshot avoids advertising a new
 -- unlock from unknown/restored history. Ongoing guides remain usable.
 if not ongoing and (flag(s,'active',key,true)~=false or flag(s,'completed',key,true)~=false)then return end
 local zone,where,action=starter(j,key,st)
 local step=ongoing and st.next_step
 if step then
  local destination=step.zone_id
  if not destination and step.zone then for z,name in pairs(R.zone_names)do if name==step.zone then destination=z;break end end end
  if destination then zone=destination;where=step.where or where;action=step.title end
 end
 if not zone then return end
 local scope,proximity=zone_scope(c,v.zone,zone);if scope==nil then return end
 local mode=active and 'active' or guide_progress and 'guide' or level==29 and 'future' or 'start'
 local label=mode=='active' and 'Continue job unlock' or mode=='guide' and 'Guide in progress' or mode=='future' and 'Future job unlock' or 'Job unlock nearby'
 local hint
 if not ongoing then
  if index>1 then
   local previous=j.keys[index-1]
   if flag(s,'completed',previous,true)~=true then hint='Check prerequisite completion in your quest log' end
  end
  if key=='104:5' and flag(s,'completed','104:4',true)~=true then hint="Requires Chocobo's Wounds completed" end
  if key=='96:75' then hint="Bring Carbuncle's Ruby in Inventory" end
  if key=='128:5' then hint='Carry 1,000 gil; follow the dialogue guide' end
  if key=='104:12' then hint='Bring Poetic Parchment in Inventory' end
  if id==19 or id==20 then hint='Confirm Wings of the Goddess access and NPC availability' end
  local req=st.guide and st.guide.fame_requirement
  if req then hint='Requires '..tostring(req.area)..' fame '..tostring(req.level)..'; check current fame' end
 end
 local location=(where or j.npc or 'Starting NPC')..' | '..(R.zone_names[zone] or j.area or ('Zone '..zone))
 local row={id='job_unlock:'..id,key=key,quest_key=key,job_id=id,job_key=tostring(id),kind=ongoing and 'quest' or 'job_unlock',
  title='Unlock '..j.name,objective=action or ('Check with '..(j.npc or where or 'the starting NPC')),
  location=location,label=label,hint=hint,automatic=true,job_suggestion=true,mode=mode,
  owner=v.owner,zone=v.zone,target_zone=zone,scope=scope,proximity=proximity,phase=key..':'..mode,
  progress=mode=='future' and 'Requires level 30 to start' or ongoing and Steps.checklist_label(st) or 'Level 30+ | Confirm the NPC offer'}
 if ongoing then
  row.title=Catalog[key] or row.title;row.step_id=step and step.id
  if not active then row.hint='Saved guide progress; acceptance is not confirmed' end
 elseif mode=='future' then
  row.objective='Plan '..(Catalog[key] or 'the unlock quest')
 end
 return row
end
function M.evaluate(ctx,id,include_dismissed)
 return evaluate(ctx,live(ctx),id,include_dismissed,{})
end
function M.rows(ctx,include_dismissed)
 local out={};local v=live(ctx)
 if not v then return out end
 local statuses={}
 for _,j in ipairs(Jobs.rows)do if not j.base then local row=evaluate(ctx,v,j.id,include_dismissed,statuses);if row then out[#out+1]=row end end end
 table.sort(out,function(a,b)if a.scope~=b.scope then return a.scope<b.scope end;if (a.mode=='active')~=(b.mode=='active')then return a.mode=='active'end;return a.job_id<b.job_id end)
 return out
end
function M.current(ctx,row)
 if type(row)~='table'then return end
 local now=M.evaluate(ctx,row.job_id,true)
 if now and now.owner==row.owner and now.zone==row.zone and now.key==row.key and now.phase==row.phase then return now end
end
function M.action(ctx,row,op)
 local current=M.current(ctx,row);if not current then return false end
 local c=ctx.config
 if op=='dismiss'then
  local p=write(c,current.owner);if not p or p[current.job_key]==true then return false end
  p[current.job_key]=true;return true
 elseif op=='pin'then
  c.goals=type(c.goals)=='table' and c.goals or {}
  if c.goals[current.key]then return false end
  local p,id=split(current.key)
  c.goals[current.key]={port=p,id=id,label=Catalog[current.key] or current.title,requirements={}};return true
 end
 return false
end
function M.suppressed(ctx)
 local v=live(ctx);local out={};if not v then return out end
 local p=saved(ctx.config,v.owner)
 for _,j in ipairs(Jobs.rows)do if p and p[tostring(j.id)]==true then out[#out+1]={job_id=j.id,owner=v.owner,name=j.name}end end
 return out
end
function M.restore(ctx,row)
 local v=live(ctx);if not v or type(row)~='table' or row.owner~=v.owner or not by_id[row.job_id]then return false end
 local p=saved(ctx.config,v.owner);if not p or p[tostring(row.job_id)]~=true then return false end
 p[tostring(row.job_id)]=nil;return true
end
return M
