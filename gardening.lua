-- External reference recipes; Phoenix values may differ and can be overridden.
local M={}
local fruit=''
M.data={
 [620]={seed='Grain Seeds',feed1='Fire Crystal x1',feed2='N/A (one feed)',yield='8-16',source=''},
 [4363]={seed='Fruit Seeds',feed1='None (skip)',feed2='Light Crystal x1',yield='6-12',source=fruit},
 [4503]={seed='Fruit Seeds',feed1='Ice Crystal x1',feed2='Ice Crystal x1',yield='6-12',source=fruit},
 [4445]={seed='Fruit Seeds',feed1='Fire Crystal x1',feed2='Fire Crystal x1',yield='8-16',source=fruit},
 [4450]={seed='Fruit Seeds',feed1='None (skip)',feed2='Lightning Crystal x1',yield='6-12',source=fruit},
 [4274]={seed='Tree Cuttings',feed1='None (skip)',feed2='Dark Crystal x1',yield='4-8',source=''},
}
function M.ensure(c) c.gardening=c.gardening or {} end
function M.get(c,id)
 M.ensure(c)
 local v=c.gardening[tostring(id)]
 if v and v.enabled[1] then
  return {seed=v.seed[1],feed1=v.feed1[1],feed2=v.feed2[1],yield=v.yield[1],only=v.only[1],manual=true}
 end
 return M.data[id]
end
function M.edit(c,id)
 M.ensure(c);local key=tostring(id)
 if not c.gardening[key] then
  local d=M.data[id] or {}
  c.gardening[key]={enabled={false},only={false},seed={d.seed or ''},feed1={d.feed1 or ''},feed2={d.feed2 or ''},yield={d.yield or ''}}
 end
 return c.gardening[key]
end
function M.badge(c,id)
 local d=M.get(c,id)
 if not d then return '' end
 return d.only and ' [GARDEN ONLY*]' or ' [GARDEN]'
end
return M
