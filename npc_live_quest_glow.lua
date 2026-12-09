-- Live-only Jeuno slice verified against Phoenix beta 72d0ff1. No quest
-- autostarts, flips, or progression deductions from a guide alone.
local Fame=require('fame')
local Steps=require('quest_steps')
local Available=require('phoenix_availability')
local M={}
local rules={
 [243]={{id=17772577,key='104:24',name='Radeivepart',fame={'jeuno',4},item=16522}},
 [244]={{id=17776662,key='104:22',name='Rouliette',accept='104:6',item=531},
        {id=17776667,key='104:6',name='Ilumida',fame={'jeuno',4},avoid='104:66'}},
 [245]={{id=17780769,key='104:3',name='Derrick',fame={'jeuno',5},finish='104:2'},
        {id=17780747,key='104:26',name='Garnev',fame={'norg',2},accept='104:2',item=554}},
 [246]={{id=17784840,key='104:25',name='Imasuke',fame={'jeuno',2},avoid_brd=true,item=16631}},
}
local function flags(s,key)
 local id=type(key)=='string' and tonumber(key:match('^104:(%d+)$'))
 if not id or not s.seen or type(s.seen[104])~='number' or type(s.seen[168])~='number'
  or s.seen[104]<=0 or s.seen[168]<=0 or (s.saved and s.saved[104]) then return end
 local a=s.active and s.active[104];local b=s.completed and s.completed[104]
 if type(a)~='string' or type(b)~='string' or #a~=32 or #b~=32 then return end
 local n,bit=math.floor(id/8)+1,2^(id%8)
 return math.floor(a:byte(n)/bit)%2==1,math.floor(b:byte(n)/bit)%2==1
end
local function requirements(c,s,ctx,r,now,starts)
 if r.avoid_brd then
  local active,done=flags(s,'104:65')
  if active~=false or done==nil or not ctx.main_job or ctx.main_job==10 then return false end
 end
 if r.avoid then local active=flags(s,r.avoid);if active~=false then return false end end
 if not starts then return true end
 if r.fame then
  local a=Fame.get(c,r.fame[1])
  if not c.fame or c.fame.owner~=ctx.owner or not a or not a.seen_at or now<a.seen_at or now-a.seen_at>600 or a.level<r.fame[2] then return false end
 end
 if r.accept then local a,done=flags(s,r.accept);if a~=true or done~=false then return false end end
 if r.finish then local _,done=flags(s,r.finish);if done~=true then return false end end
 return true
end
function M.resolve(c,s,ctx,counts,now)
 local rows={}
 if not ctx or not rules[ctx.zone] or not s or s.owner~=ctx.owner or s.bound_config~=c or not c.mog_rank or c.mog_rank.owner~=ctx.owner then return rows end
 local main=type(counts)=='table' and counts._main
 for _,r in ipairs(rules[ctx.zone])do
  local active,done=flags(s,r.key)
  if Available.quest(r.key) and done==false and not Steps.hidden(c,s,r.key) then
   local q=Steps.status(c,s,r.key)
   local step=q.next_step
   if not q.completed and not q.repeat_run and step then
    if active==false and step.id=='accept' and step.zone_id==ctx.zone and (q.done or 0)==0 and requirements(c,s,ctx,r,now,true) then
     rows[#rows+1]={id=r.id,name=r.name,code=3}
    elseif active==true and r.item and (c.goals and c.goals[r.key] or c.quest_steps and c.quest_steps.focus_key==r.key)
      and step.id=='complete' and step.zone_id==ctx.zone and main and (main[r.item] or 0)>0 and requirements(c,s,ctx,r,now,false) then
     rows[#rows+1]={id=r.id,name=r.name,code=4}
    end
   end
  end
 end
 return rows
end
return M
