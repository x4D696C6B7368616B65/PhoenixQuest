local O=require('npc_op_glow_rules')
local ron=O.by_id[17187535]
local windy=O.by_id[17760439]
local function counts(t)local n=0;for _ in pairs(t) do n=n+1 end;return n end
assert(counts(O.by_id)==20 and #O.options==17 and O.by_id[17723597].name=='Jeanvirgaud')
local control,reg=2,true
local function facts(zone,level,gil,nation)
    return {visible=true,zone=zone,nation=nation or 2,owner='42:Test',level=level,gil=gil,now=100,
        conquest_owner=function(region) if region==1 then return control end end,
        registered=function(region,unlock)return reg and region==1 and unlock=='outpost-ronfaure'end,
        return_receipt=O.last_return_offer}
end
assert(O.eligible(windy,facts(240,10,100)))
assert(not O.eligible(windy,facts(240,10,100,0)))
assert(not O.eligible(windy,facts(240,9,1000)))
assert(not O.eligible(windy,facts(241,10,1000)))
control=0
assert(O.eligible(windy,facts(240,10,300)))
assert(not O.eligible(windy,facts(240,10,299)))
control=nil
assert(O.eligible(windy,facts(240,10,300)))
assert(not O.eligible(windy,facts(240,10,299)))
local f=facts(240,10,300)
f.visible=false
assert(not O.eligible(windy,f))
reg=false
assert(not O.eligible(windy,facts(240,99,99999)))
reg=true;control=2
local function le(n,w)local o={} for _=1,w do o[#o+1]=string.char(n%256);n=math.floor(n/256) end;return table.concat(o) end
local function event(grade,id,alter)
    local bytes=le(0x034+13*512,2)..le(0,2)..le(id or ron.server_id,4)
    for _,n in ipairs({grade,100,0,10,0,0,0,0})do bytes=bytes..le(n,4)end
    for _,n in ipairs({ron.server_id-16777216-ron.zone*4096,ron.zone,ron.event,8,ron.zone,alter or 0}) do bytes=bytes..le(n,2) end
    return {id=0x034,data=bytes,size=#bytes}
end
f=facts(100,1,100)
assert(not O.eligible(ron,f))
assert(not O.read_return_event(event(1,nil,1),f,90))
assert(not O.read_return_event(event(1,ron.server_id+1),f,90))
assert(O.read_return_event(event(1),f,90))
assert(O.eligible(ron,f)) -- Field return does not inherit the city departure level.
assert(not O.eligible(ron,facts(100,10,99)))
assert(not O.eligible(ron,facts(100,10,100,1)))
f.now=181;assert(not O.eligible(ron,f))
f.now=100;f.owner='43:Alt';assert(not O.eligible(ron,f))
f.owner='42:Test';control=0;assert(not O.eligible(ron,f));control=2
assert(not O.read_return_event(event(2),f,100))
assert(not O.eligible(ron,f))
return 'Verified OP identity table, nation/level/fee, exact menu, own-control, character, TTL checks'
