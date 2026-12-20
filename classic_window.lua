-- Original, FFXI-inspired skins. A window-local ImGui fill; no game assets or hooks.
local M={}
M.menu='Current\0Classic Blue\0Classic Slate\0Classic Wine\0\0'
M.journal_menu='Current\0Classic Blue\0Classic Slate\0Classic Wine\0Original FFXI\0\0'
local skins={
    [1]={top={.15,.23,.47,1},bottom={.025,.044,.145,1},panel={.050,.082,.190,1},frame={.105,.157,.299,1},hot={.19,.28,.48,1}},
    [2]={top={.22,.25,.30,1},bottom={.060,.075,.104,1},panel={.087,.101,.138,1},frame={.143,.167,.212,1},hot={.23,.28,.36,1}},
    [3]={top={.32,.16,.25,1},bottom={.112,.042,.080,1},panel={.143,.065,.110,1},frame={.222,.102,.157,1},hot={.35,.16,.24,1}},
}
local function rgba(r,g,b)
    local function byte(x)return math.floor(x*255+.5) end
    return byte(r)+byte(g)*256+byte(b)*65536+0xFF000000
end
local bands=12
for _,skin in pairs(skins) do
    local a,b=skin.top,skin.bottom
    skin.high=rgba(a[1],a[2],a[3]);skin.low=rgba(b[1],b[2],b[3])
    skin.bands={}
    for n=1,bands do
        local f=(n-.5)/bands
        skin.bands[n]=rgba(a[1]+(b[1]-a[1])*f,a[2]+(b[2]-a[2])*f,a[3]+(b[3]-a[3])*f)
    end
end
function M.ensure(options,journal)
    local value=type(options.window_skin)=='table' and options.window_skin[1]
    if type(value)~='number' or value%1~=0 or value<0 or value>(journal and 4 or 3) then options.window_skin={0} end
    return options.window_skin
end
function M.get(options,journal) return skins[M.ensure(options,journal)[1]] end
function M.style(color,var,skin)
    var('WindowBorderSize',4,1.5)
    color('WindowBg',2,skin.top);color('ChildBg',3,{.025,.029,.047,.16})
    color('TitleBg',10,skin.panel);color('TitleBgActive',11,skin.top);color('TitleBgCollapsed',12,skin.bottom)
    color('Border',5,{.71,.71,.73,1});color('BorderShadow',6,{.025,.029,.047,1})
    color('FrameBg',7,skin.frame);color('FrameBgHovered',8,skin.hot);color('FrameBgActive',9,skin.hot)
    color('Button',21,skin.frame);color('ButtonHovered',22,skin.hot);color('ButtonActive',23,skin.hot)
    color('Header',24,skin.frame);color('HeaderHovered',25,skin.hot);color('HeaderActive',26,skin.hot)
    color('Separator',27,{.56,.57,.64,.63})
end
local function pair(f)
    local a,b=f()
    if type(a)=='number' then return a,b end
    return a.x or a[1],a.y or a[2]
end
local function finite(n) return type(n)=='number' and n==n and math.abs(n)<100000 end
local draw_mode=setmetatable({},{__mode='k'})
local function gradient(i,s)
    local x,y=pair(i.GetWindowPos);local w,h=pair(i.GetWindowSize)
    if not finite(x) or not finite(y) or not finite(w) or not finite(h) or w<4 or h<4 then return false end
    local d=i.GetWindowDrawList()
    if not d then return false end
    local left,right=x+1,x+w-1
    local top,bottom=y+1,y+h-1
    -- Begin has already clipped this draw list to the window interior. Draw
    -- before submitting any contents; leave the title bar and resize grip alone.
    local mode=draw_mode[i]
    if mode==nil then
        local ok,methods=pcall(function() return d.AddRectFilledMultiColor end)
        mode=ok and type(methods)=='function' and 'gradient' or 'bands'
        draw_mode[i]=mode
    end
    if mode=='gradient' then
        local ok=pcall(d.AddRectFilledMultiColor,d,{left,top},{right,bottom},s.high,s.high,s.low,s.low)
        if ok then return true end -- Some Ashita variants don't bind this overload.
        draw_mode[i]='bands'
    end
    if type(d.AddRectFilled)~='function' then return false end
    local a=top
    for n=1,bands do
        local b=n==bands and bottom or math.floor(top+(bottom-top)*n/bands+.5)
        if b>a then d:AddRectFilled({left,a},{right,b},s.bands[n],0) end
        a=b
    end
    return true
end
function M.draw(i,s)
    if not s or type(i.GetWindowPos)~='function' or type(i.GetWindowSize)~='function'
        or type(i.GetWindowDrawList)~='function' then return false end
    -- If the runtime doesn't expose draw-list shapes, the native themed fill remains.
    local ok,drawn=pcall(gradient,i,s)
    return ok and drawn==true
end
return M
