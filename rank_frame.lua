-- Journal-local decoration, bounded by the submitted content and host clip.
local M={}
local function pair(fn)
    local a,b=fn()
    if type(a)=='number'then return a,b end
    return a.x or a[1],a.y or a[2]
end
local function finite(n)return type(n)=='number' and n==n and math.abs(n)<100000 end
function M.begin(i,c,width)
    local p=require('mog_rank').ensure(c)
    if not p.effects[1] or not p.border[1] or not finite(width) or width<260 or width>600 then return end
    for _,name in ipairs({'GetWindowDrawList','GetWindowPos','GetWindowSize','GetCursorScreenPos'})do
        if type(i[name])~='function'then return end
    end
    local ok,bounds=pcall(function()
        local x,y=pair(i.GetWindowPos);local w,h=pair(i.GetWindowSize)
        local cx,cy=pair(i.GetCursorScreenPos)
        for _,n in ipairs({x,y,w,h,cx,cy})do if not finite(n)then return end end
        if not x or not y or not w or not h or not cx or not cy or math.abs(w-width)>2 or h<24 or h>16384
            or cx<x or cx>x+w or cy<y or cy>y+h then return end
        local d=i.GetWindowDrawList()
        if not d or not d.AddLine or not d.PushClipRect or not d.PopClipRect then return end
        return {x=x,y=y,width=w,height=h,top=cy-6,start=cy,draw=d}
    end)
    if ok then return bounds end
end
function M.draw(i,c,v,bounds)
    local p=require('mog_rank').ensure(c)
    if not bounds or not p.effects[1] or not p.border[1]then return false end
    local d,pushed,drawn=bounds.draw,false,false
    local ok=pcall(function()
        local x,y=pair(i.GetWindowPos);local w=pair(i.GetWindowSize)
        local _,cy=pair(i.GetCursorScreenPos)
        if x~=bounds.x or y~=bounds.y or w~=bounds.width or not finite(cy) or cy<=bounds.start then return end
        local left,top,right,bottom=x+8,math.max(y+8,bounds.top),x+w-8,math.min(y+bounds.height-8,cy+2)
        if bottom-top<24 then return end
        d:PushClipRect({left-4,top-4},{right+4,bottom+4},true);pushed=true
        local time=type(i.GetTime)=='function' and i.GetTime() or 0
        local effect=p.glow[1] and require('rank_celebration').effect(c)
        if effect and not effect.special then effect=nil end
        local pulse=require('progress_celebration').effect(c,v.color,nil,v.multiplier)
        local color=effect and effect.special and effect.color or pulse and pulse.color or v.color
        effect=effect or pulse
        require('rounded_frame').draw(d,left,top,right,bottom,color,p.glow[1],time,10,effect and effect.strength);drawn=true
        if effect and effect.special then
            local x=left+16+(right-left-32)*effect.phase;local y=top+2
            local rgba=math.floor(color[1]*255)+math.floor(color[2]*255)*256+math.floor(color[3]*255)*65536+math.floor(210*math.min(1,effect.strength))*16777216
            for _,offset in ipairs({-7,0,7})do
                local size=offset==0 and 3 or 2;local cx=x+offset
                d:AddLine({cx-size,y},{cx,y-size},rgba,1.4);d:AddLine({cx,y-size},{cx+size,y},rgba,1.4)
                d:AddLine({cx+size,y},{cx,y+size},rgba,1.4);d:AddLine({cx,y+size},{cx-size,y},rgba,1.4)
            end
        end
    end)
    if pushed then pcall(function()d:PopClipRect()end)end
    return ok and drawn
end
return M
