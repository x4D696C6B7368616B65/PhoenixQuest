local R=require('mog_rank');local M={live=setmetatable({},{__mode='k'})}
function M.clock()
    -- CPU time (os.clock) can take minutes to advance seven seconds in an addon.
    -- Use the same elapsed wall-time domain whether or not ImGui is loaded.
    return os.time()
end
function M.state(c)
    local owner=R.ensure(c).owner;local s=M.live[c]
    if not s or s.owner~=owner then s={owner=owner,queue={}};M.live[c]=s end
    return s
end
function M.emit(c,event)
    if not R.ensure(c).effects[1]then return end
    local s=M.state(c);event.at=M.clock()
    if not s.effect or not s.effect.special or event.special or event.at-s.effect.at>=10 then s.effect=event end
    if event.special then
        s.queue[#s.queue+1]=event
        while #s.queue>6 do table.remove(s.queue,1)end
    end
end
function M.effect(c,now)
    local p=R.ensure(c);if not p.effects[1]then return end
    local e=M.state(c).effect;if not e or e.testing and not R.test_active(c)then return end
    local age=(now or M.clock())-e.at;local duration=e.special and 10 or 7
    if age<0 or age>=duration then return end
    local envelope=math.min(1,age/.5,(duration-age)/2)
    local strength=envelope*(.75+.25*math.cos(age*math.pi))*(e.special and 2.8 or 1.8)
    return {event=e,strength=strength,phase=age/duration,color=e.color,special=e.special}
end
function M.rank(c,level,merits)
    local s=M.state(c);local id=tostring(level)..':'..tostring(merits)..':'..tostring(R.test_active(c))
    if s.last_rank==id then return end
    s.last_rank=id
    require('progress_celebration').emit(c,'rank','Congratulations! PhoenixQuest rank up')
    local _,tier=R.tier(level)
    M.emit(c,{title=merits>0 and ('Merit '..merits..' earned') or ('Rank up! Level '..level),color=tier.color,testing=R.test_active(c)})
end
function M.refresh(c)
    local p=R.ensure(c);if not p.owner then return false end
    local A=require('activity_ranks')
    -- Preserve cold-load discovery timing. Once synthesis tracks exist, discover
    -- this owner's new items once rather than re-sorting receipts per tier lookup.
    for _,key in ipairs(A.order)do
        if type(key)=='string' and key:match('^synth_')then require('craft_cosmetics').register(A,c);break end
    end
    local current={taxi=require('tele_taxi').reward_tier(c)}
    for _,key in ipairs(A.order)do
        if key~='ryan'then
            current[key]=A.earned(c,key)
        end
    end
    local unlocks={}
    local rank=R.reward_tier(c)
    for i=1,rank do unlocks['rank:'..i]={name=R.tiers[i].name,title=true,theme=true}end
    for key,tier in pairs(current)do
        for i=1,tier do
            local d=key=='taxi' and require('tele_taxi').tiers[i]
            unlocks[key..':'..i]={name=d and d.name or A.data[key].titles[i],title=true,theme=true}
        end
    end
    local changed=require('rank_unlocks').observe(c,unlocks)
    if type(p.celebrations)~='table'then p.celebrations=current;changed=true
    else
        for key,tier in pairs(current)do
            local old=p.celebrations[key]
            if type(old)~='number' or tier>old then
                p.celebrations[key]=tier;changed=true
                if type(old)=='number' and tier>old and key=='afterhours' then
                    local d=key=='taxi' and require('tele_taxi').tiers[tier]
                    M.emit(c,{title=d and d.name or A.data[key].titles[tier],color=d and d.color or A.color(key,tier),
                        special=key=='afterhours',key=key=='afterhours' and key or nil,index=tier,
                        detail=key=='afterhours' and 'Some ledgers only open after closing time.' or nil})
                end
            end
        end
    end
    if require('pet_legacy').sync(c)then changed=true end
    return changed
end
function M.current(c,busy,now)
    local s=M.state(c);now=now or M.clock()
    if not R.ensure(c).effects[1]then s.queue={};s.current=nil;s.effect=nil;return end
    if busy then if s.current then s.current.last=now end;return end
    if not s.current and #s.queue>0 then s.current={event=table.remove(s.queue,1),remaining=7,last=now}end
    return s.current
end
function M.tick(c,now,hover)
    local s=M.state(c);local row=s.current;if not row then return end
    if not hover then row.remaining=row.remaining-math.max(0,now-row.last)end
    row.last=now;if row.remaining<=0 then s.current=nil end
end
function M.dismiss(c)M.state(c).current=nil end
return M
