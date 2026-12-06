local H=require('nm_hunts');local B=require('rank_boost');local R=require('mog_rank');local Theme=require('theme')
local M={search={''}}
local function wrap(i,c,t)i.PushStyleColor(0,c);i.TextWrapped(t);i.PopStyleColor()end
function M.draw(i,ctx)
    local h=H.ensure(ctx.config,os.time());local v=require('activity_ranks').view(ctx.config,'nm');local color=R.ensure(ctx.config).effects[1] and v.color or Theme.colors.text
    local claims,kills,pops,charm=0,0,0,0;local rows={}
    for key,r in pairs(h.records)do
        claims=claims+r.claims;kills=kills+r.kills;pops=pops+(r.pops or 0);charm=charm+(r.charm_claims or 0)
        local d=H.data.rows[key]
        if d and d.name:lower():find(M.search[1]:lower(),1,true)then rows[#rows+1]={key=key,r=r,d=d}end
    end
    table.sort(rows,function(a,b)return a.d.name<b.d.name end)
    wrap(i,color,'NM HUNTER | '..v.name)
    if i.SmallButton('Hunting ranks & themes')then require('task_activity_ui').open(ctx,'nm') end
    wrap(i,Theme.colors.text,string.format('%d personal claims | %d credited kills',claims,kills))
    wrap(i,Theme.colors.text,string.format('%d confirmed pop victories | %d qualifying victories today',pops,h.day.count))
    if charm>0 then wrap(i,Theme.colors.text,charm..' Charm-pull claim victories')end
    local boost=B.active(ctx.config,os.time(),'NM Hunter')
    if boost.factor>1 then wrap(i,color,string.format('Hunter x%.2f | %s remaining%s',boost.factor,B.time(boost.remaining),boost.paused and ' | paused' or ''))end
    wrap(i,Theme.colors.muted,'Lifetime totals and rank points stay. Hunter XP boosts expire; daily victories reset at JP midnight independently of that timer.')
    wrap(i,Theme.colors.muted,'Results appear after victory. Claim or pop credit pays once; normal boosts use the strongest, up to x2.5.')
    i.Spacing();i.Separator();i.Spacing()
    i.InputText('Find NM',M.search,100)
    if #rows==0 then wrap(i,Theme.colors.muted,'Your observed NM encounters will appear here. Earlier hunts are not estimated.')end
    for _,entry in ipairs(rows)do
        local r,d,key=entry.r,entry.d,entry.key
        if i.CollapsingHeader(d.name..'##nm:'..key)then
            wrap(i,color,H.tiers[r.tier or d.tier]..' | '..H.bases[r.tier or d.tier]..' base claim XP')
            wrap(i,Theme.colors.text,string.format('Own claims %d | Party claims %d | Kills %d',r.claims,r.party_claims,r.kills))
            if (r.charm_claims or 0)>0 then wrap(i,Theme.colors.text,'Charm-pull claims: '..r.charm_claims)end
            if (r.pops or 0)>0 then
                wrap(i,Theme.colors.text,string.format('Your pop victories: %d | Last popper: %s',r.pops,r.last_popper or 'Unknown'))
                local used={};for id,qty in pairs(r.pop_items or {})do
                    local item=require('item_catalog').get(tonumber(id));used[#used+1]=(item and item.name or ('Item #'..id))..' x'..qty
                end
                table.sort(used);wrap(i,Theme.colors.muted,'Pop items used in recorded victories: '..table.concat(used,', '))
            end
            if r.first then wrap(i,Theme.colors.muted,'First victory: '..os.date('%Y-%m-%d',r.first))end
            wrap(i,Theme.colors.muted,string.format('%d observed loot results / %d kills',r.samples,r.kills))
            local ids={};for id in pairs(r.loot)do ids[#ids+1]=tonumber(id)end;table.sort(ids)
            for _,id in ipairs(ids)do
                local item=r.loot[tostring(id)];local cat=require('item_catalog').get(id);local name=cat and cat.name or ('Item #'..id)
                wrap(i,Theme.colors.text,name)
                wrap(i,Theme.colors.muted,string.format('Seen %d / %d (%s) | Received %d',item.drops,r.samples,r.samples>0 and string.format('%.1f%%',100*item.drops/r.samples) or '--',item.received))
                wrap(i,Theme.colors.muted,string.format('Dry %d | Longest %d | Quantity seen %d',item.dry,item.longest,item.quantity))
                i.Spacing()
            end
        end
        i.Spacing();i.Separator();i.Spacing()
    end
    if i.CollapsingHeader('Credit and observation details')then
        wrap(i,Theme.colors.text,'Claims and confirmed personal pops are published only after your group defeats that NM. A supported item trade, confirmed consumption and matching personal ownership establish pop credit. Joining an already claimed encounter alone does not. Unknown poppers stay unknown.')
        wrap(i,Theme.colors.muted,'Charm-pull claims match your Charm request and result to an observed unclaimed-to-personal-claim transition, then a credited victory. They are claim-method records, not successful pet charms or an additional XP payout.')
        wrap(i,Theme.colors.text,'One bounty per NM name per JST day, whether claimed or popped. Each first victory is a separate fixed award. Pop totals and item counts cover confirmed victories; failed, interrupted and unsupported pops are not estimated.')
        wrap(i,Theme.colors.text,'1 / 2 / 3 / 5 / 8 distinct claim victories grant x1.25 / x1.5 / x1.75 / x2 / x2.5. Carry time grows from 10 minutes to your full nation Signet duration.')
        wrap(i,Theme.colors.muted,'Drop percentages describe visible treasure-pool results, not the server drop chance. Missed messages, full pools and Rare-item filtering can affect what you see. A continuous ten-second window after victory is required for a sample; leaving early skips it. Received items are separate from seen drops.')
        wrap(i,Theme.colors.muted,'Ratings use the observed encounter identity\'s reference level as an addon reward band. Loading during a claim cannot prove who claimed first. Unrecognized sources stay Unknown.')
    end
end
return M
