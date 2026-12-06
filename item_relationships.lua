-- Reviewed era item relationships omitted by the literal-trade extractor.
-- Provenance and the full audit are in ITEM_AUDIT.md and the packaged notes.
local M={}
local function add(key,name,id,item,count,note)
    local p,q=key:match('^(%d+):(%d+)$')
    local r=M[key] or {name=name,port=tonumber(p),id=tonumber(q),mode='all',relationship_only=true,items={},names={},notes={}}
    r.items[tostring(id)]=math.max(r.items[tostring(id)] or 0,count)
    r.names[id]=item
    if note then r.notes[#r.notes+1]=note end
    M[key]=r
end
for key,g in pairs(require('quest_guides')) do
    for _,r in ipairs(g.requirements or {}) do
        add(key,g.name,r.id,r.name,r.count,'')
    end
end
for _,r in ipairs({{503,'Valkurm Sunsand'},{553,'Dangruf Stone'},{576,"Siren's Tear"}}) do
    add('128:5','An Empty Vessel',r[1],r[2],1)
end
M['128:5'].notes={'Waoud requests ONE of these three offerings. Use the item he names; carrying another does not qualify. The reviewed route retains the offering, so keep it for Yasfel. Do not collect or trade all three as a set.'}
add('88:28','Blade of Darkness',16607,'Chaosbringer',1,'Chaosbringer is the quest weapon used for the kill requirement. Possession does not prove kills, qualifying final blows or job unlock. No kill counter is inferred.')
add('136:6','A Little Knowledge',2550,'Vellum',12,'Trade 12 sheets of Vellum to Erlene after accepting. Past-area access, level and the required active ability remain separate checks; WotG availability needs live confirmation.')
for _,r in pairs(M) do
    r.note='Related quest items; these can be separate steps, alternatives or retained route tools. Open the walkthrough before trading.'
    for _,note in ipairs(r.notes) do if note~='' then r.note=r.note..' '..note end end
    r.notes=nil
end
return M
