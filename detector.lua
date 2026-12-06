-- 0x056 format: Windower/Lua addons/libs/packets/fields.lua.
-- Offsets include the four-byte packet header. This module never writes packets.
local M = {}
local Missions=require('missions')
M.logs = {
    [0x50]={name="San d'Oria", completed=0x90},
    [0x58]={name='Bastok', completed=0x98},
    [0x60]={name='Windurst', completed=0xA0},
    [0x68]={name='Jeuno', completed=0xA8},
    [0x70]={name='Other', completed=0xB0},
    [0x78]={name='Outlands', completed=0xB8},
    [0x80]={name='Aht Urhgan', completed=0xC0, limit=128},
    [0x88]={name='Crystal War', completed=0xC8},
}
local ports = {}
for p, log in pairs(M.logs) do
    ports[p] = {port=p, kind='active', bytes=(log.limit or 256)/8}
    ports[log.completed] = {port=p, kind='completed', bytes=(log.limit or 256)/8}
end
-- Friendly names resolve to the original numeric keys, preserving saved goals.
M.aliases = {
    sandy=0x50, sandoria=0x50, bastok=0x58, windy=0x60, windurst=0x60,
    jeuno=0x68, other=0x70, outlands=0x78, ahturhgan=0x80, toau=0x80,
    crystalwar=0x88, wotg=0x88,
}
function M.region(value)
    if type(value)~='string' then return nil end
    return M.aliases[value:lower():gsub("[%s'%-]",'')] or tonumber(value)
end
function M.section_name(port)
    local spec=ports[port]
    if spec then return M.logs[spec.port].name..' - '..spec.kind..' quests' end
    local missions={
        [0x30]='Campaign - completed missions',
        [0x38]='Campaign - completed missions (second section)',
        [0xD0]='Nations / Zilart - completed missions',
        [0xD8]='Aht Urhgan / Crystal War - completed missions',
        [0xFFFE]='The Voracious Resurgence - current mission',
        [0xFFFF]='Current missions',
    }
    return missions[port] or string.format('Unknown journal section (0x%X)',port)
end
function M.valid(p, id)
    return M.logs[p] and type(id)=='number' and id%1==0 and id>=0 and id<(M.logs[p].limit or 256)
end
function M.new() return {active={}, completed={}, seen={}, unknown={}, rejected=0,missions=Missions.new(),saved={},received=0,ignored=0} end
function M.reset(s)
    s.active={}; s.completed={}; s.seen={}; s.unknown={}; s.rejected=0
    s.missions=Missions.new();s.saved={};s.received=0;s.ignored=0
end
function M.ingest(s, e)
    if e.id==0x056 then s.received=(s.received or 0)+1 end
    if e.injected or e.blocked then
        if e.id==0x056 then s.ignored=(s.ignored or 0)+1 end
        return false
    end
    if e.id==0x00A or e.id==0x00B then
        -- Completed history survives a zone transition. Character changes and
        -- logout are handled by the character-bound session in the entrypoint.
        -- Clear only transient offers/current missions while the zone loads.
        s.active={};s.missions.current={};s.missions.postponed={};s.missions.cop_branches=nil
        return false
    end
    if e.id~=0x056 then return false end
    s.missions=s.missions or Missions.new();local mission_updated=Missions.ingest(s.missions,e)
    local data=e.data
    s.last_size=e.size;s.last_length=type(data)=='string' and #data or nil
    if type(data)~='string' or #data<0x28 or (e.size and (type(e.size)~='number' or e.size~=e.size or e.size%1~=0 or e.size<0x28 or e.size>#data)) then
        s.rejected=s.rejected+1; return false
    end
    local a,b=data:byte(0x25,0x26)
    local port=a+b*256
    s.seen[port]=(s.seen[port] or 0)+1
    local spec=ports[port]
    if not spec then s.unknown[port]=true; return mission_updated end
    -- Each packet is a complete snapshot of ONE section, not an additive delta.
    s[spec.kind][spec.port]=data:sub(5,4+spec.bytes)
    if spec.kind=='completed' then s.saved[spec.port]=nil end
    return true, spec.port, spec.kind
end
function M.flag(s, kind, p, id)
    if not M.valid(p,id) then return nil end
    local data=s[kind][p]
    if not data then return nil end
    return math.floor(data:byte(math.floor(id/8)+1)/2^(id%8))%2==1
end
function M.status(s,p,id)
    local active=M.flag(s,'active',p,id)
    local done=M.flag(s,'completed',p,id)
    -- Current flags can remain set after completion; report both without
    -- inferring that a repeatable quest has been reaccepted.
    if done then return active and 'COMPLETED (current flag set)' or 'COMPLETED' end
    if active then return done==nil and 'ACTIVE (completion unknown)' or 'ACTIVE' end
    if active==false and done==false then return 'NOT ACTIVE / NOT COMPLETED' end
    return 'UNKNOWN (awaiting logs)'
end
function M.ids(s,kind,p)
    local out={}
    if not M.logs[p] or not s[kind][p] then return out end
    for id=0,(M.logs[p].limit or 256)-1 do
        if M.flag(s,kind,p,id) then out[#out+1]=id end
    end
    return out
end
return M
