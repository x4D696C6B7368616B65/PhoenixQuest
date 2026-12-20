-- FFXI win0 read-only texture/sprite-sheet decoder. Art is never shipped.
-- Format references: xi-tools docs/dats/ROM_0_14-21.md and Chronicle's nui asset notes.
local ffi=require('ffi')
local bit=require('bit')
local band,rshift=bit.band,bit.rshift
local M={size=256,corner=24,file_limit=4*1024*1024}
local byte=string.byte
local floor,min,max=math.floor,math.min,math.max
local function half(s,p) local a,b=byte(s,p,p+1);return a+b*256 end
local function word(s,p) return half(s,p)+half(s,p+2)*65536 end
local function name(s,p) return s:sub(p,p+15):lower():gsub('[%z ]+$','') end
local names={['menu    newtex']=128,['menu    corner']=32,['menu    hfr1']=32,['menu    vfr1']=32}
local roles={'newtex','corner','hfr1','corner','vfr1','vfr1','corner','hfr1','corner'}
local function take_texture(s,p,last,k)
    local base=names[k]
    if not base or p+84>last then return nil end
    local w,h=word(s,p+37),word(s,p+41)
    local scale=w/base
    if scale<1 or scale>8 or scale%1~=0 or h~=w then return nil end
    local fmt=s:sub(p+73,p+76)
    local dxt=fmt:match('^([1-5])TXD$') or fmt:match('^DXT([1-5])$')
    local depth=half(s,p+47)
    local data,palette,need=p+77,nil
    if dxt then
        data=data+8;need=(w/4)*(h/4)*(dxt=='1' and 8 or 16)
    elseif depth==4 or depth==8 or depth==16 or depth==24 or depth==32 then
        palette=data;data=data+(depth<=8 and 4*2^depth or 0)
        need=w*h*depth/8
    else return nil end
    if data+need-1>last then return nil end
    return {data=data,palette=palette,depth=depth,dxt=dxt,w=w,scale=scale,base=base}
end
local function take_recipe(s,p,last)
    local n=byte(s,p);if not n or n>32 then return nil end
    p=p+1+n*16
    if p+1>last then return nil end
    local count=half(s,p);p=p+2
    if count<9 or count>32 then return nil end
    local parts={}
    for i=1,count do
        if p>last then return nil end
        local quads=byte(s,p);p=p+1
        if quads>16 or p+quads*61-1>last then return nil end
        if i<=9 then
            local k=name(s,p+45)
            if quads~=1 or k~='menu    '..roles[i] then return nil end
            local w,h=half(s,p+16),half(s,p+18)
            local u,v=half(s,p+20),half(s,p+22)
            local blend,b,c,d=byte(s,p+41,p+44)
            local tint={byte(s,p+25,p+40)}
            parts[i]={key=k,u=u,v=v,w=w,h=h,tint=tint,
                blend=blend==0 and 'opaque' or (b==0 and c==2 and d==1 and 'add' or 'alpha')}
        end
        p=p+quads*61
    end
    return parts
end
local function parse(s)
    if type(s)~='string' or #s<32 or #s>M.file_limit or s:sub(1,4)~='win0' then
        return nil,'Unsupported or missing window DAT'
    end
    local p,textures,recipe=1,{},nil
    while p+15<=#s do
        local info=word(s,p+4)
        local len=band(rshift(info,7),0x7FFFF)*16
        if len<16 or p+len-1>#s then return nil,'Invalid window DAT chunk' end
        if band(info,127)==32 and len>=85 then
            local k=name(s,p+17)
            if names[k] then
                if textures[k] then return nil,'Duplicate window art' end
                textures[k]=take_texture(s,p,p+len-1,k)
                if not textures[k] then return nil,'Unsupported window texture' end
            end
        elseif band(info,127)==49 and len>=33 and name(s,p+16)=='menu    win00' then
            if recipe then return nil,'Duplicate window recipe' end
            recipe=take_recipe(s,p+32,p+len-1)
            if not recipe then return nil,'Unsupported window recipe' end
        end
        p=p+len
    end
    if not recipe then return nil,'Window recipe not found' end
    for _,q in ipairs(recipe) do
        local t=textures[q.key]
        if not t then return nil,'Window art is incomplete' end
        -- HD replacements may scale the UV recipe along with their art.
        local ex=q.u+(q.key=='menu    hfr1' and 1 or q.w)
        local ey=q.v+(q.key=='menu    vfr1' and 1 or q.h)
        if (ex>t.base or ey>t.base) and t.scale>1 then
            q.u,q.v,q.w,q.h=q.u/t.scale,q.v/t.scale,q.w/t.scale,q.h/t.scale
        end
        local spanx=q.key=='menu    hfr1' and 1 or q.w
        local spany=q.key=='menu    vfr1' and 1 or q.h
        if q.u%1~=0 or q.v%1~=0 or q.w<1 or q.h<1 or q.u+spanx>t.base or q.v+spany>t.base then
            return nil,'Window recipe references art outside its texture'
        end
    end
    return {textures=textures,recipe=recipe}
