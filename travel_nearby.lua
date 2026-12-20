-- Passive location-aware opportunities. Unknown history is never called missing.
local T=require('travel')
local CQ=require('conquest')
local Steps=require('quest_steps')
local Missions=require('missions')
local Reminders=require('travel_suggestions')
local R=T.routes
local M={services={},ef={}}
for _,r in ipairs(R.services) do M.services[r.id]=r end
for _,r in ipairs(R.expeditionary) do M.ef[r.id]=r end
local city_nation={sandoria=0,bastok=1,windurst=2}
local function contains(t,value) for _,v in ipairs(t or {}) do if v==value then return true end end end
function M.scope(r,zone,wide)
    if not zone then return nil end
    if contains(r.zones,zone) then return 0,'HERE' end
    if not wide then return nil end
    local city=R.city_by_zone[zone]
    if city and r.city==city then return 1,'SAME CITY' end
    for _,z in ipairs(r.zones or {}) do
        if city and R.city_by_zone[z]==city then return 1,'SAME CITY' end
        if R.region_by_zone[zone] and R.region_by_zone[zone]==R.region_by_zone[z] then return 2,'SAME REGION' end
    end
    return nil
end
function M.op_gate(c)
    local v=T.ensure(c).op_gate[1]
    if v==1 then return false,'OP TELEPORTS BLOCKED | treants still standing (your report)' end
    if v==2 then return true,'OP teleports open (your confirmation)' end
    return nil,'OP teleport status unknown; check whether all 12 treants are defeated'
end
local function home_city(zone) return city_nation[R.city_by_zone[zone]]==T.live.nation and T.live.nation~=nil end
function M.supply(c,state,r,now)
    local live=T.live;local region=CQ.regions[r.region]
    -- Supply availability is not permanent teleport registration. Use the
    -- active character and fresh passive Conquest data, never a manual override.
    local owner=c.mog_rank and c.mog_rank.owner
    if owner and state and state.owner and owner~=state.owner then
        return 'CHECK','Wait for the active character settings and journal to agree before checking supply runs',true
    end
    if live.nation==nil then return 'CHECK','Citizenship unknown; check the Conquest guard',true end
    local control=CQ.fresh(now) and CQ.owners[r.region] or nil
    if control==false then control=nil end
    local held=(live.keys or {})[r.supply_key]==true
    if held then
        if control~=nil and control~=live.nation then
            return 'BLOCKED','Parcel held, but '..CQ.owner_label(control)..' controls '..region..'; confirm a current-nation outpost guard can accept it',true
        end
        return 'HELD','Check '..region..' supply delivery with your current-nation outpost guard; matching stored region and parcel expiry are unconfirmed',true
    end
    if control==nil then return 'CHECK','Open /rmap for fresh '..region..' ownership before taking supplies; manual ownership notes do not establish availability',true end
    if control~=live.nation then return 'BLOCKED','Cannot accept supplies: '..CQ.owner_label(control)..' currently owns '..region..' (live Conquest map)',true end
    if r.region==19 and not Missions.status(state,'cop:358').completed then return 'CHECK','Tavnazia requires Darkness Named completed; verify mission access',true end
    local unread=false
    for _,other in ipairs(T.rows) do if other.supply_key then
        local parcel=(live.keys or {})[other.supply_key]
        if parcel==true then return 'BLOCKED','Finish your other held supply parcel before accepting this one',true end
        if type(parcel)~='boolean' then unread=true end
    end end
    if unread then return 'CHECK','Read current supply key items before taking '..region..' supplies; another parcel may already be held',true end
    return 'CHECK','Check the home-nation guard menu for '..region.." supplies; the once-per-Vana'diel-day allowance is unconfirmed",false
end
local function local_quest_step(c,state,r,zone,wide)
    local status=Steps.status(c,state,r.quest)
    if status.completed then return nil,status end
    if status.active~=true and status.done==0 then
        -- Use the authored starter step so its NPC, grid and exact district
        -- survive into the live journal even before the quest is accepted.
        local first=status.guide and status.guide.steps[1]
        return first or {id='accept',title='Start '..r.name,zone_id=r.starter or r.zones[1],where=r.where},status
    end
    local record=Steps.record(c,r.quest)
    if r.kind~='wildcat' then return status.next_step,status end
    -- Keep an ongoing city checklist visible when its next NPC is in the next
    -- district, including with region suggestions disabled.
    wide=wide or Steps.ensure(c).focus_key==r.quest
    local best,best_scope
    for _,s in ipairs(status.guide and status.guide.steps or {}) do
        if not record.done[s.id] and s.id~='accept' then
            -- A Wildcat return cannot outrank unfinished NPC conversations.
            local return_ready=true
            if r.kind=='wildcat' and s.id=='return' then
                for _,npc in ipairs(status.guide.steps) do if npc.id:sub(1,4)=='npc-' and not record.done[npc.id] then return_ready=false end end
            end
            local scope=M.scope({zones={s.zone_id},city=r.city},zone,wide)
            if return_ready and scope and (not best_scope or scope<best_scope) then best=s;best_scope=scope end
        end
    end
    return best or status.next_step,status
