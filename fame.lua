-- Last NPC-reported levels, never a live estimate of points or quest progress.
local D=require('fame_data')
local Packet=require('packet_event')
local M={data=D,by_area={},by_npc={}}
for _,a in ipairs(D.areas) do M.by_area[a.id]=a end
for _,r in ipairs(D.checkers) do r.index=r.npc%4096;M.by_npc[r.npc]=r end
local function integer(v,min,max)return type(v)=='number' and v==v and v%1==0 and v>=min and v<=max end
function M.ensure(c)
    if type(c.fame)~='table' then c.fame={} end
    local p=c.fame
    if type(p.enabled)~='table' or type(p.enabled[1])~='boolean' then p.enabled={true} end
    if type(p.observed)~='table' then p.observed={} end
    return p
end
function M.bind(c,owner)
    local p=M.ensure(c)
    if type(owner)=='string' and owner~='' and p.owner~=owner then
        p.owner=owner;p.observed={};return true
    end
    return false
end
function M.context(core,settings,include_skills)
    local ok,ctx=pcall(function()
        local mem=core:GetMemoryManager();local player=mem:GetPlayer();local party=mem:GetParty()
        if player:GetIsZoning()~=0 or player:GetMainJobLevel()==0 then return nil end
        local name,id,zone=party:GetMemberName(0),party:GetMemberServerId(0),party:GetMemberZone(0)
        if name~=settings.name or id~=settings.server_id or type(name)~='string' or name=='' or not integer(id,1,4294967295) or not integer(zone,1,65535) then return nil end
        local ctx={owner=tostring(id)..':'..name,zone=zone}
        -- Optional identity cross-check for passive job-info receipts. A missing
        -- method must not disable the other observers that use this context.
        local got,job,level=pcall(function()return player:GetMainJob(),player:GetMainJobLevel()end)
        if got and integer(job,1,18) and integer(level,1,75)then ctx.main_job=job;ctx.main_level=level end
        if include_skills then
            local sub_ok,sub,sub_level=pcall(function()return player:GetSubJob(),player:GetSubJobLevel()end)
            if sub_ok and integer(sub,0,18) and integer(sub_level,0,75)then ctx.sub_job=sub;ctx.sub_level=sub_level end
        end
        return ctx
    end)
    return ok and ctx or nil
end
local function u16(s,o)local a,b=s:byte(o+1,o+2);return a+b*256 end
local function u32(s,o)local a,b,c,d=s:byte(o+1,o+4);return a+b*256+c*65536+d*16777216 end
function M.parse(e)
    e=Packet.read(e)
    if not e or e.injected or e.blocked or (e.id~=0x032 and e.id~=0x034) then return nil end
    local plain=e.id==0x032;local size=plain and 20 or 52;local s=e.data
    if type(s)~='string' or #s~=size or (e.size~=nil and e.size~=size) or (e.data_modified~=nil and e.data_modified~=s) then return nil end
    local h=u16(s,0);if h%512~=e.id or math.floor(h/512)*4~=size then return nil end
    local r=M.by_npc[u32(s,4)];if not r then return nil end
    local o=plain and 8 or 40
    if u16(s,o)~=r.index or u16(s,o+2)~=r.zone or u16(s,o+6)~=(plain and 0 or 8) or u16(s,o+8)~=r.zone or u16(s,o+10)~=0 then return nil end
    local event=u16(s,o+4);local level
    if r.conversion then
        if plain or event~=r.event then return nil end
        level=D.conversion[u32(s,8)]
    elseif r.ninth and event==r.ninth then level=9
    elseif event>=r.first and event<=(r.last or r.first+8) then level=event-r.first+1 end
    if not integer(level,1,9) then return nil end
    if not plain then
        for i=r.conversion and 1 or 0,7 do if u32(s,8+i*4)~=0 then return nil end end
    end
    return {area=r.area,level=level,npc=r.npc,event=event,checker=r}
end
function M.ingest(c,e,ctx,now)
    local p=M.ensure(c)
    if not p.enabled[1] or not ctx or type(ctx.owner)~='string' or p.owner~=ctx.owner or not integer(now,0,4102444800) then return false end
    local r=M.parse(e);if not r or ctx.zone~=r.checker.zone then return false end
    local old=p.observed[r.area]
    if type(old)=='table' and integer(old.seen_at,0,4102444800) and old.seen_at>now then return false end
    if type(old)=='table' and old.level==r.level and old.npc==r.npc and old.seen_at==now then return false end
    p.observed[r.area]={level=r.level,npc=r.npc,seen_at=now,event=r.event}
    return true,r
end
function M.get(c,area)
    local p=M.ensure(c);local r=p.observed[area]
    if type(p.owner)~='string' or p.owner=='' or type(r)~='table' or not integer(r.level,1,9) or not integer(r.seen_at,0,4102444800) then return nil end
    local checker=M.by_npc[r.npc]
    if not checker or checker.area~=area then return nil end
    return r,checker
end
function M.time(r)return os.date('%Y-%m-%d %H:%M',r.seen_at) end
function M.requirement(c,area,level)
    local a=M.by_area[area];if not a or not integer(level,1,9) then return nil end
    local reading,checker=M.get(c,area)
    if not checker then for _,r in ipairs(D.checkers) do if r.area==area then checker=r;break end end end
    local text='Requires '..a.name..' fame '..level..'. '
    if reading then
        text=text..'Last checked: '..reading.level..' ('..M.time(reading)..'). '..(reading.level>=level and 'Requirement met at that check.' or 'Below requirement at that check; recheck after turn-ins.')
    else text=text..'Current level unknown.' end
    text=text..' Check '..checker.name..', '..checker.where..'.'
    local short='Requires '..a.name..' fame '..level
    if reading then short=short..' | Last: '..reading.level end
    return {area=area,required=level,reading=reading,text=text,short=short}
end
return M
