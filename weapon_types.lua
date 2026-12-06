-- One category map shared by gear goals, item lookup and their filters.
local D=require('weapon_types_data')
local M={categories=D.categories}
M.options='All weapon types\0'..table.concat(D.categories,'\0')..'\0\0'
function M.get(id)
    local index=D.items[tonumber(id)]
    return index and D.categories[index] or nil
end
function M.apply(r)
    local index=D.items[tonumber(r.item_id or r.id)]
    r.weapon_type=index and D.categories[index] or nil
    -- Main/sub equip mask 3 is also a weapon, not an accessory.
    if index and index<=12 then r.slot='Weapon' end
    return r
end
function M.label(r)
    local category=r.weapon_type or M.get(r.item_id or r.id)
    local slot=r.slot or 'Gear'
    return category and (category..' | '..slot) or slot
end
function M.matches(r,index)
    return not index or index==0 or (D.categories[index]~=nil and (r.weapon_type or M.get(r.item_id or r.id))==D.categories[index])
end
return M
