-- Manual crafting tasks only; no packets, quest flags, inventory mutation or receipts.
-- Rules: Phoenix ed41f351f63b24e015059c5a58f1c29eb3f198ac,
-- Ominous_Cloud NPC scripts + era_ominous_cloud_toolbags override.
local M={wijnruit=951,tool_count=99}
M.tools={
 [1161]={name='Uchitake',bag=5308},[1164]={name='Tsurara',bag=5309},
 [1167]={name='Kawahori-Ogi',bag=5310},[1170]={name='Makibishi',bag=5311},
 [1173]={name='Hiraishin',bag=5312},[1176]={name='Mizu-Deppo',bag=5313},
 [1179]={name='Shihei',bag=5314},[1182]={name='Jusatsu',bag=5315},
 [1185]={name='Kaginawa',bag=5316},[1188]={name='Sairui-Ran',bag=5317},
 [1191]={name='Kodoku',bag=5318},[1194]={name='Shinobi-Tabi',bag=5319},
 [2553]={name='Sanjaku-Tenugui',bag=5417},
}
function M.supported(def)
 return type(def)=='table' and def.kind=='craft' and M.tools[def.result_id] or nil
end
function M.get(c,id)
 if not M.tools[id] then return nil end
 local t=type(c.ninja_tool_tasks)=='table' and c.ninja_tool_tasks[tostring(id)]
 return type(t)=='table' and t or nil
end
function M.add(c,def,key)
 if not M.supported(def) or type(key)~='string' then return nil end
 if type(c.ninja_tool_tasks)~='table' then c.ninja_tool_tasks={} end
 local t=M.get(c,def.result_id)
 if not t then t={steps={}};c.ninja_tool_tasks[tostring(def.result_id)]=t end
 if type(t.steps)~='table' then t.steps={} end
 t.pinned=true;t.recipe=key
 return t
end
function M.unpin(c,id)
 local t=M.get(c,id);if t then t.pinned=false;return true end
 return false
end
function M.mark(c,id,step,value)
 local t=M.get(c,id)
 if not t or not M.tools[id] or type(step)~='number' or step%1~=0 or step<1 or step>3 or type(value)~='boolean' then return false end
 if type(t.steps)~='table' then t.steps={} end
 t.steps[tostring(step)]=value or nil;return true
end
function M.progress(c,id)
 local t=M.get(c,id);local n=0
 for i=1,3 do if t and type(t.steps)=='table' and t.steps[tostring(i)]==true then n=n+1 end end
 return n
end
function M.pinned(c)
 local rows={}
 for id in pairs(M.tools) do local t=M.get(c,id);if t and t.pinned==true then rows[#rows+1]=id end end
 table.sort(rows,function(a,b)return M.tools[a].name<M.tools[b].name end)
 return rows
end
function M.requirements(id,counts)
 if not M.tools[id] then return {},false,false end
 -- Use the shared scanned main-bag snapshot, never infer readiness from totals.
 if type(counts)~='table' or type(counts._main)~='table' then counts=nil end
 return require('inventory').requirements({[tostring(id)]=99,['951']=1},counts)
end
return M
