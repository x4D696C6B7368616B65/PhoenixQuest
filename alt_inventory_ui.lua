local A=require('alt_inventory')
local Theme=require('theme')
local M={}
local function text(imgui,color,s) imgui.PushStyleColor(0,color);imgui.TextWrapped(s);imgui.PopStyleColor() end
function M.item(imgui,ctx,id)
    if not id then return end
    local stock=A.stock(ctx.counts,id);if stock.total==0 then return end
    text(imgui,Theme.colors.accent,'ALT STOCK'..(stock.ex and ' | EX - stays on that character' or stock.unknown and ' | Transfer rules unknown' or ' | Transfer before use'))
    for _,r in ipairs(stock.rows) do
        local flag=not r.selected and ' | not selected' or not r.fresh and ' | stale / unknown age' or r.duplicate and ' | duplicate cache' or ''
        text(imgui,Theme.colors.muted,r.name..(r.ambiguous and (' #'..r.character_id) or '')..' x'..r.count..' | '..r.locations..' | '..r.age..flag)
    end
end
function M.settings(imgui,ctx)
    if not imgui.CollapsingHeader('Alt inventory / FindAll') then return end
    local p=A.ensure(ctx.config)
    if imgui.Checkbox('Show cached alt stock',p.enabled) then A.last_scan=0;ctx.save() end
    text(imgui,Theme.colors.muted,A.status)
    text(imgui,Theme.colors.muted,'FindAll must have saved each character: /load findall, then /fa config cachetodisc on. Log each alt in and let inventory finish loading. No offline live reads, transfers, storage-slip expansion or game input.')
    text(imgui,Theme.colors.muted,'Choose characters from this server for purchase estimates. FindAll files do not identify the world. Your current character is excluded. All cached stock remains separate from owned / ready / learned.')
    if imgui.SliderInt('Max cache age for estimates (days)',p.max_age_days,1,30) then ctx.save() end
    for _,r in ipairs(A.characters) do
        local checked={p.selected[r.key]==true};local _,age=A.age(r)
        if imgui.Checkbox(r.name..' #'..r.id..' | '..age..'##alt_'..r.key,checked) then
            if checked[1] then
                for _,other in ipairs(A.characters) do if other.name:lower()==r.name:lower() then p.selected[other.key]=nil end end
            end
            p.selected[r.key]=checked[1] or nil;ctx.save()
        end
        if r.ambiguous then text(imgui,Theme.colors.amber,'Several caches share this name. Select only the current character ID.') end
    end
    if imgui.Button('Refresh alt caches') then A.last_scan=0 end
    if #A.errors>0 then text(imgui,Theme.colors.amber,#A.errors..' cache(s) skipped. Unsupported or incomplete files never count.') end
    if #A.errors>0 and imgui.CollapsingHeader('Cache diagnostics') then for _,why in ipairs(A.errors) do imgui.TextWrapped(why) end end
end
return M
