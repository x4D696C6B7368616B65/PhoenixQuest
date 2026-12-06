-- Permanent high-water marks. Only base skills are eligible; working combat skills are not.
local R=require('mog_rank');local D=require('mastery_data');local Packet=require('packet_event')
local M={data=D}
M.crafts={'Fishing','Woodworking','Smithing','Goldsmithing','Clothcraft','Leathercraft','Bonecraft','Alchemy','Cooking'}
M.promotions={'Amateur','Recruit','Initiate','Novice','Apprentice','Journeyman','Craftsman','Artisan','Adept','Veteran'}
local promotion_xp={25,50,75,100,125,150,175,200,250}
local function int(v,a,b)return type(v)=='number' and v==v and v%1==0 and v>=a and v<=b end
M.integer=int
function M.u(s,o,n)local v=0;for i=n-1,0,-1 do v=v*256+s:byte(o+i+1)end;return v end
function M.packet(e,id,size)
    e=Packet.read(e);if not e or e.id~=id or e.injected or e.blocked then return end
    local s=e.data
    if type(s)~='string' or #s~=size or e.size and e.size~=size or e.data_modified and e.data_modified~=s then return end
    local h=M.u(s,0,2);if h%512~=id or math.floor(h/512)*4~=size then return end
    return s
end
function M.reset()require('combat_skills').reset();require('progress_celebration').reset();M.owner=nil;M.seen={};M.job=nil;M.job_level=nil;M.job_unlock=nil;M.zone=nil end
M.reset()
function M.ready(c,ctx)
    local owner=R.ensure(c).owner
    if owner~=M.owner then M.reset();M.owner=owner end
    if type(owner)~='string' or not ctx or ctx.owner~=owner or not int(ctx.zone,1,65535)then require('combat_skills').reset();M.job_unlock=nil;M.zone=nil;return end
    if M.zone~=ctx.zone then require('combat_skills').reset();M.job_unlock=nil;M.zone=ctx.zone end
    return tonumber(owner:match('^(%d+):'))
end
function M.ensure(c)
    local p=R.ensure(c);if type(p.mastery)~='table'then p.mastery={}end
    local m=p.mastery
    for _,k in ipairs({'job','combat','craft','promotion','dig','xp'})do if type(m[k])~='table'then m[k]={}end end
    return m
end
-- Display-only 0x01B evidence. Saved receipts are never trusted after a reset;
-- only this session's validated passive packet can confirm a zero unlock bit.
-- Phoenix 21dff3a: get_job_flag = jobs.unlocked; unlockJob/hasJob use bit (1 << job).
local function job_bit(mask,id)return math.floor(mask/2^id)%2==1 end
function M.job_unlocked(c,id)
    local r=M.job_unlock
    if not int(id,1,18) or not r or r.config~=c or r.owner~=R.ensure(c).owner
        or r.owner~=M.owner or r.zone~=M.zone then return nil end
    return job_bit(r.mask,id)
end
-- Shared packet validation, with the normal mastery readiness policy unchanged.
local function job_unlock_mask(e,ctx)
    local s=M.packet(e,0x01B,132)
    if not s or not ctx or not int(ctx.main_job,1,18) or s:byte(9)~=ctx.main_job then return nil end
    local mask=M.u(s,12,4)
    -- The packet has no character ID: the caller must verify live self identity.
    if mask==0 or not job_bit(mask,ctx.main_job) or not int(s:byte(73+ctx.main_job),1,75)then return nil end
    return mask
end
-- Support-only receipt retention is independent of ordinary mastery resets.
-- Weak provenance prevents a saved/deserialized table from becoming live proof.
-- The support observer owns its bounded lifecycle and verifies identity/readiness.
local support_receipts=setmetatable({},{__mode='k'})
function M.support_job_receipt(c,e,ctx,now)
    if type(c)~='table' or type(ctx)~='table' or type(ctx.owner)~='string' or ctx.owner=='' or
        ctx.owner~=R.ensure(c).owner or not int(ctx.zone,1,511) or not int(now,0,4102444800) or
        not int(ctx.main_level,0,75)then return nil end
    local mask=job_unlock_mask(e,ctx);if not mask then return nil end
    local r={config=c,owner=ctx.owner,zone=ctx.zone,main_job=ctx.main_job,mask=mask,seen_at=now}
    support_receipts[r]=true;return r
