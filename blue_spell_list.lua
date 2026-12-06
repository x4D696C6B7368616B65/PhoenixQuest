-- Display-only BLU ordering and confirmed learned filter; never writes progress.
local M={}
function M.level(value)
    local n=tonumber(value)
    return n and n==n and n>0 and n<math.huge and n or nil
end
function M.less(a,b)
    local al,bl=M.level(a.level) or math.huge,M.level(b.level) or math.huge
    if al~=bl then return al<bl end
    local an,bn=tostring(a.item.name or ''),tostring(b.item.name or '')
    if an~=bn then return an<bn end
    return tostring(a.item.id or '')<tostring(b.item.id or '')
end
function M.hidden(ctx,r,sample)
    return r.kind=='blue' and type(r.id)=='string' and r.id~=''
        and type(r.spell_id)=='number' and r.spell_id>0 and r.spell_id%1==0
        and ctx~=nil and require('blue_traits').learned(ctx,r,sample)=='Learned'
end
return M
