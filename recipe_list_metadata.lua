local RF=require('recipe_filter')
local I=require('inventory')
local Theme=require('theme')
local ListBrowserUI=require('list_browser_ui')
local M={}
function M.draw(imgui,match,config,counts,show_hq_outputs)
    local d,p=match.definition,match.progress
    local hq=RF.hq(d,config)
    local tier=hq.tier~=nil and ('HQ~T'..hq.tier) or ((hq.unknown or hq.invalid_setup) and 'HQ ?' or ('HQ below: '..tostring(hq.limiting or '?')))
    local skill,skill_detail,can_skill=RF.skillup(d,config)
    local yours=tostring(RF.effective(config,d.craft) or '?')
    local materials=not counts and 'Inventory ?' or d.relationship_only and 'RELATED ITEMS' or p.ready and I.ready_label(true,p.main_ready) or ('MAT -'..#p.missing)
    local craft=d.craft..' '..d.cap
    local candidates={
        table.concat({materials,craft,'You '..yours,tier,skill},' · '),
        table.concat({materials,craft,skill},' · '),
        table.concat({craft,skill},' · '),
        skill,'...',
    }
    local help={d.name,materials..'. Material counts alone do not establish all skill, key-item or synthesis requirements.',
        skill..' | '..tostring(skill_detail or ''),hq.summary or 'HQ chance unknown.',
        'HQ~T means an estimated reference chance tier, not a guaranteed HQ output. Reference base rates come from the published server code; recipe availability may differ in-game. The lowest required craft margin sets the chance tier.'}
    for _,row in ipairs(hq.requirements or {}) do
        help[#help+1]=string.format('%s: skill %s / cap %d%s%s',row.craft,tostring(row.level or '?'),row.cap,row.source=='Manual' and ' (manual)' or '',row.bonus~=0 and string.format(' | %+d configured HQ bonus',row.bonus) or '')
    end
    if hq.next then help[#help+1]=hq.next end
    help[#help+1]=counts and string.format('Materials: %d synths in Inventory; %d total owned across bags. Shared stock is not reserved.',p.main_batches or 0,p.batches or 0) or 'Inventory counts unknown.'
    if counts and counts._unavailable and #counts._unavailable>0 then help[#help+1]='Known counts only; unread bags: '..table.concat(counts._unavailable,', ') end
    local costs=require('recipe_costs');local estimate=costs.summary(config,d)
    help[#help+1]=costs.label(estimate)..' | '..costs.source_label(estimate)..'. References/manual prices, not current purchase guarantees.'
    if config.ui and ((config.ui.npc_ingredients and config.ui.npc_ingredients[1]~=0) or (config.ui.sort_order and config.ui.sort_order[1]==2)) then
        ListBrowserUI.metadata(imgui,{costs.label(estimate)..' | '..costs.source_label(estimate),costs.label(estimate),'Cost details...'},Theme.colors.muted,help[#help])
    end
    if config.ui and config.ui.signable_only and config.ui.signable_only[1] then
        local signature=require('recipe_signature')
        local label=signature.summary(d)
        ListBrowserUI.metadata(imgui,{label,'Signable output'},Theme.colors.muted,label..'. '..signature.help)
    end
    local Visual=require('craft_visual_ui')
    if type(imgui.SameLine)=='function' then
        if Visual.symbol(imgui,d.craft,can_skill and Theme.colors.green or Theme.colors.muted)then imgui.SameLine()end
        Visual.prefix(imgui,d.crystal,(d.names or {})[d.crystal] or 'Crystal')
    end
    if show_hq_outputs then
        local outcomes=RF.hq_output_rows(d,config,hq)
        local mode=config.ui.hq_output_filter[1]
        local parts,compact,hint={},{},{'NQ | '..d.name..' x'..tostring(d.yield_count),'Possible at your current setup (not guaranteed):'}
        for _,out in ipairs(outcomes) do
            local rank='HQ'..out.rank
            local label=rank..' ×'..out.count..(out.id~=d.result_id and (' '..(out.name or 'item '..out.id)) or '')
            if mode<2 or out.rank==mode-1 then
                parts[#parts+1]=label
                compact[#compact+1]=rank..' ×'..out.count..(out.id~=d.result_id and ' upgrade' or '')
            end
            hint[#hint+1]=rank..' | '..(out.name or d.name)..' ×'..out.count
        end
        if #parts>0 then
            hint[#hint+1]=hq.summary..' (any HQ, not each output rank). Upstream output reference.'
            if RF.ability(d)==nil then hint[#hint+1]='Required recipe ability not yet confirmed.' end
            ListBrowserUI.metadata(imgui,{table.concat(parts,' · '),table.concat(compact,' · '),compact[#compact]},Theme.colors.green,table.concat(hint,'\n'))
        end
    end
    return ListBrowserUI.metadata(imgui,candidates,counts and Theme.material_color(p.main_ready,p.ready) or Theme.colors.muted,table.concat(help,'\n'))
end
return M
