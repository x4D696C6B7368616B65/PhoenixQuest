-- Read-only projections over durable, already observed evidence. Never award XP.
local L=require('legendary_activity_data');local M={}
local garden={garden_harvest='harvest',garden_feed='feed',garden_examine='examine'}
local function integer(n)return type(n)=='number' and n==n and n>=0 and n<math.huge and n%1==0 end
function M.supports(key)return garden[key]~=nil or key=='relic_completed_families'end
function M.count(c,key)
 local p=type(c)=='table' and c.mog_rank
 if type(p)~='table' then return 0 end
 if garden[key]then
  local g=p.garden;local counts=type(g)=='table' and g.counts
  local n=type(counts)=='table' and counts[garden[key]]
  return integer(n) and math.min(n,2147483647) or 0
 end
 if key=='relic_completed_families'then
  local t=p.trophies;local items=type(t)=='table' and t.items
  if type(items)~='table'then return 0 end
  local families={};local total=0
  for id,family in pairs(L.relic_terminal_items)do
   local row=items[tostring(id)]
   if type(row)=='table' and integer(row.first) and not families[family]then families[family]=true;total=total+1 end
  end
  return total
 end
 return 0
end
return M
