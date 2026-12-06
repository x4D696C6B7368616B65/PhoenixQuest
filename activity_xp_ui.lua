local X=require('activity_xp');local T=require('theme');local M={}
-- remaining also includes the shared family allowance. A full family does not
-- mean this activity earned its own cap; show the actual reason and fraction.
function M.format(v)
 if v.uncapped then return string.format('%d XP attributed | Today %d',v.xp,v.today)end
 local status=''
 if v.today>=v.cap then status=' | Daily cap reached'
 elseif v.shared and v.shared_cap and v.shared>=v.shared_cap then status=' | Shared '..tostring(v.family)..' cap reached'
 elseif v.aggregate then status=' | Included XP'end
 return string.format('%d lifetime XP | Today %d / %d%s',v.xp,v.today,v.cap,status)
end
local function text(i,s)i.PushStyleColor(0,T.colors.muted);i.TextWrapped(s);i.PopStyleColor()end
function M.row(i,c,key,now)
 local v=X.view(c,key,now);if not v then return end
 if v.uncapped then
  text(i,M.format(v))
  i.PushStyleColor(0,T.colors.muted);i.TextWrapped('Included in existing spell / taxi awards, paid once. No daily activity cap.');i.PopStyleColor();return
 end
 text(i,M.format(v))
 if type(i.ProgressBar)=='function'then i.ProgressBar(math.max(0,math.min(1,v.fraction)),{-1,5},'')end
end
return M
