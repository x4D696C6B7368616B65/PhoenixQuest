-- Passive personal ItemFinish receipts. Item use is not a destination receipt.
-- Phoenix: CCharEntity::OnItemFinish, action_t::normalize, GP_SERV_COMMAND_BATTLE2.
local R=require('mog_rank')
local M={}
local rows={
    {4181,'Scroll of Instant Warp'},
    {17040,'Warp Cudgel'},
    {17587,'Trick Staff II'},
    {17588,'Treat Staff II'},
}
local allowed={}
for _,r in ipairs(rows)do allowed[r[1]]=true end
local MAX=2147483647
local function int(n,min,max)return type(n)=='number' and n>=min and n<=max and n%1==0 end
local function store(c)
    local rank=R.ensure(c);local p=rank.warp_item_uses
    if type(p)~='table' or p.owner~=rank.owner then
        p={owner=rank.owner,counts={},recent={}};rank.warp_item_uses=p
    end
    if type(p.counts)~='table'then p.counts={}end
    if type(p.recent)~='table'then p.recent={}end
    return p
end
local function count(p,id)
    local n=p.counts[tostring(id)];return int(n,0,MAX) and n or 0
end
function M.view(c,readonly)
    local p
    if readonly then
        local rank=type(c.mog_rank)=='table' and c.mog_rank
        local saved=rank and rank.warp_item_uses
        p=type(saved)=='table' and type(rank.owner)=='string' and rank.owner==saved.owner
            and type(saved.counts)=='table' and saved or {counts={}}
    else p=store(c) end
    local total,breakdown=0,{}
    for _,r in ipairs(rows)do
        local n=count(p,r[1]);total=total+n
        breakdown[#breakdown+1]={name=r[2],count=n}
    end
    return total,breakdown
end
-- Caller has already normalized the incoming packet. Before any bit walk,
-- reject every non-item-finish action using the single command byte.
function M.incoming(c,e,ctx,now,own,owner)
    if not own or not ctx or ctx.owner~=owner or
        not int(ctx.zone,1,511) or not int(now,0,4102444800) then return false end
    local s=e.data
    if e.id~=0x028 or e.injected or e.blocked or type(s)~='string' or #s~=36 or
        e.size~=36 or e.data_modified and e.data_modified~=s or math.floor(s:byte(11)/4)%16~=5 then return false end
    -- One target and one result, no supplemental effects. Read just the fields
    -- that distinguish a completed self-use from a start, failure or other item.
    local function bits(at,n)
        local v=0
        for i=0,n-1 do
            local j=at+i
            v=v+math.floor(s:byte(math.floor(j/8)+1)/2^(j%8))%2*2^i
        end
        return v
    end
    if bits(40,32)~=own or bits(72,6)~=1 or bits(78,4)~=0 then return false end
    local item=bits(86,32)
    if not allowed[item] or bits(118,32)~=0 or bits(150,32)~=own or bits(182,4)~=1 or
        bits(186,3)~=0 or bits(189,2)~=1 or bits(230,10)~=0 or bits(271,2)~=0 then return false end
    -- Numeric identity and time come from the current owner, not item text
    -- or inventory movement. Keep small, expiring digests across reloads.
    local p=store(c);if p.owner~=owner then return false end
    local h=require('sha256')(s)
    local old=p.recent[h]
    if int(old,0,4102444800) and now>=old and now-old<120 then return false end
    local n,earliest,earliest_at=0,nil,nil
    for k,at in pairs(p.recent)do
        if not int(at,0,4102444800) or at>now or now-at>=120 then p.recent[k]=nil
        else n=n+1;if not earliest_at or at<earliest_at then earliest,earliest_at=k,at end end
    end
    if n>=32 and earliest then p.recent[earliest]=nil end
    p.recent[h]=now
    p.counts[tostring(item)]=math.min(MAX,count(p,item)+1)
    return true
end
return M
