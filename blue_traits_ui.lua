local T=require('blue_traits');local M={}
local function text(i,c,s)i.PushStyleColor(0,c);i.TextWrapped(s);i.PopStyleColor()end
local function group(i,ctx,c,g,id,key,sample)
    text(i,c.text,g.effect)
    local combos=T.combos(g,id)
    if #combos==0 then text(i,c.muted,'No complete combination in this level-75 spell checklist.');return end
    if #combos>5 then text(i,c.muted,'Five earliest examples; other combinations may also qualify.')end
    for n=1,math.min(5,#combos)do
        local v=combos[n]
        local names={};for _,r in ipairs(v.spells)do names[#names+1]=r.name end
        if i.CollapsingHeader(table.concat(names,' + ')..'##blue_combo:'..key..':'..n)then
            local current=T.current(ctx,sample)
            text(i,c.text,string.format('BLU Lv %d | %d total set points | %d spell slots',v.level,v.cost,#v.spells))
            if current and current.level then
                text(i,c.muted,current.level>=v.level and 'Current BLU level meets the spell requirements.' or ('Need '..(v.level-current.level)..' more BLU levels.'))
            else text(i,c.muted,current and current.inactive and 'BLU is not your current main or sub job.' or 'Current BLU level unknown.')end
            for _,r in ipairs(v.spells)do
                text(i,c.text,r.name..' | Lv '..r.jobs.BLU..' | '..require('blue_traits_data').spells[r.spell_id].cost..' points | '..T.learned(ctx,r,sample))
            end
            text(i,c.muted,'Set every spell above together. Set status is not observed; learned does not mean active. Other set spells still use your points and slots.')
        end
    end
end
function M.spell(i,ctx,c,r,scope,sample)
    local g=T.by_spell[r.spell_id];if not g then return end
    local key=(scope or 'spell')..':'..r.id
    if i.CollapsingHeader('Trait combos: '..g.name..'##blue_traits:'..key)then group(i,ctx,c,g,r.spell_id,key,sample or T.sample(ctx))end
end
function M.index(i,ctx,c,scope,sample)
    if not i.CollapsingHeader('BLU trait combinations##blue_traits_index:'..scope)then return end
    sample=sample or T.sample(ctx)
    text(i,c.muted,'Base traits from this level-75 checklist. Reference combinations, not your active spell set. Higher tiers are not listed.')
    for _,g in ipairs(T.traits)do
        if #g.combos>0 and i.CollapsingHeader(g.name..'##blue_trait_group:'..scope..':'..g.category)then group(i,ctx,c,g,nil,scope..':'..g.category,sample)end
    end
    text(i,c.muted,'Killer traits can intimidate the named monster family. No verified Vermin Killer spell combination is listed.')
end
return M
