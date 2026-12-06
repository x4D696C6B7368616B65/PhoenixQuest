-- Item capability, not an existing signature or a promise of synthesis success.
-- Bundled evidence is immutable; replace the data table to invalidate browsers.
local M={data=require('signable_items')}
M.help='Signable items can carry the crafter\'s name when made with a matching signature crystal, not an ordinary crystal. Eligibility follows PhoenixXI item flags; this does not guarantee recipe availability, success or an HQ output.'
local crystals={[4096]='Inferno Crystal',[4097]='Glacier Crystal',[4098]='Cyclone Crystal',[4099]='Terra Crystal',[4100]='Plasma Crystal',[4101]='Torrent Crystal',[4102]='Aurora Crystal',[4103]='Twilight Crystal'}
function M.crystal(def)
    return type(def)=='table' and crystals[def.crystal] or nil
end
function M.status(id)
    if type(id)~='number' or id<=0 or id%1~=0 then return nil end
    local value=M.data[id]
    if type(value)=='boolean' then return value end
    return nil -- Absent or malformed evidence is unknown, never a positive match.
end
function M.label(id)
    local status=M.status(id)
    if status==true then return 'Signable' end
    if status==false then return 'Not signable' end
    return 'Signature unknown'
end
local function positive(value)
    return type(value)=='number' and value>0 and value%1==0
end
function M.output(def,tier)
    if type(def)~='table' or def.kind~='craft' then return nil end
    if tier==0 then
        if positive(def.yield_count) then return M.status(def.result_id) end
    else
        local output=type(def.hq_outputs)=='table' and def.hq_outputs[tier]
        if type(output)=='table' and positive(output.count) then return M.status(output.id) end
    end
    return nil
end
function M.matches(def)
    for tier=0,3 do if M.output(def,tier)==true then return true end end
    return false
end
function M.summary(def)
    local ranks={}
    for tier=0,3 do if M.output(def,tier)==true then ranks[#ranks+1]=tier==0 and 'NQ' or ('HQ'..tier) end end
    return #ranks>0 and ('Signable: '..table.concat(ranks,'/')) or 'No known signable output'
end
return M
