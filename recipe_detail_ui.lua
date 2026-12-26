-- Read-only recipe presentation. Chance brackets and output ranks are distinct.
local RF=require('recipe_filter')
local Signature=require('recipe_signature')
local Help=require('ui_help')
local Theme=require('theme')
local M={}
local Visual=require('craft_visual_ui')
local function line(imgui,color,text)
    imgui.PushStyleColor(0,color);Help.literal(imgui,tostring(text),true);imgui.PopStyleColor()
end
local hq_help='Phoenix reference: T1 / T2 / T3 are HQ chance brackets at +11 / +31 / +51 effective skill above every required cap. The lowest margin sets the bracket. On a successful HQ roll, T0 can roll HQ1, T1 can upgrade to HQ2, and T2 or T3 can upgrade to HQ3; the recipe can map multiple results to the same item and quantity. Base rates are conditional on a successful synth before other HQ modifiers.'
local ceiling_help='Phoenix reference ceiling: 100 base + 2 guild equipment + 3 advanced support + 1 matching Moghancement. Cooking can add Hocho (+3, NIN 57, main hand). A signboard and other matching furniture do not stack. One guild support and one Moghancement can be active. Multicraft ceilings are upper bounds; shared specialization can lower what is attainable.'

function M.overview(imgui,ctx,d,p)
    local c=Theme.colors
    Visual.symbol(imgui,d.craft,c.accent);imgui.SameLine()
    line(imgui,c.accent,'Requirements & HQ')
    Visual.prefix(imgui,d.crystal,(d.names or {})[d.crystal])
    line(imgui,c.muted,(d.names or {})[d.crystal] or 'Crystal unknown')
    local hq=RF.hq(d,ctx.config)
    line(imgui,hq.tier and hq.tier>0 and c.green or c.amber,'HQ estimate | '..hq.summary)
    Help.tip(imgui,hq_help)
    if not hq.unknown and not hq.invalid_setup and hq.limiting and #hq.requirements>1 then
        line(imgui,c.muted,string.format('Limiting craft: %s (%+d vs cap)',hq.limiting,hq.gap))
    end
    local tiers=RF.hq_targets(d,ctx.config)
    for index,row in ipairs(hq.requirements) do
        local skill=row.level~=nil and tostring(row.level) or '?'
        local text=string.format('%s | skill %s / cap %d',row.craft,skill,row.cap)
        if row.source=='Manual' then text=text..' | manual' end
        if row.bonus~=0 then text=text..string.format(' | %+d HQ bonus',row.bonus) end
        line(imgui,row.gap and row.gap>=0 and c.green or c.amber,text)
        local targets={}
        for _,tier in ipairs(tiers) do
            local target=tier.rows[index]
            local status
            if target.unreachable then status='unreachable'
            elseif target.remaining==nil then status='setup unknown'
            elseif target.remaining==0 then status='met'
            else status=string.format('%d short',target.remaining) end
            targets[#targets+1]=string.format('T%d %d (%s)',tier.tier,target.target,status)
        end
        line(imgui,c.muted,'HQ rate targets (effective): '..table.concat(targets,' | '))
        line(imgui,c.muted,('Phoenix reference max: %d%s'):format(tiers[1].rows[index].ceiling,row.craft=='Cooking' and ' with Hocho (NIN 57)' or ' effective'))
        Help.tip(imgui,ceiling_help)
    end
    if #hq.requirements>1 then
        for _,tier in ipairs(tiers)do
            local direct=false
            for _,row in ipairs(tier.rows)do if row.unreachable then direct=true;break end end
            if not tier.within_ceiling and not direct then
                line(imgui,c.amber,('T%d unreachable together: required boosts share slots.'):format(tier.tier))
                Help.tip(imgui,ceiling_help)
                break
            end
        end
    end
    local same=d.hq_outputs~=nil
    for rank=1,3 do
        local output=d.hq_outputs and d.hq_outputs[rank]
        if not output or output.id~=d.result_id or output.count~=d.yield_count then same=false;break end
    end
    if same then line(imgui,c.muted,'Same item and quantity at NQ, HQ1, HQ2 and HQ3.') end
    local label,detail,can_skill=RF.skillup(d,ctx.config)
    if can_skill then Visual.symbol(imgui,'skill',c.green);imgui.SameLine()end
    line(imgui,can_skill and c.green or c.muted,label..' | '..detail)
    if ctx.counts then
        Visual.materials(imgui,p.main_ready,p.ready)
        line(imgui,Theme.material_color(p.main_ready,p.ready),string.format('Materials: %d synths in Inventory | %d owned total',p.main_batches or 0,p.batches or 0))
        Help.tip(imgui,'Inventory counts are ready in your current bag. Owned total includes other bags; move those materials to Inventory before synthesis. Counts include all ingredients and the crystal. Shared stock is not reserved between recipes. Materials alone do not guarantee synthesis eligibility or success.')
    else line(imgui,c.muted,'Materials: inventory unknown') end
end
function M.outputs(imgui,ctx,d)
    local c=Theme.colors
    line(imgui,c.accent,'Outputs')
    Help.tip(imgui,'HQ1 / HQ2 / HQ3 are output ranks, separate from HQ chance tiers. T2 and T3 can roll HQ3; T1 tops out at HQ2 and T0 at HQ1. A chance tier does not guarantee an output rank. These are upstream recipe outputs; PhoenixXI differences are possible.')
    Visual.prefix(imgui,d.result_id,ctx.item_name(d.result_id))
    line(imgui,c.muted,string.format('NQ | %s x%d | %s',ctx.item_name(d.result_id),d.yield_count,Signature.label(d.result_id)))
    local food=require('food').get(ctx.config,d.result_id)
    if food then
        line(imgui,c.text,food.text..' | '..require('food').duration(food.duration))
        Help.tip(imgui,food.origin..' | '..(food.note or ''))
    end
    for tier=1,3 do
        local result=d.hq_outputs and d.hq_outputs[tier]
        if result then Visual.prefix(imgui,result.id,result.name)end
        line(imgui,c.muted,result and string.format('HQ%d | %s x%d | %s',tier,result.name,result.count,Signature.label(result.id)) or ('HQ'..tier..' | unknown'))
    end
    if Signature.matches(d) then
        local crystal=Signature.crystal(d)
        line(imgui,c.muted,crystal and ('For signing: '..crystal) or 'Signature crystal required')
        Help.tip(imgui,Signature.help)
    end
    line(imgui,c.amber,'Availability unverified')
    Help.tip(imgui,'Upstream recipe; PhoenixXI availability and outputs are not verified.'..(d.note and d.note~='' and ('\n\n'..d.note) or ''))
end
return M