end
function M.support_job_unlocked(c,r,ctx,now)
    if not r or not support_receipts[r] or type(ctx)~='table' or r.config~=c or
        r.owner~=R.ensure(c).owner or r.owner~=ctx.owner or r.zone~=ctx.zone or r.main_job~=ctx.main_job or
        not int(ctx.main_level,1,75) or not int(now,0,4102444800) or now<r.seen_at then return nil end
    return job_bit(r.mask,0) and true or nil
end
local function job_unlock_packet(c,e,ctx,now)
    if not int(now,0,4102444800) or not int(ctx.main_level,1,75)then return false end
    local mask=job_unlock_mask(e,ctx);if not mask then return false end
    local old=M.job_unlock
    if old and old.config==c and old.owner==ctx.owner and old.zone==ctx.zone then
        if now<old.seen_at or old.mask==mask then return false end
    end
    M.job_unlock={config=c,owner=ctx.owner,zone=ctx.zone,mask=mask,seen_at=now}
    M.ensure(c).job_unlock={source='0x01B',owner=ctx.owner,zone=ctx.zone,mask=mask,seen_at=now}
    -- No job levels, high-water marks, activity, milestones or XP are imported.
    return true
end
-- Cosmetic total from the canonical per-job high-water marks. Never add current
-- main/sub levels or numeric aliases: each supported era job contributes once.
function M.job_level_total(c)
    local p=R.ensure(c);local jobs=type(p.mastery)=='table' and p.mastery.job
    if type(jobs)~='table'then return 0 end
    local total=0
    for id=1,18 do local n=jobs[tostring(id)];if int(n,0,75)then total=total+n end end
    return total
end
function M.point(kind,n)
    if kind=='job'then
        return n<2 and 0 or n<=10 and 5 or n<=30 and 10 or n<=50 and 20 or n<=60 and 30 or n<=70 and 40 or n==75 and 210 or 60
    elseif kind=='combat'then return n<=100 and 1 or n<=200 and 2 or 3
    elseif kind=='promotion'then return promotion_xp[n] or 0
    elseif kind=='craft' or kind=='dig'then return n<=20 and 2 or n<=40 and 4 or n<=60 and 6 or n<=80 and 10 or 15 end
    return 0
end
function M.total(kind,n)local v=0;for i=1,n do v=v+M.point(kind,i)end;return v end
local function limit(kind,key)
    if kind=='job' and int(key,1,18)then return 75
    elseif kind=='combat' and D.skills[key]then return 276
    elseif (kind=='craft' or kind=='promotion') and int(key,0,8)then return kind=='craft' and 100 or 9
    elseif kind=='dig' and key==1 then return 100 end
end
-- A gap's earlier levels are history; only the newly observed final level is live activity.
function M.observe(c,kind,key,value,now,live)
    local max=limit(kind,key);if not max or not int(value,0,max) or not R.ensure(c).owner then return false end
    local m=M.ensure(c);local k=tostring(key);local old=m[kind][k]
    if not int(old,0,max)then old=0 end
    if value<=old then return false end
    m[kind][k]=value
    if kind=='combat'then local display=require('combat_skills');display.revision=(display.revision or 0)+1 end
    local amount=M.total(kind,value)-M.total(kind,old)
    local activity=live and M.point(kind,value) or 0
    local label=kind=='job' and (D.jobs[key]..' level '..value)
        or kind=='combat' and (D.skills[key]..' base skill '..value)
        or kind=='dig' and ('Digging skill '..value)
        or ((M.crafts[key+1] or '')..' '..(kind=='promotion' and M.promotions[value+1] or ('skill '..value)))
    R.fixed_award(c,amount-activity,kind,label,now,true)
    R.fixed_award(c,activity,kind,label,now,false)
    m.xp[kind]=(m.xp[kind] or 0)+amount
    return true
