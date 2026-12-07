local Steps=require('quest_steps')
local Catalog=require('catalog')
local Missions=require('missions')
local R=require('travel_routes_data')
local M={rows=require('travel_data'),by_id={},routes=R,live={}}
for _,r in ipairs(M.rows) do
    for k,v in pairs(R.attributes[r.id] or {}) do r[k]=v end
    M.by_id[r.id]=r
end
local function integer(v,lo,hi) return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
local function call(f) local ok,v=pcall(f);if ok then return v end end
local table_fields={'progress','tracked','confirmed','dismissed','outposts','observed_outposts','observed_op_departures','visited'}
local field_defaults={category={0,0,6},filter={0,0,3},panel={0,0,5},auto_limit={3,1,6},op_gate={1,0,2}}
local toggle_defaults={automatic=true,region=true}
function M.ensure(c)
    if type(c.travel)~='table' then c.travel={} end
    local p=c.travel
    for _,k in ipairs(table_fields) do if type(p[k])~='table' then p[k]={} end end
    for k,s in pairs(field_defaults) do
        if type(p[k])~='table' or not integer(p[k][1],s[2],s[3]) then p[k]={s[1]} end
    end
    for k,v in pairs(toggle_defaults) do if type(p[k])~='table' or type(p[k][1])~='boolean' then p[k]={v} end end
    return p
end
function M.reset_live() M.live={} end
function M.refresh(core,c)
    local p=call(function()return core:GetMemoryManager():GetPlayer()end)
    if not p or call(function()return p:GetIsZoning()end)~=0 then M.reset_live();return false end
    local level=call(function()return p:GetMainJobLevel()end)
    local party=call(function()return core:GetMemoryManager():GetParty()end)
    local zone=call(function()return party:GetMemberZone(0)end)
    if not integer(level,1,99) or not integer(zone,1,1023) then M.reset_live();return false end
    local live={zone=zone,level=level,keys={},spells={},party_here=0}
    local name=call(function()return party:GetMemberName(0)end)
    local id=call(function()return party:GetMemberServerId(0)end)
    if type(name)=='string' and name~='' and integer(id,1,4294967295) then live.owner=tostring(id)..':'..name end
    local inventory=call(function()return core:GetMemoryManager():GetInventory()end)
    live.gil=require('commerce').balance(inventory)
    local writ=call(function()return p:HasKeyItem(2351)end)
    if type(writ)=='boolean' then live.keys[2351]=writ end
    local nation=call(function()return p:GetNation()end);if integer(nation,0,2) then live.nation=nation end
    local rank=call(function()return p:GetRank()end);if integer(rank,1,10) then live.rank=rank end
    live.job=call(function()return p:GetMainJob()end)
    live.subjob=call(function()return p:GetSubJob()end);live.sublevel=call(function()return p:GetSubJobLevel()end)
    local hp=call(function()return p:GetHomepoint()end)
    if integer(hp,1,1023) and R.zone_names[hp] then live.homepoint=hp end
    for _,r in ipairs(M.rows) do
        for _,key in ipairs({r.key_item or 0,r.supply_key or 0}) do if key>0 then
            local v=call(function()return p:HasKeyItem(key)end);if type(v)=='boolean' then live.keys[key]=v end
        end end
        if r.spell and call(function()return p:HasSpellData()end)==true then
            local v=call(function()return p:HasSpell(r.spell)end);if type(v)=='boolean' then live.spells[r.spell]=v end
        end
    end
    if call(function()return p:HasSpellData()end)==true then
        for _,s in ipairs(require('travel_planner_data').teleports) do
            local v=call(function()return p:HasSpell(s.spell)end);if type(v)=='boolean' then live.spells[s.spell]=v end
        end
    end
    local party_known=false
    for i=0,5 do
        local active=call(function()return party:GetMemberIsActive(i)end)
        if type(active)=='boolean' or type(active)=='number' then party_known=true end
        if (active==true or active==1) and call(function()return party:GetMemberZone(i)end)==zone then live.party_here=live.party_here+1 end
    end
    if not party_known then live.party_here=nil end
    M.live=live
    if c then require('travel_suggestions').observe(c,zone) end
    if c and M.ensure(c).planner then
        local plan=c.travel.planner
        if plan.ride_zone~=zone then plan.ride_left={0};plan.ride_zone=zone end
    end
    if c and not M.ensure(c).visited[tostring(zone)] then M.ensure(c).visited[tostring(zone)]=true;return true end
    return false
