local J=require('job_life');local T=require('theme');local M={}
local function text(i,color,value)i.PushStyleColor(0,color);i.TextWrapped(value);i.PopStyleColor()end
function M.draw(i,ctx)
 local g=J.ensure(ctx.config)
 i.Spacing();i.Separator();text(i,T.colors.accent,'DEATHS & RETURNS BY JOB')
 if i.Checkbox('Track my deaths and returns',g.enabled)then
  if not g.enabled[1]then J.stop(ctx.config);require('job_life_host').reset(ctx.config)end
  ctx.save()
 end
 text(i,T.colors.muted,'New observations only. Each death and its return stay with the main job held at death. No XP or historical estimates.')
 for job,name in ipairs(require('mastery_data').jobs)do
  local row=g.by_job[tostring(job)]
  if i.CollapsingHeader(name..'##job_life_'..job)then
   for _,kind in ipairs(J.data.order)do
    local v=J.view(ctx.config,job,kind)
    text(i,T.colors.text,J.data.labels[kind]..': '..v.count)
    text(i,#v.earned>0 and T.colors.accent or T.colors.muted,v.name)
    if #v.earned>0 and i.TreeNode('Earned titles##job_life_'..job..'_'..kind)then
     for _,earned in ipairs(v.earned)do text(i,T.colors.accent,earned.name..' | '..earned.threshold)end
     i.TreePop()
    end
    if v.next_threshold then text(i,T.colors.muted,'Next hidden title: '..v.next_threshold)end
   end
   local earlier=math.max(0,row.revivals-J.confirmed_revivals(row))
   if earlier>0 then text(i,T.colors.muted,'Earlier unverified returns: '..earlier)end
  end
 end
 if i.CollapsingHeader('How these counts work##job_life_help')then
  text(i,T.colors.muted,'Deaths require your confirmed death message and matching zero-HP/death status after a recent living observation. Loading while already defeated does not invent a death. Current positive own HP only maintains a living baseline. A missed or interrupted observation can undercount.')
  text(i,T.colors.muted,'Confirmed revivals require a completed Raise or Reraise animation and living status. Offers and HP changes alone never count. Blood warps are separate; the revival source is not always distinguishable.')
  text(i,T.colors.muted,'Blood warp means a successful Home Point return after a recorded death, in the same zone or another zone. It does not guess why you returned. Failed attempts do not count. Loading keeps a bounded episode for up to 2 hours; logout, disabling or uncertain ownership ends it. Missing, contradictory or ambiguous evidence can undercount.')
  text(i,T.colors.muted,'Unearned title names stay hidden. Titles are cosmetic and do not award XP. The observer never sends game actions.')
 end
end
return M
