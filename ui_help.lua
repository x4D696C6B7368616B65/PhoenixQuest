-- Hover help for the preceding control. No settings or input state are changed.
local Tip=require('card_tooltip_ui')
local M={}
function M.fit(imgui,label)
    if type(imgui.SetNextItemWidth)~='function' or type(imgui.CalcTextSize)~='function' then return end
    local function width(value)
        if type(value)=='number' then return value end
        local ok,x=pcall(function()return value.x or value[1] end)
        return ok and x or nil
    end
    local available=width(imgui.GetContentRegionAvail())
    local text=width(imgui.CalcTextSize(label))
    if type(available)=='number' and type(text)=='number' then imgui.SetNextItemWidth(math.max(70,math.min(200,available-text-12))) end
end
-- Ashita's TextWrapped takes a printf format, not a literal string.
-- Pass descriptions through the unformatted widget, with native wrapping.
function M.literal(imgui,description,wrap)
    local raw=type(imgui.TextUnformatted)=='function'
    local can_wrap=type(imgui.PushTextWrapPos)=='function' and type(imgui.PopTextWrapPos)=='function'
    if raw and (not wrap or can_wrap) then
        if wrap then imgui.PushTextWrapPos(0)end
        imgui.TextUnformatted(description)
        if wrap then imgui.PopTextWrapPos()end
    else
        imgui.TextWrapped((description:gsub('%%','%%%%')))
    end
end
function M.tip(imgui,description)
    if type(imgui.IsItemHovered)~='function' or not imgui.IsItemHovered() then return end
    if type(imgui.BeginTooltip)~='function' or type(imgui.EndTooltip)~='function' then return end
    local tip=Tip.begin(imgui)
    M.literal(imgui,description,false)
    Tip.finish(imgui,tip)
end
return M
