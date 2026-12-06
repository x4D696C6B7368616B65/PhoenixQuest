-- Display-only grouping of already-filtered progression rows.
-- Source references are not proof of access, safe levels, or learned status.
local Sources=require('blue_learning_sources')
local M={}
local function mapped(c)
    return type(c.zone_id)=='number' and c.zone_id>0 and c.zone_id%1==0
        and type(c.zone)=='string' and c.zone~=''
        and type(c.monster)=='string' and c.monster~=''
end
local function spell_order(a,b)
    return require('blue_spell_list').less(a.entry,b.entry)
end
function M.group(rows)
    local result={zones={},unmapped={},total=0,mapped=0}
    local zones,seen,unmapped={},{},{}
    for _,entry in ipairs(rows or {}) do
        local r=entry.item
        if r.kind=='blue' then
            local spell_key=r.spell_id or r.id
            if not seen[spell_key] then seen[spell_key]=true;result.total=result.total+1 end
            local has_source=false
            for _,camp in ipairs(Sources.camps(r)) do
                if mapped(camp) then
                    has_source=true
                    local zone=zones[camp.zone_id]
                    if not zone then
                        zone={zone_id=camp.zone_id,zone=camp.zone,spells={},by_id={}}
                        zones[camp.zone_id]=zone;result.zones[#result.zones+1]=zone
                    elseif camp.zone<zone.zone then zone.zone=camp.zone end
                    local spell=zone.by_id[spell_key]
                    if not spell then
                        spell={entry=entry,camps={},seen={}}
                        zone.by_id[spell_key]=spell;zone.spells[#zone.spells+1]=spell
                    end
                    local key=camp.monster..'\0'..(camp.condition or '')
                    if not spell.seen[key] then spell.seen[key]=true;spell.camps[#spell.camps+1]=camp end
                end
            end
            if has_source then
                if seen[spell_key]~=2 then seen[spell_key]=2;result.mapped=result.mapped+1 end
            elseif not unmapped[spell_key] then
                unmapped[spell_key]=true;result.unmapped[#result.unmapped+1]={entry=entry,camps={}}
            end
        end
    end
    table.sort(result.zones,function(a,b)return a.zone==b.zone and a.zone_id<b.zone_id or a.zone<b.zone end)
    for _,zone in ipairs(result.zones) do
        table.sort(zone.spells,spell_order)
        for _,spell in ipairs(zone.spells) do
            table.sort(spell.camps,function(a,b)
                return a.monster==b.monster and (a.condition or '')<(b.condition or '') or a.monster<b.monster
            end)
            spell.seen=nil
        end
        zone.count=#zone.spells;zone.by_id=nil
    end
    table.sort(result.unmapped,spell_order)
    return result
end
return M
