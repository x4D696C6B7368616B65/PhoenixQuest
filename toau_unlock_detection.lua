-- Passive BLU/COR/PUP checkpoints; Phoenix 21dff3a01128c1905fd794ae667429beeae30cb4.
-- Exact later reminders prove earlier stages only. No click, outgoing finish,
-- ACK, elapsed-time estimate, packet injection or historical checkpoint XP.
local Packet=require('packet_event')
local Detection=require('step_detection')
local Journal=require('detector')
local M={rules={},events={},legacy={},offering_items={576,503,553},zahak=771,hexagun=791,automaton=798,fang_key=2219}
local function add(id,key,steps,reason,confirmation,prior_state_confirmation)
    local r={id=id,key=key,steps=steps,reason=reason,no_xp=true,journal_confirmation=confirmation,prior_state_confirmation=prior_state_confirmation}
    assert(Detection.register(r),'Invalid/duplicate ToAU evidence rule')
    M.rules[id]=r;return r
end
local function scene(id,key,npc,zone,event,steps,reason,params,status,legacy,prior_state_confirmation)
    local r=add(id,key,steps,reason,nil,prior_state_confirmation)
    r.npc=npc;r.zone=zone;r.event=event;r.params=params;r.status=status or 'active'
    M.events[#M.events+1]=r;if legacy then M.legacy[id]=r end
    return r
end
-- Existing pilot IDs are retained, but no longer parsed by the unscoped pilot.
scene('blu-wait-passed','128:5',16982297,50,65,{'day-and-zone'},'Waoud’s return scene confirms the earlier date and zone gates passed.',nil,nil,true)
scene('blu-return-finished','128:5',16982297,50,66,{'waoud-return'},'Waoud’s offering reminder confirms the earlier return conversation finished.','offering',nil,true)
scene('blu-offering-shown','128:5',16982297,50,68,{'show-item'},'Waoud’s later reminder confirms the earlier offering presentation finished.')
scene('blu-offering-trade','128:5',16982297,50,67,{'waoud-return'},'Waoud can view the requested offering only after the earlier return conversation.','offering')
scene('pup-intro','128:7',16982325,50,260,{'intro'},'Iruki-Waraki’s acceptance scene confirms Shamarhaan’s earlier introduction.',nil,'available',true)
scene('pup-accepted','128:7',16982161,50,262,{'accept'},'Ghatsad’s introduction confirms quest acceptance.',nil,nil,true)
scene('pup-workshop','128:7',16982161,50,263,{'workshop'},'Ghatsad’s reminder confirms the earlier workshop conversation.',nil,nil,true)
scene('pup-automaton','128:7',16982161,50,264,{'automaton'},'Ghatsad’s repair scene requires the Antique Automaton. It does not prove delivery finished.',nil,nil,true)
scene('pup-repair','128:7',16982161,50,265,{'repair'},'The later repair scene confirms the earlier delivery and date gate. This conversation still needs finishing.',nil,nil,true)
scene('pup-return','128:7',16982325,50,266,{'day-change'},'Iruki-Waraki’s reward scene confirms Ghatsad’s repair-complete conversation finished.',nil,nil,true)
scene('cor-accepted','128:6',16982111,50,548,{'accept'},'Mafwahb’s quest scene confirms Ratihb’s acceptance.',nil,nil,true)
scene('cor-mafwahb','128:6',16982111,50,647,{'mafwahb'},'Mafwahb’s reminder confirms his earlier conversation finished.',nil,nil,true,true)
scene('cor-ship-gate','128:6',16999019,54,211,{'mafwahb'},'The second-ship scene confirms the earlier Mafwahb conversation. It does not finish this scene.',nil,nil,true)
scene('cor-ship-finished','128:6',17010918,57,2,{'ship'},'The Talacca scene confirms the earlier second-ship conversation finished.',nil,nil,true)
scene('cor-hexagun','128:6',17010889,57,3,{'hexagun'},'The Rock Slab scene requires the stage where Forgotten Hexagun was awarded. It does not prove the unlock.',nil,nil,true)
add('blu-accepted-visit','128:5',{'prepare','divination'},'Your fresh accepted quest journal confirms An Empty Vessel was accepted. It does not identify the offering, verify individual answers, or check current supplies.','accepted')
-- Keep divination in this rule's proven subset so saved old combined evidence
-- remains valid after the guide split; the new target holds offering identity.
add('blu-offering-identified','128:5',{'divination','identify-offering'},'The active quest and Waoud’s exact offering reminder confirm acceptance and identify the requested item.')
add('blu-offering-inventory','128:5',{'requested-item'},'The exact offering identified by Waoud is in Inventory.')
add('blu-completed-prior','128:5',{'day-and-zone','waoud-return','show-item','pool'},'Completed An Empty Vessel confirms these earlier quest stages, without inferring travel preparation or offering choice.')
add('blu-completed-unlocked','128:5',{'accept-yasfel'},'Your completed journal, Blue Mage unlock and Mark of Zahak confirm the final reward.','completed')
add('pup-accepted-journal','128:7',{'intro','accept'},'Your quest journal confirms acceptance after Shamarhaan’s introduction.','accepted')
add('pup-antique-owned','128:7',{'automaton'},'Antique Automaton is in Key Items while No Strings Attached is active.')
-- Ordinary pinned quest progression grants this KI only after workshop262.
-- A new rule preserves old saved automaton evidence; only a fresh KI scan can
-- recover the prerequisite, with normal Suggest/Auto and manual-undo policy.
add('pup-antique-workshop','128:7',{'workshop'},'Antique Automaton confirms Ghatsad’s earlier workshop conversation in the quest progression.')
add('pup-completed-prior','128:7',{'intro','accept','workshop','automaton','repair','day-change'},'Completed No Strings Attached confirms these earlier conversations and automaton-repair stages.')
add('pup-completed-unlocked','128:7',{'reward'},'Your completed journal confirms the Animator reward was granted, and Puppetmaster is unlocked.','completed')
add('cor-accepted-journal','128:6',{'accept'},'Your quest journal confirms Luck of the Draw was accepted.','accepted')
add('cor-fang-key-inventory','128:6',{'key'},'A Lamian Fang Key is in Inventory. This confirms the key option, not passage through a gate.')
add('cor-hexagun-owned','128:6',{'hexagun'},'Forgotten Hexagun is in Key Items while Luck of the Draw is active.')
-- New prior-story rules retain every old saved rule's proven step subset.
-- These run only on fresh supported evidence, never from stored checkboxes.
add('cor-talacca-prior','128:6',{'mafwahb'},'The exact Talacca quest scene requires the earlier Mafwahb conversation and second-ship stage.')
add('cor-hexagun-prior','128:6',{'mafwahb','ship'},'The Forgotten Hexagun stage confirms the earlier Mafwahb and second-ship conversations in the quest progression.')
add('cor-completed-prior','128:6',{'accept','mafwahb','ship','hexagun'},'Completed Luck of the Draw confirms these earlier quest scenes and the Hexagun award; it does not infer a walking route.')
add('cor-completed-unlocked','128:6',{'unlock'},'Your completed journal confirms Corsair Die was granted, and Corsair is unlocked.','completed')
-- Retired finish+ACK IDs are recovery metadata only, never registered rules.
-- The former observer also persisted per-rule/per-step 'observed' undo markers.
M.retired_conversations={
 ['pup-intro-finish']={key='128:7',steps={'intro'}},
 ['pup-accept-finish']={key='128:7',steps={'accept'}},
 ['pup-workshop-finish']={key='128:7',steps={'workshop'}},
 ['pup-repair-finish']={key='128:7',steps={'repair'}},
 ['pup-day-finish']={key='128:7',steps={'day-change'}},
 ['cor-accept-finish']={key='128:6',steps={'accept'}},
 ['cor-mafwahb-finish']={key='128:6',steps={'mafwahb'}},
 ['cor-hexagun-finish']={key='128:6',steps={'hexagun'}},
 ['blu-return-finish']={key='128:5',steps={'waoud-return'}},
 ['blu-show-item-finish']={key='128:5',steps={'show-item'}},
}
for id,r in pairs(M.retired_conversations)do M.legacy[id]=r end
local function integer(v,lo,hi)return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
local function u16(s,o)local a,b=s:byte(o+1,o+2);return a+b*256 end
local function u32(s,o)local a,b,c,d=s:byte(o+1,o+4);return a+b*256+c*65536+d*16777216 end
M.recovery={legacy=M.legacy,retired_conversations=M.retired_conversations,
    keys={'128:5','128:6','128:7'},version_key='toau_scoped_version',version=2,
    recovery_key='toau_detection_recovery',retained_id='toau-legacy-retained',keep_empty=true}
function M.reset()M.config=nil;M.owner=nil;M.zone=nil;M.journal={active={},completed={}};M.receipts={};M.last_time=nil;M.inventory=nil;M.offering=nil end
M.reset()
function M.bind(c,owner)
    if type(c)~='table'then M.reset();return false end
    if M.config~=c or M.owner~=owner then M.reset();M.config=c;M.owner=owner end
    local groceries=require('groceries_step_history')
    if type(owner)=='string' and owner~='' and Detection.ensure(c).groceries_scoped_version~=groceries.recovery.version then groceries.capture(c)end
    local remaining=require('loose_sam_reminder_detection').recoveries
    -- The production host enters here before any sibling can rebind ownership.
    -- Capture all six families before the shared owner bind can clear history.
    local changed=require('legacy_step_recovery').bind(c,owner,{M.recovery,require('road_aht_detection').recovery,
        require('tenshodo_detection').recovery,groceries.recovery,remaining[1],remaining[2]})
    return require('waoud_offering').reconcile(c) or changed
end

local function ready(c,state,ctx,now)
    if type(c)~='table' or type(state)~='table' or type(state.active)~='table' or type(state.completed)~='table' or type(state.saved)~='table' or
        type(ctx)~='table' or type(ctx.owner)~='string' or ctx.owner=='' or not integer(ctx.zone,1,511) or
        state.owner~=ctx.owner or state.bound_config~=c or not integer(now,0,4102444800)then M.reset();return false end
    M.bind(c,ctx.owner)
    if M.zone~=ctx.zone or M.last_time and now<M.last_time then M.reset();M.config=c;M.owner=ctx.owner;M.zone=ctx.zone end
    M.last_time=now
    if Detection.ensure(c).mode[1]==0 then M.journal={active={},completed={}};M.receipts={};M.inventory=nil;M.offering=nil;return false end
    return true
end
-- Only validated incoming 0x056 packets create these in-memory receipts.
-- Saved/shared journal state never creates receipt provenance on its own.
local function received(kind)
    local r=M.receipts[kind]
    return r and r.config==M.config and r.owner==M.owner and r.zone==M.zone and
        r.seen_at<=M.last_time
end
local function active(state,id)
    return received('active') and received('completed') and M.journal.active[id]==true and M.journal.completed[id]==false and Journal.flag(state,'active',128,id)==true and
        Journal.flag(state,'completed',128,id)==false and not state.saved[128]
end
-- A fresh positive active receipt proves acceptance even if a cached negative
-- completed section is awaiting refresh. Saved/shared flags alone prove nothing;
-- known completion stays excluded. This does not relax later scene/item gates.
local function accepted(state,id)
    return received('active') and M.journal.active[id]==true and Journal.flag(state,'active',128,id)==true and
        M.journal.completed[id]~=true and Journal.flag(state,'completed',128,id)~=true
end
-- Mafwahb also uses 647 as default dialogue. The fresh positive COR receipt is
-- mandatory. This exact reminder alone may use acceptance without requiring a
-- fresh negative completed section; all other active scenes use active() above.
local function mafwahb_active(state)return accepted(state,6)end
-- A saved negative is unknown, not a fresh completed receipt. Only these
-- current item / exact Waoud paths may use it alongside fresh acceptance.
-- Require the cached section to be coherent and owned by this exact character;
-- do not clear saved markers or synthesize a 192 packet for sibling detectors.
local function current_accepted(c,state,id)
    if not accepted(state,id)then return false end
    if not state.saved[128]then return true end
    if state.saved[128]~=true then return false end
    local cache=c.journal_cache
    local data=state.completed[128]
    local hex=type(cache)=='table' and type(cache.quests)=='table' and cache.quests['128']
    return type(cache)=='table' and cache.version==1 and cache.owner==M.owner and
        type(data)=='string' and #data==16 and type(hex)=='string' and #hex==32 and
        not hex:find('[^0-9a-fA-F]') and
        data:gsub('.',function(v)return string.format('%02x',v:byte())end)==hex:lower() and
        Journal.flag(state,'completed',128,id)==false
end
local function item_active(c,state,id)return active(state,id) or state.saved[128] and current_accepted(c,state,id)end
local function blu_accepted(state)return accepted(state,5) and not state.saved[128]end
local cold_blu_scenes={['blu-wait-passed']=true,['blu-return-finished']=true,
    ['blu-offering-trade']=true,['blu-offering-shown']=true}
-- Pure final authority check: never repairs a binding or touches game memory.
local function blu_current(c,state,ctx,now)
    return M.config==c and M.owner==ctx.owner and M.zone==ctx.zone and M.last_time==now and
        state.owner==ctx.owner and state.bound_config==c and type(state.active)=='table' and
        type(state.completed)=='table' and type(state.saved)=='table'
end
local function blu_offering(c,state,now)
    if not (blu_accepted(state) or state.saved[128] and current_accepted(c,state,5))then return nil end
    local offering=require('waoud_offering')
    local branch,receipt=offering.detected(c)
    -- The exact owner-bound Waoud fact survives legitimate zone/reload changes.
    -- Manual choice or item ownership alone never establishes the branch.
    if branch and receipt.seen_at<=now and offering.selection(c)==branch then return branch end
end
-- Recording a fresh exact branch is safe even while the user's correction
-- blocks checkbox progress. Event 68 has no branch parameter: lack of a fact
-- alone is not a contradiction, but manual unknown or a conflict remains final.
local function blu_progress(c,branch)
    local offering=require('waoud_offering')
    if branch then return offering.selection(c)==branch end
    local detected=offering.detected(c)
    local row=Detection.ensure(c).blu_offering
    if type(row)=='table' and row.owner==M.owner and row.manual~=nil then
        if not integer(row.manual,1,3) or detected and row.manual~=detected then return false end
    end
    return not detected or offering.selection(c)==detected
end
local function completed(state,id)
    return received('completed') and M.journal.completed[id]==true and Journal.flag(state,'completed',128,id)==true and not state.saved[128]
end
local function available(state,id)
    return received('active') and received('completed') and M.journal.active[id]==false and M.journal.completed[id]==false and Journal.flag(state,'active',128,id)==false and
        Journal.flag(state,'completed',128,id)==false and not state.saved[128]
end
local function self_identity(core,ctx,early)
    local ok,result=pcall(function()
        local mem=core:GetMemoryManager();local p=mem:GetPlayer();local party=mem:GetParty()
        local name,id,zone=party:GetMemberName(0),party:GetMemberServerId(0),party:GetMemberZone(0)
        if type(name)~='string' or not integer(id,1,4294967295) or tostring(id)..':'..name~=ctx.owner or zone~=ctx.zone or
            not early and (p:GetIsZoning()~=0 or not integer(p:GetMainJobLevel(),1,99))then return nil end
        return {player=p,mem=mem}
    end)
    return ok and result or nil
end
-- Journal packets can precede job readiness, but not verified character/zone
-- identity. This context deliberately grants no permission to apply progress.
function M.journal_context(core,settings)
    local ok,ctx=pcall(function()
        local party=core:GetMemoryManager():GetParty()
        local name,id,zone=party:GetMemberName(0),party:GetMemberServerId(0),party:GetMemberZone(0)
        if type(settings)~='table' or name~=settings.name or id~=settings.server_id or
            type(name)~='string' or name=='' or not integer(id,1,4294967295) or not integer(zone,1,511)then return nil end
        return {owner=tostring(id)..':'..name,zone=zone}
    end)
    return ok and ctx or nil
end
-- Preserve only current explicit journal receipts across a temporary readiness
-- gap. Branch/item evidence is cleared; a mismatched or missing identity resets.
function M.suspend(c,state,core,settings,now)
    local ctx=M.journal_context(core,settings)
    if not ready(c,state,ctx,now) or not self_identity(core,ctx,true)then M.reset();return false end
    M.inventory=nil;M.offering=nil;return true
end
-- Invalid traffic whose packet identity is provably unrelated must not erase
-- accepted/completed receipts. Unknown identity and relevant/lifecycle traffic
-- still reset. No memory, configuration bind, or history scan occurs here.
function M.invalid(event)
    local ok,id,data,modified=pcall(function()return event.id,event.data,event.data_modified end)
    local function matches(raw,n)return type(raw)=='string' and #raw>=2 and u16(raw,0)%512==n end
    if not ok or not integer(id,0,511) or not matches(data,id) or
        modified~=nil and not matches(modified,id) or
        id==0x032 or id==0x034 or id==0x056 or id==0x00A or id==0x00B then M.reset();return true end
    M.inventory=nil;M.offering=nil;return false
end
local function observe(c,id,now,owner)return Detection.observe(c,M.rules[id],now,owner)end
local function main_inventory(mem)
    local ok,counts=pcall(function()
        local inv=mem:GetInventory();local before=inv:GetContainerUpdateCounter()
        if not integer(before,0,4294967295)then return nil end
        local cap=inv:GetContainerCountMax(0);if not integer(cap,1,80)then return nil end
        local cached=M.inventory
        if cached and cached.counter==before and cached.capacity==cap then
            if inv:GetContainerUpdateCounter()~=before then return nil end
            return cached.counts
        end
        local out={}
        for slot=1,cap do
            local item=inv:GetContainerItem(0,slot);if item==nil then return nil end
            local id,n=item.Id,item.Count
            if not integer(id,0,65535) or not integer(n,0,65535)then return nil end
            if id>0 and n>0 then out[id]=(out[id] or 0)+n end
        end
        if inv:GetContainerUpdateCounter()~=before then return nil end
        M.inventory={counter=before,capacity=cap,counts=out};return out
    end)
    if not ok or not counts then M.inventory=nil;return nil end
    return counts
end
local function journal_steps(c,state,now,owner)
    local changed=false;local function mark(id)if observe(c,id,now,owner)then changed=true end end
        if accepted(state,5)then mark('blu-accepted-visit')end
        if accepted(state,7) or completed(state,7)then mark('pup-accepted-journal')end
        if accepted(state,6) or completed(state,6)then mark('cor-accepted-journal')end
        if completed(state,5)then mark('blu-completed-prior')end
        if completed(state,6)then mark('cor-completed-prior')end
        if completed(state,7)then mark('pup-completed-prior')end
    return changed
end
function M.incoming(c,state,event,core,ctx,now)
    local e=Packet.read(event);if not e then M.invalid(event);return false end
    if e.id==0x00A or e.id==0x00B then M.reset();return false end
    if e.id~=0x032 and e.id~=0x034 and e.id~=0x056 then return false end
    if not ready(c,state,ctx,now)then return false end
    if not self_identity(core,ctx,e.id==0x056)then M.reset();return false end
    local changed=false;local function mark(id)if observe(c,id,now,ctx.owner)then changed=true end end
    if e.id==0x056 then
        if e.size~=40 then M.reset();return false end
        local section=u16(e.data,36);if section~=128 and section~=192 then return false end
        local kind=section==128 and 'active' or 'completed'
        local fresh=Journal.new();if not Journal.ingest(fresh,e)then M.reset();return false end
        for _,id in ipairs({5,6,7})do M.journal[kind][id]=Journal.flag(fresh,kind,128,id)end
        M.receipts[kind]={owner=ctx.owner,config=c,zone=ctx.zone,seen_at=now}
        if not active(state,5)then M.offering=nil end
        -- A fresh explicit inactive or completed journal invalidates old route identity.
        if (kind=='active' and M.journal.active[5]==false) or (kind=='completed' and M.journal.completed[5]==true) then
            if require('waoud_offering').invalidate(c)then changed=true end
        end
        if not active(state,5) and not active(state,6)then M.inventory=nil end
        if self_identity(core,ctx) and journal_steps(c,state,now,ctx.owner)then changed=true end
        return changed
    end
    local plain=e.id==0x032;if e.size~=(plain and 20 or 52)then M.reset();return false end
    local s=e.data;local o=plain and 8 or 40
    if u16(s,o+2)~=ctx.zone or u16(s,o+8)~=ctx.zone or u16(s,o+6)~=(plain and 0 or 8) or u16(s,o+10)~=0 then return false end
    -- Separate cold-reload allowlist. The normal fresh scene path below is
    -- deliberately unchanged; these receipts never relax shared active().
    if state.saved[128] and blu_current(c,state,ctx,now) and current_accepted(c,state,5)then
        for _,r in ipairs(M.events)do
            if cold_blu_scenes[r.id] and r.zone==ctx.zone and u32(s,4)==r.npc and
                u16(s,o)==r.npc%4096 and u16(s,o+4)==r.event then
                if plain and r.params then return false end
                local branch
                if not plain then for n=0,7 do
                    local v=u32(s,8+n*4)
                    if r.params=='offering' and n==6 then if not integer(v,1,3)then return false end;branch=v
                    elseif v~=0 then return false end
                end end
                if branch then
                    if require('waoud_offering').record(c,branch,r.event,now,ctx.owner)then changed=true end
                end
                if r.event~=65 and not blu_progress(c,branch)then return changed end
                if Detection.observe(c,r,now,ctx.owner)then changed=true end
                if branch then mark('blu-offering-identified')end
                return changed
            end
        end
    end
    for _,r in ipairs(M.events)do
        local id=tonumber(r.key:match(':(%d+)$'))
        local status=r.status=='available' and available(state,id) or r.status=='active' and active(state,id)
        if r.id=='cor-mafwahb'then status=mafwahb_active(state)end
        if id==5 and r.status=='active'then status=blu_current(c,state,ctx,now) and blu_accepted(state)end
        if status and r.zone==ctx.zone and u32(s,4)==r.npc and u16(s,o)==r.npc%4096 and u16(s,o+4)==r.event then
            if plain and r.params then return false end
            local branch
            if not plain then for n=0,7 do
                local v=u32(s,8+n*4)
                if r.params=='offering' and n==6 then if not integer(v,1,3)then return false end;branch=v
                elseif v~=0 then return false end
            end end
            if Detection.observe(c,r,now,ctx.owner)then changed=true end
            if r.id=='cor-ship-finished' then mark('cor-talacca-prior')
            elseif r.id=='cor-hexagun' then mark('cor-hexagun-prior')end
            if branch then
                M.offering=branch
                if require('waoud_offering').record(c,branch,r.event,now,ctx.owner)then changed=true end
                if require('waoud_offering').selection(c)==branch then mark('blu-offering-identified')end
            end
            return changed
        end
    end
    return false
end
function M.refresh(c,state,core,ctx,now)
    if not ready(c,state,ctx,now)then return false end
    local self=self_identity(core,ctx);if not self then
        if self_identity(core,ctx,true)then M.inventory=nil;M.offering=nil else M.reset()end
        return false
    end
    local changed=journal_steps(c,state,now,ctx.owner);local function mark(id)if observe(c,id,now,ctx.owner)then changed=true end end
    local function owns(id)local ok,v=pcall(function()return self.player:HasKeyItem(id)end);return ok and v==true end
    -- HasKeyItem / Inventory callbacks can re-enter settings or change identity.
    -- Native identity first, then all pure authority checks immediately before
    -- applying any current-ownership evidence. Shared final rewards stay below.
    local function item_current(id)
        return self_identity(core,ctx) and blu_current(c,state,ctx,now) and item_active(c,state,id)
    end
    if item_active(c,state,7) and owns(M.automaton) and item_current(7)then mark('pup-antique-workshop');mark('pup-antique-owned')end
    if item_active(c,state,6) and owns(M.hexagun) and item_current(6)then mark('cor-hexagun-prior');mark('cor-hexagun-owned')end
    local offering=blu_offering(c,state,now)
    if offering or item_active(c,state,6)then
        local counts=main_inventory(self.mem)
        if counts then
            -- Native inventory reads may re-enter settings/owner/manual state. Check
            -- native identity first, then revalidate all pure authority last.
            if offering and self_identity(core,ctx) and blu_current(c,state,ctx,now) and
                blu_offering(c,state,now)==offering and (counts[M.offering_items[offering]] or 0)>0 then
                mark('blu-offering-inventory')
            end
            if (counts[M.fang_key] or 0)>0 and item_current(6)then mark('cor-fang-key-inventory')end
        end
    else M.inventory=nil end
    if completed(state,5) or completed(state,6) or completed(state,7)then
        local mastery=require('mastery')
        if mastery.ready(c,ctx)then
            if completed(state,5) and mastery.job_unlocked(c,16)==true and owns(M.zahak)then mark('blu-completed-unlocked')end
            if completed(state,6) and mastery.job_unlocked(c,17)==true then mark('cor-completed-unlocked')end
            if completed(state,7) and mastery.job_unlocked(c,18)==true then mark('pup-completed-unlocked')end
        end
    end
    return changed
end
return M
