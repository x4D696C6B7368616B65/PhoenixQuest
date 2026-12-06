-- The collection uses learned spells, never the currently equipped BLU set.
local P=require('progression');local T=require('trophies');local R=require('mog_rank')
local M={rows={},by_id={}}
for _,r in ipairs(P.data.rows)do
    if r.kind=='blue' then M.rows[#M.rows+1]=r;M.by_id[r.id]=r end
end
table.sort(M.rows,function(a,b)return require('blue_spell_list').less({item=a,level=a.jobs.BLU},{item=b,level=b.jobs.BLU}) end)
M.milestones={10,25,50,75,100}
local function timestamp(v)return type(v)=='number' and v==v and v>0 and v%1==0 end
function M.ensure(c)
    local t=T.ensure(c)
    if type(t.blue_magic)~='table'then t.blue_magic={}end
    if type(t.blue_magic.learned)~='table'then t.blue_magic.learned={}end
    return t.blue_magic
end
function M.scan(c,ctx,spells,now)
    local owner=R.ensure(c).owner
    if type(owner)~='string' or owner=='' or not ctx or ctx.owner~=owner or type(spells)~='table'then return false end
    now=now or os.time();if not timestamp(now)then return false end
    local records=M.ensure(c).learned;local changed=false
    for _,r in ipairs(M.rows)do
        local value=spells[r.spell_id];local record=records[r.id]
        if value==true and (type(record)~='table' or not timestamp(record.first))then
            records[r.id]={first=now};changed=true
        elseif value==false and record~=nil then
            records[r.id]=nil;changed=true
        end
    end
    if changed then local t=M.ensure(c);t.wall_revision=(t.wall_revision or 0)+1 end
    return changed
end
function M.status(c,r)
    local s=P.status(c,r,nil,'BLU');local record=M.ensure(c).learned[r.id]
    local retained=type(record)=='table' and timestamp(record.first)
    local confirmed=s.known and s.complete or not s.known and retained or false
    local noted=not confirmed and not s.known and s.manual
    return {confirmed=confirmed,noted=noted,missing=s.known and not s.complete,
        unknown=not confirmed and not noted and not s.known,
        tracked=s.tracked,conflict=s.conflict,first=confirmed and retained and record.first or nil,
        label=confirmed and (s.known and 'LEARNED | SPELLBOOK' or 'LEARNED | SAVED SPELLBOOK') or s.label}
end
function M.summary(c)
    local result={total=#M.rows,confirmed=0,noted=0,missing=0,unknown=0}
    for _,r in ipairs(M.rows)do
        local s=M.status(c,r)
        local kind=s.confirmed and 'confirmed' or s.noted and 'noted' or s.missing and 'missing' or 'unknown'
        result[kind]=result[kind]+1
    end
    for _,n in ipairs(M.milestones)do if result.confirmed<n then result.next=n;break end end
    return result
end
function M.browse(c,query,view,range,level,options)
    options=options or {}
    local sample=options.hide_learned and options.context and require('blue_traits').sample(options.context) or nil
    local result={};local terms={}
    for term in tostring(query or ''):lower():gmatch('%S+')do terms[#terms+1]=term end
    for _,r in ipairs(M.rows)do
        local s=M.status(c,r);local lv=require('blue_spell_list').level(r.jobs.BLU)
        local match=view==nil or view==0 or view==1 and s.confirmed or view==2 and s.missing
            or view==3 and (s.unknown or s.noted) or view==4 and s.tracked
        if level and lv and (range==1 and lv>level or range==2 and (lv<=level or lv>math.min(75,level+10)))then match=false end
        if match and options.hide_learned and require('blue_spell_list').hidden(options.context,r,sample) then match=false end
        if match then
            local hay=(r.name..' '..table.concat(r.families or {},' ')..' '..tostring(lv)):lower()
            for _,term in ipairs(terms)do if not hay:find(term,1,true)then match=false;break end end
        end
        if match then result[#result+1]={item=r,status=s}end
    end
    return result
end
return M
