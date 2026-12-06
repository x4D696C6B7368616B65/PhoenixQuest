-- Last observed completion history, isolated by the settings character identity.
-- Current offers and current missions are deliberately never restored from disk.
local D=require('detector')
local Missions=require('missions')
local M={}
local function hex(s) return (s:gsub('.',function(c)return string.format('%02x',c:byte())end)) end
local function decode(s,n)
    if type(s)~='string' or #s~=n*2 or s:find('[^0-9a-fA-F]') then return nil end
    return (s:gsub('..',function(c)return string.char(tonumber(c,16))end))
end
function M.owner(settings)
    local id,name=settings.server_id,settings.name
    if type(id)=='number' and id>0 and type(name)=='string' and name~='' then return tostring(id)..':'..name end
end
function M.bind(state,config,owner)
    if state.owner==owner and state.bound_config==config then return false end
    -- Same character settings reloads must not erase newly received packets.
    if owner and state.owner==owner then state.bound_config=config;M.capture(state,config);return false end
    D.reset(state);state.owner=owner;state.bound_config=config
    local cache=config.journal_cache
    if not owner or type(cache)~='table' or cache.version~=1 or cache.owner~=owner then return true end
    for port,log in pairs(D.logs) do
        local data=decode(type(cache.quests)=='table' and cache.quests[tostring(port)],(log.limit or 256)/8)
        if data then state.completed[port]=data;state.saved[port]=true end
    end
    for _,story in ipairs(Missions.data.campaigns) do
        local data=decode(type(cache.missions)=='table' and cache.missions[story.key],8)
        if story.key~='cop' and data then state.missions.completed[story.key]=data;state.missions.saved[story.key]=true end
    end
    if type(cache.cop_progress)=='number' and Missions.data.by_key['cop:'..cache.cop_progress] then
        state.missions.completion_progress=cache.cop_progress;state.missions.saved.cop=true
    end
    state.cache_time=cache.captured_at
    return true
end
function M.capture(state,config)
    if not state.owner then return false end
    local q,m={},{}
    for port,data in pairs(state.completed) do q[tostring(port)]=hex(data) end
    for group,data in pairs(state.missions.completed) do m[group]=hex(data) end
    config.journal_cache={version=1,owner=state.owner,quests=q,missions=m,
        cop_progress=state.missions.completion_progress,captured_at=os.time()}
    return true
end
return M
