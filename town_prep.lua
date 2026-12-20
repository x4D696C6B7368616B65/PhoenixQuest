-- Read-only MogJournal town checklist. No party, chat, purchases, or commands.
local M={}
local signs=require('signet_messages')
-- Core nations, Jeuno and Whitegate. Whitegate is Warp-only; not a Signet zone.
local function town(zone)return type(zone)=='number'and(zone==50 or zone>=230 and zone<=241 or zone>=243 and zone<=246)end
local function enabled(p,key)return type(p[key])~='table' or p[key][1]~=false end
local function valid(p,owner)return type(p)=='table'and type(owner)=='string'and p.bound_config~=nil and p.owner==owner end
-- The nation of the character, not current Conquest standing, selects a guard.
-- Phoenix's FOREIGN guard handlers bind each of these NPCs to the visitor's nation.
local city={}
for zone=230,241 do city[zone]=math.floor((zone-230)/4) end
local consulate={
    [0]={[1]='Yevgeny, Northern San d’Oria (K-10)',[2]='Chapal-Afal, Northern San d’Oria (H-9)'},
    [1]={[0]='Glarociquet, Metalworks (H-9)',[2]='Lexun-Marixun, Metalworks (I-7)'},
    [2]={[0]='Panoquieur, Windurst Woods (G-10)',[1]='Sachetan, Port Windurst (E-5)'}
}
local function destination(player,zone)
    local host=city[zone]
    if host~=nil then
        local ok,nation=pcall(function()return player:GetNation()end)
        if not ok or (nation~=0 and nation~=1 and nation~=2)then return end
        if nation~=host then return consulate[host][nation]..' (your consulate)' end
    end
    if signs[zone]~=nil then return 'a Conquest guard' end
end
local function read_buffs(player)
    local ok,active=pcall(function()
        local buffs=player:GetBuffs()
        if not buffs then return end
        local first=buffs[0]==nil and 1 or 0
        local signet=false
        for index=first,first+31 do
            local id=buffs[index]
            if type(id)~='number' or id%1~=0 or id< -1 or id>65535 then return end
            -- Do not suggest replacing Sanction or Sigil.
            if id==256 or id==268 then return 'other' end
            if id==253 then signet=true end
        end
        return signet and 'signet' or 'missing'
    end)
    if ok then return active end
end
local function remaining_signet(player,now)
    -- Ashita supplies aligned StatusIcons and StatusTimers. Phoenix's 0x063
    -- StatusIcons packet publishes 60 ticks/second since its Vana'diel epoch,
    -- reduced modulo 2^32. No usable timer = no early reminder.
    local wrap,epoch=4294967296,1009810800
    if type(now)~='number' or now<epoch then return end
    local ok,seconds=pcall(function()
        local icons,timers=player:GetStatusIcons(),player:GetStatusTimers()
        if not icons or not timers then return end
        local first=icons[0]==nil and 1 or 0
        local tf=timers[0]==nil and 1 or 0
        local found
        for slot=0,31 do
            if icons[first+slot]==253 then
                if found then return end
                local value=timers[tf+slot]
                if type(value)~='number' or value%1~=0 or value< -2147483648 or value>=wrap then return end
                found=value%wrap
            end
        end
        if not found or found==0 or found==2147483647 or found==4294967295 then return end
        local ticks=(found-((now-epoch)*60)%wrap)%wrap
        if ticks>86400*60 then return end
        return math.ceil(ticks/60)
    end)
    if ok then return seconds end
end
local function signet_hint(player,zone,now)
    local where=destination(player,zone)
    if not where then return end
    local active=read_buffs(player)
    if active=='missing' then return 'Get Signet from '..where end
    if active~='signet' then return end
    local remaining=remaining_signet(player,now)
    if remaining and remaining<=90*60 then
        return ('Refresh Signet (%d min left): %s'):format(math.max(1,math.ceil(remaining/60)),where)
    end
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
        signet=enabled(p,'signet_prep') and signet_hint(player,ctx.zone,now),
        warp_known=enabled(p,'warp_prep'),spell=enabled(p,'warp_prep') and warp_spell(player),level=ctx.main_level}
    return false
end
function M.row(c,state,counts,now)
    local a,p=M.live,c.tracker
    if not a or type(p)~='table' or p.town_prep_dismissed or a.config~=c or not valid(state,a.owner)
        or state.bound_config~=c or now<a.at or now-a.at>3 then return end
    local todo={}
    if enabled(p,'signet_prep') and a.signet then todo[#todo+1]=a.signet end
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
