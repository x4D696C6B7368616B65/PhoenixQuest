-- Shared navigation control for all walkthrough hosts; no progress writes.
local M={}
function M.draw(i,ctx,kind,key)
 if type(key)~='string' or not ctx or not ctx.config then return false end
 local mapped=kind=='mission' and require('missions').data.by_key[key] or kind=='quest' and require('quest_tree').by_key[key]
 if not mapped then return false end
 if i.Button('Show in Tree##pq_show_tree_'..kind..'_'..key)then
  if require('progression_atlas_hub').show_in_tree(ctx.config,kind,key)then
   -- Swap reading surfaces; avoid two overlapping windows on a Deck.
   if ctx.config.visible then ctx.config.visible[1]=false end
   return true
  end
 end
 return false
end
return M
