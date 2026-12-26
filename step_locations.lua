-- Display-only destinations; never modify route identifiers or step detection.
local curated=require('step_location_data')
local npc=require('step_location_npcs')
local tav=require('step_location_tavnazia').steps
local coords=require('step_location_coordinates')
local source_verified=require('step_location_source_verified')
local M={}
function M.enrich(guides)
 for key,guide in pairs(guides)do
  for _,step in ipairs(guide.steps or {})do
   local k=key..' '..step.id
   local label=tav[k] or source_verified[k] or coords[k] or curated[k] or npc[k]
   if label then
    step.display_location=label
    step.location_zone=step.zone;step.location_where=step.where;step.location_title=step.title
   end
  end
 end
end
function M.format(step,fallback_zone)
 if not step then return nil end
 -- Dynamic player-selected routes replace the authored label by changing one
 -- of its source fields. Never carry an old branch's destination over.
 if step.display_location and step.location_zone==step.zone and step.location_where==step.where and step.location_title==step.title then return step.display_location end
 local zone=step.zone or fallback_zone or ''
 local target=step.where or ''
 if target~='' and zone~='' then return target..' | '..zone end
 if target~='' then return target end
 if zone~='' then return zone end
 return nil
end
return M
