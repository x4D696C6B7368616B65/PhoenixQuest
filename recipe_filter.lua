-- Live character skill snapshots are runtime only; manual overrides persist separately.
local M={crafts={'Cooking','Woodworking','Smithing','Goldsmithing','Clothcraft','Leathercraft','Bonecraft','Alchemy'}}
local indices={Woodworking=1,Smithing=2,Goldsmithing=3,Clothcraft=4,Leathercraft=5,Bonecraft=6,Alchemy=7,Cooking=8}
M.live={}
M.abilities={}
local required_keys={}
for _,def in pairs(require('recipes')) do if def.key_item and def.key_item>0 then required_keys[def.key_item]=true end end
function M.reset() M.live={};M.abilities={} end
function M.refresh(core)
    local next_levels={}
    local next_abilities={}
    local ok,player=pcall(function()
        local p=core:GetMemoryManager():GetPlayer()
        if p:GetMainJobLevel()<=0 or p:GetIsZoning()~=0 then return nil end
        return p
    end)
    if ok and player then
        for craft,index in pairs(indices) do
            local valid,value=pcall(function() return player:GetCraftSkill(index):GetSkill() end)
            -- SDK GetSkill decodes whole skill levels, not tenths.
            if valid and type(value)=='number' and value>=0 and value<=110 and value%1==0 then next_levels[craft]=value end
        end
    end
    if ok and player then
        for id in pairs(required_keys) do
            local valid,value=pcall(function() return player:HasKeyItem(id) end)
            if valid and type(value)=='boolean' then next_abilities[id]=value end
        end
    end
    M.abilities=next_abilities
    M.live=next_levels
end
local function effective_from(config,craft,live)
    if config.craft_override[craft] and config.craft_override[craft][1] then
        local value=config.craft_levels[craft][1]
        return value>=0 and value or nil,'Manual'
    end
    return live[craft],'Character'
end
function M.effective(config,craft)
    M.ensure(config)
    return effective_from(config,craft,M.live)
end
function M.ensure(config)
    config.ui=config.ui or {}
    if type(config.ui.signable_only)~='table' or type(config.ui.signable_only[1])~='boolean' then config.ui.signable_only={false} end
    if type(config.ui.skillup_subcrafts)~='table' or type(config.ui.skillup_subcrafts[1])~='boolean' then config.ui.skillup_subcrafts={false} end
    local filter=config.ui.hq_output_filter
    local mode=type(filter)=='table' and filter[1]
    if type(mode)~='number' or mode%1~=0 or mode<0 or mode>4 then config.ui.hq_output_filter={0} end
    config.craft_levels=config.craft_levels or {}
    config.craft_enabled=config.craft_enabled or {}
    config.craft_enabled_mode=config.craft_enabled_mode or {}
    config.craft_support=config.craft_support or {}
    config.craft_hq_bonus=config.craft_hq_bonus or {}
    config.craft_override=config.craft_override or {}
    for _,craft in ipairs(M.crafts) do
        if config.craft_enabled[craft]==nil then config.craft_enabled[craft]={false} end
        if config.craft_enabled_mode[craft]==nil then config.craft_enabled_mode[craft]={0} end
        if config.craft_hq_bonus[craft]==nil then config.craft_hq_bonus[craft]={0} end
        if config.craft_levels[craft]==nil then config.craft_levels[craft]={craft=='Cooking' and 54 or -1} end
        if config.craft_override[craft]==nil then config.craft_override[craft]={false} end
        if config.craft_support[craft]==nil then config.craft_support[craft]={false} end
        local mode=config.craft_enabled_mode[craft][1] -- 0 Auto, 1 On, 2 Off
        local level=M.live[craft]
        config.craft_enabled[craft][1]=mode==1 or (mode==0 and level~=nil and level>0)
    end
end
function M.ability(def)
    if not def.key_item or def.key_item==0 then return true end
    return M.abilities[def.key_item]
end
function M.material_visible(progress,mode)
    if mode==1 then return progress.main_ready end
    if mode==3 then return progress.ready and not progress.main_ready end
    if mode==2 then return #progress.missing==1 end
    return true
end
local function eligible_from(def,config,effective)
    if def.kind~='craft' then return true end
    for craft,cap in pairs(def.skills) do
        local skill=effective(config,craft)
        if skill==nil then return false end
        -- Advanced support applies to the recipe's primary craft only.
        local gap=(craft==def.craft and config.craft_support[craft][1]) and 8 or 5
        if cap>skill+gap then return false end
    end
    return true
end
function M.eligible(def,config)
    if def.kind~='craft' then return true end
    M.ensure(config)
    return eligible_from(def,config,M.effective)
end
local function copy_option(option)
    -- Copy supported setting arrays, but leave malformed scalars to fail only
    -- if that craft is actually required, as the ordinary predicate does.
    if type(option)=='table' then return {option[1]} end
    return option
end
local function prepared_effective(snapshot,craft)
    return effective_from(snapshot,craft,snapshot.live)