end
function M.access(c,state,r,counts)
    local p=M.ensure(c);local live=M.live
    local function result(v,origin) return {value=v,origin=origin,known=v~=nil} end
    if r.kind=='outpost' then
        local owner=c.mog_rank and c.mog_rank.owner
        if owner and state and state.owner and owner~=state.owner then
            return result(nil,'waiting for this character\'s supply history')
        end
        local nation=live.nation
        local observed=nation~=nil and p.observed_outposts[tostring(nation)]
        if observed and type(observed.values)=='table' and type(observed.values[r.id])=='boolean' then
            return result(observed.values[r.id],'guard menu | '..tostring(observed.npc)..' | '..os.date('%Y-%m-%d',observed.seen or 0))
        end
        local notes=nation~=nil and p.outposts[tostring(nation)]
        if notes and type(notes[r.id])=='boolean' then return result(notes[r.id],'your supply-run record for '..require('conquest').nations[nation+1]) end
        return result(nil,p.confirmed[r.id] and 'legacy note: verify which nation completed this run' or 'supply-run history not read')
    end
    if r.kind=='portal' then
        local owner=live.owner
        if not owner or not state or state.owner~=owner or state.bound_config~=c then
            return result(nil,'waiting for this character’s portal registrations')
        end
        local notes=type(p.runic_registrations)=='table' and p.runic_registrations[owner]
        local observed=type(notes)=='table' and notes[r.id]
        if observed==true then return result(true,'observed Runic Portal registration') end
        if p.confirmed[r.id]==true then return result(true,'your unlock note') end
        if type(notes)=='table' and notes[r.id]==false then return result(false,'last Whitegate Runic Portal menu') end
        return result(nil,'registration unread; examine Whitegate’s Runic Portal without taking a warp')
    end
    if r.key_item and type((live.keys or {})[r.key_item])=='boolean' then return result(live.keys[r.key_item],'live key item') end
    if r.spell and type((live.spells or {})[r.spell])=='boolean' then return result(live.spells[r.spell],'live spell list') end
    if r.kind=='item' and counts and (counts[r.item_id] or 0)>0 then return result(true,'observed in bags') end
    if r.quest~='' then
        local q=Steps.status(c,state,r.quest)
        if r.kind=='wildcat' then
            local mission=Missions.status(state,'toau:1')
            local _,current=Missions.current(state,'toau')
            if q.completed and (mission.completed or (type(current)=='number' and current>1 and current<65535)) then
                return result(true,q.live_complete and 'quest journal + ToAU progress' or 'quest note + ToAU progress')
            end
        elseif r.quest_grants and q.completed then return result(true,q.live_complete and 'quest journal' or 'your quest-completion note') end
    end
    if p.confirmed[r.id]==true then return result(true,'your unlock note') end
    return result(nil,'unlock not yet observed')
end
-- A city teleporter's menu proves access offered at that moment, never
-- completion of a supply run. Fleet overrides and level gates make a
-- closed entry inconclusive; only a positive recent receipt suppresses a nudge.
function M.op_destination_offered(c,state,id,now)
    local live=M.live
    if not live.owner or not state or state.owner~=live.owner or state.bound_config~=c
        or not integer(live.nation,0,2) then return false end
    local p=M.ensure(c)
    local by_owner=p.observed_op_departures[live.owner]
    local snapshot=type(by_owner)=='table' and by_owner[tostring(live.nation)]
    local seen=type(snapshot)=='table' and snapshot[id]
    local guard=p.observed_outposts[tostring(live.nation)]
    now=now or os.time()
    return type(seen)=='number' and seen<=now and now-seen<=86400
        and not (type(guard)=='table' and type(guard.seen)=='number' and guard.seen>=seen)
