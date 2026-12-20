-- Local PhoenixQuest progression, separate from FFXI XP and server privileges.
local Catalog=require('catalog')
local Detector=require('detector')
local Missions=require('missions')
local E=require('reward_eligibility')
local M={gm={},baselines={}}
-- Session-only authority. Saved flags and copied configuration are not credentials.
local author_sessions=setmetatable({},{__mode='k'})
local author_epoch=0
M.tiers={
 {level=1,name='Recruit',color={.68,.76,.86,1}},
 {level=10,name='Bronze',color={.94,.61,.36,1}},
 {level=20,name='Silver',color={.83,.90,1,1}},
 {level=30,name='Gold',color={1,.81,.31,1}},
 {level=40,name='Platinum',color={.38,.95,.83,1}},
 {level=50,name='Diamond',color={.40,.79,1,1}},
 {level=60,name='Onyx',color={.83,.58,1,1}},
 {level=70,name='Nova',color={1,.43,.58,1}},
 {level=75,name='Eclipse',color={.82,.88,1,1}},
}
function M.threshold(level)local n=level-1;return 100*n+5*n*(n-1)end
M.cap=M.threshold(75);M.merit_cost=2500
M.reward=require('rank_rewards').get
local function integer(v,lo,hi)return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
local stat_keys={'quest','mission','help','event','reward','step','travel','job','combat','craft','promotion','dig','gather','garden','nm','trophy','collection','life','parse'}
function M.ensure(c)
    c.mog_rank=type(c.mog_rank)=='table' and c.mog_rank or {};local p=c.mog_rank
    if not integer(p.xp,0,2147483647)then p.xp=0 end
    for _,key in ipairs({'claims','helpers','events','steps','credits','stats','daily_helpers'})do if type(p[key])~='table'then p[key]={}end end
    for _,key in ipairs(stat_keys)do if not integer(p.stats[key],0,2147483647)then p.stats[key]=0 end end
    for _,key in ipairs({'show','effects','gm_auto','border','glow'})do if type(p[key])~='table' or type(p[key][1])~='boolean'then p[key]={true}end end
    if type(p.theme)~='table' or not integer(p.theme[1],0,11)then p.theme={0}end
    if p.theme[1]==10 then p.theme[1]=0 end
    return p
end
function M.bind(c,owner)
    local prior=require('toau_prior_scene_detection');prior.before_rank_bind(c,owner)
    local rock_changed=require('rock_bottom_step_history').before_bind(c,owner)
    local p=M.ensure(c);local changed=false
    if type(owner)=='string' and owner~='' and p.owner~=owner then
        author_sessions[c]=nil;author_epoch=author_epoch+1
        c.mog_rank={owner=owner};p=M.ensure(c);changed=true
    end
    if M.owner~=p.owner then M.owner=p.owner;M.gm={};M.baselines={};M.xp_test=nil;M.palette_preview=nil end
    return changed or rock_changed
end
function M.reset_live()M.gm={};author_epoch=author_epoch+1;author_sessions=setmetatable({},{__mode='k'});M.xp_test=nil;M.palette_preview=nil end
function M.level(xp)
    local level=1;for n=2,75 do if xp<M.threshold(n)then break end;level=n end;return level
end
function M.tier(level)
    local tier=1;for i,r in ipairs(M.tiers)do if level>=r.level then tier=i end end;return tier,M.tiers[tier]
end
-- Rank reward eligibility uses real stored progression, never owner setup or previews.
function M.has_activity(c)
    local p=M.ensure(c)
    if E.positive(p.xp)then return true end
    for _,key in ipairs(stat_keys)do if E.positive(p.stats[key])then return true end end
    return false
end
function M.reward_tier(c)
    return M.has_activity(c) and M.tier(M.level(M.ensure(c).xp)) or 0
end
local function owner_bound(c)
    local p=type(c)=='table' and c.mog_rank
    local q=type(c)=='table' and c.quest_shares
    return type(p)=='table' and type(q)=='table' and p.author==true
        and type(p.owner)=='string' and p.owner~='' and p.owner==q.owner