end
function M.prepare_eligibility(config)
    M.ensure(config)
    -- This snapshot belongs to one synchronous evaluation, never a frame cache.
    local snapshot={craft_override={},craft_levels={},craft_support={},live={}}
    for _,craft in ipairs(M.crafts) do
        snapshot.craft_override[craft]=copy_option(config.craft_override[craft])
        snapshot.craft_levels[craft]=copy_option(config.craft_levels[craft])
        snapshot.craft_support[craft]=copy_option(config.craft_support[craft])
        snapshot.live[craft]=M.live[craft]
    end
    return function(def) return eligible_from(def,snapshot,prepared_effective) end
end
-- Skill-up indicator follows the selected +5/+8 recipe range, not HQ bonuses.
-- Craft dropdowns retain their primary-recipe scope. By default only that
-- primary craft can qualify; subcraft gains require an explicit saved opt-in.
-- All required crafts must still have known levels and be in range.
function M.skillup(def,config)
    M.ensure(config)
    local targets,names,unknown,out={}, {},false,false
    local include_subcrafts=config.ui.skillup_subcrafts[1]
    for _,craft in ipairs(M.crafts) do
        local cap=def.skills and def.skills[craft]
        if cap then
            local skill=M.effective(config,craft)
            local limit=(craft==def.craft and config.craft_support[craft][1]) and 8 or 5
            if skill==nil then unknown=true
            else
                local gap=cap-skill
                if gap>limit then out=true end
                if gap>0 and (craft==def.craft or include_subcrafts) then
                    targets[#targets+1]=string.format('%s +%d%s',craft,gap,craft~=def.craft and ' (subcraft)' or '')
                    names[#names+1]=craft..' '..tostring(cap)
                end
            end
        end
    end
    if unknown then return 'SKILL ?','Awaiting craft levels',false end
    if out then return 'RANGE !','Outside selected +5/+8 range',false end
    if #targets==0 then
        return include_subcrafts and 'CAPPED' or (tostring(def.craft)..' capped'),include_subcrafts and 'At or above every recipe cap' or (tostring(def.craft)..' at or above cap; subcraft skill-ups excluded'),false
    end
    return 'SKILL+ '..table.concat(names,', '),table.concat(targets,' | '),true
end
-- Sort on the eligible gain craft, never an unrelated primary requirement.
function M.skillup_rank(def,config)
    local _,_,eligible=M.skillup(def,config)
    if not eligible then return nil end
    local primary=def.craft;local cap=def.skills and def.skills[primary]
    local level=primary and M.effective(config,primary)
    if cap and level and cap>level then return cap,primary end
    local best,name
    for _,craft in ipairs(M.crafts) do
        local target=def.skills and def.skills[craft];local skill=M.effective(config,craft)
        if target and skill and target>skill and (not best or target>best or target==best and craft<name) then best,name=target,craft end
    end
    return best,name
end
function M.visible(def,config,craft,ready,ready_only)
    if def.kind~='craft' then return true end
    M.ensure(config)
    if not config.ui.show_crafts[1] or not config.craft_enabled[def.craft][1] or not M.eligible(def,config) then return false end
    if ready_only and not ready then return false end
    if craft=='Fishing bait' then return def.fishing end
    return craft=='All crafts' or def.craft==craft
end
-- Phoenix published era: Veteran rank caps base skill at 100. Each guild
-- has a +1 apron and an additional +1 tool/gloves/headpiece. One advanced
-- guild support (+3) and one matching Moghancement (+1) can be active.
-- Hocho is a +3 main-hand latent (Rare; NIN 57), not a dual-wield bonus.
-- Guild furniture and its signboard map to the same effect; they do not stack.
-- Sources: Phoenix beta synthutils.cpp, guild_master_rank_cap.lua,
-- guild_points.lua, image_support.lua, item_mods.sql, item_latents.sql and
-- item_furnishing.sql. Do not include post-era torques, shields or stalls.
local base_ceiling=100
local thresholds={11,31,51}
local gear_slot={
    Cooking='head',Woodworking='hands',Smithing='hands',Goldsmithing='head',
    Clothcraft='head',Leathercraft='hands',Bonecraft='head',Alchemy='main',
}
local function max_bonus(craft) return craft=='Cooking' and 9 or 6 end
local function max_effective(craft) return base_ceiling+max_bonus(craft) end

-- Check shared slots only when targets actually need bonuses. For multicraft
-- recipes base 100 is an optimistic ceiling per craft, not a specialization
-- plan: the live shared skill allocation can make fewer tiers attainable.
local function fits_together(rows)
    local needs={}
    for _,r in ipairs(rows)do
        if r.unreachable then return false end
        if r.target>base_ceiling then needs[r.craft]=r.target-base_ceiling end
    end
    local slots={'body','head','hands','main','mog','support'}
    local function assign(index)
        if index>#slots then return next(needs)==nil end
        local slot=slots[index]
        for _,r in ipairs(rows)do
            local craft=r.craft
            local want=needs[craft]
            if want then
                local amount=slot=='support' and 3 or ((slot=='body' or slot=='mog' or slot==gear_slot[craft]) and 1 or (slot=='main' and craft=='Cooking' and 3 or 0))
                if amount>0 then
                    needs[craft]=want>amount and want-amount or nil
                    local ok=assign(index+1)
                    needs[craft]=want
                    if ok then return true end
                end
            end
        end
        return assign(index+1)
    end
    return assign(1)
end

function M.hq_targets(def,config)
    M.ensure(config)
    local tiers={}
    for tier,threshold in ipairs(thresholds) do
        local rows={}
        for _,craft in ipairs(M.crafts) do
            local cap=def.skills and def.skills[craft]
            if cap then
                local level=M.effective(config,craft)
                local bonus=config.craft_hq_bonus[craft][1]
                local target=cap+threshold
                local needed=math.max(0,target-bonus)
                local ceiling=max_effective(craft)
                local invalid=bonus>max_bonus(craft) or level and level>base_ceiling
                rows[#rows+1]={craft=craft,cap=cap,target=target,base_target=needed,
                    level=level,bonus=bonus,ceiling=ceiling,unreachable=target>ceiling,
                    remaining=not invalid and level and math.max(0,needed-level) or nil}
            end
        end
        tiers[#tiers+1]={tier=tier,threshold=threshold,rows=rows,within_ceiling=fits_together(rows)}
    end
    return tiers
end
-- Reference HQ brackets: the lowest margin across every required craft limits HQ.
-- Bonuses are explicit; the eligibility support toggle is not a detected buff.
function M.hq(def,config)
    M.ensure(config)
    local result={requirements={},gap=math.huge}
    for _,craft in ipairs(M.crafts) do
        local cap=def.skills and def.skills[craft]
        if cap then
            local level,source=M.effective(config,craft)
            local bonus=config.craft_hq_bonus[craft][1]
            local effective=level and level+bonus or nil
            local gap=effective and effective-cap or nil
            if bonus>max_bonus(craft) or level and level>base_ceiling then result.invalid_setup=true end
            result.requirements[#result.requirements+1]={craft=craft,cap=cap,level=level,bonus=bonus,effective=effective,gap=gap,source=source}
            if gap==nil then result.unknown=true
            elseif gap<result.gap then result.gap=gap;result.limiting=craft end
        end
    end
    if result.invalid_setup then result.summary='HQ estimate unavailable | setup exceeds Phoenix reference limits';return result end
    if result.unknown or #result.requirements==0 then result.summary='HQ unknown - awaiting craft levels';return result end
    if result.gap<0 then result.summary='Below cap | HQ chance not estimated';return result end
    result.tier=result.gap>=51 and 3 or result.gap>=31 and 2 or result.gap>=11 and 1 or 0
    local rates={'1.56 percent','6.25 percent','25 percent','50 percent'}
    result.summary=string.format('HQ T%d | %s base HQ on success',result.tier,rates[result.tier+1])
    if result.tier<3 then
        local threshold=thresholds[result.tier+1]
        local targets={}
        for _,row in ipairs(result.requirements) do
            if row.gap<threshold then
                local target=row.cap+threshold
                local ceiling=max_effective(row.craft)
                targets[#targets+1]=target>ceiling and string.format('%s unreachable (needs %d; max %d)',row.craft,target,ceiling)
                    or string.format('%s %d effective (%d short)',row.craft,target,threshold-row.gap)
            end
        end
        result.next='Next T'..(result.tier+1)..': '..table.concat(targets,', ')
    else result.next='Highest reference HQ chance tier' end
    return result
end
-- Actual outputs, not the distinct skill brackets for HQ chance.
local function improved(def,rank)
    local out=def.hq_outputs and def.hq_outputs[rank]
    if not out or type(out.id)~='number' or out.id<=0 or type(out.count)~='number' or out.count<=0 then return nil end
    if out.id~=def.result_id or out.count>def.yield_count then return out end
end
local function max_output(hq)
    local tier=hq and hq.tier
    return tier and math.min(3,tier+1) or 0
end
function M.hq_output_matches(def,config,mode)
    if mode==0 then return true end
    if def.kind~='craft' or not def.hq_outputs or M.ability(def)==false then return false end
    local rank=mode-1
    if rank>0 then return improved(def,rank)~=nil and max_output(M.hq(def,config))>=rank end
    for n=1,max_output(M.hq(def,config)) do if improved(def,n) then return true end end
    return false
end
function M.hq_output_rows(def,config,hq)
    local rows={}
    if not def.hq_outputs or M.ability(def)==false then return rows end
    for rank=1,max_output(hq or M.hq(def,config)) do
        local out=improved(def,rank)
        if out then rows[#rows+1]={rank=rank,id=out.id,count=out.count,name=out.name} end
    end
    return rows
end
return M
