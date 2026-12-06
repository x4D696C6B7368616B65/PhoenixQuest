-- Cosmetic specializations derive from existing evidence, without a second XP payout.
local R=require('mog_rank');local E=require('reward_eligibility');local L=require('legendary_activity_data');local M={}
M.order={'cycle','nm','helm','mining','logging','harvesting','excavation','fishing','digging','chocobo','buyer','petting_zoo','craft','collector','joblevels'}
local common={0,10,40,120,350,900,2500}
local function track(name,color,titles,thresholds,note)return {name=name,color=color,titles=titles,thresholds=thresholds or common,note=note}end
M.data={
 joblevels=track('Job levels',{.86,.55,.96},{'Two-Week Notice','Between Careers'},{150,350},'Sum of highest verified levels across all 18 supported jobs, counted once per job. Saved verified history counts. Switching jobs and current main/sub levels add nothing; cosmetic only, no extra or retroactive XP.'),
 nm=track('NM hunting',{.94,.34,.29},{'Trail Scout','Bounty Hunter','Notorious Slayer','Bloodstalker','Dreadhunter','Apex Predator','Godslayer'},{0,150,600,1500,4000,10000,25000},'Unboosted first-victory and daily personal-claim bounty points. Repeated claims cannot farm rank.'),
 helm=track('HELM',{.40,.84,.48},{'Field Hand','Resource Scout','Trail Harvester','Ironwild Warden','Wilds Reaver','Primal Titan','Worldbreaker'},nil,'Confirmed mining, logging, harvesting and excavation successes combined.'),
 mining=track('Mining',{.47,.71,.94},{'Stone Seeker','Copper Prospector','Iron Delver','Mythril Breaker','Darksteel Warlord','Adamant Reaver','Earthshatterer'},nil,'Confirmed mining successes.'),
 logging=track('Logging',{.52,.77,.35},{'Twig Gatherer','Timber Scout','Woodcutter','Cedar Warden','Ebony Reaver','Ironwood Executioner','Elderbane'},nil,'Confirmed logging successes.'),
 harvesting=track('Harvesting',{.55,.92,.68},{'Seed Seeker','Herb Gatherer','Field Reaper','Briar Warden','Thornlord','Bloodbloom','Grim Reaper'},nil,'Confirmed harvesting successes.'),
 excavation=track('Excavation',{.89,.64,.37},{'Dust Sifter','Bone Seeker','Relic Digger','Ruinwalker','Relic Marauder','Cryptbreaker','Graveborn'},nil,'Confirmed excavation successes.'),
 fishing=track('Fishing',{.29,.78,.94},{'Bank Angler','Pond Fisher','Fishmonger','Storm Angler','Deepwater Reaver','Abyssal Dreadnought',"Leviathan's Bane"},nil,'Successful fishing actions, independent of fish quantity and the daily XP allowance.'),
 digging=track('Chocobo digging',{.94,.75,.31},{'Scratch Scout','Buried Finder','Trail Digger','Treasure Beak','Golden Talon','Earthwing Marauder','Gilded Revenant'},nil,'Confirmed successful chocobo digs.'),
 chocobo=track('Chocobo activity',{1,.84,.34},{'Feather Friend','Trail Rider','Chocobo Ranger','Talon Captain','Sunfire Cavalier','Skyfire Marshal','Hellrider'},nil,'Paid rentals plus successful digs; each distinct egg variety collected adds 10 points.'),
 buyer=track('Chocobo rentals',{1,.62,.36},{'Stable Visitor','Regular Rider','Stable Patron','Feather Financier','Stable Magnate','Chocobo Tycoon','Gilded Baron'},{0,3,10,30,75,150,300},'Confirmed paid chocobo rentals. Owning an egg is collection credit, not proof of a purchase.'),
 petting_zoo=track('Petting Zoo',{.95,.74,.32},{'Birdwatcher','First Feather','Small Flock','Feather Collector','Petting Zoo'},{0,1,2,3,5},'Chocobos met through direct interaction and a matching server response. Only observed birds count; revisits, rentals, handlers and eggs add no unique birds. Cosmetic collection titles and themes only; no extra XP.'),
 craft=track('Crafting',{.77,.56,.96},{'Workshop Visitor','Crystal Dabbler','Skilled Artisan','Guild Artisan','Runeforge Artisan','Starforge Master','Hellforged'},{0,20,80,180,320,500,700},'Sum of highest whole craft skills, excluding fishing. Existing verified skill history counts.'),
 collector=track('Treasures & relics',{.98,.72,.80},{'Keepsake Keeper','Treasure Seeker','Curio Collector','Relic Warden','Gilded Marauder','Relic Reaver','Vaultbreaker'},{0,150,500,1500,4000,10000,25000},'Permanent collection points. Item families retain their highest milestone.'),
 cycle=track('Monster Slayer',{.65,.32,1},{'Ashwalker','Chain Reaver','Dusk Harbinger','Fatebreaker','Void Reaper','Eclipse Executioner','Endless Reckoning'},{25,100,300,750,1500,3000,6000},'Defeat tracked monsters.'),
}
-- Travel cosmetics use lifetime confirmed arrivals and unique destinations;
-- none of these derived tracks mints XP.
M.travel_keys={zoning='arrivals',zonevisitor='zones',regionvisitor='regions'}
local travel_names={zoning='Travel arrivals',zonevisitor='Zone visitor',regionvisitor='Known regions observed'}
local travel_colors={zoning={.38,.78,.94},zonevisitor={.42,.85,.64},regionvisitor={.91,.70,.39}}
for _,key in ipairs({'zoning','zonevisitor','regionvisitor'})do
    local titles,thresholds={},{}
    for _,rung in ipairs(require('zone_visits').ladders[M.travel_keys[key]])do thresholds[#thresholds+1]=rung[1];titles[#titles+1]=rung[2]end
    M.order[#M.order+1]=key
    M.data[key]=track(travel_names[key],travel_colors[key],titles,thresholds,
        key=='zoning' and 'Confirmed arrivals while observed online. Repeated journeys advance titles after the zoning XP cap; login and reload add nothing.' or
        key=='zonevisitor' and 'Unique eligible zones recorded from observed travel or verified server history. Visiting a zone does not prove any quest or travel unlock; cosmetic only, no extra or historical XP.' or
        'Unique known regions derived from eligible observed zones and verified server history using the pinned source map. Unknown regions add no region credit; cosmetic only, no extra or historical XP.')
    M.data[key].hidden=true
end
M.data.regionvisitor.palettes=require('region_reward_data').palettes
-- Trail Markings: cosmetic progression from observed interactions and confirmed zoning.
-- Hourglass-dependent titles intentionally withheld until inventory ownership can be verified.
local trail_tracks={
 trail_checks=track('Trail Markings',{.68,.57,.94},{'Trail Curious','Markings Inspector','Trailblazer','Veil Seeker'},{1,5,15,40},'Observed Trail Markings interactions; no response is required. Does not prove hourglass ownership.'),
 trail_unique=track('Unique Trail Markings',{.53,.84,.92},{'First Mark','Trail Surveyor','Markings Cartographer'},{1,3,6},'Distinct Trail Markings observed by zone and server entity ID.'),
 dynamis_entries=track('Dynamis Entries',{.70,.60,.98},{'Hourglass Hero','Echoes of Dynamis','Beyond the Veil'},{1,5,25},'Confirmed Dynamis zoning shortly after an observed Trail Markings interaction; not inferred from examination alone.'),
 dynamis_zones=track('Dynamis Zones',{.60,.76,.98},{'Veil Walker','Dynamis Pathfinder','Void Cartographer'},{1,4,8},'Distinct Dynamis destinations confirmed following Trail Markings interactions.'),
}
for _,key in ipairs({'trail_checks','trail_unique','dynamis_entries','dynamis_zones'})do M.order[#M.order+1]=key;M.data[key]=trail_tracks[key] end
M.data.joblevels.hidden=true
for _,key in ipairs(require('travel_roles_data').order)do M.order[#M.order+1]=key;M.data[key]=require('travel_roles_data').tracks[key]end
for _,key in ipairs(require('life_data').order)do M.order[#M.order+1]=key;M.data[key]=require('life_data').tracks[key]end
for _,order in ipairs({require('social_data').chat_order,require('social_data').pet_order})do for _,key in ipairs(order)do M.order[#M.order+1]=key;M.data[key]=require('social_data').tracks[key]end end
M.order[#M.order+1]='ryan';M.data.ryan=require('pet_legacy').track
for _,key in ipairs(require('commerce_data').order)do M.order[#M.order+1]=key;M.data[key]=require('commerce_data').tracks[key]end
M.order[#M.order+1]='parse';M.data.parse=require('party_parse').track
M.order[#M.order+1]='signet';M.data.signet=require('signet_data')
-- Freeze every legacy visual denominator, including tracks without additions.
for key,d in pairs(M.data)do d.legacy_tier_count=d.legacy_tier_count or #d.titles;L.apply(key,d)end
for _,key in ipairs(L.new_order)do M.order[#M.order+1]=key;M.data[key]=L.new_tracks[key]end
M.order[#M.order+1]='sanction';M.data.sanction=require('sanction_data')
function M.threshold(key,index)
    local d=M.data[key];return d and E.threshold(d.thresholds[index],index)
end
function M.earned(c,key)
    -- Existing definitions are immutable catalog metadata, not owner evidence.
    -- Discover missing synth keys lazily; do not re-sort all receipts per tier lookup.
    if type(key)=='string' and key:match('^synth_') and not M.data[key]then require('craft_cosmetics').register(M,c)end
    local d=M.data[key];return d and E.tier(d.thresholds,M.count(c,key)) or 0
end
function M.available(c,key)return M.earned(c,key)>0 end

function M.visible(c)require('craft_cosmetics').register(M,c);local out={};for _,key in ipairs(M.order)do if M.available(c,key)then out[#out+1]=key end end;return out end
function M.ensure(c)
    require('craft_cosmetics').register(M,c)
    local p=R.ensure(c);if type(p.activities)~='table'then p.activities={}end
    local a=p.activities;if type(a.tracks)~='table'then a.tracks={}end
    for _,key in ipairs(M.order)do
        local t=a.tracks[key];if type(t)~='table'then t={};a.tracks[key]=t end
        if type(t.show)~='table' or type(t.show[1])~='boolean'then t.show={key=='nm'}end
        if type(t.palette)~='number' or t.palette%1~=0 or t.palette<0 or t.palette>#M.data[key].titles then t.palette=0 end
    end
    if a.title_revision~=1 and a.title_revision~=2 then
        local selected=M.data[a.active] and a.tracks[a.active].show[1] and a.active or nil
        if not selected then
            for _,key in ipairs(M.order)do if key~='nm' and a.tracks[key].show[1]then selected=key;break end end
        end
        a.title_explicit=selected~=nil
        selected=selected or (a.tracks.nm.show[1] and 'nm' or nil)
        a.title_choice=selected or false;a.title_revision=1
        for _,key in ipairs(M.order)do a.tracks[key].show[1]=key==selected end
    end
    if a.legacy_revision~=1 then
        if M.available(c,'ryan') and a.tracks.charm.title_index==4 then
            if a.title_choice=='charm'then a.title_choice='ryan' end
            if a.title_echo=='charm'then a.title_echo='ryan' end
            if a.active=='charm'then a.active='ryan' end
            a.tracks.ryan.show[1]=a.title_choice=='ryan' or a.title_echo=='ryan'
            a.tracks.charm.show[1]=a.title_choice=='charm' or a.title_echo=='charm'
            a.tracks.charm.title_index=nil
        end
        a.legacy_revision=1
    end
    if a.title_choice~=false and not M.data[a.title_choice]then a.title_choice=false;a.title_explicit=false end
    if a.title_revision~=2 then a.title_echo=false;a.title_revision=2 end
    if not a.title_choice or not M.data[a.title_echo] or a.title_echo==a.title_choice then a.title_echo=false end
    if type(a.title_display)~='number' or a.title_display%1~=0 or a.title_display<1 or a.title_display>3 then a.title_display=3 end
    if a.title_choice and not M.available(c,a.title_choice)then a.tracks[a.title_choice].show[1]=false;a.title_choice=false;a.title_explicit=false end
    if a.title_echo and not M.available(c,a.title_echo)then a.tracks[a.title_echo].show[1]=false;a.title_echo=false end
    if not a.title_choice then a.title_echo=false end
    if a.active and a.active~='combo' and not M.available(c,a.active)then a.active=nil end
    if a.active=='combo' and not a.title_echo then a.active=a.title_choice or nil end
    return a
end
function M.set_title(c,key,shown)
    if not M.available(c,key) or type(shown)~='boolean'then return false end
    local a=M.ensure(c)
    if shown then
        if not a.title_explicit then a.title_choice=false;a.title_echo=false end
        if not a.title_choice then a.title_choice=key
        elseif a.title_choice~=key and a.title_echo~=key then a.title_echo=key end
        a.title_explicit=true
    elseif a.title_choice==key then a.title_choice=a.title_echo;a.title_echo=false
    elseif a.title_echo==key then a.title_echo=false end
    if not a.title_choice then a.title_explicit=false end
    for _,name in ipairs(M.order)do a.tracks[name].show[1]=name==a.title_choice or name==a.title_echo end
    if a.active=='combo' and not a.title_echo then a.active=a.title_choice or nil end
    return true
end
function M.swap_titles(c)
    local a=M.ensure(c);if not a.title_echo then return false end
    a.title_choice,a.title_echo=a.title_echo,a.title_choice;return true
end
function M.combo(c)
    local a=M.ensure(c)
    if not a.title_choice or not a.title_echo then return end
    local v=require('activity_combo').view(M.view(c,a.title_choice),M.view(c,a.title_echo))
    if v then v.mode=a.title_display end;return v
end
function M.journal_title(c)
    local a=M.ensure(c);local key=a.title_choice
    if not key or not a.tracks[key].show[1]then return end
    local v=M.combo(c) or M.view(c,key)
    if a.title_explicit or (v.count or 0)>0 then return v end
end
function M.count(c,key)
    if key=='signet'then return require('signet_activity').count(c)end
    if key=='sanction'then return require('sanction_activity').count(c)end
    if require('legendary_activity_metrics').supports(key)then return require('legendary_activity_metrics').count(c,key)end
    if require('travel_roles_data').tracks[key]then return require('travel_roles').count(c,key)end
    if key=='petting_zoo'then return require('chocobo_interactions').unique_count(c) end
    if type(key)=='string' and key:match('^synth_')then return require('craft_cosmetics').count(c,key) end
    if M.travel_keys[key]then return require('zone_visits').summary(c).counts[M.travel_keys[key]] end
    if trail_tracks[key]then
        local d=require('trail_markings').view(c,type(c.mog_rank)=='table' and c.mog_rank.owner)
        if key=='trail_checks'then return d.checks or 0 end
        if key=='dynamis_entries'then return d.entries or 0 end
        local map=key=='trail_unique' and d.unique or d.entered
        local n=0;for _,seen in pairs(type(map)=='table' and map or {})do if seen then n=n+1 end end
        return n
    end
    if key=='joblevels'then return require('mastery').job_level_total(c) end
    if key=='parse'then return require('party_parse').ensure(c).points end
    if require('commerce_data').tracks[key]then return require('commerce').count(c,key)end
    if key=='ryan'then return require('pet_journal').ensure(c).counts.charm end
    if require('social_data').tracks[key]then
        local chat=require('chat_journal').ensure(c).counts
        return chat[key] or require('pet_journal').ensure(c).counts[key] or 0
    end
    if require('life_data').tracks[key]then return require('life_journal').count(c,key)end
    local p=R.ensure(c);local g=p.gathering and p.gathering.counts or {};local rentals=p.taxi and p.taxi.rentals or 0
    if key=='nm'then return p.hunts and p.hunts.rank_points or 0
    elseif key=='cycle'then return p.monsters and p.monsters.cycle and p.monsters.cycle.total or 0
    elseif key=='helm'then return (g.mining or 0)+(g.logging or 0)+(g.harvesting or 0)+(g.excavation or 0)
    elseif key=='buyer'then return rentals
    elseif key=='chocobo'then
        local eggs=0;local items=p.trophies and p.trophies.items or {}
        for _,e in ipairs(require('chocobo_data').eggs)do if items[tostring(e.id)]then eggs=eggs+1 end end
        return rentals+(g.digging or 0)+10*eggs
    elseif key=='collector'then return p.trophies and p.trophies.points or 0
    elseif key=='craft'then local total=0;for id=1,8 do total=total+(p.mastery and p.mastery.craft and p.mastery.craft[tostring(id)] or 0)end;return total
    end
    return g[key] or 0
end
function M.measure(key,n)
    return key=='linkshell' and require('life_data').time(n) or tostring(n)
end
function M.color(key,index)
    local descriptor=M.data[key] or require('craft_cosmetics').fixed[key]
    local custom=descriptor and descriptor.palettes and descriptor.palettes[index]
    if custom then return {custom[1],custom[2],custom[3],1}end
    if key=='signet'then local p=require('signet_data').palettes[index] or require('signet_data').color;return {p[1],p[2],p[3],1}end
    if key=='sanction'then local p=require('sanction_data').palettes[index] or require('sanction_data').color;return {p[1],p[2],p[3],1}end
    if key=='ryan'then return require('pet_legacy').color(index)end
    local d=M.data[key] or require('craft_cosmetics').fixed[key];local size=math.max(1,d.legacy_tier_count or #d.titles);local lift=(math.min(index,size)-1)/math.max(1,size-1)*.45;local c={}
    for n=1,3 do c[n]=d.color[n]+(1-d.color[n])*lift end;c[4]=1;return c
end
function M.view(c,key)
    local d=M.data[key];if not d then return end
    local t=M.ensure(c).tracks[key];local count=M.count(c,key);local earned=M.earned(c,key)
    local index=earned;local preview=false
    if type(t.title_index)=='number' and t.title_index%1==0 and t.title_index>=1 and t.title_index<=earned then index=t.title_index end
    if R.author(c) and type(t.preview)=='number' and t.preview%1==0 and t.preview>=1 and t.preview<=#d.titles then index=t.preview;preview=index~=earned end
    local palette=t.palette>0 and t.palette<=earned and t.palette or index
    local next_value=d.thresholds[earned+1] and M.threshold(key,earned+1);local floor=earned>0 and M.threshold(key,earned) or 0
    return {key=key,name=index>0 and d.titles[index] or 'No title earned yet',count=count,index=index,earned=earned,preview=preview,color=palette>0 and M.color(key,palette) or E.neutral,
        remaining=next_value and next_value-count,fraction=next_value and math.max(0,(count-floor)/(next_value-floor)) or 1,record=t}
end
-- Check authority again at mutation time, not only when the Forge UI opened.
function M.set_preview(c,key,index)
    if not R.author(c)then return false end
    local d=M.data[key];if not d then return false end
    if index~=nil and (type(index)~='number' or index%1~=0 or index<1 or index>#d.titles)then return false end
    local record=M.ensure(c).tracks[key];if record.preview==index then return false end
    record.preview=index;return true
end
function M.set_title_rank(c,key,index)
    local v=M.view(c,key)
    if not v or type(index)~='number' or index%1~=0 or index<1 or index>v.earned then return false end
    if not M.set_title(c,key,true)then return false end
    v.record.title_index=index;return true
end
function M.set_theme(c,key,index)
    if key=='combo' then
        if index~=0 or not M.combo(c)then return false end
        local a=M.ensure(c);a.active=key;R.end_preview(c);R.ensure(c).theme[1]=0
        if R.ensure(c).taxi then R.ensure(c).taxi.theme={false}end
        return true
    end
    local v=M.available(c,key) and M.view(c,key);if not v or type(index)~='number' or index%1~=0 or index<0 or index>#M.data[key].titles or index>v.earned then return false end
    local a=M.ensure(c);a.active=key;v.record.palette=index;R.end_preview(c);R.ensure(c).theme[1]=0
    if R.ensure(c).taxi then R.ensure(c).taxi.theme={false}end
    return true
end
function M.active_color(c)
    local key=M.ensure(c).active;local v=key=='combo' and M.combo(c) or key and M.view(c,key);return v and v.color
end
-- Goal projection is deliberately separate from earned/selectable and preview views.
function M.badge_index(key,index)
    local d=M.data[key] or require('craft_cosmetics').fixed[key]
    if not d then return 1 end
    local size=math.max(1,d.legacy_tier_count or #d.titles)
    if d.legacy_tier_count==0 then return 9 end
    return 1+math.floor((math.max(1,math.min(index,size))-1)*8/math.max(1,size-1))
end
function M.combo_max(a,b)return require('activity_combo').max(a,b)end
local function goal_source(c,key)
    local d=M.data[key] or require('craft_cosmetics').fixed[key]
    local item=type(key)=='string' and key:match('^synth_item:(%d+)$')
    if item then
        local p=type(c)=='table' and c.mog_rank;local h=type(p)=='table' and p.craft_history
        local row=type(h)=='table' and type(h.items)=='table' and h.items[item]
        if type(row)~='table' or not E.positive(row.success) or row.success<1 then return end
        if not d then
            require('craft_cosmetics').register(M,c,true);d=M.data[key]
        end
        return d,row.success
    end
    if not d or (d.goal_visibility~='public' and d.goal_visibility~='discovered') then return end
    local detached=require('reward_mastery_data').project(c)
    local count=M.count(detached,key)
    if type(count)~='number' or count~=count or count<0 or count==math.huge then count=0 end
    if d.goal_visibility=='discovered' and not E.positive(count)then return end
    return d,count
end
local function goal(d,key,index,count)
    if type(index)~='number' or index%1~=0 or index<1 or index>#d.titles then return end
    local target=E.threshold(d.thresholds[index],index);local earned=E.tier(d.thresholds,count)
    return {key=key,index=index,name=d.titles[index],current=count,target=target,
        remaining=math.max(0,target-count),fraction=math.min(1,math.max(0,count/target)),
        completed=index<=earned,earned=earned,unit=d.goal_unit or 'successful observed syntheses',
        legendary=index>(d.legacy_tier_count or #d.titles),next=index==earned+1,
        display_divisor=d.goal_display_divisor,display_unit=d.goal_display_unit,provenance=d.goal_provenance}
end
function M.goal_keys(c)
    require('craft_cosmetics').register(M,c,true)
    local out={};local detached
    local p=type(c)=='table' and c.mog_rank;local h=type(p)=='table' and p.craft_history
    local items=type(h)=='table' and type(h.items)=='table' and h.items or {}
    for _,key in ipairs(M.order)do
        local d=M.data[key];local item=key:match('^synth_item:(%d+)$');local allowed
        if item then local row=items[item];allowed=type(row)=='table' and E.positive(row.success) and row.success>=1
        elseif d.goal_visibility=='public'then allowed=true
        elseif d.goal_visibility=='discovered'then
            detached=detached or require('reward_mastery_data').project(c)
            allowed=E.positive(M.count(detached,key))
        end
        if allowed then out[#out+1]=key end
    end
    return out
end
function M.goal_view(c,key,index)
    local d,count=goal_source(c,key);if not d then return end
    return goal(d,key,index,count)
end
function M.goal_list(c,key)
    local out={};local d,count=goal_source(c,key);if not d then return out end
    for index=1,#d.titles do out[index]=goal(d,key,index,count)end
    return out
end
return M
