-- Shared Tasks-style navigation. Presentation only: callers own routes/actions.
local Layout=require('task_menu_ui')
local Help=require('ui_help')
local M={
    colors={rose={.96,.59,.69,1},blue={.48,.71,1,1},green={.39,.82,.72,1},
        violet={.76,.61,.94,1},ice={.63,.79,1,1},gold={.94,.72,.31,1},copper={.91,.65,.44,1}},
}
function M.width(imgui,fallback)
    return Layout.region(imgui,fallback or 400)
end
-- Measure with the active font; reduce columns before wrapping long captions.
function M.plan(imgui,entries,width,max_columns)
    local font=Layout.font(imgui);local gap=6;local minimum=1
    for _,entry in ipairs(entries)do
        local measured=type(imgui.CalcTextSize)=='function' and imgui.CalcTextSize(entry.label) or nil
        local ok,n=pcall(function()return type(measured)=='number' and measured or measured and (measured.x or measured[1])end)
        minimum=math.max(minimum,(ok and type(n)=='number' and n==n and n>=0 and n or #entry.label*font*.6)+16)
    end
    local columns=math.max(1,math.min(#entries,max_columns or #entries,math.floor((width+gap)/(minimum+gap))))
    if #entries==4 and columns==3 then columns=2 end
    local size=math.max(1,math.floor((width-(columns-1)*gap)/columns))
    local labels,height={},font+12
    for n,entry in ipairs(entries)do
        local label,lines=Layout.wrap(imgui,entry.label,math.max(1,size-16))
        labels[n]=label;height=math.max(height,lines*font+12)
    end
    return {columns=columns,width=size,height=height,gap=gap,labels=labels}
end
function M.button(imgui,label,id,selected,size,color,padding_y)
    local colors,vars=0,0
    local function push(slot,value)
        if type(imgui.PushStyleColor)=='function' and type(imgui.PopStyleColor)=='function'then
            imgui.PushStyleColor(slot,value);colors=colors+1
        end
    end
    if type(imgui.PushStyleVar)=='function' and type(imgui.PopStyleVar)=='function'then
        imgui.PushStyleVar(11,{8,padding_y or 6});imgui.PushStyleVar(12,5);imgui.PushStyleVar(13,selected and 2 or 1);vars=3
    end
    push(0,selected and {1,1,1,1} or color)
    push(5,{color[1],color[2],color[3],selected and .95 or .38})
    push(21,selected and {color[1]*.28,color[2]*.28,color[3]*.28,1} or {.075,.10,.145,1})
    local hover,active=selected and .36 or .28,selected and .48 or .36
    push(22,{color[1]*hover,color[2]*hover,color[3]*hover,1})
    push(23,{color[1]*active,color[2]*active,color[3]*active,1})
    -- ### keeps identity stable when captions wrap or unread markers change.
    local hit=imgui.Button(label..'###'..id,size)
    if colors>0 then imgui.PopStyleColor(colors)end
    if vars>0 then imgui.PopStyleVar(vars)end
    return hit
end
function M.draw(imgui,entries,selected,width,max_columns)
    local plan=M.plan(imgui,entries,width,max_columns);local picked
    for n,entry in ipairs(entries)do
        if (n-1)%plan.columns~=0 then imgui.SameLine(0,plan.gap)end
        if M.button(imgui,plan.labels[n],entry.id,selected==entry.key,{plan.width,plan.height},entry.color)then picked=entry.key end
        if entry.tip then Help.tip(imgui,entry.tip)end
    end
    return picked
end
return M
