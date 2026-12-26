local M={rows=require('quest_npc_locations'),zones={}}
local zone_names=require('travel_routes_data').zone_names
local function normalize(s) return (s or ''):lower():gsub('_',' ') end
for _,row in ipairs(M.rows) do
    M.zones[row.zone]=M.zones[row.zone] or {};table.insert(M.zones[row.zone],row)
end
for _,rows in pairs(M.zones) do table.sort(rows,function(a,b)return #a.name>#b.name end) end
local function contains(text,name)
    local a,b=normalize(text):find(normalize(name),1,true)
    if a and not text:sub(a-1,a-1):match('[%w]') and not text:sub(b+1,b+1):match('[%w]') then return a,b end
end
function M.find(name,zone)
    for _,row in ipairs(M.zones[zone] or {}) do if contains(name or '',row.name) then return row end end
end
function M.describe(npc)
    local tav=npc.zone==26 and require('step_location_tavnazia').npcs[npc.name]
    if tav then return npc.name..' | Tavnazian Safehold ('..tav..')' end
    local row=M.find(npc.name,npc.zone)
    local zone=zone_names[npc.zone] or ('Zone '..tostring(npc.zone))
    if row then return row.name..' | '..zone..' ('..(row.grid or row.location)..')' end
    return (npc.name or 'NPC')..' | '..zone
end
function M.enrich(guides)
    for _,guide in pairs(guides) do for _,step in ipairs(guide.steps) do
        local original=step.where or ''
        if not original:match('[A-P]%-%d%d?') then
            local matches={}
            for _,row in ipairs(M.zones[step.zone_id] or {}) do
                if row.grid and contains(original,row.name) then matches[#matches+1]=row end
            end
            if #matches>0 then
                local text=original:gsub(' ?%(source x[^)]*%)',''):gsub(' | use the Red Sentinel Badge coordinates','')
                for _,row in ipairs(matches) do
                    local a,b=contains(text,row.name)
                    if a then text=text:sub(1,b)..' ('..row.grid..')'..text:sub(b+1) end
                end
                step.where=text;step.position_reference=original
            end
        end
    end end
end
return M
