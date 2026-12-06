-- Display-only references. Never mutates spellbook, pins, personal notes or XP.
local Data=require('blue_learning_sources_data')
local M={}
function M.camps(r)
    if type(r)~='table' or r.kind~='blue' then return {} end
    local source=Data.camps[r.spell_id];if type(source)~='table' then return {} end
    -- A verified provider list can share a spell; the preferred source stays first.
    -- Callers receive fresh display rows, never the shared reference tables.
    local out={}
    for _,c in ipairs(source.monster and {source} or source) do
        if type(c)=='table' and type(c.monster)=='string' and c.monster~=''
            and type(c.zone)=='string' and c.zone~=''
            and type(c.zone_id)=='number' and c.zone_id>0 and c.zone_id%1==0 then
            out[#out+1]={monster=c.monster,zone=c.zone,zone_id=c.zone_id,family=c.family,condition=type(c.condition)=='string' and c.condition or nil}
        end
    end
    return out
end
function M.camp(r)
    return M.camps(r)[1]
end
function M.groups(r)
    local camps=M.camps(r)
    local result={zones={},sources=0,preferred=camps[1]}
    local zones={}
    for _,camp in ipairs(camps) do
        local zone=zones[camp.zone_id]
        if not zone then
            zone={zone_id=camp.zone_id,zone=camp.zone,camps={},seen={}}
            zones[camp.zone_id]=zone;result.zones[#result.zones+1]=zone
        elseif camp.zone<zone.zone then zone.zone=camp.zone end
        local key=camp.monster..'\0'..(camp.condition or '')
        if not zone.seen[key] then
            zone.seen[key]=true;zone.camps[#zone.camps+1]=camp;result.sources=result.sources+1
        end
    end
    table.sort(result.zones,function(a,b)return a.zone==b.zone and a.zone_id<b.zone_id or a.zone<b.zone end)
    for _,zone in ipairs(result.zones) do
        table.sort(zone.camps,function(a,b)
            return a.monster==b.monster and (a.condition or '')<(b.condition or '') or a.monster<b.monster
        end)
        zone.seen=nil
    end
    return result
end
function M.summary(r)
    if type(r)~='table' or r.kind~='blue' then return type(r)=='table' and r.source or '' end
    local groups=M.groups(r);local c=groups.preferred
    if c then
        local label=c.monster..' | '..c.zone
        if c.condition and c.condition~='' then label=label..' ('..c.condition..')' end
        local areas=#groups.zones-1
        if areas>0 then return label..' | +'..areas..' other '..(areas==1 and 'area' or 'areas') end
        local others=groups.sources-1
        if others>0 then return label..' | +'..others..' other '..(others==1 and 'source' or 'sources')..' here' end
        return label
    end
    local families={}
    for _,name in ipairs(type(r.families)=='table' and r.families or {})do
        if type(name)=='string' and name~=''then families[#families+1]=name end
    end
    return (#families>0 and table.concat(families,', ') or 'Enemy family not mapped')..' | Location not yet mapped'
end
return M
