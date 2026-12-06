-- Explicit item identities, never inferred from a name, price, Rare/Ex or level.
-- Names verified against Windower/Resources resources_data/items.lua (2026-10-22).
-- Existing catalog aliases independently match all nine identities.
local M={label='Relic currency'}
M.relic_currencies={
    [1449]={name='Tukuku Whiteshell',family='Shells'},
    [1450]={name='Lungo-Nango Jadeshell',family='Shells'},
    [1451]={name='Rimilala Stripeshell',family='Shells'},
    [1452]={name='Ordelle Bronzepiece',family='Pieces'},
    [1453]={name='Montiont Silverpiece',family='Pieces'},
    [1454]={name='Ranperre Goldpiece',family='Pieces'},
    [1455]={name='One Byne Bill',family='Byne Bills'},
    [1456]={name='One Hundred Byne Bill',family='Byne Bills'},
    [1457]={name='Ten Thousand Byne Bill',family='Byne Bills'},
}
function M.get(id) return M.relic_currencies[tonumber(id)] end
function M.suffix(id) return M.get(id) and (' ['..M.label..']') or '' end
-- Separate line deliberately preserves readiness colors and wraps in narrow views.
function M.badge(imgui,id,color)
    if not M.get(id) then return end
    imgui.PushStyleColor(0,color)
    imgui.TextWrapped('['..M.label..']')
    imgui.PopStyleColor()
end
return M