end
local function snapshot(c,kind,key,value,now,confirmed)
    local stream=kind..':'..key;local changed=M.observe(c,kind,key,value,now,M.seen[stream]==true)
    -- Zero memory can be unloaded; a complete incoming snapshot can confirm zero.
    if value>0 or confirmed then M.seen[stream]=true end
    return changed
end
function M.cap(skill,job,level)
    local rank=D.ranks[skill] and D.ranks[skill][job]
    return rank and D.caps[level] and D.caps[level][rank],rank
end
function M.refresh(c,core,ctx,now)
    if not M.ready(c,ctx)then M.job=nil;M.job_level=nil;require('progress_celebration').state(c).job=nil;return false end
    local ok,player=pcall(function()return core:GetMemoryManager():GetPlayer()end)
    if not ok or not player then require('combat_skills').reset();M.job_unlock=nil;M.zone=nil;require('progress_celebration').state(c).job=nil;return false end
    local valid,ready=pcall(function()return player:GetIsZoning()==0 and player:GetMainJobLevel()>0 end)
    if not valid or not ready then require('combat_skills').reset();M.job_unlock=nil;M.zone=nil;require('progress_celebration').state(c).job=nil;return false end
    local sub_ok,sub,sub_level=pcall(function()return player:GetSubJob(),player:GetSubJobLevel()end)
    require('combat_skills').refresh(c,sub_ok and {owner=ctx.owner,zone=ctx.zone,main_job=ctx.main_job,main_level=ctx.main_level,sub_job=sub,sub_level=sub_level}or nil)
    local changed=false
    local function track(v)if v then changed=true end end
    for job=1,18 do
        local got,n=pcall(function()return player:GetJobLevel(job)end)
        if got and int(n,0,75)then track(snapshot(c,'job',job,n,now))end
    end
    for craft=0,8 do
        local got,n,rank=pcall(function()local s=player:GetCraftSkill(craft);return s:GetSkill(),s:GetRank()end)
        if got and int(n,0,100) and int(rank,0,9)then
            track(snapshot(c,'craft',craft,n,now));track(snapshot(c,'promotion',craft,rank,now,n>0))
        end
    end
    local got,job,level=pcall(function()return player:GetMainJob(),player:GetMainJobLevel()end)
    if got and int(job,1,18) and int(level,1,75)then
        require('progress_celebration').job(c,job,level)
        M.job=job;M.job_level=level
    else M.job=nil;M.job_level=nil;require('progress_celebration').state(c).job=nil end
    return changed
end
function M.incoming(c,e,ctx,now)
    local own=M.ready(c,ctx);if not own or not e then return false end
    require('combat_skills').refresh(c,ctx)
    if e.id==0x01B then return job_unlock_packet(c,e,ctx,now)end
    require('progress_celebration').skill_packet(c,e,ctx)
    if e.id==0x029 then
        local s=M.packet(e,0x029,28);if not s or M.u(s,4,4)~=own or M.u(s,8,4)~=own
            or M.u(s,24,2)~=53 or s:byte(27)~=0 then return false end
        return M.observe(c,'combat',M.u(s,12,4),M.u(s,16,4),now,true)
    elseif e.id==0x062 then
        local s=M.packet(e,0x062,256);if not s then return false end
        require('combat_skills').incoming(c,e,ctx,now)
        local changed=false
        for i=0,8 do
            local raw=M.u(s,128+(48+i)*2,2);local n=math.floor(raw/32)%256;local rank=raw%32
            if raw~=65535 and math.floor(raw/8192)%4==0 and n<=100 and rank<=9 then
                if snapshot(c,'craft',i,n,now,true)then changed=true end
                if snapshot(c,'promotion',i,rank,now,true)then changed=true end
            end
        end
        return changed
    end
    return false
end
return M
