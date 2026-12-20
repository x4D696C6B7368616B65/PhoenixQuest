-- Read just the current game's Window Type (config id 18). Unknown layouts
-- fail closed to a manual choice. No patches, hooks, writes, or calls into FFXI.
local M={}
local source
local config_slot
local lookup_done=false
local function init()
    local ffi=require('ffi')
    if ffi.sizeof('uintptr_t')~=4 then return nil end
    pcall(ffi.cdef,[[
        int __stdcall ReadProcessMemory(void*,const void*,void*,size_t,size_t*);
    ]])
    local rpm=ffi.C.ReadProcessMemory
    local buf=ffi.new('uint32_t[3]')
    local function read(address,words)
        if type(address)~='number' or address<65536 or address+4*words>4294967296 then return nil end
        if rpm(ffi.cast('void*',-1),ffi.cast('const void*',address),buf,words*4,nil)==0 then return nil end
        return tonumber(buf[0]),tonumber(buf[1]),tonumber(buf[2])
    end
    return read
end
local function locate(read)
    local mem=ashita.memory
    local base,size=mem.get_base('FFXiMain.dll'),mem.get_size('FFXiMain.dll')
    if type(base)~='number' or base==0 or type(size)~='number' or size<=0 then return nil,false end
    local slot
    -- Ashita's Config addon documents the getter. Chronicle independently
    -- identifies the registration routine and the same manager/entry layout.
    for _,pattern in ipairs({
        '8B0D????????85C974??8B44240450E8????????C383C8FFC3',
        '8B0D????????85C974??8B44240C8B542408508B4424085250E8????????B801000000C383C8FFC3',
    })do
        local address=mem.find(base,size,pattern,0,0)
        if type(address)=='number' and address>=base and address+6<=base+size then
            local p=read(address+2,1)
            if p and p>=base and p+4<=base+size then
                if slot and slot~=p then return nil,true end
                slot=p
            end
        end
    end
    return slot,true
end
local function get()
    if source==nil then source=init() or false end
    if not source then return nil end
    if not lookup_done then config_slot,lookup_done=locate(source) end
    if not config_slot then return nil end
    local manager=source(config_slot,1)
    local entries=manager and manager~=0 and source(manager+4,1)
    if not entries or entries==0 then return nil end
    local entry=entries+18*44
    local id,value=source(entry+4,2)
    if id~=18 or not value or value>7 then return nil end
    local lo,hi=source(entry+24,2)
    if lo~=0 or hi~=7 then return nil end
    return value+1
end
function M.current()
    local ok,value=pcall(get)
    if ok then return value end
    source=false -- An unavailable native API is not polled forever.
end
return M
