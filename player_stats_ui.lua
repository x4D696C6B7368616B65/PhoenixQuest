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
    local commerce=tab(p.commerce);local trade=tab(commerce.counts)
    local pets=tab(tab(p.pets).counts);local mishap_rank=Eligibility.tier(kitchen.thresholds,n(cooking.failed))
    local life=tab(p.life);local l=tab(life.counts);local pirates=tab(life.pirate_encounters)
    local visits=owned(p,'zone_visits')
    local loc=require('zone_history_store').counts(visits)
    local tr=tab(owned(p,'travel_roles').tracks)
    local claims,kills=0,0
    for _,record in pairs(tab(tab(p.hunts).records))do
        local r=tab(record);claims=claims+n(r.claims);kills=kills+n(r.kills)
    end
    local wins,losses=0,0
    for _,run in ipairs(tab(tab(p.bcnm).runs))do
        local r=tab(run)
        if r.result=='win' then wins=wins+1 elseif r.result=='loss' then losses=losses+1 end
    end
    local deaths,revivals,bloodwarps=0,0,0
    local jobs=tab(owned(p,'job_life').by_job)
    for job=1,18 do
        local j=tab(jobs[tostring(job)])
        deaths=deaths+n(j.deaths);revivals=revivals+n(j.revivals);bloodwarps=bloodwarps+n(j.bloodwarps)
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
            {name='Combat',rows={
                row('Tracked defeats',tab(tab(p.monsters).cycle).total),row('Personal NM claims',claims),
                row('NM victories',kills),row('BCNM wins',wins)..' | '..row('Losses',losses),
                row('Deaths',deaths)..' | '..row('Revivals',revivals)..' | '..row('Blood warps',bloodwarps),
            }},
            {name='Travel',rows={
                row('Unique zones',loc.zones)..' | '..row('Known regions',loc.regions),
                row('Boat boardings',l.boats)..' | '..row('Pirate encounters',n(pirates['227'])+n(pirates['228'])),
                row('Teleports received',tab(tr.teleport_receiver).credits)..' | '..row('Warp II received',tab(tr.warp_receiver).credits),
                row('Warp self-casts',tab(tr.warp_self).casts)..' | '..row('Warp items used',(require('warp_item_uses').view(c,true))),
            }},
            {name='Money & trade',rows={
                row('Recorded gil in',commerce.flow_in)..' | '..row('Recorded gil out',commerce.flow_out),
                row('Successful deals',commerce.successful),row('Denied AH bids',trade.ah_denied),
            }},
            {name='Everyday',rows={
                row('NPC interactions',l.npc_talk)..' | '..row('Door interactions',l.doors),
                row('Chocobo visits',l.chocobo_pet)..' | '..row('Paid rentals',tab(p.taxi).rentals),
                row('Jugs used',pets.jug)..' | '..row('Pet food used',pets.petfood),
            }},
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
