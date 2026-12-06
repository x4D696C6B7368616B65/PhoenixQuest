-- Exact player-specific game feedback plus a mapped NPC identity.
-- Original, non-injected text only; no reading arbitrary chat into quest state.
local W=require('wildcat_observer')
local M={}
local function read(e)
    local ok,result=pcall(function()
        return {message=e.message,injected=e.injected,blocked=e.blocked}
    end)
    return ok and result or nil
end
function M.player(e)
    e=read(e)
    if not e or e.injected or e.blocked or type(e.message)~='string' then return nil end
    if not e.message:find('badge flashes brightly',1,true) then return nil end
    -- FFXI colour pairs and trailing control bytes; retain all visible text so
    -- chat prefixes, other players and quoted lines cannot masquerade as this.
    local s=e.message:gsub('[\30\31].',''):gsub('\127.',''):gsub('[%z\1-\29]','')
    s=s:match('^%s*(.-)%s*$')
    return s:match("^([A-Za-z]+)'s badge flashes brightly%.$")
end
function M.context(core)
    local ok,c=pcall(function()
        local memory=core:GetMemoryManager()
        if memory:GetPlayer():GetIsZoning()~=0 then return nil end
        local party=memory:GetParty()
        return {player=party:GetMemberName(0),zone=party:GetMemberZone(0)}
    end)
    if not ok or not c or type(c.player)~='string' or type(c.zone)~='number' then return nil end
    local target_ok,index,npc=pcall(function()
        local memory=core:GetMemoryManager();local index=memory:GetTarget():GetTargetIndex(0)
        if type(index)~='number' or index<=0 then return nil end
        return index,memory:GetEntity():GetServerId(index)
    end)
    if target_ok then c.index=index;c.npc=npc end
    return c
end
function M.incoming(c,state,e,context,now)
    local player=M.player(e)
    if not player or not context or player~=context.player then return false end
    return W.badge(c,state,context,now)
end
return M
