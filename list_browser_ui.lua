-- Shared list-only presentation. Never changes saved data or parent/detail scroll.
local Help=require('ui_help')
local M={}
local function width(value)
    if type(value)=='number' then return value end
    if type(value)=='table' then return value.x or value[1] end
    local ok,x=pcall(function()return value.x or value[1]end)
    return ok and x or nil
end
function M.pager(imgui,page,pages,previous,next_label)
    local available=type(imgui.GetContentRegionAvail)=='function' and width(imgui.GetContentRegionAvail()) or nil
    local measure=type(imgui.CalcTextSize)=='function' and imgui.CalcTextSize or nil
    local style
    if type(imgui.GetStyle)=='function' then local ok,value=pcall(imgui.GetStyle);if ok then style=value end end
    local function metric(key,fallback)
        local ok,value=pcall(function()return width(style[key])end)
        return ok and type(value)=='number' and value>=0 and value or fallback
    end
    local padding,spacing=metric('FramePadding',14),metric('ItemSpacing',12)
    local function fit(label,short,symbol)
        local shown=label:match('^(.-)##') or label
        local size=measure and width(measure(shown)) or nil
        if available and size and size+2*padding>available then
            shown=short;size=width(measure(shown))
            if size and size+2*padding>available then shown=symbol;size=width(measure(shown)) end
            -- Use the same explicit hash suffix at every width, including full labels.
            return shown..'###'..label,size
        end
        return label..'###'..label,size
    end
    local prev,a=fit(previous,'Prev','<')
    local next_button,b=fit(next_label,'Next','>')
    if imgui.Button(prev) then page=math.max(1,page-1) end
    if not available or not a or not b or a+b+4*padding+spacing<=available then imgui.SameLine() end
    if imgui.Button(next_button) then page=math.min(pages,page+1) end
    return page
end
function M.sync(state,page,key)
    state=state or {}
    if state.page~=nil and (state.page~=page or state.key~=key) then state.reset_scroll=true end
    state.page=page;state.key=key
    return state
end
-- Queue on the next window before BeginChild when the binding supports it.
-- Older bindings use SetScrollY inside the child (applied on its next Begin).
function M.prepare(imgui,state,target)
    state.prepared=false
    if (state.reset_scroll or target~=nil) and type(imgui.SetNextWindowScroll)=='function' then
        imgui.SetNextWindowScroll({-1,target or 0});state.prepared=true
    end
end
-- A clipped child retains the request until its next visible frame.
function M.scroll(imgui,state)
    if state.reset_scroll and (state.prepared or type(imgui.SetScrollY)=='function') then
        if not state.prepared then imgui.SetScrollY(0) end
        state.reset_scroll=false;state.prepared=false
        return true
    end
    state.prepared=false
    return false
end
function M.gap(imgui,index,first)
    if index>first then imgui.Dummy({0,6}) end
end
function M.select(imgui,label,selected,color)
    if color then imgui.PushStyleColor(0,color) end
    local clicked=imgui.Selectable(label,selected)
    if color then imgui.PopStyleColor() end
    return clicked
end
function M.metadata(imgui,candidates,color,help)
    local available=type(imgui.GetContentRegionAvail)=='function' and width(imgui.GetContentRegionAvail()) or nil
    local label=candidates[1]
    if available and type(imgui.CalcTextSize)=='function' then
        for _,candidate in ipairs(candidates) do
            label=candidate
            local measured=width(imgui.CalcTextSize(candidate))
            if not measured or measured<=available then break end
        end
    end
    imgui.PushStyleColor(0,color)
    local wrap=type(imgui.PushTextWrapPos)=='function' and type(imgui.PopTextWrapPos)=='function'
    if wrap then imgui.PushTextWrapPos(-1) end
    if type(imgui.TextUnformatted)=='function' then imgui.TextUnformatted(label) else imgui.Text(label) end
    if wrap then imgui.PopTextWrapPos() end
    imgui.PopStyleColor()
    Help.tip(imgui,help)
    return label
end
return M