end
local function live_author_owner(owner)
    -- Current actor identity/readiness only; unavailable job offerings are unrelated.
    local ok,ready=pcall(function()
        local fame,settings=require('fame'),require('settings')
        local first=fame.context(AshitaCore,settings)
        if type(first)~='table' or first.owner~=owner then return false end
        local memory=AshitaCore:GetMemoryManager();local player=memory:GetPlayer()
        if not integer(player:GetMainJobLevel(),1,99)then return false end
        local index=memory:GetParty():GetMemberTargetIndex(0)
        if not integer(index,1,2047)then return false end
        local entity=memory:GetEntity();local id,name=entity:GetServerId(index),entity:GetName(index)
        if not integer(id,1,4294967295) or type(name)~='string' or name=='' or tostring(id)..':'..name~=owner then return false end
        local after=fame.context(AshitaCore,settings)
        return type(after)=='table' and after.owner==owner and after.owner==first.owner and after.zone==first.zone
    end)
    return ok and ready==true
end
local function session_author(c)
    local grant=type(c)=='table' and author_sessions[c]
    if not grant then return false end
    if not owner_bound(c) or grant.owner~=c.mog_rank.owner or grant.rank~=c.mog_rank or grant.shares~=c.quest_shares or not live_author_owner(grant.owner) then
        author_sessions[c]=nil;return false
    end
    -- Native calls can reenter host callbacks. Recheck only local identities last.
    if author_sessions[c]~=grant or not owner_bound(c) or grant.owner~=c.mog_rank.owner
        or grant.rank~=c.mog_rank or grant.shares~=c.quest_shares then author_sessions[c]=nil;return false end
    return true
end
function M.author(c)
    if session_author(c) then return true end
    -- Only the current private demonstration may derive a temporary view from
    -- its independently authenticated real parent. Copied demo configs cannot.
    local demo=package.loaded.demo_showcase;local live=demo and demo.live
    local parent=type(live)=='table' and live.real
    return owner_bound(c) and type(live)=='table' and live.mode=='private' and live.config==c
        and parent~=c and session_author(parent)
        and package.loaded.demo_showcase==demo and demo.live==live and live.real==parent
        and live.mode=='private' and live.config==c and owner_bound(c) and live.owner==parent.mog_rank.owner or false
end
function M.preview_active(c)
    local p=M.palette_preview
    return M.author(c) and p~=nil and p.config==c and p.owner==M.ensure(c).owner
end
function M.end_preview(c)
    if M.palette_preview and M.palette_preview.config==c then M.palette_preview=nil;return true end
    return false
end
function M.gm_active(c,now)
    local p=c.mog_rank;if type(p)~='table' or type(p.owner)~='string' or p.owner==''then return false end
    local age=(now or os.time())-(M.gm.at or 0)
    return M.gm.owner==p.owner and M.gm.active==true and age>=0 and age<=300
end
function M.test_active(c)
    if not M.author(c) then M.xp_test=nil;return false end
    return M.author(c) and M.xp_test~=nil and M.xp_test.config==c and M.xp_test.owner==M.ensure(c).owner
end
function M.start_test(c)
    if not M.author(c)then return false end
    if not M.test_active(c)then M.xp_test={config=c,owner=M.ensure(c).owner,xp=M.ensure(c).xp}end
    return true
end
function M.stop_test(c)
    if not M.test_active(c)then return false end;M.xp_test=nil;return true
end
function M.reset_test(c)
    if not M.test_active(c)then return false end;M.xp_test.xp=0;M.xp_test.notice=nil;return true
end
function M.add_test_xp(c,amount,now)
    if not M.test_active(c) or not integer(amount,1,1000000)then return false end
    local t=M.xp_test;local before=M.level(t.xp);local merits=math.floor(math.max(0,t.xp-M.cap)/M.merit_cost)
    t.xp=math.min(2147483647,t.xp+amount)
    local after=M.level(t.xp);local next_merits=math.floor(math.max(0,t.xp-M.cap)/M.merit_cost)
    if after>before or next_merits>merits then t.notice={level=after,merits=next_merits,at=now or os.time()};require('rank_celebration').rank(c,after,next_merits)end
    return true
end
-- JST calendar days and Monday-start weeks. Never rewind counters on clock rollback.
local function period_record(record,key,Clock)
    if type(record)~='table' then return {key=key,xp=0},true end
    local saved=Clock.key(record.key)
    if saved and saved<key then return {key=key,xp=0},true end
    -- Unknown legacy keys are anchored to today without clearing their counters
    -- or helper claims. Only a proven forward date change resets a period.
    record.key=saved or key
    return record,false
