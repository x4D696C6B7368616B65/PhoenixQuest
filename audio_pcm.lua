-- Bounded PCM WAV processing for local notification playback.
local M={max_bytes=2097152,full_max_bytes=16777216,default_volume=40}
local function u16(s,p)local a,b=s:byte(p,p+1);return a and b and a+b*256 end
local function u32(s,p)local a,b,c,d=s:byte(p,p+3);return a and d and a+b*256+c*65536+d*16777216 end
local function le(n,count)local t={};for k=1,count do t[k]=string.char(n%256);n=math.floor(n/256)end;return table.concat(t)end
function M.valid_volume(n)return type(n)=='number' and n==n and n%1==0 and n>=0 and n<=100 end
function M.parse(wav,full_length)
    if type(wav)~='string' or #wav<44 or #wav>(full_length and M.full_max_bytes or M.max_bytes) or wav:sub(1,4)~='RIFF' or wav:sub(9,12)~='WAVE' or u32(wav,5)~=#wav-8 then return end
    local fmt,data,p,chunks=nil,nil,13,0
    while p<=#wav do
        chunks=chunks+1;if chunks>128 or p+7>#wav then return end
        local id,size=wav:sub(p,p+3),u32(wav,p+4);local start=p+8
        local after=start+size+size%2;if after>#wav+1 then return end
        if id=='fmt ' then
            if fmt or (size~=16 and size~=18) or u16(wav,start)~=1 or (size==18 and u16(wav,start+16)~=0)then return end
            fmt={channels=u16(wav,start+2),rate=u32(wav,start+4),bytes=u32(wav,start+8),align=u16(wav,start+12),bits=u16(wav,start+14)}
        elseif id=='data' then
            if data then return end;data={start=start,size=size}
        end
        p=after
    end
    if not fmt or not data or (fmt.channels~=1 and fmt.channels~=2) or (fmt.bits~=8 and fmt.bits~=16) or fmt.rate<8000 or fmt.rate>96000 then return end
    if fmt.align~=fmt.channels*fmt.bits/8 or fmt.bytes~=fmt.rate*fmt.align or data.size==0 or data.size%fmt.align~=0 or data.size/fmt.bytes>(full_length and 90 or 8) then return end
    fmt.start=data.start;fmt.size=data.size;fmt.duration=data.size/fmt.bytes;return fmt
end
local function sample(s,p,bits)
    if bits==8 then return (s:byte(p)-128)/128 end
    local n=u16(s,p);if n>=32768 then n=n-65536 end;return n/32768
end
-- LuaJIT can scan/scale the full recording without millions of temporary sample strings.
-- The portable path below remains available to other hosts and validation stubs.
local function fast_render(wav,f,volume)
    local ok,ffi=pcall(require,'ffi')
    if not ok or type(ffi.cast)~='function' or type(ffi.string)~='function' or type(ffi.abi)~='function' or not ffi.abi('le')then return end
    local data=ffi.cast('const uint8_t*',wav)+f.start-1
    local count=f.size/(f.bits/8);local scale=f.bits==8 and 128 or 32768
    local input=f.bits==8 and data or ffi.cast('const int16_t*',data)
    local peak,squares=0,0
    for ix=0,count-1 do
        local n=tonumber(input[ix]);if f.bits==8 then n=n-128 end
        peak=math.max(peak,math.abs(n));squares=squares+n*n
    end
    local rms=math.sqrt(squares/count)/scale;peak=peak/scale
    local gain=(rms>0 and math.min(4,.10/rms,.5/peak) or 0)*volume/100
    local output=ffi.new('uint8_t[?]',f.size)
    local samples=f.bits==8 and output or ffi.cast('int16_t*',output)
    for ix=0,count-1 do
        local n=tonumber(input[ix]);if f.bits==8 then n=n-128 end
        n=n*gain;n=n>=0 and math.floor(n+.5) or math.ceil(n-.5)
        samples[ix]=f.bits==8 and n+128 or n
    end
    return ffi.string(output,f.size),gain,peak*gain,rms*gain
end
function M.render(wav,volume,full_length)
    if not M.valid_volume(volume)then return nil,'Use a notification volume from 0 to 100.'end
    local f=M.parse(wav,full_length)
    if not f then return nil,full_length and 'The full Ember Strings WAV is malformed or exceeds its PCM limits.' or 'Use an 8- or 16-bit mono/stereo PCM WAV up to 8 seconds (2 MB maximum), at 8-96 kHz.'end
    local data,gain,peak,rms
    if full_length then data,gain,peak,rms=fast_render(wav,f,volume)end
    if not data then
        peak=0
        local step=f.bits/8;local finish=f.start+f.size-1;local squares,count=0,f.size/step
        for p=f.start,finish,step do local n=sample(wav,p,f.bits);peak=math.max(peak,math.abs(n));squares=squares+n*n end
        rms=math.sqrt(squares/count)
        -- Match average clip levels with bounded gain and ample peak headroom.
        gain=(rms>0 and math.min(4,.10/rms,.5/peak) or 0)*volume/100
        local blocks,part={},{};local scale=f.bits==8 and 128 or 32768
        for p=f.start,finish,step do
            local n=sample(wav,p,f.bits)*gain*scale
            n=n>=0 and math.floor(n+.5) or math.ceil(n-.5)
            if f.bits==8 then part[#part+1]=string.char(n+128)
            else if n<0 then n=n+65536 end;part[#part+1]=string.char(n%256,math.floor(n/256))end
            if #part>=4096 then blocks[#blocks+1]=table.concat(part);part={}end
        end
        blocks[#blocks+1]=table.concat(part);data=table.concat(blocks)
        peak=peak*gain;rms=rms*gain
    end
    local pad=#data%2==1 and '\0' or ''
    local header='RIFF'..le(36+#data+#pad,4)..'WAVEfmt '..le(16,4)..le(1,2)..le(f.channels,2)..le(f.rate,4)..le(f.bytes,4)..le(f.align,2)..le(f.bits,2)..'data'..le(#data,4)
    return header..data..pad,nil,{gain=gain,peak=peak,rms=rms,duration=f.duration}
end
-- Join two complete rendered PCM copies in one finite WAV. No silence, fade or timer.
function M.repeat_once(wav)
    local f=M.parse(wav,true);if not f or #wav*2>M.full_max_bytes then return end
    local data=wav:sub(f.start,f.start+f.size-1);data=data..data
    local pad=#data%2==1 and '\0' or ''
    return 'RIFF'..le(36+#data+#pad,4)..'WAVEfmt '..le(16,4)..le(1,2)..le(f.channels,2)..le(f.rate,4)..le(f.bytes,4)..le(f.align,2)..le(f.bits,2)..'data'..le(#data,4)..data..pad
end
return M
