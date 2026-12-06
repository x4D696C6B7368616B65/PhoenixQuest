-- Short tours render the existing panels with temporary records and observations.
local G=require('gear');local P=require('progression');local T=require('travel');local R=require('mog_rank')
local M={sections={features=true,tasks=true,travel=true,gear=true,progress=true}}
local function allowed(s)
 local D=require('demo_showcase');return s and s==D.live and s.mode=='private' and D.authorized(s)
end
local pages={
    {'daily','Daily / weekly','planner'}, {'enm','ENM cooldowns','recurring_ui'},
    {'shopping','Shopping','shopping'}, {'chocobos','Chocobo care','chocobos_ui'},
    {'seasonal','Seasonal rewards','seasonal_ui'}, {'rings','XP ring recharges','xp_rings_ui'},
    {'fame','Fame','fame_ui'}, {'garden','Gardening','garden_ui'},
    {'skills','Skills & gathering','mastery_ui'}, {'hunts','NM journal','nm_ui'},
    {'treasures','Treasures & relics','trophy_ui'}, {'blue_trophies','Blue Magic trophy room','trophy_ui'}, {'goals','Long-term goals & guild points','progress_goals_ui'},
    {'rank','PhoenixQuest rank','mog_rank_ui'}, {'activities','Activity ranks','activity_ranks_ui'},
    {'taxi','TeleTaxi','tele_taxi_ui'}, {'shares','Shared invitations','quest_share_ui'},
}
local ui_defaults={
    gear_ui={search={''},level_edit={0}},progression_ui={search={''},page=1},travel_ui={search={''}},
    travel_planner_ui={search={''}},recurring_ui={edits={}},progress_goals_ui={edits={}},
    nm_ui={search={''}},trophy_ui={search={''},collected={true},category={0},page=1,page_size=20},
    blue_collection_ui={search={''},view={0},range={0},page=1,page_size=12},
    activity_ranks_ui={selected={2}},quest_share_ui={recipient={''},senders={}},
    invite_sound_ui={name={''}},wait_timers_ui={inputs={}},
}
local function clone(t)
    if type(t)~='table'then return t end
    local out={};for k,v in pairs(t)do out[k]=clone(v)end;return out
