-- Personal gear goals. Inventory evidence, manual ownership and skips stay separate.
local D=require('gear_data')
local I=require('inventory')
local W=require('weapon_types')
local M={data=D,by_id={},by_job={},labels={notable='NOTABLE',optional='OPTIONAL',skip='SAFE TO SKIP',luxury='LUXURY',endgame='LONG-TERM'}}
for _,job in ipairs(D.jobs) do M.by_job[job]={} end
for _,r in ipairs(D.rows) do
    W.apply(r)
    M.by_id[r.id]=r
    for _,job in ipairs(r.jobs) do table.insert(M.by_job[job],r) end
end
local function integer(v,min,max) return type(v)=='number' and v==v and v%1==0 and v>=min and v<=max end
function M.ensure(c)
    if type(c.gear)~='table' then c.gear={} end
    local p=c.gear
    for _,key in ipairs({'tracked','manual','skipped','levels'}) do if type(p[key])~='table' then p[key]={} end end
    for key,spec in pairs({job={0,0,19},view={0,0,5},slot={0,0,4},range={0,0,2},weapon={0,0,#W.categories}}) do
        if type(p[key])~='table' or not integer(p[key][1],spec[2],spec[3]) then p[key]={spec[1]} end
    end
    if type(p.future)~='table' or type(p.future[1])~='boolean' then p.future={false} end
    if not p.future[1] and p.job[1]>17 then p.job[1]=0 end
    return p
end
function M.priority_label(r)
    local label=M.labels[r.priority] or r.priority
    return r.luxury and r.priority~='luxury' and (label..' | LUXURY') or label
end
function M.available(job) return job~='DNC' and job~='SCH' end
function M.status(c,r,counts,job)
    local p=M.ensure(c);local owned=counts and (counts[r.item_id] or 0)>0 or false
    local label,mode
    if owned then
        local main=I.main(counts)
        local loc=counts._locations and counts._locations[r.item_id] or {}
        local wardrobe=false;for id,n in pairs(loc) do if (id==8 or id>=10) and n>0 then wardrobe=true end end
        label=main and (main[r.item_id] or 0)>0 and 'OWNED | INV' or wardrobe and 'OWNED | WARDROBE' or 'OWNED | STORAGE'
        mode='observed'
    elseif p.manual[r.id] then label='OWNED | YOUR NOTE';mode='manual'
    elseif p.skipped[(job or '')..':'..r.id] then label='SKIPPED | YOUR CHOICE';mode='skipped'
    elseif not counts then label='OWNERSHIP UNKNOWN';mode='unknown'
    elseif counts._unavailable and #counts._unavailable>0 then label='NOT SEEN | SOME BAGS UNREAD';mode='unknown'
    else label='NOT OWNED IN SCANNED BAGS';mode='missing' end
    return {owned=owned,complete=owned or p.manual[r.id]==true,mode=mode,label=label,
        tracked=p.tracked[r.id]==true,skipped=p.skipped[(job or '')..':'..r.id]==true,
        location=owned and I.location(counts,r.item_id) or ''}
end
function M.edit(c,id,action,job)
    if not M.by_id[id] then return false end
    local p=M.ensure(c)
    if action=='track' then
        if not job or not M.available(job) then return false end
        local eligible=false;for _,j in ipairs(M.by_id[id].jobs) do if j==job then eligible=true end end
        if not eligible then return false end
        p.tracked[id]=not p.tracked[id] or nil
    elseif action=='own' then p.manual[id]=not p.manual[id] or nil
    elseif action=='skip' and M.by_job[job] then
        local key=job..':'..id;p.skipped[key]=not p.skipped[key] or nil
        if p.skipped[key] then p.tracked[id]=nil end
    else return false end
    return true
end
function M.current(core)
    local ok,id,level=pcall(function()
        local p=core:GetMemoryManager():GetPlayer()
        if p:GetIsZoning()~=0 then return nil end
        return p:GetMainJob(),p:GetMainJobLevel()
    end)
    if ok and integer(id,1,20) and integer(level,1,75) then return D.jobs[id],level end
    return nil
end
function M.level(c,job,core)
    local current,level=M.current(core)
    -- GetMainJobLevel only describes the equipped job (and can be restricted).
    -- Ashita's per-job roster also exposes jobs that are not currently equipped.
    -- Require a valid, non-zoning player before trusting that memory read.
    if current then
        local id
        for index,name in ipairs(D.jobs) do if name==job then id=index;break end end
        if id then
            local ok,stored=pcall(function()return core:GetMemoryManager():GetPlayer():GetJobLevel(id)end)
            if ok and integer(stored,1,75) then
                -- A level-up can update the main-job value before the roster.
                if current==job and level>stored then return level,'current main job' end
                return stored,'character job level'
            end
        end
    end
    if current==job then return level,'current main job' end
    local v=M.ensure(c).levels[job]
    if integer(v,1,75) then return v,'your level note' end
    return nil,'not known'
end
function M.rows(c,counts,options)
    local p=M.ensure(c);options=options or {}
    local job=options.job or D.jobs[p.job[1]+1];local view=options.view or p.view[1]
    local level=options.level;local range=options.range or p.range[1];local slot=options.slot or p.slot[1]
    local weapon=options.weapon or p.weapon[1]
    local query=(options.search or ''):lower();local out={}
    for _,r in ipairs(M.by_job[job] or {}) do
        local s=M.status(c,r,counts,job)
        local show=view==0 or (view==1 and r.priority=='notable') or (view==2 and (r.slot=='Weapon' or r.slot=='Ranged'))
            or (view==3 and r.af) or (view==4 and s.tracked) or (view==5 and s.complete)
        if slot==1 and r.slot~='Weapon' and r.slot~='Ranged' and r.slot~='Shield' then show=false end
        if slot==2 and not ({Head=true,Body=true,Hands=true,Legs=true,Feet=true})[r.slot] then show=false end
        if slot==3 and not ({Neck=true,Waist=true,Ear=true,Ring=true,Back=true,Ammo=true})[r.slot] then show=false end
        if slot==4 and r.priority~='endgame' and r.priority~='luxury' and not r.luxury then show=false end
        -- Unknown level never hides rows or pretends a goal is available now.
        if level and range==1 and r.level>level then show=false end
        if level and range==2 and (r.level<=level or r.level>math.min(75,level+10)) then show=false end
        if not W.matches(r,weapon) then show=false end
        if query~='' and not (r.name..' '..(r.weapon_type or '')..' '..r.role..' '..r.source..' '..r.why):lower():find(query,1,true) then show=false end
        if show then out[#out+1]={item=r,status=s} end
    end
    return out
end
function M.tracker_rows(c,counts)
    local p=M.ensure(c);local out={}
    for _,r in ipairs(D.rows) do
        if p.tracked[r.id] then
            local s=M.status(c,r,counts)
            if not s.complete then out[#out+1]={id='gear:'..r.id,key=r.id,item_id=r.item_id,kind='gear',title=r.name,
                objective=r.source,location=table.concat(r.jobs,' / '),progress='Lv '..r.level..' | '..W.label(r)..' | '..M.priority_label(r)..' | '..s.label} end
        end
    end
    return out
end
return M
