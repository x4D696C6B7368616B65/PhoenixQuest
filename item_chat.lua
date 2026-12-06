-- Chat has its own inventory baseline; journal/filter changes are not pickups.
local Items=require('item_catalog')
local M={warmup=10,cooldown=30,max_lines=3,max_length=140}
function M.new() return {} end
function M.reset(t)
    t.previous=nil;t.available=nil;t.started=nil;t.last_notice=nil
end
local function snapshot(counts)
    local out={}
    for id,n in pairs(counts) do if type(id)=='number' and type(n)=='number' then out[id]=n end end
    return out
end
local function availability(counts)
    local out={}
    for _,bag in ipairs(counts._unavailable or {}) do out[#out+1]=bag end
    table.sort(out);return table.concat(out,',')
end
local function short(s,n)
    s=tostring(s or ''):gsub('[%c]',' ')
    return #s>n and (s:sub(1,n-3)..'...') or s
end
function M.lines(t,alerts,counts,ready,enabled,now,definitions)
    if not ready then M.reset(t);return {} end
    if not counts then return {} end
    local previous=t.previous
    local available=availability(counts)
    t.previous=snapshot(counts)
    if not previous or t.available~=available or not t.started or now<t.started then
        t.available=available;t.started=now;return {}
    end
    if now-t.started<M.warmup or not enabled or (t.last_notice and now-t.last_notice<M.cooldown) then return {} end
    local function gained(id) return (counts[id] or 0)>(previous[id] or 0) end
    local groups={}
    for _,a in ipairs(alerts or {}) do
        local def=definitions[a.key]
        local changed=a.item.id and gained(a.item.id)
        if a.aggregate and def then
            for id in pairs(def.items) do if gained(tonumber(id)) then changed=true;break end end
        end
        if def and changed then
            local g=groups[a.key] or {key=a.key,name=a.quest,def=def,items={}}
            if a.item.id then
                local item=Items.get(a.item.id)
                g.items[a.item.id]=(item and item.name or a.item.name)..' x'..a.item.have
            end
            if a.kind=='craft' then g.batches=a.item.have end
            if a.aggregate and def.set_label then g.set_ready=true end
            groups[a.key]=g
        end
    end
    local rows={};for _,g in pairs(groups) do rows[#rows+1]=g end
    table.sort(rows,function(a,b)return a.name==b.name and a.key<b.key or a.name<b.name end)
    local lines={}
    local limit=#rows>M.max_lines and M.max_lines-1 or M.max_lines
    for i=1,math.min(#rows,limit) do
        local g=rows[i];local detail,prefix
        if g.batches then prefix='Recipe: ';detail=g.batches..' synth(s) owned'
        elseif g.set_ready then prefix='Item use: ';detail='5/5 parts owned'
        else
            prefix=g.def.relationship_only and 'Possible use: ' or 'Item use: '
            local names={};for _,name in pairs(g.items) do names[#names+1]=name end;table.sort(names)
            detail=table.concat(names,', ',1,math.min(2,#names))
            if #names>2 then detail=detail..' +'..(#names-2)..' items' end
        end
        lines[#lines+1]=short(prefix..g.name..' | '..detail,M.max_length)
    end
    if #rows>M.max_lines then lines[#lines+1]='+'..(#rows-limit)..' more item uses | /pq items' end
    if #lines>0 then t.last_notice=now end
    return lines
end
return M
