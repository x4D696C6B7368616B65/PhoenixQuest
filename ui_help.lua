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
function M.tip(imgui,description)
    if type(imgui.IsItemHovered)~='function' or not imgui.IsItemHovered() then return end
    if type(imgui.BeginTooltip)~='function' or type(imgui.EndTooltip)~='function' then return end
    local tip=Tip.begin(imgui)
    if type(imgui.TextUnformatted)=='function' then imgui.TextUnformatted(description) else imgui.TextWrapped(description) end
    Tip.finish(imgui,tip)
end
return M
