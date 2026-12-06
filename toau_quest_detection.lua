-- Olduum / Delivering the Goods chain / Two Horn the Savage.
-- Phoenix 21dff3a01128c1905fd794ae667429beeae30cb4; source-qualified evidence only.
-- Positive journal receipts confirm accept/reward. A scene opening can only
-- prove a specifically gated EARLIER action; never its own successful finish.
local Packet=require('packet_event')
local Detection=require('step_detection')
local Journal=require('detector')
local M={rules={},events={},devices={768,769,770},quest_ids={1,2,9,12,17,20,31,61,62,64,66}}
local function add(id,key,steps,reason,confirmation,prior_state_confirmation)
    local r={id=id,key=key,steps=steps,reason=reason,no_xp=true,journal_confirmation=confirmation,prior_state_confirmation=prior_state_confirmation}
    assert(Detection.register(r),'Invalid/duplicate ToAU quest evidence rule')
    M.rules[id]=r;return r
end
local function scene(id,key,npc,zone,event,steps,reason,params,prior_state_confirmation,opcode)
    local r=add(id,key,steps,reason,nil,prior_state_confirmation)
    r.npc=npc;r.zone=zone;r.event=event;r.params=params;r.opcode=opcode;M.events[#M.events+1]=r
end
add('olduum-accepted-journal','128:2',{'accept'},'Your fresh accepted journal confirms Dkhaaya awarded the research journal and began Olduum.','accepted')
add('olduum-completed-journal','128:2',{'return'},'Your fresh completed journal confirms the successful Lightning Band reward. It does not confirm the separate Olduum Ring exchange.','completed')
add('olduum-research-journal-owned','128:2',{'accept'},'Dkhaaya’s research journal is currently owned. This confirms the initial research-journal conversation, not excavation or the reward.',nil,true)
add('goods-accepted-journal','128:61',{'accept'},'Your fresh accepted journal confirms Fochacha’s delivery request. It does not confirm the teahouse visit.','accepted')
add('goods-completed-journal','128:61',{'reward'},'Your fresh completed journal confirms Fochacha successfully awarded three Imperial Bronze Pieces.','completed')
add('two-horn-accepted-journal','128:17',{'accept'},'Your fresh accepted journal confirms you agreed to Milazahn’s request. It does not prove payment or combat.','accepted')
add('two-horn-completed-journal','128:17',{'reward'},'Your fresh completed journal confirms Milazahn successfully awarded the Imperial Mythril Piece.','completed')
add('vanishing-accepted-journal','128:62',{'accept'},'Your fresh accepted journal confirms you agreed to investigate the disappearance. It does not confirm Fochacha or the Alchemy Guild scene.','accepted')
add('vanishing-completed-journal','128:62',{'reward'},'Your fresh completed journal confirms the successful Imperial Silver Piece reward. It does not reconstruct the earlier investigation scenes.','completed')
-- Ulamaal can also start Honey. Accepted journal data cannot confirm the
-- guide's Qutiba-specific visit; only the completed reward endpoint is mapped.
add('honey-completed-journal','128:12',{'reward'},'Your fresh completed journal confirms the successful Irmik Helvasi reward.','completed')

-- These exact producers are enabled only after the pinned actor/event collision
-- audit accompanying this module. Numeric Olduum scene6 carries one device KI.
scene('goods-delivery-fochacha','128:61',16982270,50,41,{'deliver'},'Fochacha’s reward scene requires the earlier teahouse delivery conversation to have finished. The reward is not yet confirmed.',nil,true)
scene('goods-delivery-qutiba','128:61',16982273,50,52,{'deliver'},'Qutiba’s later reminder confirms the earlier teahouse delivery conversation finished.',nil,true)
scene('goods-delivery-ulamaal','128:61',16982274,50,53,{'deliver'},'Ulamaal’s later reminder confirms the earlier teahouse delivery conversation finished.',nil,true)
scene('two-horn-defeated-reminder','128:17',17044014,65,213,{'liquid','defeat'},'The post-battle liquid scene requires the earlier liquid scene and Mamool Ja defeat. It does not confirm this scene finished.',nil,true)
scene('two-horn-report-reminder','128:17',16982105,50,596,{'examine-after'},'Milazahn’s reward scene requires the post-battle Viscous Liquid scene to have finished. The reward is not yet confirmed.',nil,true)
-- Fochacha's later dialogue is gated by actual prior scene transitions. The
-- Rainbow Berry has an alternate HELM grant without those transitions, so
-- Berry ownership/reward mappings are retired: full pickup action is unproven.
scene('vanishing-fochacha-reminder','128:62',16982270,50,48,{'fochacha'},'Fochacha’s reminder requires her earlier investigation scene to have finished. It does not confirm the Alchemy Guild scene.',nil,true)
scene('vanishing-guild-reminder','128:62',16982270,50,49,{'fochacha','guild'},'Fochacha’s later reminder requires the earlier Fochacha and Alchemy Guild scenes to have finished.',nil,true)
-- The quest-specific harvest opening is distinguishable from generic HELM507:
-- parameter0 is uint32(-776); all other parameters are zero. Generic harvesting
-- supplies an item ID / break / full result, never this sentinel.
for npc=16986745,16986750 do
    scene('vanishing-harvest-prior-'..npc,'128:62',npc,51,507,{'fochacha','guild'},'The quest-specific Rainbow Berry harvesting scene requires the earlier Fochacha and Alchemy Guild scenes. This opening does not confirm receipt of the berry.',{[0]=4294966520},true)
end

-- These four no-parameter source producers use only normal 0x032. Their
-- openings prove specific earlier actions, never the current scene or reward.
scene('arts-interviews-hadahda','128:1',16982312,50,517,{'mhasbaf','mathlouq','zabahf','ekhu','qutiba','balakaf','matifa'},'Hadahda’s offer requires all seven interviews to have finished. It does not confirm receipt of Sutlac or the reward.',nil,true,0x032)
scene('peace-wajaom-report-opening','128:9',16982446,50,575,{'wajaom-night'},'Mishhar’s report scene requires the earlier nighttime Wajaom scene to have finished. This report is not yet confirmed.',nil,true,0x032)
scene('peace-mamook-reward-opening','128:9',16982446,50,576,{'wajaom-night','report','mamook'},'Mishhar’s reward offer requires the earlier Wajaom, report and Mamook scenes to have finished. The reward is not yet confirmed.',nil,true,0x032)
scene('peace-mamook-retry-opening','128:9',16982446,50,589,{'wajaom-night','report','mamook'},'Mishhar’s reward retry requires the earlier Wajaom, report and Mamook scenes to have finished. The reward is not yet confirmed.',nil,true,0x032)

-- Three Men and a Closet: exact normal Kubhe scenes prove only one prior
-- transition each. Reward attempts may fail; opening845 never proves reward.
scene('closet-woodlands-kubhe','128:31',16982134,50,838,{'woodlands'},'Kubhe’s next conversation requires the earlier Wajaom Woodlands scene to have finished. This Kubhe conversation is not yet confirmed.',nil,true,0x032)
scene('closet-kubhe-reminder','128:31',16982134,50,839,{'kubhe'},'Kubhe’s reminder requires her earlier conversation to have finished. It does not confirm the Ratihb conversation.',nil,true,0x032)
scene('closet-ratihb-reminder','128:31',16982134,50,842,{'ratihb'},'Kubhe’s later reminder requires the earlier Ratihb conversation to have finished. It does not confirm the Tehf conversation.',nil,true,0x032)
scene('closet-tehf-reward-opening','128:31',16982134,50,845,{'tehf'},'Kubhe’s reward offer requires the earlier Tehf conversation and agreement to have finished. The reward is not yet confirmed.',nil,true,0x032)

-- Rock Bottom: the final trade opening is gated by Prog=2, set only at
-- the END of the ordinary Pickaxe scene. It proves that earlier scene only.
-- Zoning itself stays manual; the current Mythril trade and reward are not done.
scene('rock-bottom-pickaxe-prior','128:20',17027558,61,9,{'pickaxe'},
    'Zurtermor’s Mythril Pick scene requires the earlier ordinary Pickaxe scene to have finished. This opening does not confirm the current trade, reward, or a specific zoning action.',
    'mythril-pick',true,0x034)

-- Exact later conversations establish only one earlier scene transition each.
-- Ordinary no-parameter 0x032 producers; neither current scene is completion.
scene('not-meant-mire-prior','128:64',16994353,53,294,{'mire-scene'},
    'Fhe Maksojha’s report offer requires the earlier Caedarva Mire scene to have finished. This opening does not confirm the report, battle, or reward.',
    nil,true,0x032)
scene('rat-race-nadee-prior','128:66',16982154,50,851,{'nadee'},
    'Nadee Periyaha’s reminder requires her earlier Rat Race conversation to have finished. It does not confirm the bronze payment or any later turn-in.',
    nil,true,0x032)

local function integer(v,lo,hi)return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
local function u16(s,o)local a,b=s:byte(o+1,o+2);return a+b*256 end
local function u32(s,o)local a,b,c,d=s:byte(o+1,o+4);return a+b*256+c*65536+d*16777216 end
function M.reset()M.config=nil;M.owner=nil;M.zone=nil;M.last_time=nil;M.journal={active={},completed={}};M.receipts={} end
M.reset()
function M.bind(c,owner)
    if type(c)~='table'then M.reset();return false end
    if M.config~=c or M.owner~=owner then M.reset();M.config=c;M.owner=owner end
    return Detection.bind(c,owner)
end
local function ready(c,state,ctx,now)
    if type(c)~='table' or type(state)~='table' or type(state.active)~='table' or type(state.completed)~='table' or type(state.saved)~='table' or
        type(ctx)~='table' or type(ctx.owner)~='string' or ctx.owner=='' or not integer(ctx.zone,1,511) or
        state.owner~=ctx.owner or state.bound_config~=c or not integer(now,0,4102444800)then M.reset();return false end
    M.bind(c,ctx.owner)
    if M.zone~=ctx.zone or M.last_time and now<M.last_time then M.reset();M.config=c;M.owner=ctx.owner;M.zone=ctx.zone end
    M.last_time=now
    if Detection.ensure(c).mode[1]==0 then M.journal={active={},completed={}};M.receipts={};return false end
    return true
end
local function self_identity(core,ctx,early)
    local ok,result=pcall(function()
        local mem=core:GetMemoryManager();local p=mem:GetPlayer();local party=mem:GetParty()
        local name,id,zone=party:GetMemberName(0),party:GetMemberServerId(0),party:GetMemberZone(0)
        if type(name)~='string' or not integer(id,1,4294967295) or tostring(id)..':'..name~=ctx.owner or zone~=ctx.zone or
            not early and (p:GetIsZoning()~=0 or not integer(p:GetMainJobLevel(),1,99))then return nil end
        return p
    end)
    return ok and result or nil
end
function M.journal_context(core,settings)
    local ok,ctx=pcall(function()
        local party=core:GetMemoryManager():GetParty()
        local name,id,zone=party:GetMemberName(0),party:GetMemberServerId(0),party:GetMemberZone(0)
        if type(settings)~='table' or name~=settings.name or id~=settings.server_id or type(name)~='string' or name=='' or
            not integer(id,1,4294967295) or not integer(zone,1,511)then return nil end
        return {owner=tostring(id)..':'..name,zone=zone}
    end)
    return ok and ctx or nil
end
function M.suspend(c,state,core,settings,now)
    local ctx=M.journal_context(core,settings)
    if not ready(c,state,ctx,now) or not self_identity(core,ctx,true)then M.reset();return false end
    return true
end
function M.invalid(event)
    local ok,id,data,modified=pcall(function()return event.id,event.data,event.data_modified end)
    local function matches(raw,n)return type(raw)=='string' and #raw>=2 and u16(raw,0)%512==n end
    if not ok or not integer(id,0,511) or not matches(data,id) or modified~=nil and not matches(modified,id) or
        id==0x032 or id==0x034 or id==0x056 or id==0x00A or id==0x00B then M.reset();return true end
    return false
end
local function received(kind)
    local r=M.receipts[kind]
    return r and r.owner==M.owner and r.config==M.config and r.zone==M.zone and r.seen_at<=M.last_time
end
local function fresh(state,kind,id,value)
    return received(kind) and M.journal[kind][id]==value and Journal.flag(state,kind,128,id)==value
end
local function active(state,id)
    return fresh(state,'active',id,true) and fresh(state,'completed',id,false) and not state.saved[128]
end
local function journal_steps(c,state,now,owner)
    local changed=false
    local names={[2]='olduum',[12]='honey',[17]='two-horn',[61]='goods',[62]='vanishing'}
    for _,id in ipairs(M.quest_ids)do
        local name=names[id]
        -- Scene-only receipt IDs have no journal endpoint here.
        -- All five journal-mapped quests are nonrepeatable. Olduum ring reissues use
        -- its completed section, not a new accepted quest. A known positive
        -- completion vetoes acceptance even when that history is cached.
        if name and M.rules[name..'-accepted-journal'] and fresh(state,'active',id,true) and M.journal.completed[id]~=true and Journal.flag(state,'completed',128,id)~=true then
            if Detection.observe(c,M.rules[name..'-accepted-journal'],now,owner)then changed=true end
        end
        if name and fresh(state,'completed',id,true)then
            if Detection.observe(c,M.rules[name..'-completed-journal'],now,owner)then changed=true end
        end
    end
    return changed
end
function M.incoming(c,state,event,core,ctx,now)
    local e=Packet.read(event);if not e then M.invalid(event);return false end
    if e.id==0x00A or e.id==0x00B then M.reset();return false end
    if e.id~=0x032 and e.id~=0x034 and e.id~=0x056 then return false end
    if not ready(c,state,ctx,now)then return false end
    if not self_identity(core,ctx,e.id==0x056)then M.reset();return false end
    if e.id==0x056 then
        if e.size~=40 then M.reset();return false end
        local section=u16(e.data,36);if section~=128 and section~=192 then return false end
        local kind=section==128 and 'active' or 'completed'
        local snapshot=Journal.new();if not Journal.ingest(snapshot,e)then M.reset();return false end
        for _,id in ipairs(M.quest_ids)do M.journal[kind][id]=Journal.flag(snapshot,kind,128,id)end
        M.receipts[kind]={owner=ctx.owner,config=c,zone=ctx.zone,seen_at=now}
        return self_identity(core,ctx) and journal_steps(c,state,now,ctx.owner) or false
    end
    local plain=e.id==0x032;if e.size~=(plain and 20 or 52)then M.reset();return false end
    local s=e.data;local o=plain and 8 or 40
    if u16(s,o+2)~=ctx.zone or u16(s,o+8)~=ctx.zone or u16(s,o+6)~=(plain and 0 or 8) or u16(s,o+10)~=0 then return false end
    for _,r in ipairs(M.events)do
        local id=tonumber(r.key:match(':(%d+)$'))
        if (not r.opcode or r.opcode==e.id) and active(state,id) and r.zone==ctx.zone and u32(s,4)==r.npc and u16(s,o)==r.npc%4096 and u16(s,o+4)==r.event then
            if plain and r.params then return false end
            if not plain then for n=0,7 do
                local v=u32(s,8+n*4)
                if r.params=='device' and n==0 then if not integer(v,768,770)then return false end
                elseif r.params=='mythril-pick' and n==0 then if v~=16651 and v~=16670 then return false end
                elseif type(r.params)=='table' then if v~=(r.params[n] or 0)then return false end
                elseif v~=0 then return false end
            end end
            return Detection.observe(c,r,now,ctx.owner)
        end
    end
    return false
end
-- Reuse only the host's new coherent main-bag snapshot. This receipt surrounds
-- the existing inventory.scan; it adds no item enumeration and is never cached.
-- GetContainerUpdateFlags bit0 proves main Inventory finished loading.
function M.inventory_begin(c,state,core,settings,now)
    if not active(state,12)then return nil end
    local ctx=M.journal_context(core,settings)
    if not ready(c,state,ctx,now) or not self_identity(core,ctx)then return nil end
    local ok,r=pcall(function()
        local inv=core:GetMemoryManager():GetInventory()
        local counter,flags,capacity=inv:GetContainerUpdateCounter(),inv:GetContainerUpdateFlags(),inv:GetContainerCountMax(0)
        if not integer(counter,0,4294967295) or not integer(flags,0,4294967295) or flags%2~=1 or not integer(capacity,1,80)then return nil end
        return {config=c,owner=ctx.owner,zone=ctx.zone,seen_at=now,counter=counter,flags=flags,capacity=capacity}
    end)
    return ok and r or nil
end
local function white_honey_count(c,core,ctx,now,counts,r)
    if type(r)~='table' or r.used or r.config~=c or r.owner~=ctx.owner or r.zone~=ctx.zone or r.seen_at~=now then return nil end
    r.used=true
    if type(counts)~='table' or type(counts._main)~='table' then return nil end
    local n=counts._main[5562]
    if not integer(n,3,r.capacity*65535)then return nil end
    local ok,valid=pcall(function()
        local inv=core:GetMemoryManager():GetInventory()
        return inv:GetContainerUpdateCounter()==r.counter and inv:GetContainerUpdateFlags()==r.flags and
            inv:GetContainerCountMax(0)==r.capacity
    end)
    return ok and valid and n or nil
end
function M.refresh(c,state,core,ctx,now,counts,inventory_receipt)
    if not ready(c,state,ctx,now)then return false end
    local player=self_identity(core,ctx)
    if not player then if not self_identity(core,ctx,true)then M.reset()end;return false end
    local changed=journal_steps(c,state,now,ctx.owner)
    -- Permanent KI767 has one normal quest grant: the initial conversation.
    -- Positive live ownership recovers that milestone without old packet logs.
    -- Never infer a device or final reward from this journal.
    local journal_ok,journal_owned=pcall(function()return player:HasKeyItem(767)end)
    if journal_ok and journal_owned==true and self_identity(core,ctx)then
        if Detection.observe(c,M.rules['olduum-research-journal-owned'],now,ctx.owner)then changed=true end
    end
    -- Device and Berry ownership cannot certify the full action objectives.
    -- Honey counts do not certify three distinct hive interactions.
    return changed
end
return M
