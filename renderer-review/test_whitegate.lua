local W=require('npc_whitegate_glow_rules')
local i=W.by_id[17764591]
local f={zone=241,visible=true,gil=300,past_immortal_sentries=true,completed=function(k)return k=='96:94'end}
assert(W.eligible(i,f)); f.past_immortal_sentries=false; assert(not W.eligible(i,f)); f.gil=299;f.past_immortal_sentries=true;assert(not W.eligible(i,f))
local sh,Wg=W.by_id[16974333],W.by_id[16982118]
assert(W.eligible(sh,{zone=48,visible=true,astral_held=true}))
assert(not W.eligible(Wg,{zone=50,visible=true,inventory_silver=true}))
local function le(n,w)local o={} for _=1,w do o[#o+1]=string.char(n%256);n=math.floor(n/256) end;return table.concat(o) end
local function event(r,n)local a=le(0x032+5*512,2)..le(0,2)..le(r.server_id,4)
 for _,x in ipairs({r.server_id-16777216-r.zone*4096,r.zone,n,0,r.zone,0}) do a=a..le(x,2) end
 return {id=0x032,size=20,data=a}
end
f={zone=50,visible=true,inventory_silver=true,owner='42:Test',now=100}
assert(W.read_offer(event(Wg,151),f,100) and W.eligible(Wg,f))
f.now=191; assert(not W.eligible(Wg,f)); f.now=100
assert(not W.read_offer(event(Wg,153),f,100)); assert(not W.eligible(Wg,f))
return 'Verified Wildcat and Whitegate return readiness gates'
