-- Availability controls are separate from the existing pinned checklist.
local S=require('quest_successors')
local Help=require('ui_help')
local GridText=require('grid_text_ui')
local Theme=require('theme')
local M={}
function M.open(ctx,row)
 if not S.valid(ctx.config,ctx.state,row)then return false end
 if ctx.open_tracker_row then ctx.open_tracker_row({kind='quest',key=row.key})
 elseif ctx.open_quest then ctx.open_quest(row.key)
 else return false end
 return true
end
function M.detail(imgui,ctx,key)
 local shares=type(ctx.config.quest_shares)=='table' and ctx.config.quest_shares
 local sessions=shares and type(shares.sessions)=='table' and shares.sessions
 if sessions and sessions[key] and require('quest_assist').helping(ctx.config,key)then return false end
 for _,row in ipairs(S.rows(ctx.config,ctx.state,ctx.counts))do if row.key==key then
  imgui.TextWrapped(row.label..': '..row.title)
  imgui.TextWrapped(row.objective)
  imgui.TextWrapped(row.location)
  if row.hint then imgui.TextWrapped(row.hint)end
  imgui.TextWrapped('Manual guide below — prerequisite checkboxes are separate from your journal.')
  return true
 end end
 return false
end
function M.draw(imgui,ctx,row,interactive,merged)
 local current=S.describe(ctx.config,ctx.state,row,ctx.counts);if not current then return end
 if merged then
  imgui.TextWrapped(current.label..': '..current.title)
  GridText.wrapped(imgui,Theme.colors.text,Theme.colors.accent,current.objective)
  GridText.wrapped(imgui,Theme.colors.muted,Theme.colors.accent,current.location)
  if current.hint then GridText.wrapped(imgui,Theme.colors.optional,Theme.colors.accent,current.hint)end
 end
 local button=imgui.SmallButton or imgui.Button
 -- Keep independent lines at narrow widths; every label stays clickable.
 for _,action in ipairs({
  {'Open','open','Open the quest guide; this does not accept or pin it.',function()return M.open(ctx,current),false end},
  {'Dismiss','dismiss','Dismiss this next-quest suggestion. Reloading, zoning and unknown eligibility do not restore it.',function()return S.dismiss(ctx.config,ctx.state,current),true end},
  {'Mute','mute','Mute this next-quest suggestion for this character. Restore it in tracker settings; pins and progress stay unchanged.',function()return S.mute(ctx.config,ctx.state,current),true end},
 })do
  if button(action[1]..'##quest_successor_'..action[2]..':'..current.key) and interactive~=false then
   local changed,save=action[4]();if changed and save then (ctx.save_navigation or ctx.save)()end
  end
  Help.tip(imgui,action[3])
 end
end
function M.settings(imgui,ctx)
 for _,row in ipairs(S.suppressed_rows(ctx.config,ctx.state))do
  imgui.TextWrapped('Next quest: '..row.name)
  if (imgui.SmallButton or imgui.Button)('Restore##quest_successor_restore:'..row.key) and S.restore(ctx.config,ctx.state,row)then
   (ctx.save_navigation or ctx.save)()
  end
  Help.tip(imgui,'Restore this next-quest dismissal/mute only. Other quest hides and travel reminder preferences are unchanged.')
 end
end
return M
