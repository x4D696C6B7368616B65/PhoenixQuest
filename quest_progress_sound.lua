-- Optional OS notification, exactly one asynchronous call per shown popup.
-- No WAV, loop, timer, shared invite player, mixer setting or persistent handle.
local M={};local attempted,play=false,nil
function M.play()
    if not attempted then
        attempted=true
        local ok,ffi=pcall(require,'ffi')
        if ok and ffi.os=='Windows' then
            pcall(function()
                ffi.cdef[[int __stdcall MessageBeep(unsigned int);]]
                local user32=ffi.load('user32');play=function()return user32.MessageBeep(0x40)~=0 end
            end)
        end
    end
    if not play then return false end
    local ok,result=pcall(play);return ok and result==true
end
return M
