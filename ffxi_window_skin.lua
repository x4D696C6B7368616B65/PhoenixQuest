-- Optional, window-local Ashita v4 skin. One managed texture per selected style;
-- no art files, extra plugin, network, or game writes.
local M={}
M.menu='Follow game\0Window Type 1\0Window Type 2\0Window Type 3\0Window Type 4\0Window Type 5\0Window Type 6\0Window Type 7\0Window Type 8\0\0'
local device,texture,handle,wanted,error_text,loading
local native,renderer_unavailable
local auto,auto_at,manual_last
local root_cache
local atlas_size,corner_size=256,24
local uvs={{0,0},{24/256,0},{232/256,0},{1,0},
    {0,24/256},{24/256,24/256},{232/256,24/256},{1,24/256},
    {0,232/256},{24/256,232/256},{232/256,232/256},{1,232/256},
    {0,1},{24/256,1},{232/256,1},{1,1}}
local function free()
    if texture then pcall(function()texture:Release()end) end
    texture,handle=nil,nil
end
function M.reset()
    free()
    device,wanted,error_text,native,renderer_unavailable,loading=nil,nil,nil,nil,nil,nil
    auto,auto_at,manual_last,root_cache=nil,nil,nil,nil
end
function M.ensure(options)
    local val=type(options.ffxi_window_type)=='table' and options.ffxi_window_type[1]
    if type(val)~='number' or val%1~=0 or val<0 or val>8 then options.ffxi_window_type={0} end
    return options.ffxi_window_type
end
local function get_api()
    if native==nil then
        local ok,result=pcall(function()
            local ffi=require('ffi');local d3d=require('d3d8')
            return {ffi=ffi,device=d3d.get_device,upload=ffi.C.D3DXCreateTextureFromFileInMemoryEx}
        end)
        native=ok and result or false
    end
    return native
end
local function root()
    if root_cache~=nil then return root_cache or nil end
    root_cache=false
    local lang=2
    local ok,l=pcall(function()return AshitaCore:GetConfigurationManager():GetInt32('boot','ashita.language','playonline',2)end)
    if ok and (l==1 or l==3 or l==4) then lang=l==4 and 3 or l end
    local fs=ashita and ashita.fs
    local get=fs and (fs.get_install_dir or fs.get_install_directory)
    if type(get)=='function' then
        local ok,path=pcall(get,lang,1)
        if ok and type(path)=='string' and #path>0 then root_cache=path:gsub('[/\\]+$','');return root_cache end
    end
    return nil
end
local function get_art(index,pause)
    local dir=root()
    if not dir then return nil,'FFXI install folder not found' end
    local decoder=require('ffxi_window_dat')
    local sep=package.config:sub(1,1)
    local path=dir..sep..table.concat({'ROM','0',tostring(13+index)..'.DAT'},sep)
    local f=io.open(path,'rb')
    if not f then return nil,'Installed FFXI window art not found' end
    local bytes=f:read(decoder.file_limit+1)
    f:close()
    return decoder.compose(bytes,pause)
end
local function create(bytes,api,current)
    local ffi=api.ffi;local C=ffi.C
    local out=ffi.new('IDirect3DTexture8*[1]')
    local hr=api.upload(current,bytes,#bytes,atlas_size,atlas_size,1,0,
        C.D3DFMT_A8R8G8B8,C.D3DPOOL_MANAGED,C.D3DX_DEFAULT,C.D3DX_DEFAULT,0,nil,nil,out)
    if out[0]~=nil then texture=out[0] end
    if hr~=C.S_OK or not texture then free();return 'Ashita could not load the window texture' end
    handle=tonumber(ffi.cast('uintptr_t',texture))
    if not handle or handle==0 then free();return 'Ashita did not return a window texture' end
