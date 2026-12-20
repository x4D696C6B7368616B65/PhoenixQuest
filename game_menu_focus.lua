-- Read-only focused menu query using Ashita's registered menu pointer.
-- Pointer layout reference: Ashita-v4beta addons/autologin/autologin.lua.
local M={}
local transient={
    inline=true,chatctrl=true,playermo=true,magselec=true,magic=true,
    abiselec=true,ability=true,mount=true,
    mcr1pall=true,mcr2pall=true,mcr1long=true,mcr2long=true,
}
local function pointer(value)
    return type(value)=='number' and value>=0x10000 and value<=0xFFFFFFA9
        and value%1==0
end
local function focused(core,mem)
    local root=core:GetPointerManager():Get('menu')
    if not pointer(root) then return false end
    local holder=mem.read_uint32(root)
    if not pointer(holder) then return false end
    local menu=mem.read_uint32(holder)
    if not pointer(menu) then return false end
    local header=mem.read_uint32(menu+4)
    if not pointer(header) then return false end
    local name=mem.read_string(header+0x46,16)
    if type(name)~='string' then return false end
    local key=name:match('^menu%s+([%w_]+)[%s%z]*$')
    return key~=nil and not transient[key]
end
function M.open(core,mem)
    if not core or not mem or type(mem.read_uint32)~='function'
        or type(mem.read_string)~='function' then return false end
    local ok,value=pcall(focused,core,mem)
    return ok and value==true
end
return M
