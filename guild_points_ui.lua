local G=require('guild_points')
local Theme=require('theme')
local M={craft={0},config=nil}
local choices='Latest NPC check\0'..table.concat(G.data.crafts,'\0')..'\0\0'
local function text(i,color,value)i.PushStyleColor(0,color);i.TextWrapped(value);i.PopStyleColor()end
local function number(n)return type(n)=='number' and string.format('%.0f',n) or '?'end
local function stamp(n)return type(n)=='number' and os.date('%m-%d %H:%M',n) or 'Unknown'end
function M.draw(i,ctx)
    local c=ctx.config;local p=G.ensure(c);local colors=Theme.colors
    if M.config~=c then M.config=c;M.craft={0}end
    text(i,colors.accent,'Guild points | NPC readings')
    i.Combo('Guild##gp_observed_guild',M.craft,choices)
    local guild=M.craft[1]>0 and M.craft[1]-1 or p.latest
    local v=G.view(c,guild,ctx.counts,os.time())
    if not v then
        text(i,colors.muted,'Talk to a guild-point NPC to record your balance, today\'s request and remaining allowance.')
    else
        local r=v.record
        text(i,colors.accent,v.craft..' | '..(v.balance and (number(v.balance)..' GP') or 'Balance needs a fresh check'))
        text(i,colors.muted,v.npc.name..' | '..v.npc.where..' | Checked '..stamp(r.checked_at))
        if not v.balance and r.balance then text(i,colors.muted,'Last confirmed: '..number(r.balance)..' GP at '..stamp(r.balance_at)..'. Talk to the NPC again after spending.')end
        if not v.current then
            text(i,colors.amber,'Check the NPC again for today\'s request. Daily allowance resets at midnight JST.')
        else
            local item=G.data.items[r.item]
            local name=item and item.name or (ctx.item_name and ctx.item_name(r.item)) or ('Item #'..number(r.item))
            text(i,colors.text,'Requested: '..name..' | '..number(r.remaining)..' GP remaining today')
            if not v.eligible then
                text(i,colors.amber,'Turn-ins require Novice rank and a contract with this guild. Confirm eligibility with the NPC.')
            elseif r.remaining==0 then text(i,colors.green,'No allowance remaining today. A guild switch can also cause this.')
            elseif v.needed then
                text(i,colors.accent,number(v.needed)..' NQ needed to cover the remaining allowance')
                if v.missing then
                    text(i,v.missing==0 and colors.green or colors.amber,v.missing==0 and 'Owned items cover the remaining allowance.' or ('Make / buy '..number(v.missing)..' more NQ after using owned NQ/HQ.'))
                    if v.synths and v.synths>0 then text(i,colors.muted,number(v.synths)..' successful NQ synths at '..number(v.yield_count)..' per synth; failures and HQ output change this.')end
                else text(i,colors.muted,'Waiting for inventory before calculating how many more to make or buy.')end
            end
            if v.eligible and #v.rows>0 then
                for _,row in ipairs(v.rows)do
                    text(i,row.nq and colors.text or colors.muted,(row.nq and 'NQ | ' or 'Accepted | ')..row.name..' | '..number(row.gp)..' GP each')
                    text(i,colors.muted,'Need '..number(row.needed)..' if using only this item | Owned '..number(row.owned)..' | Inventory '..number(row.main))
                end
                if v.main_gp and v.main_gp<r.remaining and v.owned_gp>=r.remaining then text(i,colors.amber,'Move enough accepted items into Inventory before trading.')end
                if v.inventory_partial then text(i,colors.muted,'Some storage bags are unavailable; totals use visible bags only.')end
                if v.recipe and ctx.open_recipe and i.Button('Open NQ recipe##gp_recipe')then ctx.open_recipe(v.recipe)end
                text(i,colors.muted,'Counts are individual items. Mixed NQ/HQ stock is combined by GP value; the final item can receive partial credit.')
            elseif v.eligible and r.remaining>0 then text(i,colors.amber,'The current request has no verified quantity calculation. Use the NPC\'s values.')end
        end
    end
    if i.CollapsingHeader('Recent GP turn-ins##gp_receipts')then
        if #p.receipts==0 then text(i,colors.muted,'No turn-in receipts observed yet.')end
        for _,r in ipairs(p.receipts)do
            text(i,colors.muted,stamp(r.at)..' | '..(G.data.crafts[(r.guild or -1)+1] or 'Guild')..' | +'..number(r.gp)..' GP')
        end
        text(i,colors.muted,'Receipts show GP actually awarded while the addon was loaded. They do not reconstruct past item quantities.')
    end
    if i.CollapsingHeader('Guild NPCs / options##gp_options')then
        if i.Checkbox('Record guild NPC readings##gp_enabled',p.enabled)then G.reset();ctx.save()end
        if i.Checkbox('Local GP check / turn-in messages##gp_alerts',p.alerts)then ctx.save()end
        for _,npc in ipairs(G.data.npcs)do text(i,colors.muted,G.data.crafts[npc.guild+1]..' | '..npc.name..' | '..npc.where)end
        text(i,colors.muted,'Balance and requests are last observed readings. Recheck after changes made while the addon was unloaded. Manual guild notes below stay separate.')
    end
    i.Separator()
end
return M
