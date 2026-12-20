-- Seasonal opportunities are not quest journal flags. Provenance is in packaged notes.
local I=require('inventory')
local P=require('preferences')
local Routes=require('travel_routes_data')
local M={definitions={}}
M.events={
    {id='summer',name='Summerfest / Sunbreeze',start=701,finish=831},
    {id='harvest',name='Harvest Festival',start=1001,finish=1031},
    {id='starlight',name='Christmas / Starlight',start=1201,finish=1231},
}
M.event_by_id={};for _,e in ipairs(M.events) do M.event_by_id[e.id]=e end
M.treats={
    {4510,'Acorn Cookie'},{4394,'Ginger Cookie'},{4397,'Cinna-cookie'},
    {4496,'Bubble Chocolate'},{4495,'Goblin Chocolate'},
    {4413,'Apple Pie'},{4488,"Jack-o'-Pie"},{4421,'Melon Pie'},
    {4563,'Pamama Tart'},{4446,'Pumpkin Pie'},{4414,'Rolanberry Pie'},
    {4406,'Baked Apple'},{4502,'Marron Glace'},{4393,'Orange Kuchen'},{4270,'Sweet Rice Cake'},
}
M.activities={
    {key='seasonal:harvest_treats',name='Harvest Festival: treats and staves',
     location="Costumed residents | South / North San d'Oria, Bastok Mines / Markets, Windurst Waters / Woods",
     caution='Trade one mapped treat at a time. Rewards are random; there is no guaranteed cookie count. For upgrades, equip only the matching normal event item, so another event headpiece or staff does not take priority.',
     steps={
        {id='event',title='Find a participating costumed resident',note='Confirm the event is running on Phoenix. A seasonal calendar or an item in your bag does not establish availability.'},
        {id='prepare',title='Put treats in Inventory; leave a free slot',note='Use Acorn, Ginger or Cinna-cookies. Other mapped sweets are alternatives, not a full shopping list.'},
        {id='normal',title='Trade treats for the four normal rewards',note='Collect Trick Staff, Trick Staff II, Pumpkin Head and Pumpkin Head II. Unequip normal event gear when seeking another normal reward; wearing it can select an upgrade instead.'},
        {id='upgrade',title='Equip each normal reward and trade for its upgrade',note='Trick Staff -> Treat Staff; Trick Staff II -> Treat Staff II; Pumpkin Head -> Horror Head; Pumpkin Head II -> Horror Head II. Ownership alone does not satisfy an equipment check. Repeat attempts may be needed.'},
     },
     rewards={
        {17565,'Trick Staff'},{17587,'Trick Staff II'},
        {13916,'Pumpkin Head'},{15176,'Pumpkin Head II'},
        {17566,'Treat Staff',17565},{17588,'Treat Staff II',17587},
        {13917,'Horror Head',13916},{15177,'Horror Head II',15176},
     }},
    {key='seasonal:harvest_cloaks',name='Harvest Festival: Eerie Cloaks',
     warning='Cloak route needs confirmation on Phoenix.',
     location='Field Moogle | West Ronfaure (I-6) / East Ronfaure (G-6)',
     caution='This is a separate battle activity. Confirm that Phoenix offers Pyracmon. Wear the normal cloak for the repeat run; whether carrying it is sufficient and the 11-bat upgrade condition still need confirmation on Phoenix.',
     steps={
        {id='accept',title='Ask the field Moogle about Pyracmon',note='Accept the level-1 event restriction if the Moogle offers this activity.'},
        {id='bats',title='Defeat Wraith Bats for the first run',note='Defeat 1-30 bats to build the event light-damage bonus, capped at 30. Confirm these conditions on Phoenix.'},
        {id='enlight',title='Return to the Moogle for Enlight',note='Ask to fight Pyracmon.'},
        {id='win',title='Defeat Pyracmon and claim Eerie Cloak',note='Return to the Moogle after the win; record the reward separately below.'},
        {id='repeat',title='Wear Eerie Cloak and accept another run',note='Wear the normal cloak before accepting another run. Whether carrying it is sufficient still needs confirmation on Phoenix.'},
        {id='hq_bats',title='Defeat at least 11 Wraith Bats',note='The 11-bat requirement still needs confirmation on Phoenix.'},
        {id='hq_enlight',title='Collect Enlight again',note='Return to the field Moogle before fighting.'},
        {id='hq_win',title='Defeat Pyracmon and claim Eerie Cloak +1',note='Return to the Moogle and record the reward.'},
     },
     rewards={{11300,'Eerie Cloak'},{11301,'Eerie Cloak +1',11300}}},
    {key='seasonal:harvest_pitchforks',name='Harvest Festival: Pitchforks',
     warning='Era route; Phoenix reward triggers need confirmation.',
     location="South San d'Oria L-7 bomb canopy (normal); Bastok Markets G-4 bomb canopy (+1)",
     summary='Costume pair | at least two party members',
     caution='The costume-pair hints are mapped, but the canopy rewards and Goblin transformation need an in-game check. Leave a free Inventory slot. These checkboxes do not detect costumes or event completion.',
     steps={
        {id='partner',title='Party with a partner; confirm the event works',note='At least two party members need the appropriate costumes together. Bring several types of accepted sweets.'},
        {id='costumes',title='South Sandy: get Ghost and Skeleton costumes',note='One partner needs each costume. Trade individual sweets to participating costumed residents. Costume assignment on Phoenix may differ from the era NPC lists.'},
        {id='normal',title='Stand together beneath the L-7 bomb canopy',note='Near the Residential Area. Keep both costumes active and confirm each player receives Pitchfork.'},
        {id='travel',title='Both equip Pitchfork; travel to another nation',note='Choose a nation where neither player earned the normal fork. Both need the normal Pitchfork equipped; +1 does not substitute.'},
        {id='goblins',title='Get Goblin costumes while wearing the forks',note='Seek the costume associated with each player\'s citizenship: Windurst = Yagudo; Bastok = Quadav; San d\'Oria = Orc. The era upgrade route changes this to Goblin. Phoenix transformation is unconfirmed.'},
        {id='upgrade',title='Bastok Markets: stand together at G-4',note='Use the bomb canopy by the Port Bastok bridge while both are Goblins. Record Pitchfork +1 only after receiving it.'},
     },
     rewards={{18102,'Pitchfork'},{18103,'Pitchfork +1',18102}}},
}
for _,a in ipairs(M.activities) do a.event='harvest' end
local function location(city,zone_id,zone,where) return {city=city,zone_id=zone_id,zone=zone,where=where} end
M.activities[1].locations={location('sandoria',230,"Southern San d'Oria",'Participating costumed residents'),location('sandoria',231,"Northern San d'Oria",'Participating costumed residents'),location('bastok',234,'Bastok Mines','Participating costumed residents'),location('bastok',235,'Bastok Markets','Participating costumed residents'),location('windurst',238,'Windurst Waters','Participating costumed residents'),location('windurst',241,'Windurst Woods','Participating costumed residents')}
M.activities[2].locations={location('sandoria',100,'West Ronfaure','Field Moogle (I-6)'),location('sandoria',101,'East Ronfaure','Field Moogle (G-6)'),location('bastok',106,'North Gustaberg','Field Moogle (L-8)'),location('bastok',107,'South Gustaberg','Field Moogle (J-7)'),location('windurst',115,'West Sarutabaruta','Field Moogle (J-8)'),location('windurst',116,'East Sarutabaruta','Field Moogle (G-11)')}
M.activities[3].locations={location('sandoria',230,"Southern San d'Oria",'Bomb canopy (L-7), near the Residential Area')}
for _,s in ipairs(M.activities[3].steps) do
    if s.id=='travel' or s.id=='goblins' or s.id=='upgrade' then s.locations={location('bastok',235,'Bastok Markets','Bomb canopy (G-4), by the Port Bastok bridge')} end
