-- Nearby reminders are independent of pins and quest/checkpoint progress.
-- Dismissals survive reload within the current eligible visit; mutes persist.
local M={}
local function owner(c,state)
    local configured=c.mog_rank and c.mog_rank.owner
    local observed=state and state.owner
    if configured and observed and configured~=observed then return end
    local id=configured or observed
    if type(id)=='string' and id~='' then return id end
end
function M.ensure(c,state)
    local id=owner(c,state);if not id then return end
    if type(c.travel)~='table' then c.travel={} end;local p=c.travel
    if type(p.reminders)~='table' then p.reminders={} end
    local all=p.reminders
    if type(all.by_owner)~='table' then all.by_owner={} end
    if type(all.by_owner[id])~='table' then all.by_owner[id]={} end
    local r=all.by_owner[id]
    for _,key in ipairs({'muted','dismissed'})do if type(r[key])~='table' then r[key]={} end end
    -- The old Hide automatic reminder control was permanent. Preserve that
    -- choice as Mute for the character whose settings contain the legacy map.
    if not all.legacy_migrated then
        for key,value in pairs(type(p.dismissed)=='table' and p.dismissed or {})do if value==true then r.muted[key]=true end end
        all.legacy_migrated=true
    end
    return r
end
function M.status(c,state,key)
    local id=owner(c,state);if not id then return false,false end
    local p=type(c.travel)=='table' and c.travel or {}
    local all=type(p.reminders)=='table' and p.reminders or nil
    local r=all and type(all.by_owner)=='table' and all.by_owner[id]
    r=type(r)=='table' and r or nil
    local legacy=(not all or not all.legacy_migrated) and type(p.dismissed)=='table' and p.dismissed[key]==true
    return r and type(r.dismissed)=='table' and r.dismissed[key]~=nil or false,
        r and type(r.muted)=='table' and r.muted[key]==true or legacy or false
end
function M.observe(c,zone,state)
    if type(zone)~='number' then return false end -- zoning / unknown is not a new visit
    local r=M.ensure(c,state);if not r then return false end
    local changed=false
    for key,visit in pairs(r.dismissed)do
        if type(visit)~='table' or type(visit.zones)~='table' or not visit.zones[tostring(zone)] then
            r.dismissed[key]=nil;changed=true
        end
    end
    return changed
end
function M.sync(c,state,zone,eligible)
    if type(zone)~='number' then return end
    M.observe(c,zone,state)
    local r=M.ensure(c,state);if not r then return end
    for key in pairs(r.dismissed)do if not eligible[key] then r.dismissed[key]=nil end end
end
function M.dismiss(c,state,key,zones)
    local r=M.ensure(c,state)
    if not r or type(key)~='string' or type(zones)~='table' or not next(zones) then return false end
    if r.dismissed[key] then return false end
    r.dismissed[key]={zones=zones};return true
end
function M.restore(c,state,key)
    local r=M.ensure(c,state);if not r or not r.dismissed[key] then return false end
    r.dismissed[key]=nil;return true
end
function M.mute(c,state,key,on)
    local r=M.ensure(c,state);if not r or type(key)~='string' or type(on)~='boolean' then return false end
    if (r.muted[key]==true)==on then return false end
    r.muted[key]=on or nil
    if not on then r.dismissed[key]=nil end
    return true
end
function M.restore_all(c,state)
    local r=M.ensure(c,state);if not r then return false end
    if not next(r.dismissed) and not next(r.muted) then return false end
    r.dismissed={};r.muted={};return true
end
return M
