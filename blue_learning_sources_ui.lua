-- Optional display detail only; never edits learning, pins, filters or settings.
local Sources=require('blue_learning_sources')
local M={}
local function text(i,color,s)i.PushStyleColor(0,color);i.TextWrapped(s);i.PopStyleColor()end
function M.draw(i,colors,r,surface)
    local groups=Sources.groups(r)
    if groups.sources<2 then return end
    local areas=#groups.zones
    local label='All verified sources ('..areas..(areas==1 and ' area' or ' areas')..')'
    local key=tostring(surface)..':'..tostring(r.id or r.spell_id)
    if i.CollapsingHeader(label..'##blue_sources:'..key) then
        for _,zone in ipairs(groups.zones) do
            text(i,colors.accent,zone.zone)
            for _,camp in ipairs(zone.camps) do
                text(i,colors.text,camp.monster..(camp.condition and camp.condition~='' and ' | '..camp.condition or ''))
            end
        end
        text(i,colors.muted,'Named sources are references, not a guarantee of learning or access.')
    end
end
return M
