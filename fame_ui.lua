local F=require('fame')
local Theme=require('theme')
local M={}
local function text(imgui,color,s)imgui.PushStyleColor(0,color);imgui.TextWrapped(s);imgui.PopStyleColor()end
function M.draw(imgui,ctx)
    Theme.select(ctx.config);local colors=Theme.colors;local p=F.ensure(ctx.config)
    text(imgui,colors.accent,'FAME | LAST CHECKED')
    if imgui.Checkbox('Record fame-checker conversations',p.enabled) then ctx.save() end
    text(imgui,colors.muted,'Talk to a checker while PhoenixQuest is loaded to record the reported level. These are saved readings, not a live feed. Revisit a checker after gaining fame to refresh them.')
    for _,area in ipairs(F.data.areas) do
        imgui.Separator();local r,checker=F.get(ctx.config,area.id)
        text(imgui,colors.accent,area.name..' | '..(r and ('Level '..r.level..' / 9 (last checked)') or 'Unknown'))
        if r then text(imgui,colors.muted,'Checked '..F.time(r)..' (local time) with '..checker.name..'.') end
        for _,npc in ipairs(F.data.checkers) do if npc.area==area.id then text(imgui,colors.text,npc.name..' | '..npc.where) end end
        if r and imgui.Button('Forget saved reading##fame_'..area.id) then p.observed[area.id]=nil;ctx.save() end
    end
    text(imgui,colors.muted,'Kazham reports Windurst fame. Selbina/Rabao share one reading; Norg/Tenshodo stays separate. Exact points and points to the next level are not available from these readings.')
end
return M
