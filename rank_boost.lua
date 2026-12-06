-- Building a chain and keeping its earned bonus use separate clocks.
local M={sessions=setmetatable({},{__mode="k"})}
local function valid(n)return type(n)=='number' and n==n and n%1==0 and n>=18000 and n<=57600 end
local function state(c)
    c.mog_rank=c.mog_rank or {};local p=c.mog_rank;p.boosts=type(p.boosts)=='table' and p.boosts or {};return p
end
local function seconds(n)return type(n)=='number' and n==n and n>=0 and n<=57600 end
local function clock(c,now)
    local p=state(c);local s=M.sessions[c]
    if not s or s.owner~=p.owner then
        s={owner=p.owner,at=now,online=true,saved_at=now};M.sessions[c]=s
    end
    for _,b in pairs(p.boosts)do
        if type(b)=='table' and not seconds(b.remaining) then
            if type(b.expires)=='number' and type(b.started)=='number' and b.expires>=b.started and b.expires-b.started<=57600 then
                b.remaining=math.max(0,math.min(57600,b.expires-now))
                b.elapsed=math.max(0,math.min(57600,now-b.started));b.duration=b.expires-b.started
            else b.remaining=0;b.elapsed=0;b.duration=0;b.pending=nil end
        end
        if type(b)=='table' and not seconds(b.elapsed)then b.elapsed=0 end
    end
    return s,p
end
local function elapsed(s,now)return s.online and math.max(0,now-s.at) or 0 end
function M.checkpoint(c,now)
    now=now or os.time();local s,p=clock(c,now);local dt=elapsed(s,now);local changed=false
    for _,b in pairs(p.boosts)do if type(b)=='table' and (b.remaining>0 or b.pending)then
        if dt>0 then
            b.remaining=math.max(0,b.remaining-dt);b.elapsed=math.min(57600,b.elapsed+dt);changed=true
        end
        b.expires=now+b.remaining
    end end
    -- A backward clock jump never credits time back or charges it twice.
    if now>=s.at then s.at=now end
    s.dirty=s.dirty or changed
    return changed
end
function M.bind(c,now)
    now=now or os.time();M.sessions[c]=nil
    local s=clock(c,now);s.online=false;s.at=now;s.saved_at=now
end
function M.update(c,now,online)
    now=now or os.time();local s,p=clock(c,now);local prior=s.online
    local changed=M.checkpoint(c,now)
    s.online=online==true
    if prior~=s.online then s.at=math.max(s.at,now) end
    local save=prior~=s.online and next(p.boosts)~=nil or s.dirty and now-s.saved_at>=30
    if save then s.saved_at=now end
    return save
end
function M.saved(c,now)
    now=now or os.time();local s=clock(c,now);s.saved_at=now;s.dirty=false
end
function M.pause(c,now)return M.update(c,now or os.time(),false)end
function M.remaining(c,b,now)
    now=now or os.time();local s=clock(c,now)
    return math.max(0,(b.remaining or 0)-elapsed(s,now))
end
function M.refresh(c,core,now)
    local p=state(c);local C=require('conquest');now=now or os.time();M.checkpoint(c,now)
    local ok,nation,rank=pcall(function()
        local player=core:GetMemoryManager():GetPlayer()
        if player:GetIsZoning()~=0 or player:GetMainJobLevel()<=0 then return end
        return player:GetNation(),player:GetRank()
    end)
    if not ok or type(nation)~='number' or type(rank)~='number' or rank<1 or rank>10 then return false end
    if p.signet_nation~=nil and p.signet_nation~=nation then p.signet_duration=nil end
    p.signet_nation=nation
    local standing=C.fresh(now) and C.ranks[nation]
    if not standing then return false end
    local duration=(rank+standing+3)*3600
    if not valid(duration)then return false end
    local changed=p.signet_duration~=duration;p.signet_duration=duration
    -- Resolve the original duration after subtracting only observed online time.
    for _,b in pairs(p.boosts)do
        if type(b)=='table' and b.pending and type(b.started)=='number'then
            b.duration=math.floor(duration*b.pending);b.remaining=math.max(0,b.duration-b.elapsed)
            b.expires=now+b.remaining;b.pending=nil;changed=true
        end
    end
    return changed
