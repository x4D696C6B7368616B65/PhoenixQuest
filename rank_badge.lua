-- Small original shield/chevron emblem; the host font and quest colors stay intact.
local M={}
local function rgba(c,alpha)
    return math.floor(c[1]*255)+math.floor(c[2]*255)*256+math.floor(c[3]*255)*65536+math.floor((alpha or 1)*255)*16777216
end
local function eclipse(d,x,y,s,glow)
    local moon={.90,.95,1};local halo={.65,.62,1};local cx,cy=x+s*.5,y+s*.5
    local function line(ax,ay,bx,by,color,alpha,width)
        d:AddLine({ax,ay},{bx,by},rgba(color,alpha),width)
    end
    local function ring(radius,color,alpha,width)
        for n=0,31 do
            local a,b=n*math.pi/16,(n+1)*math.pi/16
            line(cx+math.cos(a)*radius,cy+math.sin(a)*radius,cx+math.cos(b)*radius,cy+math.sin(b)*radius,color,alpha,width)
        end
    end
    if glow then ring(s*.34,halo,.10,5);ring(s*.34,halo,.20,3)end
    ring(s*.34,halo,.95,1.2);ring(s*.24,moon,1,1.2)
    local radius=s*.205
    for n=-6,6 do
        local offset=radius*n/6;local half=math.sqrt(math.max(0,radius*radius-offset*offset))
        line(cx-half,cy+offset,cx+half,cy+offset,moon,.85,math.max(1,radius/3))
    end
    line(cx-s*.08,cy-s*.07,cx-s*.02,cy-s*.07,halo,.65,s*.065)
    line(cx+s*.045,cy+s*.055,cx+s*.10,cy+s*.055,halo,.6,s*.085)
    for _,sign in ipairs({-1,1})do
        line(cx+sign*s*.46,cy-s*.16,cx+sign*s*.40,cy+s*.16,moon,.9,1.2)
        line(cx+sign*s*.40,cy+s*.16,cx+sign*s*.28,cy+s*.34,moon,.9,1.2)
    end
    line(cx,cy-s*.46,cx,cy-s*.38,moon,1,1.3)
    line(cx-s*.045,cy-s*.42,cx+s*.045,cy-s*.42,moon,1,1.3)
    line(cx-s*.08,cy+s*.41,cx,cy+s*.47,moon,1,1.2)
    line(cx,cy+s*.47,cx+s*.08,cy+s*.41,moon,1,1.2)
end
function M.draw(imgui,v,size)
    if type(imgui.GetWindowDrawList)~='function' or type(imgui.GetCursorScreenPos)~='function' or type(imgui.Dummy)~='function'then return false end
    local ok=pcall(function()
        local d=imgui.GetWindowDrawList();local p=imgui.GetCursorScreenPos();local x=p[1] or p.x;local y=p[2] or p.y
        local c=v.color;local s=size or 30;local cx=x+s/2
        if v.mode=='rank' and v.index==9 then
            eclipse(d,x,y,s,v.glow~=false);imgui.Dummy({s,s});return
        end
        local function line(a,b,alpha,thick)d:AddLine({x+a[1]*s,y+a[2]*s},{x+b[1]*s,y+b[2]*s},rgba(c,alpha),thick)end
        local outline={{.16,.14},{.84,.14},{.84,.56},{.5,.91},{.16,.56},{.16,.14}}
        local glow=v.glow~=false and (v.mode~='rank' or v.index>=4)
        if glow then
            for _,layer in ipairs({{10,.045},{7,.08},{4,.14}})do
                for i=1,#outline-1 do line(outline[i],outline[i+1],layer[2],layer[1])end
            end
        end
        for i=1,#outline-1 do line(outline[i],outline[i+1],.95,1.5)end
        local n=math.min(3,1+math.floor((v.index-1)/3))
        for i=1,n do local at=.27+(i-1)*.17;line({.31,at},{.5,at+.12},1,1.6);line({.5,at+.12},{.69,at},1,1.6)end
        if v.index>=7 then line({.02,.32},{.08,.64},.8,1.7);line({.98,.32},{.92,.64},.8,1.7)end
        if v.index==9 or v.merits>0 then
            d:AddLine({cx-3,y+2},{cx+3,y+2},rgba(c),1.7);d:AddLine({cx,y-1},{cx,y+5},rgba(c),1.7)
        end
        imgui.Dummy({s,s})
    end)
    return ok
end
return M
