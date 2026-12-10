-- Read-only locator for the existing stable bird registry. Looking at a
-- bird is not a visit, a petting interaction or an XP event.
local M={}
local by_zone={}
for id,bird in pairs(require('chocobo_npcs')) do
    local list=by_zone[bird.zone]
    if not list then list={};by_zone[bird.zone]=list end
    list[#list+1]={id=id,index=id%4096,name=bird.name}
end
function M.has_zone(zone) return by_zone[zone]~=nil end
local function nearby(entity,list)
    local result={}
    for _,bird in ipairs(list) do
        local i=bird.index
        if entity:GetServerId(i)==bird.id and entity:GetSpawnFlags(i)==2 and entity:GetName(i)==bird.name then
            local squared=entity:GetDistance(i)
            -- A little leeway for the one-second refresh. The renderer still
            -- requires a visible model inside the actual 30-yalm cutoff.
            if type(squared)=='number' and squared>=0 and squared<=1444 then
                result[#result+1]={id=bird.id,distance=squared}
            end
        end
    end
    table.sort(result,function(a,b)
        if a.distance==b.distance then return a.id<b.id end
        return a.distance<b.distance
    end)
    return result
end
function M.append(ctx,entity,rows,add,max_rows)
    local list=by_zone[ctx.zone]
    if not list or not entity or #rows>=max_rows then return rows end
    local ok,birds=pcall(nearby,entity,list)
    if ok then
        for _,bird in ipairs(birds) do
            if #rows>=max_rows then break end
            add(bird.id,1)
        end
    end
    return rows
end
return M