end
function M.prepare(options,now)
    if renderer_unavailable then return nil end
    local api=get_api()
    if not api then error_text='Ashita texture support is unavailable';return nil end
    local ok,current=pcall(api.device)
    if not ok or current==nil or current==0 then return nil end
    local manual=M.ensure(options)[1]
    if manual==0 and (manual_last~=0 or auto_at==nil or now<auto_at or now>=auto_at+1) then
        auto=require('ffxi_window_config').current();auto_at=now
    end
    manual_last=manual
    local index=manual~=0 and manual or auto or 1
    if device~=current or wanted~=index then
        free()
        device,wanted,error_text=current,index,nil
        loading=coroutine.create(function()return get_art(index,coroutine.yield)end)
    end
    if loading then
        -- Amortize decode/tint work. In normal play this path runs only after
        -- selecting a new style, never on resize or while running around.
        local ok,bytes,err=coroutine.resume(loading)
        if not ok then
            loading=nil;error_text='Could not open this FFXI window art'
        elseif coroutine.status(loading)=='dead' then
            loading=nil
            if not bytes then error_text=err
            else
                local uploaded,message=pcall(create,bytes,api,current)
                if uploaded then error_text=message
                else free();error_text='Ashita could not load the window texture' end
            end
        end
    end
    return handle
end
function M.status()
    if loading then return 'Loading installed FFXI window art…' end
    if error_text then return error_text..'. Using the standard background.' end
    if wanted and manual_last==0 and not auto then return 'Using Window Type 1. Pick a number if it does not match your game.' end
end
local function xy(f)
    local a,b=f()
    if type(a)=='number' then return a,b end
    return a.x or a[1],a.y or a[2]
end
local function finite(x) return type(x)=='number' and x==x and math.abs(x)<=65536 end
function M.draw(i,id)
    if not id then return false end
    local clip
    local dl
    local ok,drawn=pcall(function()
        local x,y=xy(i.GetWindowPos);local w,h=xy(i.GetWindowSize)
        if not finite(x) or not finite(y) or not finite(w) or not finite(h) or w<1 or h<1 then return false end
        dl=i.GetWindowDrawList()
        if not dl or type(dl.AddImage)~='function' then return false end
        -- Default window clip excludes the very border. Restore it before
        -- content is submitted; the skin never receives mouse input.
        if type(dl.PushClipRect)=='function' and type(dl.PopClipRect)=='function' then
            local l,t,r,b=x,y,x+w,y+h
            if type(i.GetMainViewport)=='function' then
                local have,px,py,vw,vh=pcall(function()
                    local vp=i.GetMainViewport()
                    if vp and vp.Pos and vp.Size then
                        return vp.Pos.x or vp.Pos[1],vp.Pos.y or vp.Pos[2],vp.Size.x or vp.Size[1],vp.Size.y or vp.Size[2]
                    end
                end)
                if have and finite(px) and finite(py) and finite(vw) and finite(vh) then
                    l,t,r,b=math.max(l,px),math.max(t,py),math.min(r,px+vw),math.min(b,py+vh)
                end
            end
            if l>=r or t>=b then return true end
            dl:PushClipRect({l,t},{r,b},false);clip=true
        end
        local cx,cy=math.min(corner_size,w/3),math.min(corner_size,h/3)
        local xs,ys={x,x+cx,x+w-cx,x+w},{y,y+cy,y+h-cy,y+h}
        for row=1,3 do for col=1,3 do
            local p=(row-1)*4+col
            dl:AddImage(id,{xs[col],ys[row]},{xs[col+1],ys[row+1]},uvs[p],uvs[p+5],0xFFFFFFFF)
        end end
        return true
    end)
    if clip then pcall(function()dl:PopClipRect()end) end
    if not ok or not drawn then
        renderer_unavailable=true
        error_text='Ashita could not draw the original window texture'
        -- Don't free an image submitted during this frame, even on a partial
        -- failure. The next option draw falls back, and unload releases it.
        return false
    end
    return true
end
return M
