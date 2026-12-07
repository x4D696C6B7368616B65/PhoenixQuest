-- Source: PhoenixXI beta 72d0ff1ee0fc6a468ae79b12aec0511fdf12e845.
-- Permanent registrations are nation-specific; displayed NPCs are not proof of registration.
local M={by_id={},by_zone={},options={}}
local function add(r) M.by_id[r.server_id]=r; local rows=M.by_zone[r.zone] or {}; rows[#rows+1]=r; M.by_zone[r.zone]=rows end
add{server_id=17723597,name="Jeanvirgaud",zone=231,nation=0,event=716,kind="outpost_out"}
add{server_id=17735859,name="Conrad",zone=234,nation=1,event=581,kind="outpost_out"}
add{server_id=17760439,name="Rottata",zone=240,nation=2,event=552,kind="outpost_out"}
add{server_id=16875876,name="Jersey",zone=24,region=19,unlock="outpost-tavnazian-archipelago",level=30,fee=300,event=32756,kind="outpost_home"}
add{server_id=17187535,name="Harvetour",zone=100,region=1,unlock="outpost-ronfaure",level=10,fee=100,event=32756,kind="outpost_home"}
add{server_id=17199719,name="Medicine Axe",zone=103,region=2,unlock="outpost-zulkheim",level=10,fee=100,event=32756,kind="outpost_home"}
add{server_id=17203858,name="Mionie",zone=104,region=3,unlock="outpost-norvallen",level=15,fee=150,event=32756,kind="outpost_home"}
add{server_id=17212070,name="Kuleo",zone=106,region=4,unlock="outpost-gustaberg",level=10,fee=100,event=32756,kind="outpost_home"}
add{server_id=17224336,name="Tahmasp",zone=109,region=5,unlock="outpost-derfland",level=15,fee=150,event=32756,kind="outpost_home"}
add{server_id=17232227,name="Gueriette",zone=111,region=9,unlock="outpost-fauregandi",level=35,fee=350,event=32756,kind="outpost_home"}
add{server_id=17236304,name="Pelogrant",zone=112,region=10,unlock="outpost-valdeaunia",level=40,fee=400,event=32756,kind="outpost_home"}
add{server_id=17240483,name="Bright Moon",zone=113,region=14,unlock="outpost-vollbow",level=50,fee=500,event=32756,kind="outpost_home"}
add{server_id=17244637,name="Sowande",zone=114,region=13,unlock="outpost-kuzotz",level=30,fee=300,event=32756,kind="outpost_home"}
add{server_id=17248840,name="Mahien-Uhien",zone=115,region=6,unlock="outpost-sarutabaruta",level=10,fee=100,event=32756,kind="outpost_home"}
add{server_id=17261160,name="Lobho Ukipturi",zone=118,region=7,unlock="outpost-kolshushu",level=10,fee=100,event=32756,kind="outpost_home"}
add{server_id=17265281,name="Mushosho",zone=119,region=8,unlock="outpost-aragoneu",level=15,fee=150,event=32756,kind="outpost_home"}
add{server_id=17273375,name="Kasim",zone=121,region=12,unlock="outpost-li-telor",level=25,fee=250,event=32756,kind="outpost_home"}
add{server_id=17281610,name="Robino-Mobino",zone=123,region=15,unlock="outpost-elshimo-lowlands",level=25,fee=250,event=32756,kind="outpost_home"}
add{server_id=17285660,name="Mugha Dovajaiho",zone=124,region=16,unlock="outpost-elshimo-uplands",level=35,fee=350,event=32756,kind="outpost_home"}
add{server_id=17293732,name="Jiwon",zone=126,region=11,unlock="outpost-qufim",level=15,fee=150,event=32756,kind="outpost_home"}
M.options[#M.options+1]={region=1,unlock="outpost-ronfaure",level=10,fee=100}
M.options[#M.options+1]={region=2,unlock="outpost-zulkheim",level=10,fee=100}
M.options[#M.options+1]={region=3,unlock="outpost-norvallen",level=15,fee=150}
M.options[#M.options+1]={region=4,unlock="outpost-gustaberg",level=10,fee=100}
M.options[#M.options+1]={region=5,unlock="outpost-derfland",level=15,fee=150}
M.options[#M.options+1]={region=6,unlock="outpost-sarutabaruta",level=10,fee=100}
M.options[#M.options+1]={region=7,unlock="outpost-kolshushu",level=10,fee=100}
M.options[#M.options+1]={region=8,unlock="outpost-aragoneu",level=15,fee=150}
M.options[#M.options+1]={region=9,unlock="outpost-fauregandi",level=35,fee=350}
M.options[#M.options+1]={region=10,unlock="outpost-valdeaunia",level=40,fee=400}
M.options[#M.options+1]={region=11,unlock="outpost-qufim",level=15,fee=150}
M.options[#M.options+1]={region=12,unlock="outpost-li-telor",level=25,fee=250}
M.options[#M.options+1]={region=13,unlock="outpost-kuzotz",level=30,fee=300}
M.options[#M.options+1]={region=14,unlock="outpost-vollbow",level=50,fee=500}
M.options[#M.options+1]={region=15,unlock="outpost-elshimo-lowlands",level=25,fee=250}
M.options[#M.options+1]={region=16,unlock="outpost-elshimo-uplands",level=35,fee=350}
M.options[#M.options+1]={region=19,unlock="outpost-tavnazian-archipelago",level=30,fee=300}

local function num(v,lo,hi) return type(v)=='number' and v>=lo and v<=hi and v%1==0 end
function M.eligible(row,f)
    if type(f)~='table' or type(row)~='table' or M.by_id[row.server_id]~=row or not num(f.nation,0,2)
        or not num(f.gil,0,4294967295) or f.zone~=row.zone or f.visible~=true
        or type(f.registered)~='function' then return false end
    if row.kind=='outpost_out' then
        if row.nation~=f.nation or not num(f.level,1,99) then return false end
        -- Phoenix hides the exact city teleporter during the Treant shutdown.
        -- Do not use just a cached entity/name to assert 'visible'.
        for _,op in ipairs(M.options) do
            if f.level>=op.level and f.registered(op.region,op.unlock)==true then
                local control=type(f.conquest_owner)=='function' and f.conquest_owner(op.region)
                -- Without a fresh map, enough gil for 3x safely proves affordability either way.
                local cost=control==f.nation and op.fee or op.fee*3
                if f.gil>=cost then return true,op end
            end
        end
        return false
    end
    -- Return availability differs from outbound. An allied or neutral region is
    -- not highlighted. A positive exact recent offer is necessary, not just a map.
    if f.registered(row.region,row.unlock)~=true or type(f.conquest_owner)~='function'
        or f.conquest_owner(row.region)~=f.nation or type(f.return_receipt)~='function' then return false end
    local offer=f.return_receipt(row)
    return type(offer)=='table' and offer.offered==true and offer.nation==f.nation
        and offer.zone==row.zone and offer.server_id==row.server_id and offer.owner==f.owner
        and type(f.owner)=='string' and f.owner~='' and type(f.now)=='number' and type(offer.seen)=='number'
        and f.now>=offer.seen and f.now-offer.seen<=90
        and offer.quoted_gil==row.fee and f.gil>=offer.quoted_gil
end

function M.for_zone(zone,f)
    local out={}
    for _,row in ipairs(M.by_zone[zone] or {}) do
        if M.eligible(row,f) then out[#out+1]=row end
    end
    return out
end

-- Minimal local facts: do not retain packet data. A newer matching vendor
-- event clears an earlier affirmative receipt if its current offer disagrees.
local receipt
local function u(s,o,n)
    local v=0
    for i=n-1,0,-1 do v=v*256+s:byte(o+i+1) end
    return v
end
function M.read_return_event(e,live,now)
    if not live or type(live.owner)~='string' or live.owner=='' or not num(live.nation,0,2) or not num(now,0,4294967295) then return false end
    e=require('packet_event').read(e)
    if not e or e.id~=0x034 or e.size~=52 then return false end
    local d=e.data
    local row=M.by_id[u(d,4,4)]
    if not row or row.kind~='outpost_home' or row.zone~=live.zone or
        u(d,40,2)~=row.server_id-16777216-row.zone*4096 or u(d,42,2)~=row.zone or u(d,44,2)~=row.event or
        u(d,46,2)~=8 or u(d,48,2)~=row.zone or u(d,50,2)~=0 then return false end
    local grade,fee=u(d,8,4),u(d,12,4)
    -- A positive base-gil quote with own-nation grade from the exact vendor
    -- proves this menu's prerequisites; no allied, foreign or CP path.
    receipt=grade==1 and fee==row.fee and u(d,16,4)==0 and u(d,20,4)==fee/10
        and u(d,24,4)==0 and u(d,28,4)==0 and u(d,32,4)==0 and u(d,36,4)==0
        and {offered=true,quoted_gil=fee,nation=live.nation,zone=row.zone,server_id=row.server_id,owner=live.owner,seen=now} or nil
    return receipt~=nil
end
function M.last_return_offer(row) return receipt and receipt.server_id==row.server_id and receipt or nil end
function M.clear_return_offer() receipt=nil end

return M
