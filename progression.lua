-- Job goals share item details but keep learning, ownership and installation separate.
local D=require('progression_data')
local Gear=require('gear')
local Inventory=require('inventory')
local M={data=D,by_id={},by_job={},live={}}
for _,j in ipairs(D.jobs) do M.by_job[j]={} end
for _,r in ipairs(D.rows) do
    M.by_id[r.id]=r
    for j in pairs(r.jobs) do table.insert(M.by_job[j],r) end
end
local function integer(n,a,b)return type(n)=='number' and n==n and n%1==0 and n>=a and n<=b end
function M.ensure(c)
    if type(c.progression)~='table' then c.progression={} end
    local p=c.progression
    for k,v in pairs({job={0,0,18},kind={0,0,5},range={0,0,3},view={0,0,4},blue_layout={0,0,1}}) do
        if type(p[k])~='table' or not integer(p[k][1],v[2],v[3]) then p[k]={v[1]} end
    end
    for _,k in ipairs({'tracked','manual','skipped'}) do if type(p[k])~='table' then p[k]={} end end
    return p
end
function M.job(c,core)
    local index=M.ensure(c).job[1]
    if index>0 then return D.jobs[index] end
    local job=Gear.current(core)
    if M.by_job[job] then return job end
end
function M.reset_live() M.live={} end
function M.refresh(core)
    local live={}
    local ok=pcall(function()
        if not Gear.current(core) then return end
        local player=core:GetMemoryManager():GetPlayer()
        if player:HasSpellData()~=true then return end
        for _,r in ipairs(D.rows) do if r.spell_id then
            local good,value=pcall(function()return player:HasSpell(r.spell_id)end)
            if good and type(value)=='boolean' then live[r.spell_id]=value end
        end end
    end)
    M.live=ok and live or {}
end
function M.status(c,r,counts,job)
    local p=M.ensure(c)
    local observed=r.spell_id and M.live[r.spell_id]
    local known=type(observed)=='boolean'
    local archive=type(c.mog_rank)=='table' and c.mog_rank.trophies
    archive=type(archive)=='table' and archive.blue_magic
    local record=type(archive)=='table' and type(archive.learned)=='table' and archive.learned[r.id]
    local cached=r.kind=='blue' and type(record)=='table' and type(record.first)=='number' and record.first>0 and record.first%1==0
    local complete=known and observed or not known and (cached or p.manual[r.id]==true)
    local owned=r.item_id and counts and (counts[r.item_id] or 0)>0 or false
    local main=Inventory.main(counts)
    local carried=r.item_id and main and (main[r.item_id] or 0)>0 or false
    local label
    if complete then label=known and 'LEARNED | SPELLBOOK' or cached and 'LEARNED | SAVED SPELLBOOK' or r.kind=='pup' and 'UNLOCKED | YOUR NOTE' or 'LEARNED | YOUR NOTE'
    elseif r.kind=='pup' then label=owned and 'PART OWNED | UNLOCK NOT CONFIRMED' or 'UNLOCK NOT CONFIRMED'
    elseif known then label=carried and 'READY TO LEARN | SCROLL IN INVENTORY' or owned and 'SCROLL IN STORAGE | NOT LEARNED' or 'NOT LEARNED | SPELLBOOK'
    else label=owned and 'SCROLL OWNED | LEARNING UNKNOWN' or 'SPELLBOOK NOT RECEIVED' end
    return {complete=complete,known=known,owned=owned,carried=carried,label=label,tracked=p.tracked[r.id]~=nil,
        skipped=p.skipped[(job or '')..':'..r.id]==true,manual=p.manual[r.id]==true,
        conflict=known and observed==false and p.manual[r.id]==true}
end
function M.edit(c,id,action,job)
    local r=M.by_id[id];if not r then return false end
    local p=M.ensure(c)
    if action=='pin' and r.jobs[job] then
        if p.tracked[id] then p.tracked[id]=nil else p.tracked[id]=job end
    elseif action=='complete' then p.manual[id]=not p.manual[id] or nil
    elseif action=='skip' and r.jobs[job] then
        local key=job..':'..id;p.skipped[key]=not p.skipped[key] or nil
        if p.skipped[key] then p.tracked[id]=nil end
    else return false end
    return true
