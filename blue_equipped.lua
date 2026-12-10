-- Read-only server receipts for the currently set Blue Magic list.
-- Phoenix live revision bad97fd68132cbece5083f75a51b892dc6915b28:
-- src/map/packets/s2c/0x044_extended_job_blu.h, c2s/0x102_extended_job.cpp.
-- Never assumes that learned means set. Never sends packets or changes a set.
local M={}
local D=require('blue_equipped_data')
local GraphData=require('blue_traits_data')
local function int(n,a,b)return type(n)=='number' and n%1==0 and n>=a and n<=b end
local function slot(s)
    if not s or not int(s.main_job,1,18) or not int(s.main_level,1,75)then return nil end
    if s.main_job==16 then return 0,s.main_level end
    if s.sub_job==16 and int(s.sub_level,1,s.main_level)then return 1,s.sub_level end
end
local function valid(c,state,s)
    return type(c)=='table' and type(state)=='table' and state.bound_config==c and type(s)=='table'
        and type(s.owner)=='string' and s.owner~='' and state.owner==s.owner and int(s.zone,1,65535)
        and type(c.mog_rank)=='table' and c.mog_rank.owner==s.owner
end
function M.reset() M.last=nil end
function M.decode(e)
    if type(e)~='table' or e.id~=0x044 or e.size~=160 or e.injected or e.blocked then return end
    local d=e.data
    if type(d)~='string' or #d~=160 or e.data_modified and e.data_modified~=d then return end
    local a,b=d:byte(1,2);local job,which=d:byte(5,6)
    if (a+b*256)%512~=0x044 or math.floor((a+b*256)/512)*4~=160 or job~=16 or not int(which,0,1)then return end
    local ids,seen={},{}
    for n=9,28 do
        local v=d:byte(n)
        if v>0 then
            local id=v+512
            if seen[id]then return end
            ids[#ids+1]=id;seen[id]=true
        end
    end
    return ids,which
end
function M.evaluate(ids,lv)
    local o={ids={},by_id={},points=0,weights={},mods={},traits={},unmapped=0,gated=0}
    local seen={}
    for _,id in ipairs(ids)do
        if not seen[id] then
            seen[id]=true
            local r=D.spells[id];local qualified=r and (not lv or r.level<=lv)
            local e={id=id,level_ok=qualified,data=r}
            o.ids[#o.ids+1]=e;o.by_id[id]=e
            if not r then o.unmapped=o.unmapped+1
            else
                o.points=o.points+r.cost
                if not qualified then o.gated=o.gated+1
                else
                    o.weights[r.category]=(o.weights[r.category] or 0)+r.weight
                    for k,n in pairs(r.mods)do o.mods[k]=(o.mods[k] or 0)+n end
                end
            end
        end
    end
    for cat,weight in pairs(o.weights)do
        local chosen
        for _,tier in ipairs(D.tiers[cat] or {})do if weight>=tier.need then chosen=tier end end
        if chosen and GraphData.traits[cat]then
            local d=GraphData.traits[cat]
            o.traits[#o.traits+1]={name=d.name,effect=d.effect,rank=chosen.rank,mods=chosen.mods,weight=weight,need=chosen.need,cat=cat}
        end
    end
    table.sort(o.traits,function(a,b)return a.name<b.name end)
    return o
end
function M.observe(c,state,live,e)
    if not valid(c,state,live)then return false end
    local want,lv=slot(live)
    if want==nil then return false end
    local ids,which=M.decode(e)
    if not ids or which~=want then return false end
    local previous=M.last
    local key=table.concat(ids,':')
    if previous and previous.config==c and previous.owner==live.owner and previous.zone==live.zone
        and previous.slot==want and previous.level==lv and previous.key==key then return true end
    M.last={config=c,owner=live.owner,zone=live.zone,slot=want,level=lv,key=key,value=M.evaluate(ids,lv)}
    return true
end
function M.current(ctx,live)
    local c,state=ctx.config,ctx.state
    local want,lv=slot(live)
    if want==nil then return nil,live and 'Equip BLU as your main or support job.' or 'Waiting for character data.' end
    local x=M.last
    if ctx.recommendation_ready~=true or not valid(c,state,live) or not x or x.config~=c or
        x.owner~=live.owner or x.zone~=live.zone or x.slot~=want or x.level~=lv then
        return nil,'Waiting for the server to report the set. Zone on BLU or change a set spell once.'
    end
    return x.value
end
M.data=D
return M
