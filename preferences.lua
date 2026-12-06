-- Presentation/notification preferences never alter inventory or quest state.
local M={}
function M.ensure(c)
    c.dismissals=c.dismissals or {}
    c.dismissals.items=c.dismissals.items or {}
    c.dismissals.uses=c.dismissals.uses or {}
end
function M.mode(c,scope,key)
    M.ensure(c);return c.dismissals[scope][tostring(key)]
end
function M.set(c,scope,key,mode)
    M.ensure(c);c.dismissals[scope][tostring(key)]=mode
end
function M.hidden(c,scope,key) return M.mode(c,scope,key)=='hide' end
function M.silent(c,scope,key) return M.mode(c,scope,key)~=nil end
function M.trigger(c,def,counts)
    for item in pairs(def.items) do
        local id=tonumber(item)
        if id~=def.crystal and (counts and counts[id] or 0)>0 and not M.hidden(c,'items',id) then return true end
    end
    return false
end
function M.visible(c,key,def,counts)
    return not M.hidden(c,'uses',key) and M.trigger(c,def,counts)
end
function M.aggregate_silent(c,key,items)
    if M.silent(c,'uses',key) then return true end
    for id in pairs(items or {}) do if M.silent(c,'items',id) then return true end end
    return false
end
return M
