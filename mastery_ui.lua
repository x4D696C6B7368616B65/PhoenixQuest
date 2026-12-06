local S=require('mastery');local G=require('gathering');local Theme=require('theme');local R=require('mog_rank')
local M={}
local function wrap(imgui,color,text)imgui.PushStyleColor(0,color);imgui.TextWrapped(text);imgui.PopStyleColor()end
function M.draw(imgui,ctx)
    local m=S.ensure(ctx.config);local g=G.ensure(ctx.config);local color=R.ensure(ctx.config).effects[1] and R.view(ctx.config).color or Theme.colors.text
    local fixed=0;for _,kind in ipairs({'craft','promotion','dig'})do local n=m.xp[kind];if type(n)=='number'then fixed=fixed+n end end
    imgui.TextColored(color,'SKILLS & GATHERING')
    wrap(imgui,Theme.colors.text,string.format('%d craft & digging XP | %d gathering XP',fixed,g.xp))
    if imgui.SmallButton('Titles & themes')then require('rank_unlocks_ui').open(ctx,0,'helm') end
    if imgui.SmallButton('Garden journal')then require('ui').task_view='Gardening'end

    require('fishing_routes_ui').draw(imgui,ctx)
    require('fishing_craft_guidance_ui').draw(imgui,ctx)
    require('fishing_progression_reference_ui').draw(imgui,ctx)
    imgui.Spacing();imgui.Separator();imgui.Spacing()
    local fishing=math.min(400,g.day.fishing_xp+g.day.legacy_xp)
    local other=math.min(100,g.day.other_xp+g.day.legacy_xp)
    imgui.TextColored(color,string.format('Fishing daily allowance: %d / 400 XP used',fishing))
    if type(imgui.ProgressBar)=='function'then imgui.ProgressBar(fishing/400,{-1,10},'')end
    imgui.TextColored(color,string.format('HELM & digging daily allowance: %d / 100 XP used',other))
    if type(imgui.ProgressBar)=='function'then imgui.ProgressBar(other/100,{-1,10},'')end
    wrap(imgui,Theme.colors.muted,'Fishing: 2 XP per confirmed fish, up to 400 daily. HELM and digging: 2 XP per success, sharing 100 daily. Counters continue after the caps.')
    if g.day.legacy_xp>0 then wrap(imgui,Theme.colors.muted,string.format('%d XP from the previous shared allowance is reserved against both caps until the daily reset. No retroactive awards.',g.day.legacy_xp))end
    for _,kind in ipairs(G.kinds)do imgui.Text(string.format('%s: %d',G.labels[kind],g.counts[kind]))end
    wrap(imgui,Theme.colors.muted,string.format('%d fish landed | Multi-catch = one success',g.fish_items))
    local dig=m.dig['1']
    wrap(imgui,Theme.colors.muted,dig and ('Digging base skill: '..dig..' | Rank '..math.floor(dig/10)) or 'Digging skill: awaiting a level-up confirmation.')
    imgui.Spacing();imgui.Separator();imgui.Spacing()
    if imgui.CollapsingHeader('Crafting and fishing skills')then
        for id,name in ipairs(S.crafts)do
            local n=m.craft[tostring(id-1)];local rank=m.promotion[tostring(id-1)]
            wrap(imgui,Theme.colors.text,name..': '..(n and tostring(n) or 'unconfirmed')..' | '..(rank and S.promotions[rank+1] or 'no promotion credited'))
        end
        wrap(imgui,Theme.colors.muted,'Whole skill points and guild promotions pay separately. Highest confirmed values stay credited after a loss.')
    end
    if imgui.CollapsingHeader('How credit works')then
        wrap(imgui,Theme.colors.muted,'Fixed rewards: helper and taxi bonuses do not multiply these awards.')
        wrap(imgui,Theme.colors.text,'Verified craft history imports once. Digging history is credited when a base level-up confirms it. Imports add rank XP without today/week activity or combos.')
        wrap(imgui,Theme.colors.muted,'Only newly reached whole points pay. Changing jobs or equipment, losing and regaining levels, and reloading cannot repay credited progress. Old catches and gathering results are not estimated.')
        wrap(imgui,Theme.colors.text,'Craft, fishing and digging points: 2 / 4 / 6 / 10 / 15 XP in twenty-point bands through 100.')
        wrap(imgui,Theme.colors.muted,'HELM needs its mapped result event plus an inventory increase. Fishing needs a successful fish result. Digging needs an accepted own dig animation and its successful pickup.')
    end
end

-- The same canonical job/skill history is presented only under Combat > Progress.
-- Selection lives in progression_ui, not in saved character data.
function M.combat(imgui,ctx,skills)
    local m=S.ensure(ctx.config);local color=Theme.colors.text
    if not skills then
        wrap(imgui,Theme.colors.text,string.format('%d job progression XP',m.xp.job or 0))
        if require('activity_ranks').available(ctx.config,'joblevels') and require('item_catalog_ui').controls(imgui,ctx,{'Titles & themes'},nil,'job_progress_titles')then
            require('rank_unlocks_ui').open(ctx,0,'joblevels')
        end
        require('job_progress_ui').draw(imgui,ctx)
        if imgui.CollapsingHeader('How job credit works')then
            wrap(imgui,Theme.colors.text,'Verified job history imports once. Imports add rank XP without today/week activity or combos.')
            wrap(imgui,Theme.colors.muted,'Only newly reached levels pay. Changing jobs, losing and regaining levels, and reloading cannot repay credited progress. Unlock receipts do not import levels or award XP.')
        end
        return
    end
    require('combat_skills_ui').draw(imgui,ctx)
end
return M
