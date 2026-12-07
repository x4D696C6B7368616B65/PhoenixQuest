-- PhoenixXI beta 72d0ff1ee0fc6a468ae79b12aec0511fdf12e845.
local W={by_zone={},by_id={}}
local function add(r) W.by_id[r.server_id]=r;W.by_zone[r.zone]=r end
add{server_id=17764591,zone=241,name='Ibwam',quest='96:94',kind='wildcat'}
add{server_id=17744039,zone=236,name='Alib-Mufalib',quest='88:84',kind='wildcat'}
add{server_id=17719569,zone=230,name='Amutiyaal',quest='80:113',kind='wildcat'}
add{server_id=17776815,zone=244,name='Ajithaam',quest='104:90',kind='wildcat'}
add{server_id=16974333,zone=48,name='Shihu-Danhu',kind='shihu',offer=103}
add{server_id=16982118,zone=50,name='Kaduru-Haiduru',kind='kaduru',offer=151,deny=153}
local most_recent_offer
local function u(s,o,n)
    local v=0
    for i=n-1,0,-1 do v=v*256+s:byte(o+i+1) end
    return v
end
function W.read_offer(e,live,now)
    if not live or type(live.owner)~='string' or live.owner=='' or type(now)~='number' then return false end
    e=require('packet_event').read(e)
    if not e or not ((e.id==0x032 and e.size==20) or (e.id==0x034 and e.size==52)) then return false end
    local s=e.data
    local r=W.by_id[u(s,4,4)]
    local o=e.id==0x032 and 8 or 40
    if not r or not r.offer or r.zone~=live.zone or u(s,o,2)~=r.server_id-16777216-r.zone*4096
        or u(s,o+2,2)~=r.zone or u(s,o+6,2)~=(o==8 and 0 or 8)
        or u(s,o+8,2)~=r.zone or u(s,o+10,2)~=0 then return false end
    local ev=u(s,o+4,2)
    if ev==r.deny then most_recent_offer=nil;return false end
    if ev~=r.offer then return false end
    most_recent_offer={owner=live.owner, at=now, npc=r.server_id}
    return true
end
function W.clear() most_recent_offer=nil end
function W.eligible(r,f)
    if type(r)~='table' or W.by_id[r.server_id]~=r or type(f)~='table' or f.zone~=r.zone or f.visible~=true then return false end
    if r.kind=='wildcat' then
        return f.past_immortal_sentries==true and type(f.gil)=='number' and f.gil>=300
           and type(f.completed)=='function' and f.completed(r.quest)==true
    end
    local offer=most_recent_offer
    local current=offer and offer.owner==f.owner and offer.npc==r.server_id and type(f.now)=='number'
        and f.now>=offer.at and f.now-offer.at<=90
    if r.kind=='shihu' then return f.astral_held==true or (f.astral_held~=false and current==true) end
    -- Pad denomination isn't eligibility: the exact offered service is also needed.
    return current==true and f.inventory_silver==true
end
return W
