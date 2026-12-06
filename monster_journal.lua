-- Retrospective, character-bound records. No live encounter data is exposed.
local R=require('mog_rank');local S=require('mastery');local P=require('packet_event');local Clock=require('rank_clock')
local M={};local u=S.u;local data
local function reference()if not data then data=require('monster_data')end;return data end
function M.lookup(id)
    local d=reference();local lo,hi=1,#d.ranges
    while lo<=hi do
        local mid=math.floor((lo+hi)/2);local row=d.ranges[mid]
        if id<row[1]then hi=mid-1 elseif id>row[2]then lo=mid+1 else return d.rows[row[3]]end
    end
end
function M.ensure(c,now)
    local p=R.ensure(c);now=now or os.time()
    if type(p.monsters)~='table'then p.monsters={}end
    local h=p.monsters
    for _,key in ipairs({'records','recent','last_ids','cycle'})do if type(h[key])~='table'then h[key]={}end end
    h.total=h.total or 0;h.personal=h.personal or 0;h.cycle.total=h.cycle.total or 0
    local day=Clock.day(now)
    if type(h.cycle.day)~='table' or type(h.cycle.day.key)~='string' or h.cycle.day.key<day then
        h.cycle.day={key=day,count=0,chain=0}
    end
    return h
end
function M.reset()M.owner=nil;M.zone=nil;M.claims={};M.pruned=0 end
M.reset()
local function ready(c,ctx,now)
    local owner=R.ensure(c).owner
    if not ctx or ctx.owner~=owner or not S.integer(ctx.zone,1,4095)then M.reset();return end
    local own=type(owner)=='string' and tonumber(owner:match('^(%d+):'));if not own then M.reset();return end
    if M.owner~=owner or M.zone~=ctx.zone then M.reset();M.owner=owner;M.zone=ctx.zone end
    if now<M.pruned or now-M.pruned>=30 then
        for id,v in pairs(M.claims)do if now<v.at or now-v.at>120 then M.claims[id]=nil end end
        M.pruned=now
    end
    return own
end
local function packet(e,size,min)
    if not e or e.injected or e.blocked then return end
    local s=e.data
    if type(s)~='string' or #s<(min or size or 4) or #s>256 or size and #s~=size or e.size and e.size~=#s or e.data_modified and e.data_modified~=s then return end
    local h=u(s,0,2);if h%512~=e.id or math.floor(h/512)*4~=#s then return end
    return s
end
local function entity(id,index,zone)return id>=16777216 and math.floor(id/4096)%4096==zone and id%4096==index end
local function allied(ctx,id,own)return id==own or ctx.players and ctx.players[id]==true end
local function bit(n,b)return math.floor(n/b)%2==1 end
local function duplicate(h,s,id,now)
    local digest=require('sha256')(s);local last=h.recent[digest];local killed=h.last_ids[tostring(id)]
    if last and now-last<600 or killed and now-killed<10 then return true end
    local n,oldest,oldtime=0
    for k,t in pairs(h.recent)do
        if type(t)~='number' or now-t>=600 then h.recent[k]=nil
        else n=n+1;if not oldtime or t<oldtime then oldest=k;oldtime=t end end
    end
    if n>=512 and oldest then h.recent[oldest]=nil end
    for k,t in pairs(h.last_ids)do if type(t)~='number' or now-t>=600 then h.last_ids[k]=nil end end
    h.recent[digest]=now;h.last_ids[tostring(id)]=now;return false
end
local function record(c,id,ref,personal,now)
    local h=M.ensure(c,now);h.since=h.since or now;h.total=h.total+1;h.personal=h.personal+(personal and 1 or 0)
    local r=h.records[ref.key] or {name=ref.name,family=ref.family,kills=0,personal=0,first=now};h.records[ref.key]=r
    r.kills=r.kills+1;r.personal=r.personal+(personal and 1 or 0);r.last=now
    if reference().cycle[id]then
        local a=h.cycle;a.total=a.total+1;local d=a.day
        if d.key==Clock.day(now) and d.count<120 and (not d.at or now-d.at>=10)then
            d.chain=(not d.at or now-d.at>600) and 1 or d.chain+1
            d.at=now;d.count=d.count+1;require('rank_boost').cycle(c,d.chain,now)
        end
    end
end
function M.incoming(c,event,ctx,now)
    now=now or os.time();local own=ready(c,ctx,now);local e=P.read(event);if not own or not e then return false end
    if e.id==0x00E then
        local s=packet(e,nil,48);if not s then return false end
        local id=u(s,4,4);if not entity(id,u(s,8,2),ctx.zone)then return false end
        local mask=s:byte(11)
        if bit(mask,32)then M.claims[id]=nil;return false end
        if bit(mask,2)then
            local claim=u(s,44,4)
            if allied(ctx,claim,own)then M.claims[id]={claim=claim,at=now}else M.claims[id]=nil end
        elseif M.claims[id]then M.claims[id].at=now end
        return false
    elseif e.id==0x029 then
        local s=packet(e,28);if not s then return false end
        local msg=u(s,24,2);if msg~=6 and msg~=20 then return false end
        local id=u(s,8,4);local actor=u(s,4,4)
        if not entity(id,u(s,22,2),ctx.zone) or msg==20 and actor~=id then return false end
        local a=M.claims[id];local owned=a and now>=a.at and now-a.at<=120 and allied(ctx,a.claim,own)
        if msg==6 then
            if not allied(ctx,actor,own) and not (owned and actor>=16777216)then return false end
        elseif not owned then return false end
        local ref=M.lookup(id);if not ref then return false end
        local h=M.ensure(c,now);if duplicate(h,s,id,now)then return false end
        M.claims[id]=nil;record(c,id,ref,msg==6 and actor==own,now);return true
    end
    return false
end
return M