end
function M.opportunities(c,state,counts,now,all)
    local p=T.ensure(c);local zone=T.live.zone;local rows={};local uncertain={}
    if not zone then return rows end
    for _,r in ipairs(T.rows) do
        local scope,label=M.scope(r,zone,p.region[1])
        -- City-wide lists still identify the actual starter district as a detour.
        if r.starter and r.starter~=zone and scope==0 then scope,label=1,'SAME CITY' end
        if r.kind=='outpost' and home_city(zone) then scope,label=1,'HOME NATION' end
        -- Off-scope routes cannot contribute a card or a dismissal receipt.
        local s=scope and T.status(c,state,r,counts)
        local local_start=scope and (p.region[1] or not r.starter or r.starter==zone or (r.kind=='wildcat' and s.quest and (s.quest.active==true or s.quest.done>0)))
        -- Active flags are deliberately not restored from disk. A missing
        -- snapshot cannot end a dismissal captured during an eligible visit.
        if scope and not s.confirmed and s.quest and s.quest.active==nil and s.quest.done==0 and not s.quest.completed
            and not (r.min_level and T.live.level and T.live.level<r.min_level)
            and not Steps.hidden(c,state,r.quest) then uncertain[r.id]=true end
        local offered=scope and r.kind=='outpost' and T.op_destination_offered(c,state,r.id,now)
        if scope and local_start and not s.confirmed and not offered and not (r.quest~='' and Steps.hidden(c,state,r.quest)) then
            local row={id='travel:'..r.id,key=r.id,kind='travel',title=r.name,location=r.where,
                progress=label..' | '..s.label,scope=scope,priority=50,automatic=true,quest_key=r.quest~='' and r.quest or nil}
            if r.kind=='outpost' then
                local status,objective,blocked=M.supply(c,state,r,now)
                row.objective=objective;row.detail=objective;row.compact=true
                row.blocked=blocked;row.reminder_unknown=blocked and status=='CHECK';row.priority=status=='HELD' and 150 or 40
                -- Supply runs and teleport service are separate. Treants never
                -- label a supply opportunity closed or change its eligibility.
                row.progress=label..' | '..status
                if status=='HELD' and not contains(r.zones,zone) and not (p.region[1] and R.region_by_zone[zone]==r.region) then row.blocked=true end
                if s.access.value==nil and status~='HELD' and not blocked then
                    -- Unread history is not an unfinished run. Keep a review
                    -- entry in Travel, without repeating it in MogJournal.
                    row.blocked=true;row.reminder_unknown=true;row.priority=20
                    row.objective='Check supply history at home guard'
                    row.detail='Supply history is unread for this character and nation. Speak to a home-city Conquest guard to read completed runs. '..objective
                elseif not blocked then row.objective='Check supply menu' end
            elseif r.kind=='crystal' then
                row.priority=130;row.objective=(s.access.value==false and 'Grab ' or 'Check / grab ')..r.where..' for its gate-crystal key item'
            elseif r.kind=='mog' or r.kind=='wildcat' or (r.quest and r.quest~='' and (r.kind=='quest' or Steps.guides[r.quest])) then
                local step,q=local_quest_step(c,state,r,zone,p.region[1])
                row.in_progress=Steps.ensure(c).focus_key==r.quest and not q.completed
                row.priority=r.kind=='mog' and 110 or 100
                if step then
                    row.reminder_zone=step.zone_id
                    row.objective=step.title;row.location=Steps.location(step,R.zone_names[step.zone_id]);row.step_id=step.id;row.hint=step.hint
                    local fame=Steps.fame_requirement(c,state,r.quest);if fame then row.hint=fame.short end
                    row.progress='Open quest steps'
                    for index,v in ipairs(q.guide and q.guide.steps or {}) do
                        if v.id==step.id then row.progress=Steps.checklist_label(q,index);break end
                    end
                    local ss,ll=M.scope({zones={step.zone_id},city=r.city},zone,p.region[1] or (r.kind=='wildcat' and row.in_progress))
                    if ss then row.scope=ss;row.proximity=ll else row.blocked=true end
                elseif r.kind=='wildcat' and q.completed then
                    row.objective='Finish Immortal Sentries and report to Naja to activate the recruiter warp';row.blocked=true
                else row.objective='Check the linked quest and unlock status' end
                if r.kind=='mog' and q.active~=true then row.objective=row.objective..' | Bring '..r.material end
            elseif r.kind=='portal' then
                row.priority=85
                if s.access.value==nil then
                    row.blocked=true;row.reminder_unknown=true
                    row.objective='Registration unread. Check the Runic Portal menu in Whitegate.'
                else
                    row.objective='Register at the staging point’s Runic Portal'
                end
            elseif r.kind=='spell' then row.objective='Obtain and learn Warp | Mean Machine: trade one Slime Oil';row.priority=60
            else
                row.objective=s.next_step and s.next_step.title or 'Check the key item / travel unlock';row.priority=60
                if s.next_step and s.next_step.zone then row.location=Steps.location(s.next_step);row.hint=s.next_step.hint end
            end
            if r.min_level and T.live.level and T.live.level<r.min_level then row.blocked=true;row.objective='Requires level '..r.min_level..' to start; current level '..T.live.level end
            if row.location==r.where then row.location=(R.zone_names[r.starter or r.zones[1]] or '')..' | '..r.where end
            rows[#rows+1]=row
        end
    end
    local eligible=uncertain
    for _,row in ipairs(rows)do if not row.blocked or row.reminder_unknown then eligible[row.key]=true end end
    Reminders.sync(c,state,zone,eligible)
    local filtered={}
    for _,row in ipairs(rows)do
        row.dismissed,row.muted=Reminders.status(c,state,row.key)
        if all or not row.dismissed and not row.muted then filtered[#filtered+1]=row end
    end
    rows=filtered
    table.sort(rows,function(a,b)
        if not not a.blocked~=not not b.blocked then return not a.blocked end
        if not not a.in_progress~=not not b.in_progress then return a.in_progress==true end
        if a.scope~=b.scope then return a.scope<b.scope end
        if a.priority~=b.priority then return a.priority>b.priority end
        return a.title<b.title
    end)
    return rows
end
-- Capture this entry's eligible footprint, rather than a render count or a
-- timeout. Moving between eligible city districts keeps one dismissal alive.
function M.dismiss(c,state,key,counts,now)
    local p=T.ensure(c);local definition=T.by_id[key];local row
    if not definition then return false end
    for _,candidate in ipairs(M.opportunities(c,state,counts,now,true))do
        if candidate.key==key and not candidate.blocked then row=candidate;break end
    end
    if not row then return false end
    local zones={}
    for zone in pairs(R.zone_names)do
        local scope=M.scope(definition,zone,p.region[1])
        if definition.kind=='outpost' and home_city(zone) then scope=1 end
        local q=definition.quest~='' and Steps.status(c,state,definition.quest)
        local local_start=p.region[1] or not definition.starter or definition.starter==zone
            or definition.kind=='wildcat' and q and (q.active==true or q.done>0)
        local step_zone=row.reminder_zone
        if definition.kind=='wildcat' then
            local step=local_quest_step(c,state,definition,zone,p.region[1]);step_zone=step and step.zone_id
        end
        if scope and local_start and (not step_zone or M.scope({zones={step_zone},city=definition.city},zone,
            p.region[1] or definition.kind=='wildcat' and row.in_progress)) then zones[tostring(zone)]=true end
    end
    return Reminders.dismiss(c,state,key,zones)
end
function M.auto_rows(c,state,counts,now)
    local p=T.ensure(c);local out={}
    if not p.automatic[1] then return out end
    for _,r in ipairs(M.opportunities(c,state,counts,now)) do
        if not r.blocked then out[#out+1]=r;if #out>=p.auto_limit[1] then break end end
    end
    return out
end
function M.service_status(c,state,r,counts,now)
    local unlock=r.unlock and T.by_id[r.unlock]
    local a=unlock and T.access(c,state,unlock,counts)
    if r.kind=='outpost' then
        local gate,note=M.op_gate(c)
        if gate~=true then return gate==false and 'CLOSED' or 'CHECK',note end
        if a.value~=true then return 'CHECK','Supply-run completion for your current nation is '..(a.value==false and 'not recorded as done' or 'unknown') end
        if not T.live.level then return 'CHECK','Current job level unknown; requires level '..r.warp_level end
        if T.live.level and T.live.level<r.warp_level then return 'LOCKED','Requires current job level '..r.warp_level end
        local owner,origin=CQ.owner(c,r.region,now)
        local price=owner~=nil and T.live.nation~=nil and r.fee*(owner==T.live.nation and 1 or 3) or nil
        return 'READY',price and (price..' gil | '..origin..' ownership; current ownership does not erase registration') or ('Base '..r.fee..' gil; 3x if another owner. Ownership unknown.')
    end
    if a and a.value~=true then return a.value==false and 'LOCKED' or 'CHECK',a.origin..' | Complete / verify '..unlock.name end
    if r.kind=='warp' then
        local live=T.live
        if not ((live.job==4 and live.level and live.level>=17) or (live.subjob==4 and live.sublevel and live.sublevel>=17)) then return 'LOCKED','Learned Warp needs BLM 17 as current main or subjob' end
    end
    if r.kind=='chocobo' and not T.live.level then return 'CHECK','Current job level unknown; rental requires level '..r.min_level end
    if r.kind=='chocobo' and T.live.level and T.live.level<r.min_level then return 'LOCKED','Rental needs current job level '..r.min_level..'; the license quest itself requires level 20' end
    if r.kind=='portal' or r.kind=='portal-return' then return 'CHECK',r.cost end
    if r.kind=='return' then return 'CHECK',r.cost end
    return 'READY',r.cost or 'Check the NPC menu and current fee.'
end
function M.service_rows(c,state,counts,now,all)
    local p=T.ensure(c);local out={};local zone=T.live.zone
    for _,r in ipairs(R.services) do
        local scope,label=M.scope(r,zone,p.region[1])
        if r.portable and zone and T.access(c,state,T.by_id[r.unlock],counts).value==true then scope,label=0,'WITH YOU' end
        if r.kind=='outpost' and zone and R.city_by_zone[zone] and not home_city(zone) then scope=nil end
        local location=r.where..' | '..(R.zone_names[r.zones[1]] or 'Portable spell / item')
        if r.kind=='outpost' and zone then
            if home_city(zone) then
                for _,n in ipairs(R.teleporters) do if n.nation==T.live.nation then
                    location=n.name..' | '..R.zone_names[n.zone];scope,label=zone==n.zone and 0 or (p.region[1] and 1 or nil),zone==n.zone and 'HERE' or 'SAME CITY'
                end end
            elseif contains(T.by_id[r.unlock].zones,zone) then location='Outpost vendor | '..R.zone_names[zone] end
        end
        if all or scope then
            local status,note=M.service_status(c,state,r,counts,now)
            out[#out+1]={service=r,status=status,note=note,scope=scope or 3,label=label or 'ELSEWHERE',location=location}
        end
    end
    table.sort(out,function(a,b)if a.scope~=b.scope then return a.scope<b.scope end;return a.service.name<b.service.name end)
    return out
end
function M.ef_status(c,r,now)
    local live=T.live;local owner,origin=CQ.owner(c,r.region,now)
    local standing=live.nation~=nil and CQ.rank(c,live.nation,now) or nil
    local required=({[1]=6,[2]=5,[3]=4})[standing]
    local detail='Rank 3+; same-nation party in the guard\'s zone; every member meets Lv '..r.minimum..'. '
        ..(required and (required..' members required by current standing.') or 'Party size: 1st=6 / 2nd=5 / 3rd=4; standing unknown.')
    if live.nation==nil then return 'CHECK','Citizenship unknown. '..detail,required end
    if owner==live.nation then return 'LOCKED','Your nation owns this region; EF targets regions it does not control ('..origin..'). '..detail,required end
    if live.rank and live.rank<3 then return 'LOCKED','Your current nation rank is below 3. '..detail,required end
    if live.level and live.level<r.minimum then return 'LOCKED','Your current job is below the signup level. '..detail,required end
    if owner==nil then return 'CHECK','Open /rmap for current ownership. '..detail,required end
    if CQ.fresh(now) and CQ.alliance and CQ.alliance>0 and owner>=0 and owner<3 then
        local ownrank=CQ.rank(c,live.nation,now);local other=CQ.rank(c,owner,now)
        if ownrank and other and ownrank>1 and other>1 then return 'LOCKED','The owning nation is your active Conquest ally. '..detail,required end
    end
    if required and live.party_here and live.party_here<required then return 'GROUP','Only '..live.party_here..' active party members are observed in this zone. '..detail,required end
    return 'CHECK',detail..' Destination must have been visited. NPC verifies citizenship/rank/level for every member and active alliances.',required
end
return M
