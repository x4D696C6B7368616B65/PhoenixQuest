-- Recorded levels plus session-verified passive unlock evidence; absence stays unknown.
local S=require('mastery');local Theme=require('theme');local M={}
local abbr={'WAR','MNK','WHM','BLM','RDM','THF','PLD','DRK','BST','BRD','RNG','SAM','NIN','DRG','SMN','BLU','COR','PUP'}
function M.draw(i,ctx)
 local m=S.ensure(ctx.config);local avail=i.GetContentRegionAvail();local width=type(avail)=='number'and avail or avail and (avail.x or avail[1])or 640
 local font=i.GetFontSize and i.GetFontSize()or 16
 local columns=math.max(1,math.min(3,math.floor((width+8)/(math.max(180,font*12)+8))))
 local cell=math.max(1,(width-(columns-1)*8)/columns)
 i.PushStyleColor(0,Theme.colors.accent);i.TextWrapped('JOB PROGRESS');i.PopStyleColor()
 for id,name in ipairs(S.data.jobs)do
  if (id-1)%columns~=0 then i.SameLine(nil,8)end
  i.BeginGroup();i.PushID('job_progress_'..id)
  local n=m.job[tostring(id)];local valid=S.integer(n,1,75);local unlocked=S.job_unlocked(ctx.config,id)
  local show_level=valid and unlocked~=false
  local function fits(text)local v=i.CalcTextSize(text);local w=type(v)=='number'and v or v and (v.x or v[1])or #text*font*.55;return w<=cell end
  i.TextColored((show_level or unlocked==true)and Theme.colors.text or Theme.colors.muted,fits(name)and name or abbr[id])
  local label=unlocked==false and 'Not unlocked' or show_level and ('Lv. '..n..' / 75')or unlocked==true and 'Unlocked' or 'Unknown'
  local short=unlocked==false and 'Locked' or show_level and tostring(n)..'/75'or unlocked==true and 'Lv. ?' or 'Unknown'
  i.Text(fits(label)and label or short)
  if i.ProgressBar then i.ProgressBar(show_level and n/75 or 0,{cell,7},'')end
  local detail=unlocked==false and 'Not unlocked in the last verified job-info packet this session.'
   or show_level and 'Highest recorded level. This bar shows levels, not experience to the next level.'
   or unlocked==true and 'Unlocked in the last verified job-info packet this session. No level recorded; this receipt does not import levels or award XP.'
   or 'Unlock status unknown: no verified job-info packet received in the current session/zone and no level recorded.'
  if unlocked==false and valid then detail=detail..' Historical highest level: '..n..'.'end
  require('ui_help').tip(i,name..': '..detail)
  i.PopID();i.EndGroup()
  if id%columns==0 then i.Spacing()end
 end
 require('job_life_ui').draw(i,ctx)
end
return M
