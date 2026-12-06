local R=require('mog_rank');local S=require('mastery');local D=require('social_data')
local M={data=D};local int,u=S.integer,S.u
function M.reset()M.owner=nil;M.zone=nil;M.pending=nil;M.seen={}end
M.reset()
function M.ensure(c)
    local p=R.ensure(c);if type(p.pets)~='table'then p.pets={}end;local g=p.pets
    if type(g.enabled)~='table' or type(g.enabled[1])~='boolean'then g.enabled={true}end
    for _,k in ipairs({'counts','monsters','jugs','foods'})do if type(g[k])~='table'then g[k]={}end end
    for _,k in ipairs(D.pet_order)do if not int(g.counts[k],0,2147483647)then g.counts[k]=0 end end
    return g
end
local function ready(c,ctx,now)
    local owner=R.ensure(c).owner
    if M.owner~=owner or ctx and M.zone~=ctx.zone then M.reset();M.owner=owner;M.zone=ctx and ctx.zone end
    if not M.ensure(c).enabled[1] or not ctx or ctx.owner~=owner or not int(ctx.zone,1,511) or not int(now,0,4102444800)then M.pending=nil;return end
    if M.pending and (now<M.pending.at or now-M.pending.at>10)then M.pending=nil end
    return type(owner)=='string' and tonumber(owner:match('^(%d+):'))
end
local function add(map,key)map[key]=math.min(2147483647,(map[key] or 0)+1)end
local function record(c,kind,now,id)
    local g=M.ensure(c);add(g.counts,kind);g.since=g.since or now
    if kind=='jug' and id then add(g.jugs,tostring(id))
    elseif kind=='petfood' and id then add(g.foods,tostring(id))
    elseif id then
        local ref=require('monster_journal').lookup(id)
        if ref then local row=g.monsters[ref.key] or {name=ref.name,family=ref.family};g.monsters[ref.key]=row;add(row,kind)end
    end
    return true
end
function M.context(core,settings)
    local ctx=require('fame').context(core,settings);if not ctx then return end
    local ok,pet=pcall(function()
        local mm=core:GetMemoryManager();local party=mm:GetParty();local ent=mm:GetEntity()
        local index=party:GetMemberTargetIndex(0)
        if not int(index,1,2047) or ent:GetServerId(index)~=tonumber(ctx.owner:match('^(%d+):'))then return end
        ctx.self_index=index
        local pi=ent:GetPetTargetIndex(index)
        if pi==0 then return 0 end
        if int(pi,1,2047)then local id=ent:GetServerId(pi);if int(id,1,4294967295)then return id end end
    end)
    if ok then ctx.pet=pet end;return ctx
end
local function quantities(counts,kind)
    if type(counts)~='table' or type(counts._main)~='table'then return end
    local out={};local map=require('pet_items')[kind]
    for id in pairs(map)do out[id]=counts[id] or 0 end
    return out
end
function M.outgoing(c,e,ctx,counts,now)
    require('pet_deaths').outgoing(c,e,ctx,now)
    if not ready(c,ctx,now)then return false end
    local s=S.packet(e,0x01A,28);if not s or u(s,10,2)~=9 then return false end
    local ability=u(s,12,4);local kind=D.abilities[ability];if not kind then M.pending=nil;return false end
    local target=u(s,4,4)
    if (ability==52 or ability==54) and (target<16777216 or math.floor(target/4096)%4096~=ctx.zone or u(s,8,2)~=target%4096)then return false end
    if ability==52 then require('nm_observer').charm_start(c,ctx,target,now)end
    M.pending={kind=kind,ability=ability,target=target,at=now,pet=ctx.pet,
        before=(kind=='jug' or kind=='petfood') and quantities(counts,kind) or nil}
    return false
end
local function consumed(p,counts)
    if not p.before or type(counts)~='table' or type(counts._main)~='table' or #(counts._unavailable or {})>0 then return end
    local item
    for id,n in pairs(p.before)do if (counts[id] or 0)<n then
        if item or (counts[id] or 0)~=n-1 then return end;item=id
    end end
    return item
end
function M.refresh(c,ctx,counts,now)
    require('pet_deaths').refresh(c,ctx,now)
    if not ready(c,ctx,now)then return false end
    local p=M.pending;if not p or not p.success then return false end
    local id=(p.kind=='jug' or p.kind=='petfood') and consumed(p,counts)
    if p.kind=='jug' and p.pet==0 and ctx.pet and ctx.pet>0 and id then
        M.pending=nil;return record(c,'jug',now,id)
    elseif p.kind=='release' and p.pet and p.pet>0 and ctx.pet==0 then
        M.pending=nil;return record(c,'release',now,p.pet)
    elseif p.kind=='petfood' and id then
        add(M.ensure(c).foods,tostring(id));M.pending=nil;return true
    end
    return false
end
function M.incoming(c,e,ctx,now)
    local own=ready(c,ctx,now);if not own then return false end
    local a=require('observed_action').parse(e);if not a or a.actor~=own or #a.targets~=1 then return false end
    local target=a.targets[1];if #target.results~=1 then return false end
    local key=a.sequence..':'..a.ability..':'..target.id
    local last=M.seen[key];if last and now-last<30 then return false end
    for k,t in pairs(M.seen)do if now<t or now-t>=30 then M.seen[k]=nil end end;M.seen[key]=now
    local kind=D.abilities[a.ability];local message=target.results[1].message;local p=M.pending
    if a.ability==52 then require('nm_observer').charm_result(c,ctx,target.id,now)end
    local monster=target.id>=16777216 and math.floor(target.id/4096)%4096==ctx.zone
    if kind=='charm' and message==136 and monster then M.pending=nil;return record(c,kind,now,target.id)
    elseif kind=='tame' and message==138 and monster then M.pending=nil;return record(c,kind,now,target.id)
    elseif kind=='petfood' and message==102 then
        if p and p.ability==a.ability and p.pet==target.id then p.success=true else M.pending=nil end
        return record(c,kind,now)
    elseif p and p.ability==a.ability and p.target==target.id and message==0 and (kind=='jug' or kind=='release')then
        p.success=true
    elseif p and p.ability==a.ability then M.pending=nil end
    return false
end
return M
