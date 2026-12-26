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
-- Event flag reference: tirem/statuslib (Velyn signature), GPL-3.0;
-- https://github.com/tirem/statuslib/blob/main/statushelpers.lua
-- StatusServer=4 is also the existing PhoenixQuestGlow/HeadsUp scene gate.
-- Find once, read only; no memory writes, hook or per-frame signature search.
local event_ptr,attempted
local last_probe,last_active,hold_until
local function event_flag(mem)
    if not attempted then
        attempted=true
        if type(mem.find)=='function' and type(mem.read_uint32)=='function' then
            local ok,v=pcall(mem.find,'FFXiMain.dll',0,'A0????????84C0741AA1????????85C0741166A1????????663B05????????0F94C0C3',0,0)
            if ok and pointer(v) then
                local got,ptr=pcall(mem.read_uint32,v+1)
                if got and pointer(ptr) then event_ptr=ptr end
            end
        end
    end
    if not event_ptr or type(mem.read_uint8)~='function' then return nil end
    local ok,n=pcall(mem.read_uint8,event_ptr)
    if ok and (n==0 or n==1) then return n==1 end
end
local function status_event(core)
    local m=core:GetMemoryManager()
    local party=m:GetParty();local ent=m:GetEntity()
    local index=party:GetMemberTargetIndex(0)
    local id=party:GetMemberServerId(0)
    if type(index)~='number' or index<=0 or index>=4096 or type(id)~='number' or id<=0
        or ent:GetServerId(index)~=id then return false end
    return ent:GetStatusServer(index)==4
end
function M.scene(core,mem,clock)
    if not core then return false end
    local now=type(clock)=='number' and clock==clock and clock or os.clock()
    if last_probe and now<last_probe then last_probe,last_active,hold_until=nil,nil,nil end
    -- Read the inexpensive local event flag immediately; fallback status is
    -- throttled to 10Hz so a missing signature cannot introduce a frame scan.
    local active=mem and event_flag(mem)
    if active~=true then
        if not last_probe or now-last_probe>=.1 then
            local ok,v=pcall(status_event,core)
            last_probe=now;last_active=ok and v==true
        end
        active=last_active==true
    end
    if active then hold_until=now+.35;return true end
    -- Brief event transitions can reset the flag before the next dialogue.
    return hold_until~=nil and now<hold_until
end
return M
