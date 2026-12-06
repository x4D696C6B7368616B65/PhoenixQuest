local Areas=require('blue_learning_areas')
local Sources=require('blue_learning_sources')
local P=require('progression')
local Theme=require('theme')
local M={}
local function text(i,color,s)i.PushStyleColor(0,color);i.TextWrapped(s);i.PopStyleColor()end
function M.draw(i,ctx,rows)
    local c=Theme.colors;local grouped=Areas.group(rows);local focus
    text(i,c.muted,string.format('%d spells in %d mapped areas | %d location not yet mapped',grouped.mapped,#grouped.zones,#grouped.unmapped))
    text(i,c.muted,'Uses the Show, Levels, Search and Hide learned filters above. Levels are casting levels, not safe camp levels.')
    local function spell(row,zone_key)
        local e=row.entry;local r,s=e.item,e.status
        local key=zone_key..':'..r.id
        text(i,s.complete and c.green or c.text,(s.complete and '[DONE] ' or s.skipped and '[SKIP] ' or s.tracked and '[PIN] ' or '')..r.name..' | Casting Lv '..(e.level or '?'))
        text(i,c.muted,s.label)
        if #row.camps==0 then text(i,c.muted,Sources.summary(r)) end
        for _,camp in ipairs(row.camps) do
            text(i,c.text,camp.monster..(camp.condition and camp.condition~='' and ' | '..camp.condition or ''))
        end
        if i.SmallButton((s.tracked and 'Unpin learning goal' or 'Pin to MogJournal')..'##blue_area_pin:'..key) then
            if P.edit(ctx.config,r.id,'pin','BLU') then ctx.save() end
        end
        if i.SmallButton('Open learning checklist##blue_area_goal:'..key) then focus=r.id end
        i.Spacing();i.Separator();i.Spacing()
    end
    for _,zone in ipairs(grouped.zones) do
        if i.CollapsingHeader(zone.zone..' | '..zone.count..(zone.count==1 and ' spell' or ' spells')..'##blue_area:'..zone.zone_id) then
            for _,row in ipairs(zone.spells) do spell(row,tostring(zone.zone_id)) end
        end
    end
    if #grouped.unmapped>0 and i.CollapsingHeader('Location not yet mapped | '..#grouped.unmapped..' spells##blue_area:unmapped') then
        text(i,c.muted,'Enemy-family references only; no verified location is listed for these spells.')
        for _,row in ipairs(grouped.unmapped) do spell(row,'unmapped') end
    end
    if grouped.total==0 then text(i,c.muted,'No matching spells. Try All goals / Full chart or clear the search.') end
    text(i,c.muted,'Named sources are references, not a guarantee of learning or access. Spellbook status may be unconfirmed.')
    return focus
end
return M
