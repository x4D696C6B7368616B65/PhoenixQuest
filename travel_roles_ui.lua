local M={}
local function wrap(i,c,s)i.PushStyleColor(0,c);i.TextWrapped(s);i.PopStyleColor()end
function M.draw(i,ctx,airship,embedded)
 local D=require('travel_roles_data');local P=require('travel_roles').ensure(ctx.config);local T=require('theme').colors
 if not embedded and not i.CollapsingHeader((airship and 'Air Traveler' or 'Successful spell roles')..'##travel_roles')then return end
 if not airship then wrap(i,T.muted,'Helpers, receivers and self-casts have separate histories. These are successful spell results; destinations are not independently confirmed. Existing XP is attributed once.')end
 for _,key in ipairs(D.order)do if (key=='airships')==airship then
  local d=D.tracks[key];local row=P.tracks[key]
  local result=airship and ' observed boardings'
    or (key=='teleport_receiver' or key=='warp_receiver') and ' received'
    or ' successful casts'
  wrap(i,T.text,d.name..' | '..row.casts..result..' | '..row.credits..' rank credits')
  if key=='teleport_helper' or key=='warp_helper'then wrap(i,T.muted,row.passengers..' successful party passengers | shared TeleTaxi cooldown')end
  require('activity_xp_ui').row(i,ctx.config,key)
  if i.SmallButton('Titles and colors##travel_role_'..key)then require('task_activity_ui').open(ctx,key)end
  if airship then wrap(i,T.muted,d.note)end
 end end
end
return M