end
function M.plan(section)
    if not M.sections[section]then return end
    local frames={}
    local function add(id,label,module,duration,opts)
        local f=opts or {};f.kind='feature';f.id=id;f.label=label;f.module=module;f.duration=duration or 2
        frames[#frames+1]=f
    end
    if section=='features' or section=='tasks'then
        for _,p in ipairs(pages)do add(p[1],p[2],p[3],2)end
    end
    if section=='features' or section=='travel'then
        for n,label in ipairs({'Nearby unlocks','Nearby services','Unlock steps & Kazham keys','Expeditionary Force','All travel services','Destination planner'})do
            add('travel'..n,'Travel | '..label,'travel_ui',3,{travel=n-1,scroll=n==3 and 130 or n==6 and 470 or 0})
        end
    end
    if section=='features' or section=='gear'then
        for n=1,18 do add('job'..n,G.data.jobs[n]..' | Gear progression 1-75','gear_ui',.7,{job=n,scroll=230})end
        for _,entry in ipairs({
            {'notable','Notable upgrades',1,0,0}, {'weapons','Weapon paths & categories',2,1,0},
            {'armor','Armor progression',0,2,0}, {'accessories','Accessory progression',0,3,0},
            {'af','Artifact armor',3,0,0}, {'luxury','Luxury & long-term goals',0,4,0},
            {'owned','Inventory, storage & ownership notes',5,0,0}, {'pinned','Pinned gear in MogJournal',4,0,0},
            {'nextgear','Next ten levels',0,0,2}, {'detail','Item stats, sources & alternatives',0,0,0},
        })do add(entry[1],'Gear | '..entry[2],'gear_ui',2,{job=12,view=entry[3],slot=entry[4],range=entry[5],scroll=290})end
    end
    if section=='features' or section=='gear' or section=='progress'then
        for _,p in ipairs({{12,1,'Gear goals'},{10,2,'BRD songs'},{13,3,'NIN spells & ninjutsu'},
            {16,4,'BLU spell learning'},{18,5,'PUP heads, frames & attachments'}})do
            add('progress'..p[2],'Job progression | '..p[3],'progression_ui',2.4,{progress=p[2],job=p[1],scroll=210})
        end
    end
    local duration=0;for _,f in ipairs(frames)do duration=duration+f.duration end
    local scale=math.min(1,55/duration)
    for _,f in ipairs(frames)do f.duration=f.duration*scale end
    return frames,3+duration*scale
end
local function own(s,id,bag,count)
    local c=s.counts;count=count or 1;c[id]=count;c._locations[id]={[bag]=count}
    if bag==0 then c._main[id]=count end
end
function M.prepare(s)
    if not allowed(s)then return false end
    local c=s.config;local now=os.time();local gear=G.ensure(c)
    s.feature_states={};s.counts={_main={},_locations={},_unavailable={}}
    for name,value in pairs(ui_defaults)do s.feature_states[name]=clone(value)end
    s.feature_states.travel={live={zone=246,level=60,rank=5,nation=2,job=12,subjob=4,sublevel=30,
        homepoint=241,party_here=6,keys={[138]=true,[8]=true,[9]=false},spells={[261]=true}}}
    s.feature_states.progression={live={}}
    s.feature_states.recurring={live={}}
    s.feature_states.recipe_filter={live={Cooking=62,Fishing=38},abilities={}}
    s.feature_states.conquest={owners={},ranks={},seen=nil,nation=2,alliance=nil}
    s.feature_states.xp_rings={live={zone=244,nation=2,at=now,guards={}}}
    s.feature_states.mastery={job=12,job_level=60}
    for n=1,18 do
        local job=G.data.jobs[n];gear.levels[job]=60
        local rows=G.by_job[job]
        if rows[1]then own(s,rows[1].item_id,0)end
        if rows[2]then own(s,rows[2].item_id,8)end
        if rows[3]then gear.manual[rows[3].id]=true end
        if rows[4]then gear.skipped[job..':'..rows[4].id]=true end
    end
    local keys=T.by_id.kazham.key_items
    own(s,keys[1].id,0);own(s,keys[2].id,1);own(s,15762,0);own(s,618,0,12)
    s.counts._xp_instances={{id=15762,bag=0,slot=12,extra=string.char(1,1)..string.rep('\0',22)}}
    for n,r in ipairs(P.data.rows)do
        if r.spell_id then s.feature_states.progression.live[r.spell_id]=n%4==0 end
    end
    require('blue_collection').scan(c,{owner=R.ensure(c).owner},s.feature_states.progression.live,now)
    local prog=P.ensure(c);for _,job in ipairs({'BRD','NIN','BLU','PUP'})do
        for n,r in ipairs(P.by_job[job])do
            if n==1 then prog.tracked[r.id]=job end
            if n==2 and r.item_id then own(s,r.item_id,0)end
            if n==3 and r.kind=='pup'then prog.manual[r.id]=true end
        end
    end
    local travel=T.ensure(c);travel.op_gate={2};travel.outposts['2']={}
    travel.progress.kazham={giddeus=true,ghelsba=true}
    for _,r in ipairs(T.rows)do if r.kind=='outpost' and r.region==6 then travel.outposts['2'][r.id]=true end end
    require('travel_planner').ensure(c).destination=252
    local planner=require('planner');local tasks=planner.ensure(c)
    planner.mark(tasks,'gp','done',now);planner.mark(tasks,'market','skip',now);tasks.tasks.eco.tracked=true
    local E=require('recurring');local e=E.record(c,E.groups[1].id);e.held=false;e.due=now+6*3600;e.origin='entry';e.tracked=true
    require('chocobos').set_day(c,now,24,3);require('chocobos').start_timer(c,'care',now,18)
    local seasonal=require('seasonal').ensure(c);seasonal.availability[1]=1
    local fame=require('fame');local fp=fame.ensure(c);fp.owner='1:Phoenix'
    for n,checker in ipairs(fame.data.checkers)do
        fp.observed[checker.area]={level=2+n%5,npc=checker.npc,seen_at=now-3600}
    end
    local garden=require('garden_journal').ensure(c,now)
    garden.day.examines=6;garden.day.plantings=4;garden.day.xp=25;garden.xp=90
    garden.pots={['1:12']={id=219,bag=1,slot=12,seed=2,stage=4,feed1=0,feed2=0,installed=true,dried=false,
        planted_at=now-86400,next_at=now+7200,seen_at=now},
        ['1:14']={id=220,bag=1,slot=14,seed=6,stage=10,feed1=1,feed2=0,installed=true,dried=false,
        planted_at=now-864000,next_at=now-60,seen_at=now}}
    for _,pot in pairs(garden.pots)do
        pot.planted=pot.planted_at-require('garden_data').epoch;pot.nextstep=pot.next_at-require('garden_data').epoch
    end
    garden.counts.plant=10;garden.counts.feed=8;garden.counts.harvest=2
    garden.receipts={{at=now,kind='examine',xp=2,reason='First care for this growth stage',bag=1,slot=12,id=219,seed=2}}
    local m=require('mastery').ensure(c);m.job['12']=60;m.craft['0']=38;m.craft['8']=62;m.combat['5']=170;m.xp.job=620
    local gather=require('gathering').ensure(c);gather.counts={fishing=420,digging=180,mining=65,logging=40,harvesting=30,excavation=22}
    gather.day.xp=36;gather.xp=380;gather.fish_items=490
    local H=require('nm_hunts');local h=H.record(c,'leapinglizzy');h.claims=5;h.party_claims=2;h.kills=6;h.samples=6;h.first=now-86400;h.tier=1
    h.loot['15351']={drops=2,quantity=2,received=1,dry=2,longest=3};H.ensure(c).rank_points=700
    require('trophies').scan(c,{[17811]=1,[17386]=1,[13014]=1},now)
    local Goals=require('progress_goals');Goals.track(c,'lu_shang',true);Goals.set_count(c,'lu_shang',6200,'npc_reported',now)
    Goals.set_guild(c,{craft='Cooking',rank='Journeyman',gp=23700,purchase='Raw Fish Handling',purchase_cost=30000},now)
    local taxi=require('tele_taxi').ensure(c);taxi.credits=65;taxi.teleports=28;taxi.rides=30;taxi.passengers=74;taxi.rentals=44
    local recipes=require('recipes');for key,r in pairs(recipes)do if r.name=='Carp Sushi'then c.recipe_pins[key]=true;require('shopping').set_batches(c,key,8);break end end
    local player={GetIsZoning=function()return 0 end,GetMainJob=function()return 12 end,
        GetMainJobLevel=function()return gear.levels.SAM end,GetJobLevel=function(_,id)return gear.levels[G.data.jobs[id]] or 1 end}
    s.core={GetMemoryManager=function()return {GetPlayer=function()return player end,
        GetParty=function()return {GetMemberZone=function()return T.live.zone end}end}end}
    c.tracker.x={624};c.tracker.y={130};c.tracker.rows={2};c.tracker.crafts={false};c.ui.width={560}
end
local observation_fields={travel={'live'},progression={'live'},recurring={'live'},recipe_filter={'live','abilities'},
    conquest={'owners','ranks','seen','nation','alliance'},xp_rings={'live'},mastery={'job','job_level'}}
function M.scope(s,fn)
    if not allowed(s)then return false end
    local saved={}
    for name,state in pairs(s.feature_states)do
        local module=require(name);local fields=observation_fields[name];local old={}
        if fields then for _,k in ipairs(fields)do old[k]={module[k]};module[k]=state[k]end
        else
            for k,v in pairs(module)do if type(v)~='function'then old[k]={v};module[k]=nil end end
            for k,v in pairs(state)do module[k]=v end
        end
        saved[#saved+1]={module=module,fields=fields,old=old,state=state}
    end
    local ok,result=pcall(fn,s)
    for _,row in ipairs(saved)do
        if row.fields then for _,k in ipairs(row.fields)do row.state[k]=row.module[k];row.module[k]=row.old[k][1]end
        else
            for k in pairs(row.state)do row.state[k]=nil end
            for k,v in pairs(row.module)do if type(v)~='function'then row.state[k]=v;row.module[k]=nil end end
            for k,v in pairs(row.old)do row.module[k]=v[1]end
        end
    end
    if not ok then error(result,0)end
    return result
end
function M.apply(s,f)
    if not allowed(s)then return false end
    local c=s.config;local g=G.ensure(c);local p=P.ensure(c);local t=T.ensure(c)
    require('trophies').ensure(c).wing={f.id=='blue_trophies' and 1 or 0}
    c.goals={};c.tracker.travel={f.travel~=nil};c.tracker.jobs={f.module=='gear_ui' or f.module=='progression_ui' or f.id=='goals'};c.tracker.enm={f.id=='enm'}
    c.tracker.crafts={f.id=='shopping'}
    require('planner').ensure(c).tasks.eco.tracked=f.id=='daily'
    require('progress_goals').track(c,'lu_shang',f.id=='goals')
    p.tracked={};t.tracked={};t.automatic={true};c.tracker.focus=''
    require('garden_journal').ensure(c).show={f.id=='garden'}
    g.tracked={};g.job={math.max(0,(f.job or 12)-1)};g.view={f.view or 0};g.slot={f.slot or 0};g.range={f.range or 0};g.weapon={0}
    local gu=require('gear_ui');gu.config=c;gu.job=nil;gu.search={''};gu.focus=nil
    local job=G.data.jobs[g.job[1]+1];local chosen
    for _,r in ipairs(G.by_job[job])do
        local status=G.status(c,r,s.counts,job)
        if not status.complete and not status.skipped and not r.af then
            chosen=chosen or r
            if r.level>=40 and r.level<=60 then chosen=r;break end
        end
    end
    if chosen and (f.module=='gear_ui' or f.progress==1)then g.tracked[chosen.id]=true end
    if f.id=='detail' and chosen then gu.search={chosen.name};gu.focus=chosen.id end
    if f.id=='nextgear'then g.levels[job]=30 else g.levels[job]=60 end
    local tu=require('travel_ui');tu.config=c;tu.search={''};tu.focus=nil
    if f.travel~=nil then
        t.panel={f.travel};T.live.zone=f.travel==0 and 236 or 246
        if f.travel==2 then tu.search={'Kazham'};tu.focus='kazham';t.automatic={false};t.tracked.kazham=true end
        T.live.keys[9]=f.travel==5
        if f.travel==5 then t.automatic={false}end
    end
    local pu=require('progression_ui');pu.config=c;pu.search={''};pu.page=1;pu.focus=nil
    p.job={f.job or 12};p.kind={f.progress or 0};p.range={1};p.view={2}
    if f.progress and f.progress>1 then
        for _,r in ipairs(P.by_job[job])do
            local status=P.status(c,r,s.counts,job)
            if not status.complete and not status.skipped then p.tracked[r.id]=job;break end
        end
    end
    if f.id=='shares'then require('quest_share').test_multiple(c,s.state,'mixed',nil,os.time())end
    s.open_headers={}
    local open={enm='##enm',hunts='##nm:leapinglizzy',goals='##progress_tracked',skills='Crafting and fishing skills'}
    if open[f.id]then s.open_headers[1]=open[f.id]end
    if f.id=='goals'then s.open_headers={'##progress_tracked','##progress_goal_lu_shang','##progress_guild'}end
    if f.id=='treasures'then s.open_headers={'##trophy_family:leaping_boots'}end
    if f.id=='blue_trophies'then s.open_headers={'##blue_trophy:spell:547'}end
end
function M.draw(i,ctx,s)
    if not allowed(s) or not ctx or ctx.config~=s.config then return false end
    if not s.frame or s.frame.kind~='feature'then return true end
    local Theme=require('theme');local style=Theme.push(i,s.config)
    i.SetNextWindowSize({560,570});if i.SetNextWindowPos then i.SetNextWindowPos({32,130},4)end
    local open={true}
    if i.Begin('PhoenixQuest | Feature tour##pq_feature_tour',open,2+32+4096+8192)then
        i.TextColored(Theme.colors.accent,s.frame.label)
        i.TextColored(Theme.colors.muted,'DEMO DATA | /pq demo pause | /pq demo stop')
        i.Separator()
        if i.BeginChild('##pq_feature_page_'..s.frame.id,{0,0},0,0)then
            local proxy=setmetatable({},{__index=i})
            -- Playback controls stay outside this panel; sample action buttons are inert.
            for _,name in ipairs({'Button','SmallButton','Selectable','Checkbox','Combo','InputText','InputInt','SliderInt','SliderFloat'})do
                if type(i[name])=='function'then proxy[name]=function(...)i[name](...);return false end end
            end
            proxy.CollapsingHeader=function(label,...)
                for _,pattern in ipairs(s.open_headers)do if label:find(pattern,1,true)and i.SetNextItemOpen then i.SetNextItemOpen(true)end end
                return i.CollapsingHeader(label,...)
            end
            local ok,err=pcall(function()
                require(s.frame.module).draw(proxy,ctx)
                if type(i.SetScrollY)=='function'then i.SetScrollY(s.frame.scroll or 0)end
            end)
            i.EndChild()
            if not ok then i.End();Theme.pop(i,style);error(err,0)end
        else i.EndChild()end
    end
    i.End();Theme.pop(i,style);return open[1]
end
return M
