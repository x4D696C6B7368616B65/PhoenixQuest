-- A read-only view of the loaded character's recorded totals. No new
-- observation, rank credit, refresh, or settings writes.
local Rank=require('mog_rank')
local Clock=require('rank_clock')
local Theme=require('theme')
local Layout=require('task_menu_ui')
local fmt=require('commerce_ui').number
local Eligibility=require('reward_eligibility')
local kitchen=require('craft_cosmetics').fixed.synth_kitchen
local Gathering=require('gathering')
local Taxi=require('tele_taxi')
local M={}
local empty={}
local function tab(t)return type(t)=='table' and t or empty end
local function n(v)return type(v)=='number' and v>=0 and v<=9007199254740991 and v%1==0 and v or 0 end
local function owned(p,key)
    local t=tab(p[key])
    return t.owner==p.owner and t or empty
end
function M.snapshot(c,now,counts)
    local p=tab(c.mog_rank)
    if type(p.owner)~='string' or p.owner=='' then return end
    local s=tab(p.stats);local h=tab(p.craft_history);local synth=tab(h.total)
    local cooking=tab(tab(h.crafts).Cooking);local g=tab(p.gathering);local fishing=Gathering.catch_summary(g)
    local commerce=tab(p.commerce);local trade=tab(commerce.counts);local trade_gil=tab(commerce.gil)
    local garden=tab(p.garden);local plants=tab(garden.counts)
    local chat=tab(tab(p.chatter).counts);local gather=tab(g.counts);local taxi=Taxi.totals(c)
    local pets=tab(tab(p.pets).counts);local mishap_rank=Eligibility.tier(kitchen.thresholds,n(cooking.failed))
    local life=tab(p.life);local l=tab(life.counts);local pirates=tab(life.pirate_encounters)
    local visits=owned(p,'zone_visits')
    local loc=require('zone_history_store').counts(visits)
    local tr=tab(owned(p,'travel_roles').tracks)
    local claims,kills=0,0
    for _,record in pairs(tab(tab(p.hunts).records))do
        local r=tab(record);claims=claims+n(r.claims);kills=kills+n(r.kills)
    end
    local wins,losses,unknown=0,0,0
    for _,run in ipairs(tab(tab(p.bcnm).runs))do
        local r=tab(run)
        if type(run)=='table' then
            if r.result=='win' then wins=wins+1 elseif r.result=='loss' then losses=losses+1 else unknown=unknown+1 end
        end
    end
    local deaths,revivals,bloodwarps,unverified=0,0,0,0
    local JobLife=require('job_life')
    local jobs=tab(owned(p,'job_life').by_job)
    for job=1,18 do
        local j=tab(jobs[tostring(job)])
        local confirmed=JobLife.confirmed_revivals(j)
        deaths=deaths+n(j.deaths);revivals=revivals+confirmed;bloodwarps=bloodwarps+n(j.bloodwarps)
        unverified=unverified+math.max(0,n(j.revivals)-confirmed)
    end
    local collection=require('seasonal').collection_count(counts)
    local xp=n(p.xp);local level=Rank.level(xp)
    local merits=math.floor(math.max(0,xp-Rank.cap)/Rank.merit_cost)
    local day=tab(p.day);local week=tab(p.week)
    local function row(label,value)return label..': '..fmt(n(value))end
    local craft_rows={
        row('Successful synths',synth.success)..' | '..row('Failed',synth.failed),
        row('Cooking successes',cooking.success)..' | '..row('Mishaps',cooking.failed)..(mishap_rank>0 and (' (Rank '..mishap_rank..')') or ''),
        row('Verified HQ synths',synth.hq)..' | '..row('Unique recipes',synth.unique),
        row('Fish landed',fishing.fish)..' | '..row('Non-fish items caught',fishing.items),
    }
    if fishing.legacy>0 then craft_rows[#craft_rows+1]=row('Earlier catches (unsplit)',fishing.legacy)end
    craft_rows[#craft_rows+1]=row('Mining finds',gather.mining)..' | '..row('Logging finds',gather.logging)
    craft_rows[#craft_rows+1]=row('Harvesting finds',gather.harvesting)..' | '..row('Excavation finds',gather.excavation)
    craft_rows[#craft_rows+1]=row('Chocobo digging finds',gather.digging)
    local monsters=tab(p.monsters)
    local combat_rows={
        row('Recorded enemy defeats',monsters.total)..' | '..row('Cycle rank defeats',tab(monsters.cycle).total),
        row('Personal NM claims',claims),row('NM victories',kills),
        row('BCNM wins',wins)..' | '..row('Losses',losses),
        row('Deaths',deaths)..' | '..row('Confirmed revivals',revivals)..' | '..row('Blood warps',bloodwarps),
        row('BCNM outcomes unknown',unknown),
    }
    if unverified>0 then combat_rows[#combat_rows+1]=row('Earlier unverified returns',unverified)end
    return {
        headline='PhoenixQuest level '..level..(merits>0 and (' | Merits: '..fmt(merits)) or '')..' | '..fmt(xp)..' total XP',
        xp=row('XP today',day.key==Clock.day(now) and day.xp)..' | '..row('XP this week',week.key==Clock.week(now) and week.xp),
        sections={
            {name='Quests & missions',rows={
                row('Quests completed',s.quest),row('Missions completed',s.mission),
                row('Helper runs',s.help),row('Seasonal rewards recorded',s.reward),
                collection and row('Known festival items owned',collection) or 'Known festival items owned: —',
            }},
            {name='Crafting & fishing',rows=craft_rows},
            {name='Combat',rows=combat_rows,detail='NM journal',detail_label='NM history',bcnm=true},
            {name='Travel',rows={
                row('Unique zones',loc.zones)..' | '..row('Known regions',loc.regions),
                row('Boat boardings',l.boats)..' | '..row('Pirate encounters',n(pirates['227'])+n(pirates['228'])),
                row('Teleports received',taxi.teleports_received)..' | '..row('Warp II received',taxi.warp2_received),
                row('Warp self-casts',tab(tr.warp_self).casts)..' | '..row('Warp items used',(require('warp_item_uses').view(c,true))),
                row('Airship boardings',tab(tr.airships).credits),
                row('TeleTaxi rides given',taxi.rides)..' | '..row('Passenger trips',taxi.passengers),
                row('Group Teleports given',taxi.teleports)..' | '..row('Warp II rides given',taxi.warp2),
                row('Taxi rank credits',taxi.credits),
            },detail='TeleTaxi',detail_label='Taxi details'},
            {name='Money & trade',rows={
                row('Recorded gil in',commerce.flow_in)..' | '..row('Recorded gil out',commerce.flow_out),
                row('Successful deals',commerce.successful)..' | '..row('Denied AH bids',trade.ah_denied),
                row('AH purchases',trade.ah_buy)..' | '..row('AH listings',trade.ah_list),
                row('Gil spent on AH buys',trade_gil.ah_buy),
                row('NPC purchases',trade.npc_buy)..' | '..row('NPC sales',trade.npc_sell),
            },detail='Money & trade',detail_label='Trade history'},
            {name='Everyday',rows={
                row('NPC interactions',l.npc_talk)..' | '..row('Door interactions',l.doors),
                row('Chocobo visits',l.chocobo_pet)..' | '..row('Paid rentals',taxi.rentals),
                row('Jugs used',pets.jug)..' | '..row('Pet food used',pets.petfood),
                row('Successful pet charms',pets.charm)..' | '..row('Pets released',pets.release),
            },detail='Mog life',detail_label='Interaction details'},
            {name='Gardening',rows={
                row('Plantings',plants.plant)..' | '..row('Harvests',plants.harvest),
                row('Plant checks',plants.examine)..' | '..row('Feedings',plants.feed),
                row('Gardening XP',garden.xp),
            },detail='Gardening',detail_label='Garden planner'},
            {name='Chat',rows={
                row('Linkshell messages sent',chat.shellchat),
                row('Party messages',chat.partychat)..' | '..row('Say messages',chat.say),
                row('Shouts',chat.shout)..' | '..row('Yells',chat.yell),
            },detail='Chat ranks',detail_label='Chat details'},
        },
    }
end
local function text(i,color,s,w)
    i.PushStyleColor(0,color);i.TextWrapped((Layout.wrap(i,s,w)));i.PopStyleColor()
end
function M.draw(i,ctx)
    local v=M.snapshot(ctx.config,os.time(),ctx.counts);local color=Theme.colors;local w=Layout.region(i,420)
    if not v then text(i,color.muted,'Waiting for character stats.',w);return end
    text(i,color.accent,v.headline,w)
    text(i,color.text,v.xp,w)
    text(i,color.muted,'Totals for this character. Earlier activity may not have been tracked.',w)
    local gap=16;local columns=w>=Layout.font(i)*37 and 2 or 1
    local cw=math.max(1,(w-(columns-1)*gap)/columns)
    for index,group in ipairs(v.sections) do
        if (index-1)%columns==0 then i.Spacing();i.Separator()
        else i.SameLine(0,gap)end
        i.BeginGroup()
        text(i,color.accent,group.name,cw)
        for _,label in ipairs(group.rows)do text(i,color.text,label,cw)end
        if group.detail and ctx.open_stats_detail and type(i.SmallButton)=='function' and
            i.SmallButton(group.detail_label..'##pq_stats_'..group.detail) then
            ctx.open_stats_detail(group.detail)
        end
        if group.bcnm and type(i.SmallButton)=='function' and i.SmallButton('Battle Atlas##pq_stats_atlas')then
            require('progression_atlas_hub').open(ctx.config,'battles')
        end
        if group.bcnm and type(i.SmallButton)=='function' and i.SmallButton('BCNM ledger##pq_stats_bcnm')then
            require('bcnm_ledger').open[1]=true
        end
        i.Dummy({cw,0})
        i.EndGroup()
    end
    if type(i.CollapsingHeader)=='function' and i.CollapsingHeader('Fishing catch breakdown##pq_stats_catches') then
        local g=tab(tab(ctx.config.mog_rank).gathering)
        for _,k in ipairs({'fish','items'})do
            text(i,color.accent,k=='fish' and 'Fish' or 'Non-fish items',w)
            local rows=Gathering.catch_rows(g,k)
            if #rows==0 then text(i,color.muted,'None observed since the split.',w)end
            for _,r in ipairs(rows)do
                local name=ctx.item_name and ctx.item_name(r.id) or ('Item '..r.id)
                text(i,color.text,tostring(name)..' ×'..fmt(r.count),w)
            end
        end
    end
end
return M