end
local function to565(c)
    return floor(rshift(c,11)*255/31),floor(band(rshift(c,5),63)*255/63),floor(band(c,31)*255/31)
end
local function color_dxt(s,at,k,is_one)
    local c0,c1=half(s,at),half(s,at+2)
    local idx=band(rshift(byte(s,at+4+floor(k/4)),(k%4)*2),3)
    if is_one and c0<=c1 and idx==3 then return 0,0,0,0 end
    if idx<2 then local r,g,b=to565(idx==0 and c0 or c1);return r,g,b,255 end
    local r,g,b=to565(c0);local rr,gg,bb=to565(c1)
    local weight,denom=idx==2 and 2 or 1,3
    if is_one and c0<=c1 then weight,denom=1,2 end
    return floor((r*weight+rr*(denom-weight))/denom+.5),
        floor((g*weight+gg*(denom-weight))/denom+.5),floor((b*weight+bb*(denom-weight))/denom+.5),255
end
local function pixel(s,t,x,y)
    x,y=min(t.w-1,x*t.scale+floor(t.scale/2)),min(t.w-1,y*t.scale+floor(t.scale/2))
    local z=t.dxt
    if z then
        local at=t.data+(floor(y/4)*(t.w/4)+floor(x/4))*(z=='1' and 8 or 16)
        local k=(y%4)*4+x%4
        if z=='1' then return color_dxt(s,at,k,true) end
        local r,g,b=color_dxt(s,at+8,k,false)
        if z=='2' or z=='3' then
            local a=band(rshift(byte(s,at+floor(k/2)),(k%2)*4),15)
            return r,g,b,min(255,a*32)
        end
        local first,last=byte(s,at,at+1)
        local j=floor(k*3/8)
        local a=byte(s,at+2+j)+(j<5 and byte(s,at+3+j)*256 or 0)
        local q=band(rshift(a,(k*3)%8),7)
        local alpha
        if q==0 then alpha=first elseif q==1 then alpha=last
        elseif first>last then alpha=floor(((8-q)*first+(q-1)*last)/7+.5)
        elseif q<6 then alpha=floor(((6-q)*first+(q-1)*last)/5+.5)
        else alpha=q==6 and 0 or 255 end
        return r,g,b,min(255,alpha*2)
    end
    local i=(t.w-1-y)*t.w+x
    if t.depth==16 then
        local v=half(s,t.data+i*2)
        return floor(band(rshift(v,10),31)*255/31),floor(band(rshift(v,5),31)*255/31),
            floor(band(v,31)*255/31),v>=32768 and 255 or 0
    end
    local p=t.data+i*t.depth/8
    if t.depth<=8 then
        local idx=t.depth==4 and band(rshift(byte(s,floor(p)),i%2==0 and 4 or 0),15) or byte(s,p)
        p=t.palette+idx*4
    end
    local b,g,r=byte(s,p,p+2)
    return r,g,b,t.depth==24 and 255 or min(255,byte(s,p+3)*2)
end
local function tints(q,x,y)
    local t=q.tint
    local u0,u1=(1-x)*(1-y),x*(1-y)
    local u2,u3=(1-x)*y,x*y
    local function at(i) return t[i]*u0+t[i+4]*u1+t[i+8]*u2+t[i+12]*u3 end
    return min(1,at(1)/128),min(1,at(2)/128),min(1,at(3)/128),
        q.blend=='opaque' and 1 or min(1,at(4)*3/255)
