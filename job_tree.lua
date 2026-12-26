-- Read-only projection. Static nodes are indexed once; no packet hooks, new
-- scans, registration, settings writes, or live samples kept across draws.
local Progress=require('progression')
local Gear=require('gear')
local Data=require('job_tree_data')
local Effects=require('job_tree_effects')
local M={jobs=require('progression_data').jobs,lanes={'Spells','Abilities','Traits'},data=Data,by_job={},by_key={},picker={}}
local roman={'I','II','III','IV','V','VI','VII','VIII'}
local avatar_id={Carbuncle=296,Fenrir=297,Ifrit=298,Titan=299,Leviathan=300,Garuda=301,Shiva=302,Ramuh=303,Diabolos=304}
local function int(n,a,b)return type(n)=='number' and n%1==0 and n>=a and n<=b end
function M.is_job(job)return Data[job]~=nil end
function M.combo_effect(group)return Effects.trait(group.name) or group.effect end
function M.band(level)return int(level,1,75) and math.floor((level-1)/15)+1 or 1 end
function M.page(n,page,size)
    size=math.max(1,math.floor(tonumber(size) or 1))
    local pages=math.max(1,math.ceil(n/size))
    page=math.min(pages,math.max(1,math.floor(tonumber(page) or 1)))
    return page,pages,(page-1)*size+1,math.min(page*size,n)