end
for _,a in ipairs(require('seasonal_extra')) do
    a.warning='Era event route; Phoenix availability and rewards need checking.'
    a.caution='Calendar reminders do not detect spawned NPCs or event completion. Use the current Phoenix event instructions if they differ.'
    local places={};for _,p in ipairs(a.locations) do places[#places+1]=p.where..' | '..p.zone end
    a.location=table.concat(places,'; ');M.activities[#M.activities+1]=a
end
-- Collection evidence uses the existing inventory snapshot, including WR8.
-- Owning an item does not create a reward claim or grant XP.
local collection_ids={}
for _,a in ipairs(M.activities)do
 for _,reward in ipairs(a.rewards)do collection_ids[reward[1]]=true end
end
function M.collection_count(counts)
 if type(counts)~='table' then return nil end
 local n=0
 for id in pairs(collection_ids)do
  if type(counts[id])=='number' and counts[id]>0 then n=n+1 end
 end
 return n
end
M.by_key={}
for _,a in ipairs(M.activities) do M.by_key[a.key]=a end
local treats={};local names={}
for _,r in ipairs(M.treats) do treats[tostring(r[1])]=1;names[r[1]]=r[2] end
M.definitions['seasonal:harvest_treats']={kind='event',event='seasonal',
    name=M.activities[1].name,mode='any',repeatable=true,relationship_only=true,
    items=treats,names=names,
    note='Seasonal use: trade one accepted treat to a participating costumed resident during Harvest Festival. Random normal rewards; equip the matching normal item for its upgrade. Event availability and equipment are not read.'}
local date_fields={'start','finish'}
local toggle_defaults={automatic=true,adjacent=true}
local month_days={31,29,31,30,31,30,31,31,30,31,30,31}
local availability_modes={[0]=true,[1]=true,[2]=true}
function M.ensure(c)
    c.seasonal=type(c.seasonal)=='table' and c.seasonal or {};local p=c.seasonal
    p.activities=type(p.activities)=='table' and p.activities or {}
    if not M.by_key[p.selected] then p.selected=M.activities[1].key end
    if type(p.availability)~='table' or (p.availability[1]~=0 and p.availability[1]~=1 and p.availability[1]~=2) then p.availability={0} end
    p.events=type(p.events)=='table' and p.events or {}
    p.dismissed=type(p.dismissed)=='table' and p.dismissed or {}
    for _,e in ipairs(M.events) do
        local v=type(p.events[e.id])=='table' and p.events[e.id] or {};p.events[e.id]=v
        if e.id=='harvest' then v.availability=p.availability
        elseif type(v.availability)~='table' or not availability_modes[v.availability[1]] then v.availability={0} end
        for _,k in ipairs(date_fields) do
            if type(v[k])~='table' or not M.valid_date(v[k][1]) then v[k]={e[k]} end
        end
    end
    for k,v in pairs(toggle_defaults) do if type(p[k])~='table' or type(p[k][1])~='boolean' then p[k]={v} end end
    if type(p.auto_limit)~='table' or type(p.auto_limit[1])~='number' or p.auto_limit[1]%1~=0 or p.auto_limit[1]<1 or p.auto_limit[1]>4 then p.auto_limit={2} end
    return p
end
function M.valid_date(value)
    if type(value)~='number' or value~=value or value%1~=0 then return false end
    local month,day=math.floor(value/100),value%100
    return month>=1 and month<=12 and day>=1 and day<=month_days[month]
end
-- Derive the Japan calendar day from epoch seconds. The Lua host can
-- return an incomplete os.date table, so do not index it in the HUD.
local calendar_day,calendar_date,calendar_year
local function japan_date(now)
    if now==nil then now=os.time() end
    if type(now)~='number' or now~=now or now< -11644473600 or now>=253402300800 then return end
    local day=math.floor((now+9*3600)/86400)
    if day==calendar_day then return calendar_date,calendar_year end
    -- Whole Gregorian 400-year cycles always have the same day count.
    local cycles=math.floor(day/146097)
    local year,left=1970+cycles*400,day-cycles*146097
    local function leap(y) return y%4==0 and (y%100~=0 or y%400==0) end
    local span=leap(year) and 366 or 365
    while left>=span do
        left=left-span;year=year+1;span=leap(year) and 366 or 365
    end
    local month=1
    while month<=12 do
        local days=month_days[month]-(month==2 and span==365 and 1 or 0)
        if left<days then break end
        left=left-days;month=month+1
    end
    calendar_day,calendar_date,calendar_year=day,month*100+left+1,year
    return calendar_date,calendar_year
end
function M.calendar(c,event,now)
    local e=M.event_by_id[event];if not e then return false,'Unmapped season' end
    local date,japan_year=japan_date(now)
    if not date then return false,'Calendar unavailable' end
    local s=M.ensure(c).events[event];local start,finish=s.start[1],s.finish[1]
    local inside=start<=finish and date>=start and date<=finish or start>finish and (date>=start or date<=finish)
    local year=start>finish and date<=finish and japan_year-1 or japan_year
    local mode=s.availability[1]
    if mode==2 then return false,'Inactive (your confirmation)',year end
    if not inside then return false,'Outside reminder dates',year end
    return true,mode==1 and 'Active (your confirmation)' or 'Seasonal check-in; event not confirmed',year
end
function M.dismiss(c,key,on,now)
    local a=M.by_key[key];if not a then return false end
    local _,_,year=M.calendar(c,a.event,now)
    if on and not year then return false end
    M.ensure(c).dismissed[key]=on and year or nil;return true
end
local approach={[100]='sandoria',[101]='sandoria',[106]='bastok',[107]='bastok',[115]='windurst',[116]='windurst',[114]='rabao',[125]='rabao'}
function M.destination(a,step,zone,wide)
    local locations=step and step.locations or a.locations or {}
    local city=Routes.city_by_zone[zone] or (zone==247 and 'rabao')
    local best,scope
    for _,p in ipairs(locations) do
        local rank=p.zone_id==zone and 0 or city==p.city and 1 or wide and approach[zone]==p.city and 2 or nil
        if rank and (not scope or rank<scope) then best=p;scope=rank end
    end
    return best and (best.where..' | '..best.zone) or nil,scope
end
function M.record(c,key)
    if not M.by_key[key] then return nil end
    local p=M.ensure(c);local r=type(p.activities[key])=='table' and p.activities[key] or {}
    p.activities[key]=r;r.steps=type(r.steps)=='table' and r.steps or {};r.rewards=type(r.rewards)=='table' and r.rewards or {}
    r.tracked=r.tracked==true;return r
end
function M.track(c,key,value)
    local r=M.record(c,key);if not r then return false end;r.tracked=value==true;return true
end
function M.mark_step(c,key,id,value)
    local a=M.by_key[key];if not a then return false end
    for _,s in ipairs(a.steps) do if s.id==id then
        local r=M.record(c,key);local changed=(r.steps[id]==true)~=(value==true);r.steps[id]=value==true or nil
        if changed and value==true then require('mog_rank').step(c,key,'event',id)end
        if M.status(c,key,nil).complete then require('mog_rank').event(c,key)end
        return true
    end end
    return false
end
function M.mark_reward(c,key,id,value)
    local a=M.by_key[key];if not a then return false end
    for _,r in ipairs(a.rewards) do if r[1]==id then
        M.record(c,key).rewards[tostring(id)]=value==true or nil
        if value==true then require('mog_rank').seasonal_reward(c,key,id)end
        if M.status(c,key,nil).complete then require('mog_rank').event(c,key)end
        return true
    end end
    return false
end
function M.hints_enabled(c) return M.ensure(c).availability[1]~=2 end
function M.availability(c,event)
    local p=M.ensure(c);local mode=event and p.events[event] and p.events[event].availability or p.availability
    return ({'Availability not checked','Active - your saved confirmation','Inactive - your saved confirmation'})[mode[1]+1]
end
function M.reward_status(c,key,reward,counts)
    local r=M.record(c,key);if not r then return nil end
    local recorded=r.rewards[tostring(reward[1])]==true
    local owned=counts and (counts[reward[1]] or 0)>0 or false
    local main=I.main(counts)
    local in_inventory=main and (main[reward[1]] or 0)>0 or false
    local label=in_inventory and 'In Inventory' or owned and 'Owned outside Inventory' or recorded and 'Manually recorded' or counts and 'Not seen in known bags' or 'Bags unknown'
    if owned and recorded then label=label..' + recorded' end
    return {recorded=recorded,owned=owned,in_inventory=in_inventory,done=recorded or owned,
        locations=I.location(counts,reward[1]),label=label}
end
function M.status(c,key,counts)
    local a=M.by_key[key];if not a then return nil end
    local r=M.record(c,key);local done=0;local next_step
    for _,s in ipairs(a.steps) do if r.steps[s.id]~=true and not next_step then next_step=s end end
    local missing
    for _,reward in ipairs(a.rewards) do
        if M.reward_status(c,key,reward,counts).done then done=done+1 elseif not missing then missing=reward end
    end
    local total,held=0,0;local main=I.main(counts)
    for _,t in ipairs(M.treats) do total=total+(counts and counts[t[1]] or 0);held=held+(main and main[t[1]] or 0) end
    return {activity=a,record=r,tracked=r.tracked,next_step=next_step,missing=missing,
        done=done,total=#a.rewards,complete=not next_step and not missing,
        treats=counts and total or nil,held=main and held or nil,
        summary=done..' / '..#a.rewards..' rewards owned or recorded',
        objective=next_step and next_step.title or missing and ('Collect / record '..missing[2]) or 'Checklist finished'}
end
function M.tracker_rows(c,counts,zone,now)
    local rows,nearby={},{};local p=M.ensure(c)
    for _,a in ipairs(M.activities) do
        local s=M.status(c,a.key,counts)
        local target,scope=M.destination(a,s.next_step,zone,p.adjacent[1])
        local in_season,note,year=M.calendar(c,a.event,now)
        local auto=p.automatic[1] and zone~=nil and target~=nil and in_season and p.dismissed[a.key]~=year
            and s.next_step~=nil and (#a.rewards==0 or s.done<#a.rewards)
        if (s.tracked or auto) and not s.complete and not P.hidden(c,'uses',a.key) then
            local row={id=a.key,key=a.key,kind='seasonal',title=a.name,objective=s.objective,
                location=target or a.location,step_id=s.next_step and s.next_step.id,
                progress=(#a.rewards>0 and s.summary..' | ' or '')..note,scope=scope or 9}
            if auto and not s.tracked then row.automatic=true;nearby[#nearby+1]=row else rows[#rows+1]=row end
        end
    end
    table.sort(nearby,function(a,b)if a.scope~=b.scope then return a.scope<b.scope end;return a.key<b.key end)
    for i=1,math.min(#nearby,p.auto_limit[1]) do nearby[i].auto_order=100+i;rows[#rows+1]=nearby[i] end
    return rows
end
return M
