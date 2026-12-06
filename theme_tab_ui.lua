-- Font-independent unread marker. Pure presentation; never marks rewards read.
local Theme=require('theme');local Fit=require('board_tile_ui').fit;local M={}
local function pair(a,b)
 if type(a)=='number'then return a,b end
 if a then return a.x or a[1],a.y or a[2]end
end
function M.button(i,c,label,selected,size)
 local width,height=size[1],size[2];local unread=require('rank_unlocks').tab_count(c)>0
 local short=Fit(i,'Themes',math.max(1,width-20))
 local draw,x,y
 if unread and type(i.GetWindowDrawList)=='function'and type(i.GetCursorScreenPos)=='function'then
  draw=i.GetWindowDrawList();x,y=pair(i.GetCursorScreenPos())
 end
 local clicked=Theme.button(i,c,short..'###pq_themes_tab',selected,size)
 if short~='Themes'then require('ui_help').tip(i,'Themes')end
 if draw and type(draw.AddLine)=='function'and type(x)=='number'and type(y)=='number'and width>=14 and height>=14 then
  -- Five short scan lines form a small gold dot without depending on a font glyph.
  local cx,cy=x+width-6,y+6;local radius={1,2,2.5,2,1};local gold=4284926463
  for row=1,5 do local yy=cy+row-3;draw:AddLine({cx-radius[row],yy},{cx+radius[row],yy},gold,1)end
 end
 return clicked
end
return M
