-- Native resource descriptions are read locally on demand. Never download or
-- redistribute client DAT art/text; Phoenix server facts are separately labeled.
local M={source=require('item_effects_source')}
local descriptions,order={},{}
local function clean(s)
 if type(s)~='string' then return nil end
 s=s:gsub('\r\n','\n'):gsub('\r','\n'):gsub('[%z\1-\8\11\12\14-\31\127]',''):gsub('^%s+',''):gsub('%s+$','')
 if s=='' then return nil end
 return s
end
function M.description(id)
 id=tonumber(id);if not id or id<1 or id>=65535 or id%1~=0 then return nil end
 local cached=descriptions[id]
 if cached and (cached.value or os.time()<cached.retry)then return cached.value end
 local ok,s=pcall(function()
  local r=AshitaCore:GetResourceManager():GetItemById(id)
  if not r or tonumber(r.Id)~=id then return nil end
  local d=r.Description
  -- Ashita Lua exposes C++ fields as one-based tables: default=1,
  -- Japanese=2, English=3. Use local default only if English is unavailable.
  return clean(type(d)=='table' and d[3] or nil) or clean(type(d)=='table' and d[1] or d)
 end)
 -- A missing native resource may be temporary. Bound both successful
 -- and failed lookups; retry negatives only after a short interval.
 if not cached then
  if #order>=512 then descriptions[table.remove(order,1)]=nil end
  order[#order+1]=id
 end
 descriptions[id]={value=ok and s or nil,retry=os.time()+2}
 return ok and s or nil
end
function M.get(id)return M.source[tonumber(id)]end
function M.duration(n)
 if type(n)~='number' or n<=0 then return nil end
 local m,s=math.floor(n/60),n%60
 if s==0 then return m%60==0 and string.format('%gh',m/60) or m..' min' end
 return m>0 and (m..' min '..s..' sec') or s..' sec'
end
function M.summary(r,id)
 local a=M.get(id)
 if a and a.max_swings then return a.max_swings==2 and 'Occasionally attacks twice' or 'Occasionally attacks 2–'..a.max_swings..' times' end
 if a and (a.kind=='food' or a.kind=='consumable') and #a.stats>0 then
  local snippets={};for j=1,math.min(2,#a.stats)do snippets[j]=a.stats[j]end
  return table.concat(snippets,' • ')..(M.duration(a.duration) and ' • '..M.duration(a.duration)or '')
 end
 if r then
  return (r.level and ('Lv '..r.level..' • ')or '')..(r.stats and r.stats~='' and r.stats or r.learn and ('Teaches '..r.learn) or r.kind or '')
 end
end
return M
