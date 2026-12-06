-- Read-only presentation for guide notes. Disclosure choices are never saved
-- with checklist progress and cannot leak between characters or guide surfaces.
local Theme=require('theme')
local Fit=require('board_tile_ui').fit
local Help=require('ui_help')
local M={views=setmetatable({},{__mode='k'})}

function M.reset()
    M.views=setmetatable({},{__mode='k'})
end

function M.state(ctx,scope)
    local config=ctx.config
    local owner=tostring(ctx.state and ctx.state.owner or '')..'|'..
        tostring(type(config.mog_rank)=='table' and config.mog_rank.owner or '')
    local view=M.views[config]
    if not view or view.owner~=owner then
        view={owner=owner,entries={}};M.views[config]=view
    end
    view.entries[scope]=view.entries[scope] or {open=false}
    return view.entries[scope]
end

function M.list(imgui,values,color,format)
    for index,value in ipairs(values or {}) do
        if index>1 then imgui.Spacing() end
        imgui.PushStyleColor(0,color or Theme.colors.muted)
        imgui.TextWrapped(format and format(value) or tostring(value))
        imgui.PopStyleColor()
    end
end

function M.disclosure(imgui,ctx,scope,label,draw)
    local view=M.state(ctx,scope)
    local full=(view.open and '- ' or '+ ')..label
    local width=math.max(1,Theme.available_width(imgui))
    local style=type(imgui.GetStyle)=='function' and imgui.GetStyle() or {}
    local pad=style.FramePadding
    pad=type(pad)=='number' and pad or pad and (pad.x or pad[1]) or 14
    local shown=Fit(imgui,full,math.max(1,width-2*pad))
    if imgui.Button(shown..'###guide_notes_'..scope,{width,0}) then view.open=not view.open end
    if shown~=full then Help.tip(imgui,full) end
    if view.open then
        imgui.Spacing();draw()
    end
    return view.open
end

function M.group(imgui,ctx,scope,label,values,color,format)
    if not values or #values==0 then return false end
    return M.disclosure(imgui,ctx,scope,label..' ('..#values..')',function()
        M.list(imgui,values,color,format)
    end)
end

return M
