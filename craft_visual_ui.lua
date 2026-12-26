-- Decorative craft cues. Existing labels and calculations remain authoritative.
local Theme=require('theme')
local Icons=require('craft_item_icons')
local Layout=require('tracker_layout')
local M={}
local function component(v,key,index)
    if type(v)=='number' then return v end
    local ok,n=pcall(function()return v[key] or v[index]end)
    return ok and type(n)=='number' and n or nil
end
local function point(fn)
    if type(fn)~='function' then return end
    local ok,a,b=pcall(fn);if not ok then return end
    local x=component(a,'x',1);local y=type(a)=='number' and b or component(a,'y',2)
    if type(x)=='number' and type(y)=='number' then return x,y end
end
function M.size(i)
    local ok,n=pcall(function()return i.GetTextLineHeight()end)
    return ok and type(n)=='number' and n>0 and math.max(12,n) or 16
end
local function available(i)
    local ok,n=pcall(function()return component(i.GetContentRegionAvail(),'x',1)end)
    return ok and n or 0
end
local function color(c)return math.floor(c[1]*255)+math.floor(c[2]*255)*256+math.floor(c[3]*255)*65536+255*16777216 end
-- Original, normalized line symbols: saw, hammer, gem, weave, hide, bone,
-- flask, cooking pot and fishing hook. No third-party art or font glyphs.
local symbols={
 Woodworking={{.15,.25,.85,.25},{.2,.25,.2,.7},{.2,.7,.32,.54},{.32,.54,.44,.7},{.44,.7,.56,.54},{.56,.54,.68,.7},{.68,.7,.8,.54}},
 Smithing={{.2,.2,.7,.2},{.7,.2,.7,.42},{.7,.42,.2,.42},{.2,.42,.2,.2},{.45,.42,.45,.88}},
 Goldsmithing={{.2,.35,.4,.15},{.4,.15,.65,.15},{.65,.15,.85,.35},{.85,.35,.5,.85},{.5,.85,.2,.35},{.2,.35,.85,.35},{.4,.15,.5,.85}},
 Clothcraft={{.2,.15,.2,.85},{.5,.15,.5,.85},{.8,.15,.8,.85},{.1,.3,.9,.3},{.1,.6,.9,.6}},
 Leathercraft={{.25,.15,.5,.3},{.5,.3,.75,.15},{.75,.15,.85,.75},{.85,.75,.5,.9},{.5,.9,.15,.75},{.15,.75,.25,.15}},
 Bonecraft={{.2,.2,.35,.15},{.35,.15,.7,.65},{.7,.65,.85,.7},{.85,.7,.8,.85},{.8,.85,.65,.8},{.65,.8,.3,.35},{.3,.35,.15,.3},{.15,.3,.2,.2}},
 Alchemy={{.4,.15,.6,.15},{.4,.15,.4,.45},{.6,.15,.6,.45},{.4,.45,.2,.8},{.2,.8,.8,.8},{.8,.8,.6,.45},{.3,.65,.7,.65}},
 Cooking={{.15,.4,.85,.4},{.2,.4,.25,.8},{.25,.8,.75,.8},{.75,.8,.8,.4},{.35,.2,.65,.2},{.5,.2,.5,.4}},
 Fishing={{.3,.15,.7,.15},{.7,.15,.7,.65},{.7,.65,.55,.85},{.55,.85,.3,.75},{.3,.75,.3,.55}},
 ready={{.15,.5,.4,.75},{.4,.75,.85,.2}},
 move={{.1,.5,.85,.5},{.6,.25,.85,.5},{.85,.5,.6,.75}},
 skill={{.5,.85,.5,.15},{.2,.45,.5,.15},{.5,.15,.8,.45}},
 missing={{.2,.5,.8,.5}},
}
local labels={Woodworking='WW',Smithing='SM',Goldsmithing='GS',Clothcraft='CL',Leathercraft='LC',Bonecraft='BN',Alchemy='AL',Cooking='CK',Fishing='FS',ready='+',move='>',skill='^',missing='-'}
function M.symbol(i,key,c)
    local size=M.size(i);local lines=symbols[key];local x,y=point(i.GetCursorScreenPos)
    local ok,draw=pcall(function()return i.GetWindowDrawList()end)
    if lines and x and ok and draw and type(draw.AddLine)=='function' then
        for _,p in ipairs(lines)do draw:AddLine({x+p[1]*size,y+p[2]*size},{x+p[3]*size,y+p[4]*size},color(c),math.max(1,size/12))end
        i.Dummy({size,size})
    elseif type(i.TextColored)=='function' then i.TextColored(c,labels[key] or '?')
    else return false end
    return true
end
function M.item(i,id,name,size)
    size=size or M.size(i)
    if available(i)<size*3 then return false end -- Text wins at extreme widths.
    local visible=true
    if type(i.IsRectVisible)=='function' then local ok,v=pcall(i.IsRectVisible,{size,size});if ok and v==false then visible=false end end
    local handle=visible and type(i.Image)=='function' and Icons.get(id) or nil
    if handle then i.Image(handle,{size,size})
    else
        -- Stable slot while lazy textures warm up; item name never disappears.
        if size~=M.size(i) and type(i.Dummy)=='function' then i.Dummy({size,size})else M.symbol(i,'missing',Theme.colors.muted)end
    end
    if name then require('ui_help').tip(i,name)end
    return true
end
function M.prefix(i,id,name)
    if M.item(i,id,name)then i.SameLine();return true end
    return false
end
-- A selectable hit target plus wrapped text: no clipped recipe names and the
-- original label/ID, selected state and click semantics remain unchanged.
function M.select(i,label,selected,c,id,picture_size)
    local x,y=point(i.GetCursorPos);local width=available(i);local line=M.size(i)
    if not x or width<line*4 or type(i.SetCursorPos)~='function' or type(i.CalcTextSize)~='function' then
        return require('list_browser_ui').select(i,label,selected,c)
    end
    local title=label:match('^(.-)##') or label
    local picture=picture_size or line
    local inner=width-picture-6
    local lines=Layout.lines(title,inner,function(s)return component(i.CalcTextSize(s),'x',1) or #s*line/2 end)
    local height=math.max(picture,#lines*line)
    i.PushStyleColor(0,{c[1],c[2],c[3],0})
    local clicked=i.Selectable(label,selected,0,{width,height})
    i.PopStyleColor()
    local afterx,aftery=point(i.GetCursorPos)
    i.SetCursorPos({x,y});M.item(i,id,title,picture)
    i.PushStyleColor(0,c)
    for n,text in ipairs(lines)do i.SetCursorPos({x+picture+6,y+(n-1)*line});(i.TextUnformatted or i.Text)(text)end
    i.PopStyleColor()
    i.SetCursorPos({afterx or x,aftery or y+height});return clicked
end
function M.materials(i,ready,owned)
    M.symbol(i,ready and 'ready' or owned and 'move' or 'missing',Theme.material_color(ready,owned));i.SameLine()
end
return M