end
function M.period(c,now)
    local p=M.ensure(c);now=now or os.time()
    local Clock=require('rank_clock');local day=Clock.day(now);local week=Clock.week(now)
    local reset;p.day,reset=period_record(p.day,day,Clock)
    if reset then p.daily_helpers={}end
    p.week=period_record(p.week,week,Clock)
    for _,r in ipairs({p.day,p.week})do if not integer(r.xp,0,2147483647)then r.xp=0 end end
    if not integer(p.day.steps,0,2147483647)then p.day.steps=0 end
    if not integer(p.day.completions,0,2147483647)then p.day.completions=0 end
    return p.day,p.week
end
function M.multiplier(steps)
    return steps>=20 and 2.5 or steps>=15 and 2 or steps>=10 and 1.75 or steps>=6 and 1.5 or steps>=3 and 1.25 or 1
end
function M.view(c,now)
    if not M.author(c) then M.xp_test=nil;M.palette_preview=nil end
    local p=M.ensure(c);local testing=M.test_active(c);local xp=testing and M.xp_test.xp or p.xp
    local earned=M.level(xp);local day,week=M.period(c,now)
    local level=not testing and M.author(c) and integer(p.override,1,75) and p.override or earned
    local index,tier=M.tier(level);local reward_index=M.reward_tier(c)
    if p.theme[1]>=1 and p.theme[1]<=9 and p.theme[1]>reward_index then p.theme[1]=0 end
    local designed=testing or level~=earned
    local palette=(reward_index>0 or designed) and tier.color or E.neutral;local mode='rank'
    local preview=M.preview_active(c);local choice=preview and 10 or p.theme[1]
    if choice>=1 and choice<=9 and (M.author(c) or choice<=index)then palette=M.tiers[choice].color end
    local Demo=package.loaded.demo_showcase;local demo=Demo and Demo.presentation(c)
    local gm=M.gm_active(c,now);if demo then gm=demo.gm end
    if (choice==10 and M.author(c)) or (gm and p.gm_auto[1] and choice==0)then palette={1,.28,.45,1};mode=preview and 'author' or 'gm'
    elseif choice==11 and M.author(c)then palette={1,.55,.91,1};mode='author'end
    if mode=='rank' and p.taxi and p.taxi.theme and p.taxi.theme[1]then palette=require('tele_taxi').view(c,now).color end
    if mode=='rank' and choice==0 then palette=require('activity_ranks').active_color(c) or palette end
    local surplus=math.max(0,xp-M.cap);local merits=math.floor(surplus/M.merit_cost)
    local next_xp=earned<75 and M.threshold(earned+1) or M.cap+(merits+1)*M.merit_cost
    local floor_xp=earned<75 and M.threshold(earned) or M.cap+merits*M.merit_cost
    return {level=level,earned=earned,index=index,reward_index=reward_index,tier=(reward_index>0 or designed) and tier.name or 'PhoenixQuest',color=palette,mode=mode,gm=gm,glow=p.effects[1] and p.glow[1],
        xp=xp,merits=merits,fraction=(xp-floor_xp)/(next_xp-floor_xp),remaining=next_xp-xp,
        testing=testing,palette_preview=preview,real_xp=p.xp,notice=testing and M.xp_test.notice or not testing and p.notice or nil,
        override=level~=earned,day=day.xp,week=week.xp,combo=day.steps,multiplier=M.multiplier(day.steps)}
end
local function award(c,amount,kind,label,now,historical,bonus_base,fixed)
    local p=M.ensure(c);now=now or os.time();local before=M.level(p.xp)
    local bonus=0
    if fixed~=true and not historical and kind~='travel' and (kind~='step' or bonus_base)then
        bonus=math.floor((bonus_base or amount)*(require('rank_boost').active(c,now).factor-1)+.5)
    end
    local base=amount;amount=amount+bonus
    local merit_before=math.floor(math.max(0,p.xp-M.cap)/M.merit_cost)
    p.xp=math.min(2147483647,p.xp+amount);p.stats[kind]=p.stats[kind]+1
    if not historical then
        local day,week=M.period(c,now);day.xp=day.xp+amount;week.xp=week.xp+amount
        p.last_award={xp=amount,base=base,bonus=bonus,at=now,label=label,kind=kind}
    end
    local after=M.level(p.xp);local merits=math.floor(math.max(0,p.xp-M.cap)/M.merit_cost)
    if after>before or merits>merit_before then
        p.notice={level=after,merits=merits,at=now,imported=historical==true}
        if not historical then require('rank_celebration').rank(c,after,merits)end
    end
    return true
