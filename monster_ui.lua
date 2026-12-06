local J=require('monster_journal');local Theme=require('theme');local M={search={''},family={0},page=1}
local function wrap(i,c,t)i.PushStyleColor(0,c);i.TextWrapped(t);i.PopStyleColor()end
function M.draw(i,ctx)
    local h=J.ensure(ctx.config);local families={};local rows={}
    for _,r in pairs(h.records)do families[r.family]=(families[r.family] or 0)+r.kills end
    local names={};for name in pairs(families)do names[#names+1]=name end;table.sort(names)
    local choices={'All families'};for _,name in ipairs(names)do choices[#choices+1]=name end
    if M.family[1]>=#choices then M.family[1]=0 end
    wrap(i,Theme.colors.accent,'MONSTER JOURNAL')
    wrap(i,Theme.colors.text,string.format('%d credited defeats | %d personal finishing blows',h.total,h.personal))
    wrap(i,Theme.colors.muted,h.since and ('Recorded since '..os.date('%Y-%m-%d',h.since)..'. Earlier kills are not estimated.') or 'Your confirmed defeats will appear here as you play.')
    i.Spacing();i.Separator();i.Spacing()
    if i.InputText('Find monster',M.search,100)then M.page=1 end
    if i.Combo('Family',M.family,table.concat(choices,'\0')..'\0\0')then M.page=1 end
    local family=M.family[1]>0 and choices[M.family[1]+1]
    if family then wrap(i,Theme.colors.accent,family..' | '..families[family]..' credited defeats')end
    for key,r in pairs(h.records)do
        if (not family or r.family==family) and r.name:lower():find(M.search[1]:lower(),1,true)then rows[#rows+1]={key=key,r=r}end
    end
    table.sort(rows,function(a,b)if a.r.kills==b.r.kills then return a.key<b.key end;return a.r.kills>b.r.kills end)
    local pages=math.max(1,math.ceil(#rows/30));M.page=math.min(pages,math.max(1,M.page))
    wrap(i,Theme.colors.muted,#rows..' monster records | Page '..M.page..' / '..pages)
    if M.page>1 and i.SmallButton('Previous##monsters')then M.page=M.page-1 end
    if M.page<pages and i.SmallButton('Next##monsters')then M.page=M.page+1 end
    i.Spacing()
    for n=(M.page-1)*30+1,math.min(#rows,M.page*30)do
        local r=rows[n].r
        wrap(i,Theme.colors.text,r.name..' | '..r.kills)
        wrap(i,Theme.colors.muted,r.family..' | '..r.personal..' personal finishing blows')
        i.Spacing();i.Separator();i.Spacing()
    end
    if #rows==0 then wrap(i,Theme.colors.muted,'No recorded defeats match these filters.')end
    if i.CollapsingHeader('Counting details')then
        wrap(i,Theme.colors.muted,'Credited defeats include your party and alliance. Personal finishing blows require your own defeat message; pet and damage-over-time victories can count toward the group total when ownership is confirmed.')
    end
end
return M
