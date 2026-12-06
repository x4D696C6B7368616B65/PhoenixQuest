-- Bounded, identity-stable color actions shared by the three cosmetic sources.
local M={}
local function x(v)return type(v)=='number'and v or v and (v.x or v[1])end
function M.draw(i,label,id,selected)
 local width=x(i.GetContentRegionAvail and i.GetContentRegionAvail())or 320
 local padding=16
 if i.GetStyle then local style=i.GetStyle();local p=style and style.FramePadding;if p then padding=2*(x(p)or 8)end end
 local candidates=selected and {'Selected','Set','*'}or {label,label:find('Follow',1,true)and 'Follow color'or 'Use color','Use'}
 local chosen=''
 for _,v in ipairs(candidates)do local measured=x(i.CalcTextSize and i.CalcTextSize(v))or #v*8
  if measured+padding<=width then chosen=v;break end
 end
 local result=i.Button(chosen..'###'..id,{math.max(1,width),0})
 require('ui_help').tip(i,label..(selected and ' (selected)'or ''))
 return result
end
return M