end
-- Permanent progression and gathering never consume or build a combo.
function M.fixed_award(c,amount,kind,label,now,historical)
    if not ({job=true,combat=true,craft=true,promotion=true,dig=true,gather=true,garden=true,nm=true,trophy=true,collection=true,life=true,parse=true})[kind]
        or not integer(amount,1,1000000) or not M.ensure(c).owner then return false end
    return award(c,amount,kind,label,now,historical,nil,true)
end
function M.hunt_award(c,amount,label,now)
    if not integer(amount,1,1000) or not M.ensure(c).owner then return false end
    return award(c,amount,'nm',label,now,false)
end
local function guide(kind,key)
    if kind=='quest'then return require('quest_guides')[key]
    elseif kind=='mission'then return require('mission_guides')[key]
    elseif kind=='event'then return require('seasonal').by_key[key]end
end
-- One canonical step budget per objective; alternative route switching cannot farm XP.
function M.step_budget(kind,key)
    local g=guide(kind,key);local common,routes=0,{}
    for _,s in ipairs(g and g.steps or {})do
        if kind~='mission' or s.no_rank_xp~=true then
            if s.route then routes[s.route]=(routes[s.route] or 0)+1 else common=common+1 end
        end
    end
    local longest=0;for _,n in pairs(routes)do longest=math.max(longest,n)end
    return common+longest
end
function M.step_value(kind,key)
    local budget=M.step_budget(kind,key)
    return math.max(1,math.min(10,math.floor(M.reward(kind,key)*.3/math.max(1,budget))))
end
local function already_paid(p,kind,key,id)
    if type(kind)~='string' or type(key)~='string' or type(id)~='string' then return false end
    local prefix=kind..':'..key
    return p.claims[prefix] or p.steps[prefix..':'..id]
end
function M.step(c,key,kind,id,now,helper,historical)
    -- Manual repeat inspection is not another first-clear XP checkpoint. Keep
    -- the canonical budget and every ledger untouched, including on imports.
    if kind=='quest' and require('quest_checklist_view').no_step_xp(key,id) then return false end
    -- Historical checkpoint evidence is not a newly performed action, even if
    -- later manually rechecked or imported after reload/undo/reset.
    local detection=package.loaded.step_detection
    if not detection and (type(c.step_detection)=='table' or kind=='quest' and (key=='88:37' or key=='104:92' or key=='120:129' or key=='104:17' or key=='128:5'))then detection=require('step_detection')end
    if not helper and kind=='quest' and detection and detection.historical(c,key,id)then return false end
    local p=M.ensure(c);if type(p.owner)~='string' or p.owner==''then return false end
    -- Quest history can capture evidence even for already-paid rows. Keep it
    -- before this fast path; paid rows no longer need another guide walk.
    if not helper and already_paid(p,kind,key,id)then return false end
    local g=guide(kind,key);local found=false
    for _,s in ipairs(g and g.steps or {})do
        if s.id==id then found=kind~='mission' or s.no_rank_xp~=true;break end
    end
    if not found then return false end
    local prefix=kind..':'..key;local claim=prefix..':'..id
    if not helper and (p.claims[prefix] or p.steps[claim])then return false end
    local day=M.period(c,now)
    local ledger=helper and p.daily_helpers or p.steps
    if ledger[claim]then return false end
    ledger[claim]=true
    local budget=M.step_budget(kind,key)
    local credit_key=helper and ('count:'..prefix) or prefix
    local credits=helper and p.daily_helpers or p.credits
    local count=credits[credit_key] or 0
    if count>=budget or not helper and p.claims[prefix]then return false end
    credits[credit_key]=count+1
    if helper and not historical then day.steps=day.steps+1;require('rank_boost').helper(c,day.steps,now)end
    local base=M.step_value(kind,key)
    return award(c,base,'step',helper and 'Helper step' or 'Step complete',now,historical,helper and base or nil)
