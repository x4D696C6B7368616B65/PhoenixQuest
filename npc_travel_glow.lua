-- Preview-only service eligibility. Does not look up live NPCs, scan, or warp.
-- Facts which the game has not confirmed are nil, not false.
local M={}
-- Pinned Phoenix beta 72d0ff1: the four NPC onTrigger/onEventFinish
-- handlers and each district's NPC definitions. No Windurst allegiance,
-- Wildcat, fee, or conquest gate on these local district rides.
local city={
    [17764542]={zone=241,name='Pattsu-Yabittsu',from='Windurst Woods',destination='Windurst Waters'},
    [17752222]={zone=238,name='Tonana',from='Windurst Waters',destination='Windurst Woods'},
    [17756262]={zone=239,name='Komulili',from='Windurst Walls',destination='Port Windurst'},
    [17760402]={zone=240,name='Machu-Kuchu',from='Port Windurst',destination='Windurst Walls'},
}
function M.district_npc(zone)
    for id,hop in pairs(city) do if hop.zone==zone then return id end end
end
local function amount(n)
    return type(n)=='number' and n>=0 and n<=9007199254740991 and n%1==0
end
local function result(status,why)
    return {color=status=='ready' and 'teal' or 'none',reason=status,text=why}
end
local function need(value,blocked,unknown)
    if value==true then return end
    if value==false then return result('blocked',blocked) end
    return result('unknown',unknown)
end
local function fare(gil,cost,reason)
    if not amount(cost) or not amount(gil) then return result('unknown','Current fare or gil is not confirmed.') end
    if gil<cost then return result('blocked','Not enough gil for the confirmed fare.') end
    return result('ready',reason)
end
function M.resolve(route,f)
    if type(f)~='table' or f.fresh~=true or f.exact_npc~=true then
        return result('unknown','No fresh evidence for this travel NPC.')
    end
    if route=='windurst_district' then
        local hop=city[f.server_id]
        if not hop or f.zone~=hop.zone then return result('unknown','This is not a verified district warp NPC.') end
        return result('ready','Talk to '..hop.name..' for a free warp from '..hop.from..' to '..hop.destination..'.')
    end
    if route=='outpost_out' or route=='outpost_home' then
        local x=need(f.service_enabled,'Outpost warp service is unavailable.','Outpost service status is not confirmed.') or
            need(f.registered,'This outpost is not registered for your nation.','Outpost registration is not confirmed.')
        if x then return x end
        if route=='outpost_out' then
            x=need(f.level_ok,'Main-job level is too low for this outpost.','Outpost level requirement is not confirmed.')
            if x then return x end
            -- Region ownership sets the price, not eligibility on this leg.
            -- Use a confirmed gil quote and do not infer a quote from the flag.
            return fare(f.gil,f.quoted_gil,'Warp to your registered outpost.')
        end
        -- The script passes control/alliance to the client menu but doesn't
        -- repeat those checks in the final handler. Confirm this exact
        -- vendor's return option; do not infer it from the conquest map.
        x=need(f.return_offered,'This vendor is not offering a return warp.','Return option at this vendor is not confirmed.')
        if x then return x end
        return fare(f.gil,f.quoted_gil,'Warp back to your nation.')
    elseif route=='wildcat' then
        local x=need(f.city_quest_done,'Finish this city’s Lure of the Wildcat.','This city’s Wildcat completion is not confirmed.') or
            need(f.past_immortal_sentries,'Advance past Immortal Sentries.','Aht Urhgan mission progress is not confirmed.')
        if x then return x end
        return fare(f.gil,300,'Trade 300 gil for Whitegate.')
    elseif route=='shihu' then
        return need(f.astral_held,'Al Zahbi does not hold the Astral Candescence.','Current Astral Candescence status is unknown.') or
            result('ready','Free warp to a random Jeuno-area destination.')
    elseif route=='kaduru' then
        local x=need(f.service_offered,'Kaduru’s service is unavailable right now.','Kaduru’s current service or lockout is not confirmed.') or
            need(f.inventory_silver,'You need one Imperial Silver Piece in main Inventory.','Main Inventory silver-piece count is unknown.')
        if x then return x end
        local dest=f.nation_option==true and 'Jeuno or your home nation.' or
            f.nation_option==false and 'Jeuno.' or 'Check the destination choices.'
        return result('ready','Trade one Imperial Silver Piece. '..dest)
    end
    return result('unknown','No checked rules for this service.')
end
return M