end
function M.status(c,state,r,counts)
    local p=M.ensure(c);local done=p.progress[r.id] or {};local n=0;local nextstep
    for _,s in ipairs(r.steps) do if done[s.id] then n=n+1 elseif not nextstep then nextstep=s end end
    local q=r.quest~='' and Steps.status(c,state,r.quest) or nil
    local access=M.access(c,state,r,counts)
    return {count=n,total=#r.steps,done=done,next_step=nextstep,quest=q,tracked=p.tracked[r.id]==true,access=access,
        confirmed=access.value==true,label=access.value==true and ('UNLOCKED | '..access.origin) or access.value==false and ('MISSING | '..access.origin) or n==#r.steps and 'CHECKLIST DONE | VERIFY UNLOCK' or ('CHECK | '..access.origin)}
end
function M.material_status(r,counts)
    local out={};local I=require('inventory');local main=I.main(counts)
    for _,item in ipairs(r.key_items or {}) do
        local held=main and (main[item.id] or 0) or nil
        local owned=counts and (counts[item.id] or 0) or nil
        local label=not main and 'Bags unknown' or held>0 and 'READY | Inventory'
            or owned>0 and 'OWNED | Move to Inventory'
            or counts._unavailable and #counts._unavailable>0 and 'Not in scanned bags | some bags unread'
            or 'MISSING | farm this key'
        out[#out+1]={id=item.id,name=item.name,held=held,owned=owned,label=label,location=I.location(counts,item.id)}
    end
    return out
end
function M.record_supply(c,id,on)
    local r=M.by_id[id];local nation=M.live.nation
    if not r or r.kind~='outpost' or not integer(nation,0,2) or type(on)~='boolean' then return false end
    local p=M.ensure(c);local key=tostring(nation);p.outposts[key]=p.outposts[key] or {}
    local observed=p.observed_outposts[key]
    local had_observation=observed and observed.values and observed.values[id]~=nil
    if had_observation then observed.values[id]=nil end -- An explicit new hand-in note may follow an older menu.
    if p.outposts[key][id]==on and not had_observation then return false end
    p.outposts[key][id]=on;return true
end
function M.mark(c,id,step,on)
    local r=M.by_id[id];if not r or type(on)~='boolean' then return false end
    local valid=false;for _,s in ipairs(r.steps) do if s.id==step then valid=true end end
    if not valid then return false end
    local p=M.ensure(c);p.progress[id]=p.progress[id] or {}
    if (p.progress[id][step]==true)==on then return false end
    p.progress[id][step]=on or nil;if not on then p.confirmed[id]=nil end
    if r.kind=='outpost' and step=='deliver' then M.record_supply(c,id,on) end
    return true
end
function M.pin_quest(c,id)
    local r=M.by_id[id];if not r or r.quest=='' or not Catalog[r.quest] then return false end
    local port,qid=r.quest:match('^(%d+):(%d+)$')
    c.goals=c.goals or {};c.goals[r.quest]=c.goals[r.quest] or {port=tonumber(port),id=tonumber(qid),label=Steps.guides[r.quest] and Steps.guides[r.quest].name or Catalog[r.quest],requirements={}}
    return true
end
function M.tracker_rows(c,state,counts)
    local out={};local p=M.ensure(c)
    for _,r in ipairs(M.rows) do
        local s=p.tracked[r.id]==true and M.status(c,state,r,counts)
        if s and s.tracked and not s.confirmed and
           not (r.kind=='outpost' and M.op_destination_offered(c,state,r.id)) then
            local row={id='travel:'..r.id,key=r.id,kind='travel',title=r.name,
                objective=s.next_step and s.next_step.title or 'Verify the travel benefit in game',
                location=Steps.location(s.next_step and s.next_step.zone and s.next_step or {where=r.where},M.routes.zone_names[r.starter or (r.zones or {})[1]]),
                hint=s.next_step and s.next_step.hint,
                progress=s.count..' / '..s.total..' personal checks | '..s.label}
            if r.kind=='outpost' and s.access.value==nil and (M.live.keys or {})[r.supply_key]~=true then
                row.objective='Check registration at your home-city Conquest guard'
                row.location='Your nation | Conquest gate guard'
                row.hint='Open the normal guard menu. Unread history is not an unfinished supply run.'
            end
            if r.kind=='portal' and s.access.value==nil then
                row.objective='Check registration at the Whitegate Runic Portal'
                row.location='Aht Urhgan Whitegate | Chamber of Passage'
                row.hint='Open the normal portal menu; no warp is needed.'
            end
            local q=r.quest~='' and Steps.status(c,state,r.quest)
            if q and not q.completed and q.next_step then
                row.objective=q.next_step.title;row.location=Steps.location(q.next_step);row.hint=q.next_step.hint
                row.step_id=q.next_step.id;row.quest_key=r.quest;row.progress=Steps.checklist_label(q)
                local fame=Steps.fame_requirement(c,state,r.quest);if fame then row.hint=fame.short end
            end
            out[#out+1]=row
        end
    end
    return out
end
return M
