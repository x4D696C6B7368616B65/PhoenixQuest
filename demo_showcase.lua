-- In-memory presentation profiles. Live progress and incoming invitations stay separate.
local R=require('mog_rank');local A=require('activity_ranks');local T=require('tele_taxi')
local Share=require('quest_share');local N=require('invite_notifications');local Audio=require('invite_sound')
local M={panel=false,private_panel=false,speed={.30},clean={true},sound={false}}
local function finite(n)return type(n)=='number' and n==n and n>=0 and n<1e10 end
function M.clock()
    local i=require('imgui');return type(i.GetTime)=='function' and i.GetTime() or os.clock()
end
function M.allowed(c,mode)
    if mode=='public'then local owner=R.ensure(c).owner;return type(owner)=='string' and owner~=''end
    if mode=='gm'then return R.gm_active(c) or R.author(c)end
    return mode=='private' and R.author(c)
end
function M.authorized(s)
    return s and s.real and R.ensure(s.real).owner==s.owner and M.allowed(s.real,s.mode)
end
function M.presentation(c)
    local s=M.live;if s and s.config==c and M.authorized(s)then return {gm=s.gm==true}end
end
function M.plan(mode,speed,real)
    if mode=='private' and (not real or not M.allowed(real,'private'))then mode='public'end
    if mode~='private'then return require('demo_public').plan(mode,speed)end
    speed=tonumber(speed) or .30;if not finite(speed)then speed=.30 end
    local extra=mode=='private' and 23 or mode=='gm' and 20 or 18
    local count=#require('theme').names+#R.tiers+#T.tiers
    for _,key in ipairs(A.order)do if key~='cycle' and not A.data[key].hidden then count=count+#A.data[key].titles end end
    speed=math.max(.10,math.min(.50,speed,(58-3-extra)/count))
    local frames={};local function add(kind,index,track,duration,label)
        frames[#frames+1]={kind=kind,index=index,track=track,duration=duration or speed,label=label or kind}
    end
    for n,name in ipairs(require('theme').names)do add('window',n,nil,nil,name)end
    for n,t in ipairs(R.tiers)do add('rank',n,nil,nil,t.name)end
    for n,t in ipairs(T.tiers)do add('taxi',n,nil,nil,t.name)end
    for _,key in ipairs(A.order)do if key~='cycle' and not A.data[key].hidden then for n,name in ipairs(A.data[key].titles)do add('activity',n,key,nil,A.data[key].name..' | '..name)end end end
    add('rankup',nil,nil,1,'Rank-up celebration');add('merit',nil,nil,1,'Level 75 and merits')
    add('boost',nil,nil,1,'Helper bonus x2.50')
    if mode=='gm'then add('gm',nil,nil,2,'GM Sentinel')end
    add('invite',nil,nil,3,'Quest invitation');add('group',nil,nil,3,'Five inviters, one quest')
    add('mixed',nil,nil,9,'Quest, mission and recipe queue')
    if mode=='private'then
        add('nova',nil,nil,1,'Ascendant Nova');add('crimson',nil,nil,1,'Crimson palette')
        add('controls',nil,nil,3,'Ascendant function tests')
    end
    local total=3;for _,f in ipairs(frames)do total=total+f.duration end
    return frames,total,speed
end
function M.scope(fn)
    local s=M.live;if not s then return false,'No demo running.'end
    if not M.authorized(s)then M.stop();return false,'Demo authorization ended.'end
    local old={Share.local_test,N.live,Audio.last,R.xp_test,R.palette_preview}
    Share.local_test=s.tests;N.live=s.notifications;Audio.last=s.audio_last;R.xp_test=s.xp_test;R.palette_preview=s.palette_preview
    local ok,result=pcall(function()
        if s.mode~='private'then return fn(s)end
        if s.feature then return require('demo_features').scope(s,fn)end
        return fn(s)
    end)
    s.tests,s.notifications,s.audio_last,s.xp_test,s.palette_preview=Share.local_test,N.live,Audio.last,R.xp_test,R.palette_preview
    Share.local_test,N.live,Audio.last,R.xp_test,R.palette_preview=old[1],old[2],old[3],old[4],old[5]
    if not ok then M.stop();M.error='Demo stopped: '..tostring(result);M.panel=true end
    return ok,result
end
function M.stop()
    local s=M.live
    if s then require('rank_boost').sessions[s.config]=nil end
    M.live=nil;local ui=package.loaded.tracker_ui;if ui then ui.reset()end
    return s~=nil
end
function M.start(real,mode,speed,at,manual)
    mode=mode or 'public';if not M.allowed(real,mode)then return false,'This demo profile is unavailable.'end
    M.stop();M.error=nil
    local frames,total,interval=M.plan(mode,speed,real)
    local c={visible={false},goals={['88:25']={label='Mean Machine'}},ui={theme={0},compact={true}},
        tracker={enabled={true},width={340},rows={2},x={440},y={130},positioned=true,opacity={.94},
            travel={false},jobs={false},enm={false},crafts={false}},
        mog_rank={owner='1:Phoenix',author=mode=='private' or nil,xp=mode=='private' and R.threshold(30) or 0,gm_auto={false}},
        quest_shares={owner='1:Phoenix'}}
    require('ui').ensure(c);local state=require('detector').new();R.ensure(c);Share.ensure(c)
    local notifications=N.ensure(c);notifications.seconds={3};notifications.popups={true};notifications.marker={true}
    -- Keep local playback preferences when presenting sample content.
    local audio=Audio.ensure(c);local original=real.quest_shares and real.quest_shares.audio
    if original then
        audio.volume={Audio.ensure(real).volume[1]}
        audio.muted={original.muted and original.muted[1]==true}
        for key,v in pairs(original.types or {})do if audio.types[key]then audio.types[key]={v[1]}end end
    end
    M.live={real=real,owner=R.ensure(real).owner,config=c,state=state,mode=mode,frames=frames,total=total,interval=interval,
        start=at or M.clock(),index=0,gm=false,label='Get ready',sounds=M.sound[1],manual=manual==true}
    if manual then M.panel=true else M.panel=not M.clean[1]end
    return true
end
function M.start_features(real,section,at,mode)
    local F=require('demo_features');local frames,total=F.plan(section or 'features')
    if not frames then return false,'Use features, tasks, travel, gear or progress.'end
    local ok,reason=M.start(real,mode or 'public',nil,at);if not ok then return ok,reason end
    local s=M.live;s.feature=section or 'features';s.frames=frames;s.total=total
    local prepared,err=true,nil
    if s.mode=='private'then prepared,err=pcall(F.prepare,s)end
    if not prepared then M.stop();M.error='Demo stopped: '..tostring(err);M.panel=true;return false,M.error end
    M.private_panel=s.mode=='private';return true
end
local function counts(c,key,n)
    local p=R.ensure(c);p.gathering={counts={}};p.hunts={rank_points=0};p.trophies={points=0,items={}};p.mastery={craft={}}
    local taxi=T.ensure(c);taxi.rentals=0
    if key=='parse'then require('party_parse').ensure(c).points=n
    elseif require('commerce_data').tracks[key]then
        local g=require('commerce').ensure(c)
        if key=='npc_sell'then g.units.npc_sell=n
        elseif key=='moneybags'then g.gil.mail=n;g.gil.npc_sell=0;g.gil.guild_sell=0
        elseif key=='afterhours'then g.successful=n else g.credits[key]=n end
    elseif require('social_data').tracks[key]then
        local g=require('chat_journal').ensure(c)
        if g.counts[key]~=nil then g.counts[key]=n else require('pet_journal').ensure(c).counts[key]=n end
    elseif require('life_data').tracks[key]then
        local life=require('life_journal').ensure(c)
        if key=='linkshell'then life.selected='1';life.shells['1']={name='Phoenix',seconds=n,role=3,roles={['3']=1},first_seen=1}
        else life.credits[key]=n;life.counts[key]=n end
    elseif key=='nm'then p.hunts.rank_points=n
    elseif key=='helm'then p.gathering.counts.mining=n
    elseif key=='chocobo' or key=='buyer'then taxi.rentals=n
    elseif key=='collector'then p.trophies.points=n
    elseif key=='craft'then for i=1,8 do p.mastery.craft[tostring(i)]=math.min(100,math.max(0,n-(i-1)*100))end
    else p.gathering.counts[key]=n end
end
local function sound(s,id,record)
    if not s.sounds then return end
    local r=record or Share.test_record(s.config)
    if r then r.sound=id;local ok,message=Audio.test(s.config,r,os.time());s.sound_status=message;s.sound_ok=ok end
end
function M.apply(s,f)
    if s~=M.live or not M.authorized(s)then if s==M.live then M.stop()end;return false end
    if s.mode~='private'then return require('demo_public').apply(s,f)end
    local c=s.config;local p=R.ensure(c);local taxi=T.ensure(c);local a=A.ensure(c)
    p.theme={0};p.override=nil;p.xp=R.threshold(70);p.notice=nil;p.boosts={};p.gm_auto={false}
    R.stop_test(c);R.end_preview(c);s.gm=false;taxi.show={false};taxi.theme={false};a.active=nil
    a.title_choice=false;a.title_echo=false;a.title_explicit=false
    for _,key in ipairs(A.order)do a.tracks[key].show={false};a.tracks[key].preview=nil end
    Share.clear_test();N.reset();s.label=f.label;s.frame=f;s.mixed_index=nil
    if f.kind=='feature'then require('demo_features').apply(s,f)
    elseif f.kind=='window'then c.ui.theme={f.index-1}
    else c.ui.theme={0}end
    if f.kind=='rank'then p.xp=R.threshold(R.tiers[f.index].level)
    elseif f.kind=='taxi'then
        taxi.credits=T.tiers[f.index].count;taxi.rides=math.max(1,taxi.credits);taxi.show={true};taxi.theme={true};taxi.palette={0}
    elseif f.kind=='activity'then
        local key=f.track;counts(c,key,A.data[key].thresholds[f.index]);a.active=key;A.set_title(c,key,true)
    elseif f.kind=='rankup'then p.xp=R.threshold(70);p.notice={level=70,merits=0,at=os.time()};require('rank_celebration').rank(c,70,0)
    elseif f.kind=='merit'then p.xp=R.cap+R.merit_cost;p.notice={level=75,merits=1,at=os.time()};require('rank_celebration').rank(c,75,1)
    elseif f.kind=='boost'then require('rank_boost').helper(c,20,os.time())
    elseif f.kind=='gm'then s.gm=true;p.gm_auto={true}
    elseif f.kind=='nova' or f.kind=='controls'then p.theme={11};p.xp=R.cap
    elseif f.kind=='crimson'then p.xp=R.cap;R.set_theme(c,10)
    end
    if f.kind=='invite' or f.kind=='group' or f.kind=='mixed'then
        if s.mode=='gm'then s.gm=true;p.gm_auto={true}
        elseif s.mode=='private'then p.theme={11}end
        if f.kind=='invite'then Share.test_invitation(c,s.state,'88:25',os.time())
        else Share.test_multiple(c,s.state,f.kind=='mixed' and 'mixed' or 'same','88:25',os.time())end
        sound(s,f.kind=='invite' and 1 or f.kind=='group' and 2 or 3)
    elseif f.kind=='controls' and s.sounds then
        Share.test_invitation(c,s.state,'88:25',os.time());sound(s,5)
    end
end
function M.update(real,at)
    local s=M.live;if not s then return end
    if s.real~=real or not M.authorized(s)then M.stop();return end
    at=at or M.clock();if not finite(at)then return end
    if s.paused or s.manual and s.index>0 then return s end
    local elapsed=math.max(0,at-s.start);s.elapsed=math.min(s.total,elapsed)
    if elapsed<3 then s.label='Recording starts in '..math.ceil(3-elapsed);return s end
    local t=elapsed-3;local index=#s.frames;local offset=0
    for n,f in ipairs(s.frames)do if t<offset+f.duration then index=n;break end;offset=offset+f.duration end
    if index~=s.index then s.index=index;M.apply(s,s.frames[index])end
    s.finished=elapsed>=s.total
    if s.frame and s.frame.kind=='mixed' then
        local group=N.current(s.config,at);local id=group and group.id
        if id and s.mixed_index~=id then
            if s.mixed_index then sound(s,4,group.records[1])end
            s.mixed_index=id;s.label=Share.targets.get(group.key).kind..' invitation'
        end
    end
    return s
end
function M.pause(at)
    local s=M.live;if not s then return end
    if not M.authorized(s)then M.stop();return end
    at=at or M.clock()
    if s.paused then s.start=s.start+at-s.paused;s.paused=nil else s.paused=at end
end
function M.test(real,mode,kind)
    local ok,message=M.start(real,mode,M.speed[1],M.clock()-3,true);if not ok then return ok,message end
    local s=M.live
    local label=mode=='private' and kind or ({invite='Sample invitation',group='Sample group invitation',mixed='Sample activity queue',rankup='Sample progress',merit='Sample milestone',boost='Sample helper bonus'})[kind] or 'Local sample'
    s.frames={{kind=kind,label=label,duration=3}};s.total=6
    return M.scope(function()M.update(real,M.clock())end)
end
function M.context(realctx)
    local s=M.live;if not s then return end
    if not realctx or realctx.config~=s.real or not M.authorized(s)then M.stop();return end
    local noop=function()end
    return {config=s.config,state=s.state,catalog=realctx.catalog,counts=s.counts or {_main={},_locations={}},item_matches={},core=s.core,
        save=noop,quest_name=realctx.quest_name,goal_name=realctx.goal_name,item_name=realctx.item_name,
        open_item=noop,open_quest=noop,open_progression=noop,open_shopping=noop,
        open_tracker_row=function()end,summary=function()return 'Local demonstration'end,
        open_notifications=function()s.review=true;M.panel=false end}
end
return M
