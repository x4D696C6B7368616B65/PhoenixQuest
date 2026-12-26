-- Window-local navy atlas chrome, with explicit four-channel native colors.
-- Ashita's native PushStyleColor accepts ImVec4, not a three-channel color.
-- The draw-list's packed ABGR helper already supplies alpha separately.
local Help=require('ui_help')
local M={}
local function id(name,n)return type(_G['ImGuiCol_'..name])=='number' and _G['ImGuiCol_'..name] or n end
function M.text(i,c,s)
 i.PushStyleColor(id('Text',0),{c[1],c[2],c[3],c[4] or 1})
 Help.literal(i,tostring(s or ''),true)
 i.PopStyleColor()
end
local skin={
 {'Text',0,{.92,.96,1,1}},{'TextDisabled',1,{.56,.64,.74,1}},
 {'WindowBg',2,{.035,.057,.095,.99}},{'ChildBg',3,{.026,.040,.074,1}},
 {'PopupBg',4,{.06,.09,.15,1}},{'Border',5,{.20,.28,.38,.9}},
 {'FrameBg',7,{.09,.14,.21,1}},{'FrameBgHovered',8,{.15,.22,.32,1}},{'FrameBgActive',9,{.18,.30,.44,1}},
 {'TitleBg',10,{.05,.09,.15,1}},{'TitleBgActive',11,{.08,.13,.20,1}},{'TitleBgCollapsed',12,{.05,.09,.15,1}},
 {'Button',21,{.10,.17,.26,1}},{'ButtonHovered',22,{.17,.27,.39,1}},{'ButtonActive',23,{.20,.36,.52,1}},
 {'Header',24,{.10,.17,.26,1}},{'HeaderHovered',25,{.17,.27,.39,1}},{'HeaderActive',26,{.20,.36,.52,1}},
 {'Separator',27,{.20,.29,.4,1}},{'SeparatorHovered',28,{.28,.52,.75,1}},{'SeparatorActive',29,{.28,.65,.95,1}},
 {'PlotHistogram',45,{.26,.73,1,1}}
}
function M.push(i)
 for _,v in ipairs(skin)do i.PushStyleColor(id(v[1],v[2]),v[3])end
 return #skin
end
function M.pop(i,n)i.PopStyleColor(n)end
return M
