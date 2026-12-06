-- Read-only 0x028 result decoder. Bounded to the packet's declared bit stream.
local S=require('mastery');local M={}
function M.parse(e,combat)
    e=require('packet_event').read(e)
    local n=e and type(e.data)=='string' and #e.data or 0
    if n<20 or n>1020 or n%4~=0 then return end
    local s=S.packet(e,0x028,n);if not s then return end
    local at,limit=40,n*8
    local function read(bits)
        if at+bits>limit then error('truncated action')end
        local value=0
        for b=0,bits-1 do value=value+math.floor(s:byte(math.floor((at+b)/8)+1)/2^((at+b)%8))%2*2^b end
        at=at+bits;return value
    end
    local ok,a=pcall(function()
        local out={actor=read(32),targets={},sequence=S.u(s,2,2)}
        local count=read(6);if read(4)~=0 or count<1 or count>15 then return end
        out.category=read(4);out.ability=read(32);read(32)
        if not combat and (out.category~=6 or not require('social_data').abilities[out.ability])then return end
        if combat and not ({[1]=true,[2]=true,[3]=true,[4]=true,[6]=true,[11]=true,[13]=true,[14]=true})[out.category]then return end
        local seen={}
        for _=1,count do
            local id=read(32);local number=read(4)
            if seen[id] or number<1 or number>8 then return end;seen[id]=true
            local target={id=id,results={}};out.targets[#out.targets+1]=target
            for _=1,number do
                read(17);local info=read(5);read(5);local result={info=info,value=read(17),message=read(10)};read(31)
                if read(1)==1 then read(10);result.extra={value=read(17),message=read(10)}end
                if read(1)==1 then read(10);result.spikes={value=read(14),message=read(10)}end
                target.results[#target.results+1]=result
            end
        end
        if math.ceil(at/8)~=s:byte(5)then return end
        return out
    end)
    return ok and a or nil
end
return M
