-- Read-only MogJournal town checklist. No party, chat, purchases, or commands.
local M={}
local signs=require('signet_messages')
-- Core nations, Jeuno and Whitegate. Whitegate is Warp-only; not a Signet zone.
local function town(zone)return type(zone)=='number'and(zone==50 or zone>=230 and zone<=241 or zone>=243 and zone<=246)end
local function enabled(p,key)return type(p[key])~='table' or p[key][1]~=false end
local function valid(p,owner)return type(p)=='table'and type(owner)=='string'and p.bound_config~=nil and p.owner==owner end
local function read_buffs(player)
    local ok,active=pcall(function()
        local buffs=player:GetBuffs()
        if not buffs then return end
        local first=buffs[0]==nil and 1 or 0
        local protection=false
        for index=first,first+31 do
            local id=buffs[index]
            if type(id)~='number' or id%1~=0 or id< -1 or id>65535 then return end
            -- Ashita's buff IDs: Signet, Sanction and Sigil. Do not suggest
            -- replacing an active regional allegiance buff.
            if id==253 or id==256 or id==268 then protection=true end
        end
        return protection
    end)
    if ok then return active end
end
local function warp_spell(player)
    local ok,known=pcall(function()
        local main,level,sub,sublevel=player:GetMainJob(),player:GetMainJobLevel(),player:GetSubJob(),player:GetSubJobLevel()
        if not ((main==4 and type(level)=='number' and level>=17) or (sub==4 and type(sublevel)=='number' and sublevel>=17))then return false end
        -- Phoenix spell_list: 261, Warp, BLM 17.
        return player:HasSpellData()==true and player:HasSpell(261)==true
    end)
    return ok and known==true
end
function M.reset()M.live=nil end
function M.refresh(c,state,core,ctx,now)
    local p=type(c.tracker)=='table' and c.tracker or nil
    if not (ctx and valid(state,ctx.owner) and state.bound_config==c and type(ctx.zone)=='number')then M.reset();return false end
    if not town(ctx.zone) then
        M.reset()
        if p and p.town_prep_dismissed==true then p.town_prep_dismissed=nil;return true end
        return false
    end
    if not p or p.town_prep_dismissed==true or not(enabled(p,'signet_prep') or enabled(p,'warp_prep'))then M.reset();return false end
    local ok,player=pcall(function()return core:GetMemoryManager():GetPlayer()end)
    if not ok or not player then M.reset();return false end
    M.live={config=c,owner=ctx.owner,zone=ctx.zone,at=now,
        signet=enabled(p,'signet_prep') and signs[ctx.zone]~=nil and read_buffs(player)==false,
        warp_known=enabled(p,'warp_prep'),spell=enabled(p,'warp_prep') and warp_spell(player),level=ctx.main_level}
    return false
end
function M.row(c,state,counts,now)
    local a,p=M.live,c.tracker
    if not a or type(p)~='table' or p.town_prep_dismissed or a.config~=c or not valid(state,a.owner)
        or state.bound_config~=c or now<a.at or now-a.at>3 then return end
    local todo={}
    if enabled(p,'signet_prep') and a.signet then todo[#todo+1]='Get Signet from a Conquest guard' end
    local main=counts and counts._main
    if enabled(p,'warp_prep') and a.warp_known and type(main)=='table' and not a.spell and (main[4181] or 0)==0 then
        if (counts[4181] or 0)>0 then
            todo[#todo+1]='Move your Instant Warp scroll to Inventory'
        elseif (main[17040] or 0)>0 and (a.level or 0)>=36 then
            todo[#todo+1]='Check your Warp Cudgel charges before heading out'
        else
            todo[#todo+1]='Grab a Scroll of Instant Warp if you need a way back'
        end
    end
    if #todo==0 then return end
    return {id='town_prep',key='town_prep',kind='town_prep',title='Before you head out',
        objective=table.concat(todo,'\n'),automatic=true,auto_order=-101}
end
function M.dismiss(c,state,counts,now)
    if not M.row(c,state,counts,now) then return false end
    c.tracker.town_prep_dismissed=true
    return true
end
return M
