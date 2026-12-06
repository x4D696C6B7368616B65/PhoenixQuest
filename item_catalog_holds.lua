-- Narrow, reversible discovery holds for reviewed unidentified ITEM identities.
-- These are pending confirmation, not assertions that the items are unavailable.
-- Release an ID only after actual acquisition AND working appraisal/helper support
-- have been verified. Name/enum recognition or an empty mapping is insufficient.
-- Canonical records, direct identity lookup, inventory and quest Uses stay intact.
local M={revision=1}
local held={
    [2190]=true, -- ??? Sword
    [2191]=true, -- ??? Dagger
    [2192]=true, -- ??? Polearm
    [2193]=true, -- ??? Axe
    [2194]=true, -- ??? Bow
    [2195]=true, -- ??? Gloves
    [2196]=true, -- ??? Footwear
    [2276]=true, -- ??? Headpiece
    [2277]=true, -- ??? Earring
    [2278]=true, -- ??? Ring
    [2279]=true, -- ??? Cape
    [2280]=true, -- ??? Sash
    [2281]=true, -- ??? Shield
    [2282]=true, -- ??? Necklace
    [2283]=true, -- ??? Ingot
    [2284]=true, -- ??? Potion
    [2285]=true, -- ??? Cloth
    [2286]=true, -- ??? Box
    [6617]=true, -- ??? Earring War
    [6618]=true, -- ??? Ear. War +1
    [6619]=true, -- ??? Ear. War +2
    [6620]=true, -- ??? Earring Mnk
    [6621]=true, -- ??? Ear. Mnk +1
    [6622]=true, -- ??? Ear. Mnk +2
    [6623]=true, -- ??? Earring Whm
    [6624]=true, -- ??? Ear. Whm +1
    [6625]=true, -- ??? Ear. Whm +2
    [6626]=true, -- ??? Earring Blm
    [6627]=true, -- ??? Ear. Blm +1
    [6628]=true, -- ??? Ear. Blm +2
    [6629]=true, -- ??? Earring Rdm
    [6630]=true, -- ??? Ear. Rdm +1
    [6631]=true, -- ??? Ear. Rdm +2
    [6632]=true, -- ??? Earring Thf
    [6633]=true, -- ??? Ear. Thf +1
    [6634]=true, -- ??? Ear. Thf +2
    [6635]=true, -- ??? Earring Pld
    [6636]=true, -- ??? Ear. Pld +1
    [6637]=true, -- ??? Ear. Pld +2
    [6638]=true, -- ??? Earring Drk
    [6639]=true, -- ??? Ear. Drk +1
    [6640]=true, -- ??? Ear. Drk +2
    [6641]=true, -- ??? Earring Bst
    [6642]=true, -- ??? Ear. Bst +1
    [6643]=true, -- ??? Ear. Bst +2
    [6644]=true, -- ??? Earring Brd
    [6645]=true, -- ??? Ear. Brd +1
    [6646]=true, -- ??? Ear. Brd +2
    [6647]=true, -- ??? Earring Rng
    [6648]=true, -- ??? Ear. Rng +1
    [6649]=true, -- ??? Ear. Rng +2
    [6650]=true, -- ??? Earring Sam
    [6651]=true, -- ??? Ear. Sam +1
    [6652]=true, -- ??? Ear. Sam +2
    [6653]=true, -- ??? Earring Nin
    [6654]=true, -- ??? Ear. Nin +1
    [6655]=true, -- ??? Ear. Nin +2
    [6656]=true, -- ??? Earring Drg
    [6657]=true, -- ??? Ear. Drg +1
    [6658]=true, -- ??? Ear. Drg +2
    [6659]=true, -- ??? Earring Smn
    [6660]=true, -- ??? Ear. Smn +1
    [6661]=true, -- ??? Ear. Smn +2
    [6662]=true, -- ??? Earring Blu
    [6663]=true, -- ??? Ear. Blu +1
    [6664]=true, -- ??? Ear. Blu +2
    [6665]=true, -- ??? Earring Cor
    [6666]=true, -- ??? Ear. Cor +1
    [6667]=true, -- ??? Ear. Cor +2
    [6668]=true, -- ??? Earring Pup
    [6669]=true, -- ??? Ear. Pup +1
    [6670]=true, -- ??? Ear. Pup +2
    [6671]=true, -- ??? Earring Dnc
    [6672]=true, -- ??? Ear. Dnc +1
    [6673]=true, -- ??? Ear. Dnc +2
    [6674]=true, -- ??? Earring Sch
    [6675]=true, -- ??? Ear. Sch +1
    [6676]=true, -- ??? Ear. Sch +2
    [6677]=true, -- ??? Earring Geo
    [6678]=true, -- ??? Ear. Geo +1
    [6679]=true, -- ??? Ear. Geo +2
    [6680]=true, -- ??? Earring Run
    [6681]=true, -- ??? Ear. Run +1
    [6682]=true, -- ??? Ear. Run +2
    [9011]=true, -- ??? Sword +1
    [9012]=true, -- ??? Dagger +1
    [9013]=true, -- ??? Pole +1
    [9014]=true, -- ??? Axe +1
    [9015]=true, -- ??? Bow +1
    [9016]=true, -- ??? Gloves +1
    [9017]=true, -- ??? Footwear +1
    [9018]=true, -- ??? Headwear +1
    [9019]=true, -- ??? Earring +1
    [9020]=true, -- ??? Ring +1
    [9021]=true, -- ??? Cape +1
    [9022]=true, -- ??? Sash +1
    [9023]=true, -- ??? Shield +1
    [9024]=true, -- ??? Necklace +1
    [9025]=true, -- ??? Box +1
    [9026]=true, -- ??? Box +2
}
local ids={};for id in pairs(held)do ids[#ids+1]=id end;table.sort(ids)
local function owned(counts,id)
    local n=counts and counts[id]
    return type(n)=='number' and n>0 and n<math.huge
end
function M.held(id)return held[tonumber(id)]==true end
function M.visible(id,counts)
    id=tonumber(id)
    -- Only current scan counts qualify. Saved alt snapshots and manual flags are
    -- never consulted and cannot promote a held item into public discovery.
    return not held[id] or owned(counts,id)
end
-- Bounded to these 100 IDs, with no catalog walk/allocation on unchanged frames.
function M.owned_changed(counts,previous)
    if not previous then return true end
    for _,id in ipairs(ids)do if owned(counts,id)~=(previous[id]==true)then return true end end
    return false
end
function M.owned_snapshot(counts)
    local out={};for _,id in ipairs(ids)do if owned(counts,id)then out[id]=true end end;return out
end
return M
