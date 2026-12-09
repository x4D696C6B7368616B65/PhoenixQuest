-- Source-audited simple quest interactions from Phoenix beta 72d0ff1.
-- No inferred prerequisites, zone-name heuristics or repeat-turn-in guesses.
local Steps=require('quest_steps')
local Available=require('phoenix_availability')
local Fame=require('fame')
local M={}
local rules={
 [230]={{id=17719328,key='80:0',name='Glenne',accept='step1'},
        {id=17719491,key='80:74',name='Femitte',accept='step1',fame={'sandoria',4},avoid='80:113'},
        {id=17719496,key='80:77',name='Legata',accept='step1',trade='step3',item=768,n=4},
        {id=17719495,key='80:69',name='Parvipon',accept='step1',trade='step3',item=856,n=3}},
 [231]={{id=17723404,key='80:1',name='Miageau',accept='step1'}},
 [232]={{id=17727502,key='80:81',name='Nogelle',accept='step1',trade='step3',item=1019,n=3}},
 [234]={{id=17735699,key='88:0',name='Wahid',accept='accept'},
        {id=17735739,key='88:31',name='Black Mud',accept='accept',fame={'bastok',2}},
        {id=17735693,key='88:39',name='Gerbaum',accept='accept',trade='trade',item=560,n=3}},
 [235]={{id=17739843,key='88:41',name='Foss',accept='accept',trade='trade',item=90,n=5}},
 [236]={{id=17743930,key='88:36',name='Benita',accept='accept',trade='trade',item=928,n=1}},
 [240]={{id=17760308,key='96:52',name='Tokaka',accept='accept',avoid='96:11'}},
 [241]={{id=17764412,key='96:27',name='Kuoh Rhel',accept='accept',fame={'windurst',2},avoid='96:45'},
        {id=17764480,key='96:39',name='Illu Bohjaa',accept='accept'},
        {id=17764533,key='96:62',name='Gioh Ajihri',accept='accept',fame={'windurst',2}}},
}
local function flags(s,key)
 local port,id=key:match('^(%d+):(%d+)$')
 port,id=tonumber(port),tonumber(id)
 if not s.seen or type(s.seen[port])~='number' or type(s.seen[port+64])~='number'
   or s.seen[port]<=0 or s.seen[port+64]<=0 or (s.saved and s.saved[port]) then return end
 local a=s.active and s.active[port];local b=s.completed and s.completed[port]
 if type(a)~='string' or type(b)~='string' or #a~=32 or #b~=32 then return end
 local n,bit=math.floor(id/8)+1,2^(id%8)
 return math.floor(a:byte(n)/bit)%2==1,math.floor(b:byte(n)/bit)%2==1
end
local function exact(step,ctx,r,id)
 -- Older Sandy guides don't expose zone_id on these steps. The source-backed
 -- identity is exact; still require the guide to identify this exact subject.
 return step and step.id==id and (step.zone_id==nil or step.zone_id==ctx.zone)
   and type(step.where)=='string' and step.where:sub(1,#r.name+2)==r.name..' ('
end
local function can_offer(c,s,ctx,r,now)
 -- Different interaction scripts can win this NPC's dialogue. Unless the
 -- competing quest is known not to be active, don't promise the offer.
 if r.avoid and flags(s,r.avoid)~=false then return false end
 if not r.fame then return true end
 if type(now)~='number' or not c.fame or c.fame.owner~=ctx.owner then return false end
 local f=Fame.get(c,r.fame[1])
 return f~=nil and f.seen_at<=now and now-f.seen_at<=600 and f.level>=r.fame[2]
end
function M.resolve(c,s,ctx,counts,now)
 local rows={}
 if not ctx or type(ctx.owner)~='string' or ctx.owner=='' or not rules[ctx.zone] or not s
   or s.owner~=ctx.owner or s.bound_config~=c or not c.mog_rank or c.mog_rank.owner~=ctx.owner then return rows end
 local main=type(counts)=='table' and counts._main
 for _,r in ipairs(rules[ctx.zone]) do
  local active,done=flags(s,r.key)
  if done==false and Available.quest(r.key) and not Steps.hidden(c,s,r.key) then
   local q=Steps.status(c,s,r.key)
   if not q.completed and not q.repeat_run then
    local code
    if active==false and (q.done or 0)==0 and exact(q.next_step,ctx,r,r.accept) and can_offer(c,s,ctx,r,now) then
     code=3
    elseif active==true and r.trade and exact(q.next_step,ctx,r,r.trade)
      and (c.goals and c.goals[r.key] or c.quest_steps and c.quest_steps.focus_key==r.key)
      and type(main)=='table' and type(main[r.item])=='number' and main[r.item]>=r.n then
     code=4
    end
    if code then rows[#rows+1]={id=r.id,name=r.name,code=code} end
   end
  end
 end
 return rows
end
return M