end
for pos,job in ipairs(M.jobs)do
    M.picker[pos]=Data[job].name..' ('..job..')'
    local index={}
    for band=1,5 do index[band]={{},{},{}} end
    M.by_job[job]=index;M.by_key[job]={}
    local function node(key,name,level,lane,extra)
        if not int(level,1,75) then return end
        local cat=index[M.band(level)][lane]
        local row=extra or {};row.key=key;row.name=name;row.level=level;row.lane=lane
        cat[#cat+1]=row;M.by_key[job][key]=row
    end
    for _,r in ipairs(Progress.by_job[job] or {})do
        if r.kind=='spell' or r.kind=='blue' or r.kind=='song' then
            local name=r.name
            if job=='NIN' then name=name:gsub(' (Ichi)$',': %1'):gsub(' (Ni)$',': %1'):gsub(' (San)$',': %1') end
            node(r.id,name,r.jobs[job],1,{spell=r,merit=r.method=='merit',main=r.method=='merit'})
        end
    end
    for i,r in ipairs(Data[job].abilities)do
        node('ability:'..i,r[2],r[1],2,{detail=Effects.ability(r[2]) or r[3],main=r[4],merit=r[5],specialty=r[6]})
    end
    for _,r in ipairs(Data[job].specialty or {})do
        node(r[7]..':'..r[1],r[3],r[2],1,{detail=Effects.specialty(r[7],r[3]) or r[4],usage=r[4],main=r[5],merit=r[6],specialty=r[7],
            avatar=r[8],avatar_id=avatar_id[r[8]],pact=r[9]})
    end
    if job=='PUP' then
        node('frame:harlequin','Harlequin',1,1,{specialty='frame',main=true,
            detail='A balanced melee-and-magic automaton setup. The starting head and frame come with No Strings Attached.'})
        for slot,level in ipairs({10,20,30,40,50})do
            local options=level<40 and 'Choose an unbuilt set: Valoredge, Sharpshot, or Stormwaker.' or
                'Choose an unbuilt specialist head: Soulsoother or Spiritreaver. All three previous sets are required.'
            node('frame:'..level,level<40 and ('Frame upgrade '..roman[slot]) or ('Specialist head '..roman[slot-3]),level,1,
                {specialty='frame',main=true,detail=options..' Speak with Ghatsad in Aht Urhgan Whitegate.'})
        end
    end
    for i,t in ipairs(Data[job].traits)do
        for rank=1,#t-1 do
            local name=t[1]..(#t>2 and (' '..roman[rank]) or '')
            node('trait:'..i..':'..rank,name,t[rank+1],3,{detail=Effects.trait(t[1],rank)})
        end
    end
    for i,name in ipairs(Data[job].merit_traits or {})do
        node('merittrait:'..i,name,75,3,{merit=true,main=true,detail=Effects.trait(name)})
    end
    if job=='BLU' then
        for _,group in ipairs(require('blue_traits').traits)do
            local first=group.combos[1]
            if first then node('combo:'..group.category,group.name,first.level,3,{combo=first,detail=M.combo_effect(group)}) end
        end
    end
    for _,band in ipairs(index)do for _,cat in ipairs(band)do
        table.sort(cat,function(a,b)
            if a.level~=b.level then return a.level<b.level end
            if (a.merit==true)~=(b.merit==true) then return a.merit~=true end
            return a.name==b.name and a.key<b.key or a.name<b.name
        end)
    end end
end
function M.rows(job,band,lane)
    local index=M.by_job[job];return index and index[band] and index[band][lane] or {}
end
local function owner(ctx)
    local c,s=ctx and ctx.config,ctx and ctx.state
    local rank=c and c.mog_rank
    if ctx and ctx.recommendation_ready==true and s and s.bound_config==c and
        type(s.owner)=='string' and s.owner~='' and rank and rank.owner==s.owner then return s.owner end
end
function M.live(ctx)
    local id=owner(ctx)
    if not id or type(ctx.blue_level_context)~='function' then return nil end
    local ok,s=pcall(ctx.blue_level_context)
    if not ok or owner(ctx)~=id or type(s)~='table' or s.owner~=id or
        not int(s.zone,1,65535) or not int(s.main_job,1,18) or not int(s.main_level,1,75) then return nil end
    return s
end
function M.default_job(s)
    if s then for _,j in ipairs(M.jobs)do if Data[j].id==s.main_job then return j end end end
    return 'WAR'
end
function M.sample(ctx,job,live)
    local o={job=job}
    local id=Data[job].id
    if live and owner(ctx)==live.owner then
        o.owner=live.owner;o.zone=live.zone
        local level,source=Gear.level(ctx.config,job,ctx.core or AshitaCore)
        if int(level,1,75)then o.level=level;o.level_source=source end
        if live.main_job==id then
            o.active=live.main_level;o.slot='main'
        elseif live.sub_job==id and int(live.sub_level,1,live.main_level)then
            o.active=live.sub_level;o.slot='sub'
        end
        if job=='BLU' and o.slot=='main' then
            local bound,snapshot=require('combat_skills').active(ctx.config)
            if bound and bound.owner==live.owner and bound.zone==live.zone and bound.main_job==live.main_job
                and bound.main_level==live.main_level and bound.sub_job==live.sub_job and bound.sub_level==live.sub_level then
                local skill=snapshot and snapshot.values and snapshot.values[43]
                if skill and int(skill.value,0,32767) then o.blue_skill=skill.value end
            end
        end
    end
    return o
end
local function learned(ctx,row,s)
    if not s.owner or owner(ctx)~=s.owner then return nil end
    local r=row.spell
    local value=Progress.live[r.spell_id]
    if type(value)=='boolean'then return value,'Spellbook' end
    local rank=ctx.config.mog_rank
    local trophies=type(rank.trophies)=='table' and rank.trophies or nil
    local blue=trophies and type(trophies.blue_magic)=='table' and trophies.blue_magic or nil
    local record=r.kind=='blue' and blue and type(blue.learned)=='table' and blue.learned[r.id]
    if type(record)=='table' and int(record.first,1,math.huge)then return true,'Saved spellbook' end
    local p=ctx.config.progression
    if type(p)=='table' and type(p.manual)=='table' and p.manual[r.id]==true then return nil,'Personal note' end
    return nil
end
-- Exact character/zone inventory snapshot from the existing scanner; no
-- additional inventory reads. A missing scroll is not inferred from a partial scan.
function M.scroll(ctx,row,s,known)
    local r=row.spell
    if not r or r.method~='scroll' then return nil end
    if known==nil then known=learned(ctx,row,s) end
    if known~=false then return nil end
    if not int(r.item_id,1,65535) then return 'unmapped' end
    if not s.owner or owner(ctx)~=s.owner then return 'unknown' end
    local c=ctx.counts
    local scope=type(c)=='table' and c._holdings_context
    if type(scope)~='table' or scope.owner~=s.owner or scope.zone~=s.zone or
        type(c._main)~='table' or type(c._unavailable)~='table' then return 'unknown' end
    local main,total=c._main[r.item_id] or 0,c[r.item_id] or 0
    if int(main,1,math.huge) then return 'inventory',main end
    if int(total,1,math.huge) then return 'stored',total end
    if #c._unavailable>0 then return 'partial' end
    return 'missing'
end
-- Phoenix live blueutils.cpp TryLearningSpells: BLU main, effective skill
-- >= spell-level BLU cap minus 29. No separate job-level or casting gate.
local Skills=require('mastery_data')
function M.blue_learning(row,s)
    local r=row and row.spell
    if not r or r.kind~='blue' or not int(row.level,1,75) then return nil end
    local caps=Skills.caps[row.level]
    local rank=Skills.ranks[43][16]
    local cap=caps and caps[rank]
    if not int(cap,0,32767) then return nil end
    local need=math.max(0,cap-29)
    local hint='Learn: Blue Magic skill '..need..' (spell cap '..cap..' minus 29, minimum 0).'
    if s.slot~='main' or s.job~='BLU' then return 'Not learned','muted',hint..' Switch to BLU main to learn.' end
    if not int(s.blue_skill,0,32767) then
        return 'Skill ?','muted',hint..' Open the in-game Skills menu to load current skill.'
    end
    hint=hint..' Last reported working skill: '..s.blue_skill..'.'
    if s.blue_skill>=need then
        return 'Learnable','accent',hint..' Skill met; the move must be used and the enemy defeated. Learning is not guaranteed.'
    end
    local short=need-s.blue_skill
    return 'Need +'..short..' skill','muted',hint..' '..short..' more skill needed.'
end
function M.status(ctx,row,s)
    if not s.owner or owner(ctx)~=s.owner then s={} end
    local lv=s.level
    local value,source
    if row.spell then value,source=learned(ctx,row,s) end
    local active=s.active and (not row.main or s.slot=='main') and s.active or nil
    if row.combo then
        -- This is the earliest level by required spell levels, not proof that
        -- any spell is learned, set, or that the trait is active.
        return lv and lv<row.level and 'Later' or 'Set spells',lv and lv<row.level and 'muted' or 'accent'
    end
    local below=(active or lv) and (active or lv)<row.level
    if value==true then
        -- One character-wide spellbook, no per-job "learn again" state.
        return 'Learned',below and 'learned_dim' or 'green',source,true
    end
    if row.spell then
        if row.merit and value==false then return 'Merit required',below and 'muted' or 'amber',source,false end
        if source=='Personal note' then return 'Noted',below and 'muted' or 'accent',source end
        if value==false then
            local label,color,detail=M.blue_learning(row,s)
            if label then return label,color,source,false,detail end
            local label=row.spell.method=='avatar' and 'Unlock avatar' or 'Not learned'
            return label,below and 'muted' or 'amber',source,false
        end
        return 'Unknown','muted',source
    end
    if below then return 'Later','muted',source end
    if row.merit then return 'Merit required','amber',source end
    if row.main and s.slot=='sub' then return 'Main job only','muted' end
    if row.specialty=='roll' then return 'Die required','amber' end
    if row.specialty=='frame' then return 'Quest unlock','accent' end
    if row.specialty=='pact' then
        if s.owner and Progress.live[row.avatar_id]==false then return 'Unlock avatar','amber' end
        return row.pact=='Astral Flow' and 'Astral Flow' or ('Pact: '..row.pact),'accent'
    end
    if active and active>=row.level then return 'Level met','green' end
    if lv and lv>=row.level then return 'Level met','accent' end
    return 'Unknown','muted'
end
return M