end
local function u32(n)
    return string.char(n%256,floor(n/256)%256,floor(n/65536)%256,floor(n/16777216)%256)
end
local function dds_header(n)
    local words={124,0x100F,n,n,n*4,0,0}
    for _=1,11 do words[#words+1]=0 end
    for _,v in ipairs({32,0x41,0,32,0xFF0000,0xFF00,0xFF,0xFF000000,0x1000,0,0,0,0})do words[#words+1]=v end
    for i,v in ipairs(words)do words[i]=u32(v) end
    return 'DDS '..table.concat(words)
end
function M.compose(s,pause)
    local data,err=parse(s);if not data then return nil,err end
    local n=M.size;local c=M.corner
    local decoded={}
    for k,t in pairs(data.textures)do
        local out=ffi.new('uint8_t[?]',t.base*t.base*4)
        for y=0,t.base-1 do
            for x=0,t.base-1 do
                local i=(y*t.base+x)*4
                local r,g,b,a=pixel(s,t,x,y);out[i],out[i+1],out[i+2],out[i+3]=r,g,b,a
            end
            if pause and y%16==15 then pause() end
        end
        decoded[k]={out=out,n=t.base}
    end
    local out=ffi.new('uint8_t[?]',n*n*4) -- premultiplied while layers are assembled
    local function layer(idx,l,t,w,h)
        local q=data.recipe[idx]
        local art=decoded[q.key]
        local u,v=q.u,q.v
        local tilex=q.key=='menu    newtex' or q.key=='menu    hfr1'
        local tiley=q.key=='menu    newtex' or q.key=='menu    vfr1'
        local tint=q.tint
        local at_row=tint[1]==tint[5] and tint[2]==tint[6] and tint[3]==tint[7] and tint[4]==tint[8]
            and tint[9]==tint[13] and tint[10]==tint[14] and tint[11]==tint[15] and tint[12]==tint[16]
        for y=0,h-1 do
            local ty=tiley and (v+y)%art.n or min(art.n-1,v+y)
            local yf=(y+.5)/h
            local rr,gg,bb,aa
            if at_row then rr,gg,bb,aa=tints(q,0,yf) end
            for x=0,w-1 do
                local tx=tilex and (u+x)%art.n or min(art.n-1,u+x)
                local p=(ty*art.n+tx)*4
                local a=art.out[p+3]
                if a>0 then
                    local r,g,b,qa=rr,gg,bb,aa
                    if not at_row then r,g,b,qa=tints(q,(x+.5)/w,yf) end
                    local alpha=qa*a/255
                    local i=((t+y)*n+l+x)*4
                    local cover=q.blend=='add' and 1 or (1-alpha)
                    out[i]=min(255,floor(art.out[p+2]*b*alpha+out[i]*cover+.5))
                    out[i+1]=min(255,floor(art.out[p+1]*g*alpha+out[i+1]*cover+.5))
                    out[i+2]=min(255,floor(art.out[p]*r*alpha+out[i+2]*cover+.5))
                    out[i+3]=floor(255*alpha+out[i+3]*(1-alpha)+.5)
                end
            end
            if pause and w>=64 and y%12==11 then pause() end
        end
    end
    layer(1,0,0,n,n)
    layer(5,0,c,5,n-2*c);layer(6,n-5,c,5,n-2*c)
    layer(2,0,0,c,c);layer(4,n-c,0,c,c);layer(7,0,n-c,c,c);layer(9,n-c,n-c,c,c)
    layer(8,c,n-5,n-2*c,5);layer(3,c,0,n-2*c,5)
    for i=0,n*n*4-1,4 do
        local a=max(1,out[i+3])
        if a~=255 then for k=0,2 do out[i+k]=min(255,floor(out[i+k]*255/a+.5)) end end
        if pause and i%(n*4*32)==n*4*32-4 then pause() end
    end
    return dds_header(n)..ffi.string(out,n*n*4)
end
return M
