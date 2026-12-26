-- Read-only city Conquest guard menus. Argument 5 is permanent registration;
-- argument 4 is temporary supply availability and must never be used as history.
local T=require('travel')
local D=require('travel_planner_data')
local Packet=require('packet_event')
local M={guards={}}
for _,g in ipairs(D.guards) do M.guards[g.id]=g end
local function uint(s,offset,n)
    local v=0;for i=n-1,0,-1 do v=v*256+s:byte(offset+i+1) end;return v
end
-- Phoenix beta 72d0ff1: ordinary city teleporter events pass the
-- level-filtered (zero=offered) menu mask as argument 8. This is distinct
-- from the permanent completion bitmask in the city guard menu.
local teleporter={
    [17723597]={nation=0,zone=231,index=205,event=716},
    [17735859]={nation=1,zone=234,index=179,event=581},
    [17760439]={nation=2,zone=240,index=183,event=552},
}
local function offer(c,s,live,g,now)
    if not live or not live.owner or not (c.mog_rank and c.mog_rank.owner==live.owner)
        or live.zone~=g.zone or live.nation~=g.nation then return false end
    if uint(s,0x28,2)~=g.index or uint(s,0x2A,2)~=g.zone or uint(s,0x2C,2)~=g.event or
       uint(s,0x2E,2)~=8 or uint(s,0x30,2)~=g.zone or uint(s,0x32,2)~=0 then return false end
    if uint(s,24,4)~=0 or uint(s,28,4)~=g.nation*257 then return false end
    local level=uint(s,32,4)
    if level<1 or level>99 then return false end
    local mask=uint(s,36,4)
    -- Reject non-menu variants. The low five non-destination bits are set.
    if mask%32~=31 or mask>=2^30 then return false end
    local p=T.ensure(c);local owner=live.owner;local key=tostring(g.nation)
    if type(p.observed_op_departures[owner])~='table' then p.observed_op_departures[owner]={} end
    local namespace=p.observed_op_departures[owner]
    local entries=namespace[key]
    if type(entries)~='table' then entries={};namespace[key]=entries end
    now=now or os.time()
    local guard=p.observed_outposts[key]
    local guard_seen=type(guard)=='table' and tonumber(guard.seen) or 0
    local changed=false
    for _,r in ipairs(T.rows) do
        if r.kind=='outpost' and level>=r.warp_level and math.floor(mask/2^(r.region+4))%2==0 then
            local seen=entries[r.id]
            if type(seen)~='number' or seen>now or now-seen>=60 or seen<=guard_seen then
                entries[r.id]=now;changed=true
            end
        end
    end
    return changed
end
function M.ingest(c,e,live,now)
    e=Packet.read(e)
    if not e or e.id~=0x034 or e.size~=52 then return false end
    local s=e.data;local npc=uint(s,4,4)
    if teleporter[npc] then return offer(c,s,live,teleporter[npc],now) end
    local g=M.guards[npc]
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
-- Only the already-registered return event proves a field unlock.
-- First-use offers can be cancelled; never treat them as registration.
local field_portals={
 [17101319]={zone=79,index=519,event=131,id='portal-azouph-isle'},
 [17101322]={zone=79,index=522,event=134,id='portal-dvucca-isle'},
 [16990632]={zone=52,index=424,event=109,id='portal-mamool-ja'},
 [17027542]={zone=61,index=470,event=109,id='portal-halvung'},
 [16998997]={zone=54,index=597,event=109,id='portal-ilrusi-atoll'},
 [17072334]={zone=72,index=206,event=117,id='portal-nyzul-isle'},
 [17072335]={zone=72,index=207,event=118,id='portal-nyzul-isle'},
}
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
    elseif e.id==0x032 and e.size==20 then
        local f=field_portals[uint(d,4,4)]
        if not f or ctx.zone~=f.zone or uint(d,8,2)~=f.index or uint(d,10,2)~=f.zone
            or uint(d,12,2)~=f.event or uint(d,14,2)~=0 or uint(d,16,2)~=f.zone or uint(d,18,2)~=0 then return false end
        key=f.id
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