end
function M.complete(c,key,kind,now,historical)
    local p=M.ensure(c)
    if type(p.owner)~='string' or p.owner=='' or (kind~='quest' and kind~='mission')then return false end
    if kind=='quest' and not Catalog[key] or kind=='mission' and not Missions.data.by_key[key]then return false end
    local id=kind..':'..key;if p.claims[id]then return false end
    local budget=M.step_budget(kind,key);local paid=(p.credits[id] or 0)*M.step_value(kind,key)
    p.claims[id]=true;p.credits[id]=budget
    if not historical then local day=M.period(c,now);day.completions=day.completions+1;require('rank_boost').quest(c,day.completions,now)end
    return award(c,math.max(0,M.reward(kind,key)-paid),kind,'Completion',now,historical,M.reward(kind,key))
end
function M.travel_award(c,amount,label,now)
    if not M.ensure(c).owner or not integer(amount,1,1000)then return false end
    local before=M.ensure(c).xp
    local ok=award(c,amount,'travel',label,now)
    -- Preserve the legacy boolean; the second result is the actual rank XP
    -- paid, so role views never recalculate or duplicate this award.
    return ok,ok and M.ensure(c).xp-before or 0
end
function M.seasonal_reward(c,key,id,now,historical)
    local p=M.ensure(c);if type(p.owner)~='string' or p.owner==''then return false end
    local a=require('seasonal').by_key[key];if not a then return false end
    for _,r in ipairs(a.rewards)do if r[1]==tonumber(id)then
        local claim='reward:'..r[1];if p.claims[claim]then return false end
        p.claims[claim]=true
        return award(c,r[3] and 50 or 25,'reward','Seasonal reward',now,historical)
    end end
    return false
end
function M.event(c,key,at,now,historical)
    local p=M.ensure(c);if type(p.owner)~='string' or p.owner==''then return false end
    if key:sub(1,4)=='enm:'then
        local r=require('recurring').record(c,key:sub(5));if not r or not integer(at,1,9999999999)then return false end
        local last=p.events[key]
        -- Minimum one day, or the saved ENM cooldown if longer. Undo/re-click never pays twice.
        if type(last)=='number' and at-last<math.max(24,r.hours)*3600 then return false end
        p.events[key]=at
    else
        if not require('seasonal').by_key[key] or p.claims['event:'..key]then return false end
        p.claims['event:'..key]=true
    end
    return award(c,250,'event','Event complete',now,historical)
end
function M.refresh(c,state,now,counts)
    local p=M.ensure(c);if not p.owner or not state then return false end
    local changed=require('quest_steps').normalize(c,true)
    local function track(v)if v then changed=true end end
    for port in pairs(Detector.logs)do
        local baseline='q:'..port
        for _,id in ipairs(Detector.ids(state,'completed',port))do
            local key=port..':'..id
            if Catalog[key] and not p.claims['quest:'..key] then track(M.complete(c,key,'quest',now,not M.baselines[baseline]))end
        end
        if state.completed[port]then M.baselines[baseline]=true end
    end
    for key,r in pairs(c.quest_steps and c.quest_steps.progress or {})do
        if type(r)=='table' and r.manual_complete==true and (type(key)~='string' or not p.claims['quest:'..key])then
            track(M.complete(c,key,'quest',now,true))
        end
    end
    local known={}
    for _,r in ipairs(Missions.data.rows)do
        local status=Missions.status(state,r.key);local baseline='m:'..r.group
        if status.completed and not p.claims['mission:'..r.key]then track(M.complete(c,r.key,'mission',now,not M.baselines[baseline]))end
        if status.completed~=nil then known[baseline]=true end
    end
    for k in pairs(known)do M.baselines[k]=true end
    -- Saved checks receive base XP once; imports never create a daily combo.
    for key,r in pairs(c.quest_steps and c.quest_steps.progress or {})do
        for id,done in pairs(type(r)=='table' and r.done or {})do if done then track(M.step(c,key,'quest',id,now,false,true))end end
    end
    for key,r in pairs(c.mission_steps or {})do
        for id,done in pairs(type(r)=='table' and r.done or {})do
            if done and not already_paid(p,'mission',key,id)then track(M.step(c,key,'mission',id,now,false,true))end
        end
    end
    local Seasonal=require('seasonal')
    for key,r in pairs(c.seasonal and c.seasonal.activities or {})do
        if type(r)=='table' and Seasonal.by_key[key]then
            for id,done in pairs(r.steps or {})do if done then track(M.step(c,key,'event',id,now,false,true))end end
            for id,done in pairs(r.rewards or {})do if done then track(M.seasonal_reward(c,key,id,now,true))end end
            if Seasonal.status(c,key,counts).complete then track(M.event(c,key,nil,now,not M.baselines.events))end
        end
    end
    for id,r in pairs(c.enm and c.enm.records or {})do
        if type(r)=='table' and r.reward_at then track(M.event(c,'enm:'..id,r.reward_at,now,not M.baselines.events))end
    end
    M.baselines.events=true
    return changed
