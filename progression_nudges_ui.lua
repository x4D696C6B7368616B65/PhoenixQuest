local N=require('progression_nudges')
local M={}
function M.open(ctx,row)
 local r=N.current(ctx,row);if not r or type(ctx.open_tracker_row)~='function'then return false end
 if r.mission_key then ctx.open_tracker_row({kind='mission',key=r.mission_key});return true end
 if r.quest_key then ctx.open_tracker_row({kind='quest',key=r.quest_key});return true end
 return false
end
function M.draw(imgui,ctx,row,interactive)
 local r=N.current(ctx,row);if not r then return end
 if r.quest_key or r.mission_key then
  if (imgui.SmallButton or imgui.Button)('Open guide##milestone_open:'..r.nudge_id) and interactive~=false then M.open(ctx,r)end
 end
 if (imgui.SmallButton or imgui.Button)('Dismiss##milestone_dismiss:'..r.nudge_id) and interactive~=false and N.action(ctx,r,'dismiss')then (ctx.save_navigation or ctx.save)()end
end
function M.settings(imgui,ctx)
 for _,r in ipairs(N.suppressed(ctx))do
  imgui.TextWrapped('Progression reminder: '..r.title)
  if (imgui.SmallButton or imgui.Button)('Restore##milestone_restore:'..r.nudge_id) and N.restore(ctx,r)then (ctx.save_navigation or ctx.save)()end
 end
end
return M
