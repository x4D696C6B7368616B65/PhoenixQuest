-- Review-only prediction. Not loaded by PhoenixQuest or by HeadsUp.
-- Input claims come from a future reviewed adapter: this module does not
-- infer facts from a pin, ask the game/server, or issue commands or events.
local M={max_age=3}
local function integer(v,lo,hi)
    return type(v)=='number' and v>=lo and v<=hi and v%1==0
end
local function str(v) return type(v)=='string' and #v>0 and #v<=160 end
local function hidden(reason) return {color='none',reason=reason} end
local function hint(winner,pin)
    local handoff=winner.handoff
    if not pin or type(handoff)~='table' or handoff.for_quest~=pin.quest or handoff.for_step~=pin.step then return end
    if handoff.kind=='scene' then
        return winner.name..' plays first. Talk again after the scene.'
    elseif handoff.kind=='accept' then
        return 'Accept '..winner.name..' before returning to your pinned step.'
    elseif handoff.kind=='finish' then
        return 'Finish '..winner.name..' before returning to your pinned step.'
    end
end
-- higher rank wins; rank is a reviewed effective priority (or an upper bound
-- for unknown branches), not the list index. Ties require observed cycle order
-- reduced by the adapter to an exact rank. Without that evidence, leave dark.
-- A proven non-quest scene can win too; omitting it would miscolor the NPC.
function M.resolve(plan,where,facts,pin,opts)
    if type(plan)~='table' or type(where)~='table' or type(facts)~='table'
        or plan.coverage~='reviewed' or where.visible~=true or where.ready~=true
        or not integer(where.zone,1,65535) or not integer(where.server_id,1,4294967295)
        or where.zone~=plan.zone or where.server_id~=plan.server_id
        or not str(where.owner) or not integer(where.epoch,1,2147483647)
        or where.owner~=facts.owner or where.epoch~=facts.epoch or where.zone~=facts.zone or where.server_id~=facts.server_id
        or type(where.now)~='number' or type(facts.at)~='number'
        or not (where.now>=facts.at and where.now-facts.at<=M.max_age)
        or type(plan.branches)~='table' or #plan.branches<1 or #plan.branches>40 or type(facts.branches)~='table' then
        return hidden('unverified_context')
    end
    -- Match by exact quest and step, not just NPC/display name. The caller
    -- supplies the current pin for this owner, never a stale saved pin.
    if type(pin)~='table' or pin.owner~=where.owner or pin.epoch~=where.epoch or not str(pin.quest) or not str(pin.step) then pin=nil end
    local count=0
    for key in pairs(plan.branches) do
        if not integer(key,1,#plan.branches) then return hidden('invalid_plan') end
        count=count+1
    end
    if count~=#plan.branches then return hidden('invalid_plan') end
    local winner,ties,unknown_max,blocked,seen=nil,0,-1,nil,{}
    for _,branch in ipairs(plan.branches) do
        if type(branch)~='table' or not str(branch.id) or seen[branch.id] or not str(branch.name)
            or not integer(branch.rank,0,100000)
            or (branch.kind~='step' and branch.kind~='start' and branch.kind~='other')
            or (branch.kind~='other' and not str(branch.quest))
            or (branch.kind=='step' and not str(branch.step)) then return hidden('invalid_plan') end
        seen[branch.id]=true
        local f=facts.branches[branch.id]
        local status=type(f)=='table' and f.status
        if status=='ready' then
            if not winner or branch.rank>winner.rank then winner=branch;ties=1
            elseif branch.rank==winner.rank then ties=ties+1 end
        elseif status=='blocked' and branch.kind=='start' and str(f.reason) then
            -- Gray identifies one known prerequisite, never a forecast that an
            -- unrelated scene will advance it. Pick the first reviewed blocker.
            if not blocked or branch.rank>blocked.rank or branch.rank==blocked.rank and branch.id<blocked.id then
                blocked={id=branch.id,rank=branch.rank,name=branch.name,quest=branch.quest,reason=f.reason}
            end
        elseif status~='absent' then
            unknown_max=math.max(unknown_max,branch.rank)
        end
    end
    if winner then
        if ties~=1 or unknown_max>=winner.rank then return hidden('unknown_order') end
        if winner.kind=='start' then
            local message=hint(winner,pin)
            return {color='gold',reason='confirmed_start',quest=winner.quest,interaction=winner.id,text=message}
        end
        if winner.kind=='step' and pin and pin.quest==winner.quest and pin.step==winner.step then
            return {color='blue',reason='confirmed_pinned_step',quest=winner.quest,step=winner.step,interaction=winner.id}
        end
        return hidden('different_interaction_wins')
    end
    if unknown_max>=0 then return hidden('unknown_order') end
    if blocked and type(opts)=='table' and opts.show_blocked==true then
        return {color='gray',reason='known_blocker',quest=blocked.quest,interaction=blocked.id,text=blocked.reason}
    end
    return hidden(blocked and 'blocked_hidden' or 'no_confirmed_interaction')
end
return M
