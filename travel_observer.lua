-- Read-only city Conquest guard menus. Argument 5 is permanent registration;
-- argument 4 is temporary supply availability and must never be used as history.
local T=require('travel')
local D=require('travel_planner_data')
local M={guards={}}
for _,g in ipairs(D.guards) do M.guards[g.id]=g end
local function uint(s,offset,n)
    local v=0;for i=n-1,0,-1 do v=v*256+s:byte(offset+i+1) end;return v
end
function M.ingest(c,e,live,now)
    if e.id~=0x034 or e.injected or e.blocked or type(e.data)~='string' or #e.data<0x34 then return false end
    if e.size and (e.size<0x34 or e.size>#e.data) then return false end
    local s=e.data;local g=M.guards[uint(s,4,4)]
    if not g or not live or live.zone~=g.zone then return false end
    if uint(s,0x28,2)~=g.index or uint(s,0x2A,2)~=g.zone or uint(s,0x2C,2)~=g.event then return false end
    local a1,a6=uint(s,8,4),uint(s,28,4)
    local nation=math.floor(a6/32);local rank=a6%32
    if nation~=g.nation or rank<1 or rank>10 or (live.nation~=nil and live.nation~=nation) then return false end
    if a1%65536~=nation*16+1 then return false end -- Reject reward/sub-event variants.
    local mask=uint(s,24,4);local p=T.ensure(c);local key=tostring(nation)
    local old=p.observed_outposts[key]
    if old and type(old.values)=='table' and old.mask==mask and old.npc==g.name then
        local same=true
        for _,r in ipairs(T.rows) do if r.kind=='outpost' and old.values[r.id]~= (math.floor(mask/2^(r.region+4))%2==1) then same=false end end
        if same then return false end
    end
    local values={}
    for _,r in ipairs(T.rows) do if r.kind=='outpost' then values[r.id]=math.floor(mask/2^(r.region+4))%2==1 end end
    p.observed_outposts[key]={values=values,mask=mask,seen=now or os.time(),npc=g.name,zone=g.zone}
    return true
end
-- Published Phoenix Whitegate Runic Portal event 101 passes the player's saved
-- Runic Portal mask as event argument 2. Azouph event 131 is the registered
-- field return menu (124 is the first-use offer, not a completed unlock).
local Packet=require('packet_event')
local portals={
    ['portal-azouph-isle']=2,['portal-dvucca-isle']=4,['portal-mamool-ja']=8,
    ['portal-halvung']=16,['portal-ilrusi-atoll']=32,['portal-nyzul-isle']=64,
}
function M.runic(c,state,e,ctx)
    if not ctx or not state or type(ctx.owner)~='string' or ctx.owner=='' or state.owner~=ctx.owner or state.bound_config~=c then return false end
    e=Packet.read(e);if not e then return false end
    local d=e.data;local mask,key
    if e.id==0x034 and e.size==52 and ctx.zone==50 and uint(d,4,4)==16982076 and uint(d,40,2)==60
        and uint(d,42,2)==50 and uint(d,44,2)==101 and uint(d,46,2)==8 and uint(d,48,2)==50 and uint(d,50,2)==0 then
        mask=uint(d,12,4)
        if mask>126 or mask%2~=0 or uint(d,36,4)~=0 then return false end
    elseif e.id==0x032 and e.size==20 and ctx.zone==79 and uint(d,4,4)==17101319 and uint(d,8,2)==519
        and uint(d,10,2)==79 and uint(d,12,2)==131 and uint(d,14,2)==0 and uint(d,16,2)==79 and uint(d,18,2)==0 then
        key='portal-azouph-isle'
    else return false end
    local p=T.ensure(c)
    if type(p.runic_registrations)~='table' then p.runic_registrations={} end
    local r=p.runic_registrations[ctx.owner]
    if type(r)~='table' then r={};p.runic_registrations[ctx.owner]=r end
    if key then
        if r[key]==true then return false end
        r[key]=true;return true
    end
    local changed=false
    for id,bit in pairs(portals)do
        local unlocked=math.floor(mask/bit)%2==1
        if r[id]~=unlocked then r[id]=unlocked;changed=true end
    end
    return changed
end
return M
