-- Personal intent only. No progress, travel registration, rewards or game actions.
local M={}
M.routes=require('immortal_route_data')
local function owner(c)
 local d=package.loaded.mission_step_detection
 local who=d and d.owner(c)
 return type(who)=='string' and who~='' and type(c.mog_rank)=='table' and c.mog_rank.owner==who and who or nil
end
function M.ready(c)return owner(c)~=nil end
function M.find(id)
 for _,r in ipairs(M.routes)do if r.id==id then return r end end
end
function M.selection(c)
 local who=owner(c);local r=c.immortal_route_choice
 if who and type(r)=='table' and r.version==1 and r.owner==who then return M.find(r.route) end
end
function M.choose(c,id)
 local who=owner(c);if not who or id~=nil and not M.find(id) then return false end
 local old=c.immortal_route_choice
 if type(old)=='table' and old.version==1 and old.owner==who and old.route==id then return false end
 c.immortal_route_choice={version=1,owner=who,route=id};return true
end
function M.guidance(r)
 return r.path..' '..r.requirements..' Deliver the Supplies Package to '..r.npc..'.'
end
function M.guide(c,g)
 local r=M.selection(c);if not r then return g end
 local out={};for k,v in pairs(g)do out[k]=v end;out.steps={}
 for i,s in ipairs(g.steps)do
  local t={};for k,v in pairs(s)do t[k]=v end;out.steps[i]=t
  if s.id=='deliver' then
   t.title='Deliver to one Immortal | planned: '..r.label
   t.zone=r.zone;t.hint=M.guidance(r);t.text=t.hint
   t.warning='Travel and portal registration alone do not prove delivery. Check this checkpoint only after a valid package handover.'
  end
 end
 return out
end
return M