end
function M.grant(c,source,factor,tier,now)
    if type(factor)~='number' or factor~=factor or factor<=1 then return end
    factor=math.min(source=='Cyclebreaker' and 1.5 or 2.5,factor)
    local p=state(c);now=now or os.time();M.checkpoint(c,now);local duration=({600,1800,3600})[tier]
    local pending
    if not duration then
        local fraction=tier==4 and .5 or 1
        if valid(p.signet_duration)then duration=math.floor(p.signet_duration*fraction)
        else duration=3600;pending=fraction end
    end
    local old=p.boosts[source]
    if type(old)=='table' and M.remaining(c,old,now)>0 then
        -- A weaker new chain cannot extend a previously earned stronger bonus.
        if old.factor>factor or old.factor==factor and (old.tier or 0)>tier then return end
    end
    p.boosts[source]={factor=factor,tier=tier,started=now,expires=now+duration,pending=pending,remaining=duration,elapsed=0,duration=duration}
    M.sessions[c].dirty=true
end
function M.active(c,now,only_source)
    local p=state(c);now=now or os.time();local s=clock(c,now);local best={factor=1,remaining=0};local extra
    for source,b in pairs(p.boosts)do
        if (not only_source or source==only_source) and type(b)=='table' and type(b.factor)=='number' and b.factor>1 and b.factor<=(source=='Cyclebreaker' and 1.5 or 2.5) and type(b.started)=='number' and now>=b.started then
            local remaining=M.remaining(c,b,now)
            if remaining>0 then
                local v={factor=b.factor,remaining=remaining,source=source,pending=b.pending~=nil,paused=not s.online}
                if source=='Cyclebreaker' and not only_source then
                    if b.factor<=1.5 then extra=v end
                elseif b.factor>best.factor or b.factor==best.factor and remaining>best.remaining then best=v end
            end
        end
    end
    if extra then
        if best.factor==1 then return extra end
        best.factor=math.min(3,best.factor+extra.factor-1)
        best.remaining=math.min(best.remaining,extra.remaining)
        best.source=best.source..' + '..extra.source;best.pending=best.pending or extra.pending
    end
    return best
end
function M.cycle(c,count,now)
    local tier=count>=50 and 5 or count>=35 and 4 or count>=20 and 3 or count>=10 and 2 or count>=5 and 1 or 0
    if tier>0 then M.grant(c,'Cyclebreaker',1+tier*.1,tier,now)end
end
function M.quest(c,count,now)
    if count>=12 then M.grant(c,'Quest streak',1.25,5,now)
    elseif count>=8 then M.grant(c,'Quest streak',1.20,4,now)
    elseif count>=5 then M.grant(c,'Quest streak',1.15,3,now)
    elseif count>=3 then M.grant(c,'Quest streak',1.10,2,now)
    elseif count>=2 then M.grant(c,'Quest streak',1.05,1,now)end
end
function M.helper(c,count,now)
    local factor=require('mog_rank').multiplier(count)
    local tier=count>=20 and 5 or count>=15 and 4 or count>=10 and 3 or count>=6 and 2 or 1
    M.grant(c,'Helping',factor,tier,now)
end
function M.taxi(c,count,factor,now)
    -- One ride already earns a small carry bonus; eight sustained rides earn full duration.
    local tier=count>=8 and 5 or count>=5 and 4 or count>=3 and 3 or count>=2 and 2 or 1
    M.grant(c,'TeleTaxi',math.max(1.25,factor),tier,now)
end
function M.hunter(c,count,now)
    local tier=count>=8 and 5 or count>=5 and 4 or count>=3 and 3 or count>=2 and 2 or 1
    if count>=1 then M.grant(c,'NM Hunter',({1.25,1.5,1.75,2,2.5})[tier],tier,now)end
end
function M.time(seconds)
    if seconds>=3600 then return string.format('%dh %dm',math.floor(seconds/3600),math.floor(seconds%3600/60))end
    return string.format('%dm %ds',math.floor(seconds/60),seconds%60)
end
return M
