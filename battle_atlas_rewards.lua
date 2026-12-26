-- Preserve the original reward wording. Orb IDs are exact source rows;
-- the gil entry is not an item and is never mapped by ordinal.
local M={}
local IDs=require('battle_atlas_orb_loot_ids')
local Names=require('battle_atlas_reward_names')
local Catalog=require('item_catalog')
local function norm(s)return tostring(s or ''):lower():gsub('[^%w]','')end
function M.rows(r,shop)
 local rows={};local exact=not shop and (r.group=='bcnm' or r.group=='ksnm') and IDs[tostring(r.zone)..':'..tostring(r.index)]
 local j=0
 for k,label in ipairs(shop and r.shop_rewards or r.drops or {})do
  local ids={}
  if exact then
   if not label:match('^%d[%d,]* gil$')then
    j=j+1;local id=exact[j];local a=id and Catalog.get(id)
    if a and (norm(label)==norm(a.name) or norm(label)==norm(a.alias))then ids={id}end
   end
  else ids=Names[label]or{}end
  rows[#rows+1]={label=label,ids=ids,key=(shop and 'shop' or 'drop')..k}
 end
 return rows
end
return M
