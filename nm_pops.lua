-- Passive trade receipts. Nothing in this module writes a journal row or plays a notification.
local P=require('packet_event');local S=require('mastery');local D=require('nm_pop_data')
local M={};local u=S.u;local by_npc={}
for _,r in ipairs(D.rules)do
    by_npc[r.npc]=by_npc[r.npc] or {};table.insert(by_npc[r.npc],r)
end
function M.reset()M.owner=nil;M.zone=nil;M.pending=nil;M.recent={}end
M.reset()
local function ready(ctx)
    if not ctx or type(ctx.owner)~='string' or not S.integer(ctx.zone,1,65535)then M.reset();return end
    if ctx.owner~=M.owner or ctx.zone~=M.zone then M.reset();M.owner=ctx.owner;M.zone=ctx.zone end
    return tonumber(ctx.owner:match('^(%d+):'))
end
local function packet(e,id,size)
    e=P.read(e)
    if not e or e.id~=id or e.injected or e.blocked or type(e.data)~='string' or #e.data~=size
        or e.size and e.size~=size or e.data_modified and e.data_modified~=e.data then return end
    local h=u(e.data,0,2);if h%512~=id or math.floor(h/512)*4~=size then return end
    return e.data
end
function M.needs_inventory(event)
    local s=packet(event,0x036,64)
    return s and by_npc[u(s,4,4)]~=nil
end
function M.outgoing(event,ctx,inv,now)
    local own=ready(ctx);local s=packet(event,0x036,64)
    if not own or not s then return false end
    local token=require('sha256')(s)
    if M.recent[token] and now>=M.recent[token] and now-M.recent[token]<60 then return false end
    if M.pending and not M.pending.confirmed then M.pending.invalid=true end
    M.pending=nil
    local npc=u(s,4,4);local rules=by_npc[npc]
    if not rules or npc%4096~=u(s,58,2) or math.floor(npc/4096)%4096~=ctx.zone then return false end
    local n=s:byte(61);if not S.integer(n,1,8) or not inv then return false end
    local slots,items={},{}
    local ok=pcall(function()
        for i=0,n-1 do
            local slot=s:byte(49+i);local qty=u(s,8+i*4,4)
            assert(S.integer(slot,1,80) and S.integer(qty,1,99) and not slots[slot])
            local item=inv:GetContainerItem(0,slot)
            assert(item and S.integer(item.Id,1,65535) and S.integer(item.Count,qty,99))
            slots[slot]={item=item.Id,before=item.Count,qty=qty}
            items[item.Id]=(items[item.Id] or 0)+qty
        end
        for i=n,9 do assert(u(s,8+i*4,4)==0 and s:byte(49+i)==0)end
    end)
    if not ok then return false end
    local match
    for _,r in ipairs(rules)do
        local equal=true
        for id,qty in pairs(r.items)do if items[id]~=qty then equal=false end end
        for id,qty in pairs(items)do if r.items[id]~=qty then equal=false end end
        if equal then if match then return false end;match=r end
    end
    if not match then return false end
    for k,t in pairs(M.recent)do if now<t or now-t>=60 then M.recent[k]=nil end end
    M.recent[token]=now
    M.pending={mob=match.mob,items=items,slots=slots,at=now,owner=ctx.owner,own=own,zone=ctx.zone}
    return false
end
function M.incoming(event,ctx,now)
    if not ready(ctx)then return false end
    local s=packet(event,0x01E,12);local p=M.pending
    if not s or not p or p.invalid or p.confirmed or now<p.at or now-p.at>15 then return false end
    if s:byte(9)~=0 then return false end
    local slot=p.slots[s:byte(10)];if not slot then return false end
    local count=u(s,4,4)
    if count==slot.before then return false end
    if count~=slot.before-slot.qty then p.invalid=true;return false end
    slot.consumed=true
    for _,v in pairs(p.slots)do if not v.consumed then return false end end
    p.confirmed=now
    return false
end
function M.candidate(id,owner,now)
    local p=M.pending
    if p and not p.invalid and not p.assigned and p.mob==id and p.own==owner
        and now>=p.at and now-p.at<=15 then return p end
end
function M.attach(id,owner,now)
    local p=M.candidate(id,owner,now)
    if p then p.assigned=true;return p end
end
function M.confirmed(p,ctx,now)
    return p and not p.invalid and not p.used and p.confirmed and p.owner==ctx.owner
        and p.zone==ctx.zone and now>=p.confirmed and p.confirmed>=p.at and p.confirmed-p.at<=15
end
function M.expire(ctx,now)
    ready(ctx)
    local p=M.pending
    if p and (now<p.at or now-p.at>15)then
        if not p.confirmed then p.invalid=true end
        M.pending=nil
    end
end
return M
