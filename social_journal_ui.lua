local A=require('activity_ranks');local T=require('theme');local D=require('social_data')
local M={section={0}}
local function text(i,color,s)i.PushStyleColor(0,color);i.TextWrapped(s);i.PopStyleColor()end
local function titles(i,ctx,order,counts)
    for _,key in ipairs(order)do
        local v=A.view(ctx.config,key);i.Spacing();i.Separator();i.Spacing()
        text(i,require('mog_rank').ensure(ctx.config).effects[1] and v.color or T.colors.text,D.tracks[key].name..' | '..v.name)
        text(i,T.colors.text,key=='charmed_death' and ('Confirmed melee deaths: '..(counts[key] or 0)) or key=='charm' and ('Successful charms: '..(counts[key] or 0)) or key=='release' and ('Pets released: '..(counts[key] or 0)) or key=='jug' and ('Jugs used: '..(counts[key] or 0)) or key=='petfood' and ('Pet food used: '..(counts[key] or 0)) or key=='shellchat' and ((counts[key] or 0)..' messages sent') or ((counts[key] or 0)..' confirmed actions'))
        if i.SmallButton((key=='charmed_death' and 'Rewards' or 'Titles and themes')..'##social_'..key)then require('task_activity_ui').open(ctx,key)end
    end
end
function M.chat(i,ctx)
    local g=require('chat_journal').ensure(ctx.config)
    if i.Checkbox('Count my chat activity',g.enabled)then ctx.save()end
    text(i,T.colors.muted,'Only your own messages count. Linkshell counts outgoing messages because Phoenix does not send you a delivery confirmation. No transcripts, content hashes or other players\' chat is saved. Cosmetic progression; no XP or boosts.')
    titles(i,ctx,D.chat_order,g.counts)
    if i.CollapsingHeader('Party size totals')then
        text(i,T.colors.muted,'Number of your Party messages by observed party/alliance size. No member names retained.')
        for n=1,18 do local count=g.party_sizes[tostring(n)];if count then i.TextWrapped(n..' members | '..count..' messages')end end
    end
end
function M.pets(i,ctx)
    -- Old runtime selections meant embedded chocobo pages. The stable Pets route
    -- now always opens its pet journal; never reinterpret those indices as data.
    if type(M.section)~='table' or M.section[1]~=0 then
        M.section={0};require('task_activity_ui').clear()
    end
    local g=require('pet_journal').ensure(ctx.config)
    if i.Checkbox('Track my pet actions',g.enabled)then if not g.enabled[1]then require('pet_journal').reset();require('pet_deaths').reset()end;ctx.save()end
    text(i,T.colors.muted,'Successful actions observed while loaded. Titles and themes; confirmed charmed-pet melee deaths also earn bounded XP. No automatic pet commands or historical estimates.')
    if A.available(ctx.config,'ryan')then
        local v=A.view(ctx.config,'ryan');text(i,require('mog_rank').ensure(ctx.config).effects[1] and v.color or T.colors.text,'[Discovered] '..v.name)
        text(i,T.colors.muted,'Form '..v.earned..(v.remaining and (' | '..v.remaining..' successful charms to next form') or ' | Final form'))
        if i.SmallButton('View unlocked forms')then require('task_activity_ui').open(ctx,'ryan')end
    end
    local deaths=require('pet_deaths').summary(ctx.config,os.time())
    text(i,T.colors.muted,'Charmed pet melee deaths: '..deaths.today..' today | '..deaths.total..' lifetime')
    titles(i,ctx,D.pet_order,g.counts)
    -- Jug and food totals remain in the compact earned-title rows above.
    -- Their existing milestone rewards also appear in Hall of Mastery.
    if i.CollapsingHeader('Recorded pet actions###Monsters befriended & released')then
        local rows={};for _,row in pairs(g.monsters)do rows[#rows+1]=row end
        table.sort(rows,function(a,b)return a.name<b.name end)
        if #rows==0 then text(i,T.colors.muted,'No mapped monster interactions recorded yet.')end
        for _,r in ipairs(rows)do i.TextWrapped(r.name..' | Successful charms '..(r.charm or 0)..' | Tame '..(r.tame or 0)..' | Pets released '..(r.release or 0))end
    end
    text(i,T.colors.muted,'Charm pulls for NM claims are recorded separately in the NM journal after a credited victory. Identified jug/food use needs a matching inventory decrease; totals may exceed the identified-item list.')
end
return M
