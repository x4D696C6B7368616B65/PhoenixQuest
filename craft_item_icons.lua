-- Local-client item artwork only. No files, network, settings or inventory scans.
-- Managed D3D8 textures are released explicitly, never by an FFI finalizer.
local M={limit=128,budget=4}
local cache,count,frame,remaining={},0,0,0
local backend,device
local function release(entry)
    if entry and entry.texture then pcall(function()entry.texture:Release()end);entry.texture=nil end
end
function M.reset()
    for _,entry in pairs(cache)do release(entry)end
    cache={};count=0;backend=nil;device=nil;remaining=0
end
function M.begin_frame()
    frame=frame+1;remaining=M.budget
end
local function native()
    if backend~=nil then return backend end
    local ok,value=pcall(function()
        local ffi=require('ffi');local d3d=require('d3d8')
        local create=ffi.C.D3DXCreateTextureFromFileInMemoryEx
        return {ffi=ffi,d3d=d3d,create=create}
    end)
    backend=ok and value or false;return backend
end
local function evict()
    local key,old
    for id,entry in pairs(cache)do
        -- Never free an image already referenced by this frame's draw commands.
        if entry.used<frame and (not old or entry.used<old)then key,old=id,entry.used end
    end
    if not key then return false end
    release(cache[key]);cache[key]=nil;count=count-1;return true
end
function M.get(id)
    id=tonumber(id)
    if not id or id%1~=0 or id<=0 or id>=65535 then return nil end
    local entry=cache[id]
    if entry and entry.retry and frame>=entry.retry then cache[id]=nil;count=count-1;entry=nil end
    if entry then entry.used=frame;return entry.handle end
    if remaining<=0 then return nil end
    local api=native();if not api then return nil end
    remaining=remaining-1
    local device_ok,current=pcall(api.d3d.get_device)
    -- An unavailable/replaced device is transient, not a missing item icon.
    if not device_ok or current==nil or current==0 or device and current~=device then return nil end
    device=current
    if count>=M.limit and not evict()then return nil end
    entry={used=frame};cache[id]=entry;count=count+1 -- Failed icons are cached too.
    local native_attempt=false
    local ok=pcall(function()
        local item=AshitaCore:GetResourceManager():GetItemById(id)
        local bytes=item and tonumber(item.ImageSize)
        if not bytes or bytes<=0 or bytes>0x980 or not item.Bitmap then return end
        local out=api.ffi.new('IDirect3DTexture8*[1]')
        local C=api.ffi.C
        native_attempt=true
        local hr=api.create(current,item.Bitmap,bytes,0xFFFFFFFF,0xFFFFFFFF,1,0,
            C.D3DFMT_A8R8G8B8,C.D3DPOOL_MANAGED,C.D3DX_DEFAULT,C.D3DX_DEFAULT,0xFF000000,nil,nil,out)
        if out[0]~=nil then entry.texture=out[0] end
        if hr~=C.S_OK or not entry.texture then release(entry);entry.retry=frame+120;return end
        entry.handle=tonumber(api.ffi.cast('uintptr_t',entry.texture))
        if not entry.handle or entry.handle==0 then release(entry);entry.handle=nil end
    end)
    if not ok then release(entry);entry.handle=nil;if native_attempt then entry.retry=frame+120 end end
    return entry.handle
end
-- Called once before any addon windows draw. Managed textures survive a normal
-- device reset; a replacement device starts a new cache without stale handles.
function M.check_device()
    if not backend or not device then return end
    local ok,current=pcall(backend.d3d.get_device)
    if ok and current~=device then M.reset()end
end
function M.stats()return {entries=count,frame=frame,remaining=remaining}end
return M