end
function M.help(c,key,kind,session,steps,now)
    local p=M.ensure(c);now=now or os.time()
    if not p.owner or type(session)~='table' or session.mode~='help' or not session.help_work or #steps==0 then return false end
    if not guide(kind,key)then return false end
    local done=kind=='mission' and session.checklist.done or session.done
    for _,step in ipairs(steps)do if not done[step.id]then return false end end
    local who=type(session.sender)=='string' and session.sender:lower() or 'manual'
    local own=p.owner:match(':(.+)$');if own and who==own:lower()then return false end
    local id=kind..':'..key..':'..who;local last=p.helpers[id]
    if type(last)=='number' and now-last<86400 then return false end
    p.helpers[id]=now
    for k,at in pairs(p.helpers)do if type(at)~='number' or now-at>=86400 then p.helpers[k]=nil end end
    return award(c,M.reward(kind,key),'help','Helper run complete',now)
end
function M.set_theme(c,index)
    if not integer(index,0,11)then return false end
    local p=M.ensure(c);local view=M.view(c)
    if index>=1 and index<=9 and index>M.reward_tier(c)then return false end
    if index>=10 and not M.author(c)then return false end
    if index==10 then M.palette_preview={config=c,owner=p.owner};return true end
    M.end_preview(c)
    p.theme[1]=index;if p.activities then p.activities.active=nil end
    if type(p.taxi)=='table' and type(p.taxi.theme)=='table'then p.taxi.theme[1]=false end;return true
end
function M.set_level(c,level)
    if not M.author(c) or not integer(level,1,75)then return false end
    M.ensure(c).override=level;return true
end
function M.unlock(c,token)
    local p=M.ensure(c);local q=c.quest_shares;local epoch=author_epoch;local owner=p.owner
    if type(owner)~='string' or owner=='' or type(q)~='table' or q.owner~=owner or type(token)~='string' or #token~=32 then return false end
    if not live_author_owner(owner)then author_sessions[c]=nil;return false end
    if require('sha256')(token)~=require('author_key')then return false end
    if not live_author_owner(owner)then author_sessions[c]=nil;return false end
    -- No authority is committed if a native/verifier callback changed domains or revoked it.
    if epoch~=author_epoch or c.mog_rank~=p or c.quest_shares~=q or p.owner~=owner or q.owner~=owner then author_sessions[c]=nil;return false end
    p.author=true;author_sessions[c]={owner=owner,rank=p,shares=q};return true
end
function M.lock(c)
    author_epoch=author_epoch+1;author_sessions[c]=nil
    local p=M.ensure(c);M.xp_test=nil;M.end_preview(c);p.author=nil;p.override=nil;p.theme={0}
    local demo=package.loaded.demo_showcase
    if demo and demo.live and demo.live.real==c and demo.live.mode=='private'then demo.stop()end
end
-- Own 0x037 packet, offset 0x2B, bit 0x80: visible GM/SGM mode, not server permissions.
function M.ingest_gm(c,event,context,now)
    local e=require('packet_event').read(event);local p=M.ensure(c)
    if not e or e.id~=0x037 or e.injected or e.blocked or not context or context.owner~=p.owner or type(p.owner)~='string'then return false end
    local s=e.data
    if type(s)~='string' or #s~=96 or (e.size and e.size~=#s) or (e.data_modified and e.data_modified~=s)then return false end
    local h=s:byte(1)+s:byte(2)*256
    if h%512~=0x037 or math.floor(h/512)*4~=#s then return false end
    local a,b,d,f=s:byte(37,40);local id=a+b*256+d*65536+f*16777216
    if id~=tonumber(p.owner:match('^(%d+):'))then return false end
    M.gm={owner=p.owner,active=require('bit').band(s:byte(44),128)~=0,at=now or os.time()};return true
end
return M
