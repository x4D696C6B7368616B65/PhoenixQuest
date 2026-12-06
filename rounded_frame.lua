-- Shared rounded outline; callers own their window bounds and clip stacks.
local M={}
local function rgba(c,a)
    return math.floor(c[1]*255)+math.floor(c[2]*255)*256+math.floor(c[3]*255)*65536+math.floor(a*255)*16777216
end
function M.draw(d,l,t,r,b,color,glow,time,radius,charge)
    local corner=math.min(radius or 10,(r-l)/2,(b-t)/2)
    local points={}
    for _,center in ipairs({{r-corner,t+corner,-90},{r-corner,b-corner,0},
        {l+corner,b-corner,90},{l+corner,t+corner,180}})do
        for step=0,8 do
            local angle=(center[3]+step*90/8)*math.pi/180
            points[#points+1]={center[1]+corner*math.cos(angle),center[2]+corner*math.sin(angle)}
        end
    end
    local function outline(alpha,thickness)
        for n,a in ipairs(points)do d:AddLine(a,points[n%#points+1],rgba(color,alpha),thickness)end
    end
    charge=glow and math.max(0,math.min(3,charge or 0)) or 0
    if glow then
        local pulse=(.9+.1*math.sin((time or 0)*1.6))*(1+charge)
        outline(math.min(.22,.04*pulse),8);outline(math.min(.38,.08*pulse),5);outline(math.min(.60,.14*pulse),3)
    end
    outline(math.min(1,.8+charge*.07),1.2+charge*.25)
end
return M
