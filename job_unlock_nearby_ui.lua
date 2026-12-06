local N=require('job_unlock_nearby')
local Help=require('ui_help')
local M={}
function M.open(ctx,row)
 local current=N.current(ctx,row);if not current or type(ctx.open_tracker_row)~='function'then return false end
 ctx.open_tracker_row({kind='quest',key=current.key});return true
end
function M.draw(imgui,ctx,row,interactive,merged)
 local current=N.current(ctx,row);if not current then return end
 if merged then imgui.TextWrapped(current.label..' | '..current.progress)end
 for _,a in ipairs({{'Open','open','Open the guide without accepting, pinning or checking it.'},
  {'Dismiss','dismiss','Hide this job suggestion for this character. Restore it in tracker settings; pins and progress remain.'},
  {'Pin quest','pin','Keep the quest in MogJournal independently of proximity or level. This does not accept the quest.'}})do
  if a[2]~='pin' or not(ctx.config.goals and ctx.config.goals[current.key])then
   if (imgui.SmallButton or imgui.Button)(a[1]..'##job_nearby_'..a[2]..':'..current.job_id) and interactive~=false then
    if a[2]=='open'then M.open(ctx,current)
    elseif N.action(ctx,current,a[2])then (ctx.save_navigation or ctx.save)()end
   end
   Help.tip(imgui,a[3])
  end
 end
end
function M.settings(imgui,ctx)
 for _,r in ipairs(N.suppressed(ctx))do
  imgui.TextWrapped('Job suggestion: '..r.name)
  if (imgui.SmallButton or imgui.Button)('Restore##job_nearby_restore:'..r.job_id) and N.restore(ctx,r)then (ctx.save_navigation or ctx.save)()end
 end
end
return M
