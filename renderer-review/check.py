from pathlib import Path
from lupa import luajit20,luajit21
root=Path(__file__).resolve().parents[1]
for vm in (luajit20,luajit21):
 l=vm.LuaRuntime()
 for p in root.rglob('*.lua'): l.compile(p.read_bytes(),name=str(p))
 l.globals().root=str(root)
 print(vm.__name__,l.execute(r"""
package.path=root..'/?.lua;'..package.path
local Q=require('npc_live_quest_glow')
local F=require('fame');local S=require('quest_steps');local T=require('travel')
local K=require('conquest');local M=require('npc_model_glow')
local owner='123:Test';local c={mog_rank={owner=owner},goals={},fame={owner=owner}}
local empty=('\0'):rep(32)
local state={owner=owner,bound_config=c,seen={[104]=1,[168]=2},active={[104]=empty},completed={[104]=empty}}
local ctx={owner=owner,zone=243,main_job=1}
local function flags(t,id)
 local offset=math.floor(id/8)+1
 return t:sub(1,offset-1)..string.char(2^(id%8))..t:sub(offset+1)
end
local quests={}
F.get=function(_,area) if area=='jeuno' then return {level=4,seen_at=999} end end
S.hidden=function()return false end
S.status=function(_,_,key) return quests[key] or {next_step={id='accept',zone_id=ctx.zone},done=0} end
assert(Q.resolve(c,state,ctx,nil,1000)[1].code==3,'live gold Northward')
assert(#Q.resolve(c,state,ctx,nil,2000)==0,'fame TTL')
state.saved={[104]=true};assert(#Q.resolve(c,state,ctx,nil,1000)==0);state.saved=nil
state.active[104]=flags(empty,24)
quests['104:24']={next_step={id='complete',zone_id=243},done=2}
assert(#Q.resolve(c,state,ctx,{_main={[16522]=1}},1000)==0,'no pin')
c.goals['104:24']=true
assert(#Q.resolve(c,state,ctx,{[16522]=1},1000)==0,'no aggregate inventory proof')
local next=Q.resolve(c,state,ctx,{_main={[16522]=1}},1000)
assert(next[1].code==4 and next[1].id==17772577,'pinned exact blue turn-in')
state.completed[104]=flags(empty,24)
assert(#Q.resolve(c,state,ctx,{_main={[16522]=1}},1000)==0,'completed is dark')
ctx.zone=240;T.live={zone=240,owner=owner,nation=2,level=40,gil=3000}
T.ensure(c).observed_outposts['2']={values={['outpost-ronfaure']=true}}
K.fresh=function()return true end;K.owners={[1]=2}
local marks=M.resolve(c,state,ctx,{},1000)
assert(#marks==2 and marks[1].id==17760402 and marks[1].code==1 and marks[2].id==17760439 and marks[2].code==2)
T.live.nation=1;assert(#M.resolve(c,state,ctx,{},1000)==1,'other city teleporter stays dark')
T.live.nation=2
local manager={};local received
manager.IsLoaded=function(_,n)return n=='HeadsUp' or n=='PhoenixQuestGlow'end
manager.Get=function()return {GetDescription=function()return 'PhoenixQuest [PhoenixQuestGlow:5]'end}end
manager.RaiseEvent=function(_,name,pointer,size)
 local ffi=require('ffi');local a=ffi.cast('uint8_t*',pointer)
 local function u32(n)return a[n]+a[n+1]*256+a[n+2]*65536+a[n+3]*16777216 end
 assert(name=='phoenixquest_npc_outline_v4' and size==72)
 received={u32(0),u32(4),u32(8),u32(12),u32(16),u32(20)}
end
local core={GetPluginManager=function()return manager end}
F.context=function()return ctx end
M.tick(core,{},c,state,{},1000,false)
assert(received[1]==123 and received[2]==240 and received[3]==17760402 and received[4]==1 and received[5]==17760439 and received[6]==2)
M.clear(core)
assert(received[1]==0 and received[3]==0 and received[5]==0,'clear')
return 'Quest gates, pinned trade, registered OP and live wire tested'
"""))
