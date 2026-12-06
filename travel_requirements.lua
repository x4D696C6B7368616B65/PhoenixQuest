-- Read-only route eligibility. Manual records are context, never live proof.
local T=require('travel')
local Detector=require('detector')
local Missions=require('missions')
local I=require('inventory')
local M={}
local function enough(value,minimum)if type(value)=='number' then return value>=minimum end end
function M.new(id,label,value,provenance,extra)
 local r={id=id,label=label,value=value,status=value==true and 'met' or value==false and 'missing' or 'unknown',provenance=provenance or 'not observed'}
 for k,v in pairs(extra or {})do r[k]=v end
 return r
end
function M.key(id,label)
 return M.new('key:'..id,label,(T.live.keys or {})[id],'live key-item reader')
end
function M.level(minimum)
 local v=T.live.level
 return M.new('level:'..minimum,'Main job level '..minimum..'+',enough(v,minimum),'live main-job level')
end
function M.quest_evidence(c,state,key)
 local port,id=key:match('^(%d+):(%d+)$');port,id=tonumber(port),tonumber(id)
 local value=state and Detector.valid(port,id) and Detector.flag(state,'completed',port,id)
 if type(value)~='boolean' then value=nil end
 local record=c.quest_steps and c.quest_steps.progress and c.quest_steps.progress[key]
 return value,record and record.manual_complete==true or false,state and state.saved and state.saved[port]==true or false
end
function M.unlock(c,state,id,counts)
 local r=T.by_id[id]
 if not r then return M.new('unlock:'..tostring(id),'Verify '..tostring(id),nil,'No reviewed unlock definition')end
 local value;local p=c.travel or {};local provenance='required unlock not observed';local note
 if p.confirmed and p.confirmed[id] then note='Your manual unlock note' end
 if r.kind=='outpost' then
  local nation=T.live.nation;local o=nation~=nil and p.observed_outposts and p.observed_outposts[tostring(nation)]
  value=o and o.values and o.values[id];provenance='passively observed guard menu'
  local notes=nation~=nil and p.outposts and p.outposts[tostring(nation)]
  if notes and notes[id]~=nil then note='Your supply-run record' end
 elseif r.key_item then value=(T.live.keys or {})[r.key_item];provenance='live key-item reader'
 elseif r.spell then value=(T.live.spells or {})[r.spell];provenance='live spell reader'
 elseif r.quest~='' then
  local complete,manual,saved=M.quest_evidence(c,state,r.quest)
  if manual then note='Your manual quest-completion note' end
  provenance=saved and 'character-bound saved quest journal' or 'live quest journal'
  if r.kind=='wildcat' then
   local m=Missions.status(state,'toau:1');local _,current=Missions.current(state,'toau')
   local mission=m.completed==true or (type(current)=='number' and current>1 and current<65535)
   if complete==false then value=false elseif complete==true and mission then value=true end
   provenance=provenance..' plus ToAU mission progress'
  elseif r.quest_grants then value=complete end
 end
 if type(value)~='boolean' then value=nil end
 if c.mog_rank and c.mog_rank.owner and state and state.owner and c.mog_rank.owner~=state.owner then
  value=nil;provenance='Active character and saved unlock owner do not agree'
 end
 return M.new('unlock:'..id,r.name,value,provenance,{note=note})
end
function M.spell(spell,name,job,minimum)
 local l=T.live;local usable
 if l.job==job and type(l.level)=='number' and l.level>=minimum or l.subjob==job and type(l.sublevel)=='number' and l.sublevel>=minimum then usable=true
 elseif type(l.job)=='number' and type(l.level)=='number' and (l.subjob==nil or type(l.sublevel)~='number') then usable=nil
 elseif type(l.job)=='number' and type(l.level)=='number' then usable=false end
 return {
  M.new('spell:'..spell,name..' learned',(l.spells or {})[spell],'live spell reader'),
  M.new('cast-job:'..spell,'Job/level able to cast '..name,usable,'live main/sub job and level'),
  M.new('mp:'..spell,'Enough MP for '..name,nil,'No authoritative MP-cost/resource adapter'),
  M.new('recast:'..spell,name..' recast ready',nil,'No authoritative recast adapter'),
  M.new('cast-area:'..spell,'Area permits '..name,nil,'No authoritative spell-area adapter'),
 }
end
function M.inventory(id,needed,counts,label)
 local main=I.main(counts);local have=main and (main[id] or 0)
 return M.new('inventory:'..id,(label or ('Item '..id))..' in Inventory: need '..needed..(have~=nil and ', have '..have or ', count unread'),enough(have,needed),'Inventory scan',{item=id,required=needed,available=have})
end
function M.summarize(target,requirements)
 target.requirements=requirements or {};target.missing={};target.unconfirmed={}
 local phrases={}
 for _,r in ipairs(target.requirements)do
  if r.status=='missing' then target.missing[#target.missing+1]=r;phrases[#phrases+1]='Missing: '..r.label
  elseif r.status~='met' then target.unconfirmed[#target.unconfirmed+1]=r;phrases[#phrases+1]='Unconfirmed: '..r.label end
 end
 target.eligibility=#target.missing>0 and 'missing' or #target.unconfirmed>0 and 'unknown' or 'ready'
 target.status=target.eligibility=='ready' and 'usable' or target.eligibility
 target.condition=#phrases>0 and table.concat(phrases,'; ') or nil
 return target
end
function M.append(a,b)for _,v in ipairs(b or {})do a[#a+1]=v end;return a end
-- Cumulative path accounting; reusable requirements are never deducted.
function M.resources(previous,edge)
 local out={gil=previous and previous.gil or 0,unknown_fares=previous and previous.unknown_fares or 0,estimated_gil=previous and previous.estimated_gil or 0,consumed={}}
 for id,n in pairs(previous and previous.consumed or {})do out.consumed[id]=n end
 out.gil=out.gil+(edge.fare or 0);out.unknown_fares=out.unknown_fares+(edge.variable_fare and 1 or 0);out.estimated_gil=out.estimated_gil+(edge.estimated_fare or 0)
 for id,n in pairs(edge.consumes or {})do out.consumed[id]=(out.consumed[id] or 0)+n end
 return out
end
function M.resource_requirements(resources,counts)
 local out={};local gil=T.live.gil
 if resources.gil>0 or resources.unknown_fares>0 then
  local value
  if type(gil)=='number' and gil<resources.gil then value=false
  elseif type(gil)=='number' and resources.unknown_fares==0 then value=true end
  out[#out+1]=M.new('budget:gil','Whole-route confirmed fares '..resources.gil..' gil'..(resources.unknown_fares>0 and ' + unconfirmed ticket/fees' or '')..((resources.estimated_gil or 0)>0 and ('; inherited fee estimate '..resources.estimated_gil..' gil') or '')..(type(gil)=='number' and '; have '..gil or '; balance unread'),value,'live commerce.balance inventory-slot reader; unverified estimates excluded from confirmed spending',{required=resources.gil,available=gil,unquoted=resources.unknown_fares,estimated=resources.estimated_gil})
 end
 local ids={};for id in pairs(resources.consumed)do ids[#ids+1]=id end;table.sort(ids)
 for _,id in ipairs(ids)do out[#out+1]=M.inventory(id,resources.consumed[id],counts,'Whole-route '..(id==4181 and 'Instant Warp scrolls' or id==2186 and 'Imperial Silver Pieces' or 'item '..id))end
 return out
end
return M
