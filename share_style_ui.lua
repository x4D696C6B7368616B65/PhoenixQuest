local Style=require('share_style')
local R=require('mog_rank')
local Theme=require('theme')
local M={}
local function text(i,color,s)i.PushStyleColor(0,color);i.TextWrapped(s);i.PopStyleColor()end
function M.view(c,s)
    local v=Style.view(s);if not v then return end
    local p=R.ensure(c);local shares=c.quest_shares
    v.decorated=p.effects[1] and not (shares and shares.themes and shares.themes[1]==false)
    v.glow=v.decorated and p.glow[1]
    if not v.decorated then v.color=Theme.colors.text;v.rank_color=Theme.colors.text end
    return v
end
function M.identity(i,c,s)
    local v=M.view(c,s);if not v then return end
    if v.decorated and require('rank_badge').draw(i,v,28) and i.SameLine then i.SameLine()end
    text(i,v.rank_color,v.rank_label)
    if v.detail~=''then text(i,v.color,v.detail)end
end
function M.heading(i,c,s,label,framed)
    local v=M.view(c,s);local color=v and v.decorated and v.color or Theme.colors.accent
    if not framed then i.PushStyleColor(27,color);i.Separator();i.PopStyleColor()end
    text(i,color,label)
end
function M.buttons(i,c,s)
    local v=M.view(c,s);if not v or not v.decorated then return false end
    for n,alpha in ipairs({.20,.38,.56})do i.PushStyleColor(20+n,{v.color[1],v.color[2],v.color[3],alpha})end
    return true
end
local function pair(fn)
    local a,b=fn();if type(a)=='number'then return a,b end
    return a.x or a[1],a.y or a[2]
end
local function finite(n)return type(n)=='number' and n==n and math.abs(n)<100000 end
-- Layout padding keeps the drawn edge away from text and buttons. No hit targets.
function M.begin_card(i,c,s,options)
    local v=M.view(c,s);local shares=c.quest_shares
    if not v or not v.decorated or not R.ensure(c).border[1] or shares and shares.card_glow and not shares.card_glow[1]then return end
    if options and options.window then
        for _,name in ipairs({'GetWindowDrawList','GetWindowPos','GetWindowSize','GetCursorScreenPos'})do
            if type(i[name])~='function'then return end
        end
        local ok,card=pcall(function()
            local x,y=pair(i.GetWindowPos);local w,h=pair(i.GetWindowSize);local cx,cy=pair(i.GetCursorScreenPos)
            for _,n in ipairs({x,y,w,h,cx,cy,options.width})do if not finite(n)then return end end
            if options.width<260 or options.width>600 or math.abs(w-options.width)>2 or h<40 or h>900
                or cx<x or cx>x+w or cy<y or cy>y+h then return end
            local d=i.GetWindowDrawList()
            if not d or not d.AddLine or not d.PushClipRect or not d.PopClipRect then return end
            return {window=true,x=x,y=y,width=w,height=h,start=cy,view=v,draw=d}
        end)
        if ok then return card end
        return
    end
    for _,name in ipairs({'GetWindowDrawList','GetCursorScreenPos','GetContentRegionAvail','GetCursorPosX',
        'Indent','Unindent','PushTextWrapPos','PopTextWrapPos','Dummy'})do if type(i[name])~='function'then return end end
    local ok,card=pcall(function()
        local x,y=pair(i.GetCursorScreenPos);local w=pair(i.GetContentRegionAvail)
        if not x or not y or not w or w<96 or w>20000 then return end
        local d=i.GetWindowDrawList()
        if not d or not d.AddLine or not d.PushClipRect or not d.PopClipRect then return end
        return {x=x,y=y,width=w,view=v,draw=d,wrap=i.GetCursorPosX()+w-14}
    end)
    if not ok or not card then return end
    i.Indent(14);i.PushTextWrapPos(card.wrap);i.Dummy({0,10})
    return card
end
function M.end_card(i,card)
    if not card then return false end
    if card.window then
        local pushed,drawn=false,false;local d=card.draw
        local ok=pcall(function()
            local x,y=pair(i.GetWindowPos);local w,h=pair(i.GetWindowSize);local _,cy=pair(i.GetCursorScreenPos)
            if x~=card.x or y~=card.y or w~=card.width or h~=card.height or not finite(cy) or cy<=card.start then return end
            local l,t,r,b=x+4,y+4,x+w-4,math.min(y+h-4,cy+7)
            if b-t<32 then return end
            -- Clip to this verified popup rectangle, including its rounded padding.
            d:PushClipRect({x,y},{x+w,y+h},false);pushed=true
            local time=type(i.GetTime)=='function' and i.GetTime() or 0
            require('rounded_frame').draw(d,l,t,r,b,card.view.color,card.view.glow,time,10);drawn=true
        end)
        if pushed then pcall(function()d:PopClipRect()end)end
        return ok and drawn
    end
    i.Dummy({0,10});i.PopTextWrapPos();i.Unindent(14)
    local pushed=false;local d=card.draw
    local ok=pcall(function()
        local _,bottom=pair(i.GetCursorScreenPos)
        local x,y,w=card.x,card.y,card.width
        if not bottom or bottom<=y or bottom-y>100000 then return end
        -- Intersect the host's content clip: scrolling never paints over other UI.
        d:PushClipRect({x,y},{x+w,bottom},true);pushed=true
        local l,t,r,b=x+5,y+5,x+w-5,bottom-5
        local time=type(i.GetTime)=='function' and i.GetTime() or 0
        require('rounded_frame').draw(d,l,t,r,b,card.view.color,card.view.glow,time,10)
    end)
    if pushed then pcall(function()d:PopClipRect()end)end
    return ok
end
return M