end
local kinds={[1]='gear',[2]='song',[3]='spell',[4]='blue',[5]='pup'}
function M.rows(c,counts,core,query,options)
    local p=M.ensure(c);options=options or {}
    local job=options.job or M.job(c,core);if not job then return {},nil,nil end
    local level=options.level or Gear.level(c,job,core)
    local out={};query=tostring(query or ''):lower()
    local blue_list=job=='BLU' and (options.kind or p.kind[1])==4
    local blue_sample=options.hide_learned and options.context and require('blue_traits').sample(options.context) or nil
    local function add(r,s,lv)
        local kind=options.kind or p.kind[1];local view=options.view or p.view[1];local range=options.range or p.range[1]
        if kind~=0 and kinds[kind]~=r.kind then return end
        if options.hide_learned and require('blue_spell_list').hidden(options.context,r,blue_sample) then return end
        if r.kind=='blue' then lv=require('blue_spell_list').level(lv) end
        if view==0 and (s.complete or s.skipped) then return end
        if view==1 and (s.complete or s.skipped or (r.priority~='key' and r.priority~='notable') or r.luxury or r.priority=='luxury') then return end
        if view==3 and not s.tracked or view==4 and not s.complete then return end
        if level and lv and range~=1 then
            if range==0 and lv>math.min(75,level+10) or range==2 and lv>level or range==3 and (lv<=level or lv>math.min(75,level+10)) then return end
        end
        if query~='' and not (r.name..' '..r.role..' '..r.source):lower():find(query,1,true) then return end
        local rank=(r.priority=='key' and 1 or r.priority=='notable' and 2 or 3)
        if r.luxury or r.priority=='luxury' then rank=4 elseif r.priority=='skip' then rank=5 end
        out[#out+1]={item=r,status=s,level=lv,rank=rank,upcoming=level and lv and lv>level or false}
    end
    for _,r in ipairs(Gear.by_job[job] or {}) do
        local copy={};for k,v in pairs(r) do copy[k]=v end
        copy.kind='gear';copy.gear_id=r.id;copy.id='gear:'..r.id
        add(copy,Gear.status(c,r,counts,job),r.level)
    end
    for _,r in ipairs(M.by_job[job] or {}) do add(r,M.status(c,r,counts,job),r.jobs[job]) end
    table.sort(out,function(a,b)
        if blue_list then return require('blue_spell_list').less(a,b) end
        if a.upcoming~=b.upcoming then return not a.upcoming end
        if a.rank~=b.rank then return a.rank<b.rank end
        if a.level~=b.level then return (a.level or math.huge)<(b.level or math.huge) end
        return a.item.name<b.item.name
    end)
    return out,job,level
end
function M.tracker_rows(c,counts,ctx)
    local out={};local blue_current,blue_checked
    for id,job in pairs(M.ensure(c).tracked) do
        local r=M.by_id[id]
        -- Learning goals belong in the HUD only while BLU is the main job.
        -- Keep the saved pin untouched, including during zoning/unknown state.
        if r and r.kind=='blue' and not blue_checked then
            blue_current=require('blue_use_level').context(c,ctx);blue_checked=true
        end
        local visible=r and (r.kind~='blue' or blue_current and blue_current.slot=='main')
        if visible and type(job)=='string' and r.jobs[job] then
            local s=M.status(c,r,counts,job)
            if not s.complete and not s.skipped then
                local objective=r.kind=='blue' and require('blue_learning_sources').summary(r) or r.journal or r.source
                if s.carried and r.method=='scroll' and s.known then objective='Use the scroll when job / level requirements are met.'
                elseif s.owned and r.method=='attachment' then objective='Finish Tateeya’s Whitegate introduction on PUP main if needed, then trade this part by itself to register it.' end
                local use_level
                if r.kind=='blue' then
                    local Blue=require('blue_use_level')
                    if not blue_checked then blue_current=Blue.context(c,ctx);blue_checked=true end
                    use_level=Blue.view(r,blue_current)
                end
                out[#out+1]={id=id,key=id,job=job,item_id=r.item_id,kind=r.kind=='pup' and 'pup' or 'spell',title=r.name,objective=objective,use_level=use_level,
                    location=job..' | '..r.role,progress=s.label..(r.luxury and ' | LUXURY' or '')}
            end
        end
    end
    return out
end
return M
