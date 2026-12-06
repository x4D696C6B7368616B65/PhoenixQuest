local D=require('guild_points_data')
local Packet=require('packet_event')
local M={data=D,by_npc={},menu=nil,pending=nil,balances={}}
local index={}
for _,npc in ipairs(D.npcs)do npc.index=npc.npc%4096;M.by_npc[npc.npc]=npc end
for _,group in ipairs(D.groups)do
    for item in pairs(group[4])do
        local key=group[1]..':'..item;index[key]=index[key] or {};table.insert(index[key],group)
    end
end
local function integer(v,a,b)return type(v)=='number' and v==v and v%1==0 and v>=a and v<=b end
local function key(guild)return 'g'..guild end
local function u16(s,o)local a,b=s:byte(o+1,o+2);return a+b*256 end
local function u32(s,o)local a,b,c,d=s:byte(o+1,o+4);return a+b*256+c*65536+d*16777216 end
function M.day(now)return math.floor((now+32400)/86400)end
function M.reset(session)M.menu=nil;M.pending=nil;if session then M.balances={}end end
function M.ensure(c)
    if type(c.guild_points)~='table'then c.guild_points={}end
    local p=c.guild_points
    for _,name in ipairs({'enabled','alerts'})do if type(p[name])~='table' or type(p[name][1])~='boolean'then p[name]={true}end end
    if type(p.records)~='table'then p.records={}end
    if type(p.receipts)~='table'then p.receipts={}end
    return p
end
function M.bind(c,owner)
    local p=M.ensure(c)
    if type(owner)=='string' and owner~='' and p.owner~=owner then
        p.owner=owner;p.records={};p.receipts={};p.latest=nil;M.balances={};M.reset();return true
    end
    return false
end
local function valid_context(c,ctx,now)
    local p=M.ensure(c)
    return p.enabled[1] and ctx and type(ctx.owner)=='string' and ctx.owner~='' and ctx.owner==p.owner and integer(ctx.zone,1,65535) and integer(now,0,4102444800)
end
local function packet(e,id,size)
    e=Packet.read(e)
    if not e or e.id~=id or e.injected or e.blocked or type(e.data)~='string' or #e.data~=size
        or e.size~=nil and e.size~=size or e.data_modified~=nil and e.data_modified~=e.data then return end
    local h=u16(e.data,0)
    if h%512~=id or math.floor(h/512)*4~=size then return end
    return e.data
end
local function contract(n)return integer(n,0,8) or n==4294967295 end
local function common_params(v)
    return integer(v[4],0,65535) and integer(v[5],10,110) and v[5]%10==0 and v[6]==0 and integer(v[7],0,255)
end
local function params(s,offset)local v={};for i=1,8 do v[i]=u32(s,offset+(i-1)*4)end;return v end
local function live_menu(c,ctx,now)
    local m=M.menu
    return valid_context(c,ctx,now) and m and m.config==c and m.owner==ctx.owner and m.npc.zone==ctx.zone and now>=m.at and now-m.at<=300 and M.day(now)==m.day and m
end
local function duplicate(p,npc,event,seq,award,now)
    for _,v in ipairs(p.receipts)do
        if v.npc==npc and v.event==event and v.seq==seq and v.gp==award and now>=v.at and now-v.at<60 then return true end
    end
    return false
end
function M.incoming(c,e,ctx,now)
    e=Packet.read(e);if not e then return false end
    if e.id==0x00A or e.id==0x00B then if not e.injected and not e.blocked then M.reset()end;return false end
    if not valid_context(c,ctx,now)then M.reset();return false end
    local p=M.ensure(c)
    if e.id==0x032 then if packet(e,0x032,20)then M.reset()end;return false end
    if e.id==0x05C then
        local m=live_menu(c,ctx,now);local pending=M.pending;M.pending=nil
        local s=packet(e,0x05C,36)
        if not s or not m or not pending or now<pending.at or now-pending.at>30 then return false end
        local v=params(s,4);local r=p.records[key(m.npc.guild)]
        if not r or not common_params(v) or v[8]~=1 then return false end
        if pending.category==1 or pending.category==2 then
            if not integer(v[1],0,2147483647) or not contract(v[2])then return false end
            r.balance=v[1];r.balance_valid=true;r.balance_at=now;r.balance_source='NPC update';r.contract=v[2]
            M.balances[key(m.npc.guild)]={config=c,owner=ctx.owner}
        else
            -- These responses report an item/key item, not the new GP balance.
            r.balance_valid=false;r.balance_invalidated_at=now
        end
        r.remaining=v[4];r.skill_cap=v[5];r.seen_at=now;r.day=M.day(now);r.daily_valid=true
        m.at=now;return true,{kind='update',guild=m.npc.guild}
    end
    if e.id~=0x034 then return false end
    local s=packet(e,0x034,52);if not s then return false end
    M.reset()
    local npc=M.by_npc[u32(s,4)]
    if not npc or ctx.zone~=npc.zone or u16(s,40)~=npc.index or u16(s,42)~=npc.zone
        or u16(s,46)~=8 or u16(s,48)~=npc.zone or u16(s,50)~=0 then return false end
    local event=u16(s,44);local v=params(s,8);local seq=u16(s,2);local k=key(npc.guild);local old=p.records[k]
    if type(old)~='table'then old=nil end
    if old and type(old)=='table' and integer(old.seen_at,0,4102444800) and old.seen_at>now then return false end
    if event==npc.event then
        if not integer(v[1],0,2147483647) or not contract(v[2]) or not integer(v[3],1,65535) or not common_params(v) or v[8]~=0 then return false end
        M.menu={config=c,owner=ctx.owner,npc=npc,at=now,day=M.day(now)}
        if old and old.seq==seq and old.seen_at==now and old.balance==v[1] and old.item==v[3] and old.remaining==v[4]then return false end
        p.records[k]={guild=npc.guild,npc=npc.npc,balance=v[1],balance_valid=true,balance_at=now,balance_source='NPC check',
            contract=v[2],item=v[3],remaining=v[4],skill_cap=v[5],seen_at=now,checked_at=now,day=M.day(now),daily_valid=true,seq=seq}
        p.latest=npc.guild
        M.balances[k]={config=c,owner=ctx.owner}
        for rk,row in pairs(p.records)do if rk~=k and type(row)=='table' and row.contract~=v[2]then row.daily_valid=false end end
        return true,{kind='check',guild=npc.guild}
    elseif event==npc.trade then
        if not integer(v[1],1,65535)then return false end
        for i=2,8 do if v[i]~=0 then return false end end
        if duplicate(p,npc.npc,event,seq,v[1],now)then return false end
        local receipt={guild=npc.guild,npc=npc.npc,event=event,seq=seq,gp=v[1],at=now}
        table.insert(p.receipts,1,receipt);while #p.receipts>24 do table.remove(p.receipts)end
        if type(old)=='table'then
            local baseline=M.balances[k]
            if baseline and baseline.config==c and baseline.owner==ctx.owner and old.balance_valid and integer(old.balance,0,2147483647-v[1])then
                old.balance=old.balance+v[1];old.balance_at=now;old.balance_source='NPC check + observed turn-ins'
            else old.balance_valid=false end
            if baseline and baseline.config==c and baseline.owner==ctx.owner and old.daily_valid and old.day==M.day(now) and old.contract==npc.guild and integer(old.remaining,v[1],65535)then old.remaining=old.remaining-v[1]
            else old.daily_valid=false end
            old.seen_at=now
        end
        p.latest=npc.guild
        return true,{kind='trade',guild=npc.guild,gp=v[1]}
    end
    return false
end
function M.outgoing(c,e,ctx,now)
    local s=packet(e,0x05B,20);if not s then return false end
    local m=live_menu(c,ctx,now)
    if not m then M.reset();return false end
    if u32(s,4)~=m.npc.npc or u16(s,12)~=m.npc.index or u16(s,16)~=m.npc.zone or u16(s,18)~=m.npc.event then M.reset();return false end
    local mode=u16(s,14);local option=u32(s,8);local p=M.ensure(c);local r=p.records[key(m.npc.guild)]
    if mode==0 then
        M.reset()
        if option==4294967295 then
            for _,row in pairs(p.records)do if type(row)=='table'then row.daily_valid=false end end
            return true
        end
    elseif mode==1 then
        M.pending={category=math.floor(option/4)%4,at=now};m.at=now
        -- A missed purchase response must not leave a spendable balance displayed.
        if r then r.balance_valid=false;r.balance_invalidated_at=now;return true end
    end
    return false
end
function M.reference(guild,item,remaining)
    local candidates=index[guild..':'..item];if not candidates then return end
    local result,count=nil,0
    for _,group in ipairs(candidates)do
        if not remaining or remaining<=group[2]then
            count=count+1
            if not result then
                result={cap=group[2],nq=group[3],values={}}
                for id,value in pairs(group[4])do result.values[id]=value end
            else
                if result.cap~=group[2]then result.cap=nil end
                if result.nq~=group[3]then result.nq=0 end
                for id,value in pairs(result.values)do if group[4][id]~=value then result.values[id]=nil end end
            end
        end
    end
    if result then result.candidates=count;return result end
end
function M.view(c,guild,counts,now)
    local p=M.ensure(c);guild=guild or p.latest
    if not integer(guild,0,8) or type(p.owner)~='string' or p.owner==''then return end
    local r=p.records[key(guild)]
    if type(r)~='table' or not M.by_npc[r.npc] or M.by_npc[r.npc].guild~=guild or not integer(r.seen_at,0,4102444800)then return end
    local out={record=r,npc=M.by_npc[r.npc],craft=D.crafts[guild+1],rows={}}
    out.current=integer(now,0,4102444800) and r.seen_at<=now and r.day==M.day(now) and r.daily_valid==true
    out.eligible=r.contract==guild and integer(r.skill_cap,40,110)
    out.balance=r.balance_valid and integer(r.balance,0,2147483647) and r.balance or nil
    if not out.current or not integer(r.item,1,65535) or not integer(r.remaining,0,65535)then return out end
    local ref=M.reference(guild,r.item,r.remaining);out.reference=ref
    if not ref then return out end
    local owned,main=0,0
    for id,points in pairs(ref.values)do
        local data=D.items[id] or {};local have=counts and counts[id] or 0;local inv=counts and counts._main and counts._main[id] or 0
        have=integer(have,0,2147483647) and have or 0;inv=integer(inv,0,2147483647) and inv or 0
        local row={id=id,name=data.name or ('Item #'..id),gp=points,nq=id==ref.nq,requested=id==r.item,
            owned=counts and have or nil,main=counts and counts._main and inv or nil,needed=math.ceil(r.remaining/points),recipe=data.recipe,yield_count=data.yield_count}
        out.rows[#out.rows+1]=row;owned=owned+have*points;main=main+inv*points
    end
    table.sort(out.rows,function(a,b)if a.nq~=b.nq then return a.nq end;return a.id<b.id end)
    out.owned_gp=counts and owned or nil;out.main_gp=counts and counts._main and main or nil
    out.inventory_partial=counts and #(counts._unavailable or {})>0
    if ref.nq~=0 and ref.values[ref.nq]then
        local data=D.items[ref.nq];out.nq=ref.nq;out.needed=math.ceil(r.remaining/ref.values[ref.nq])
        if counts then out.missing=math.ceil(math.max(0,r.remaining-owned)/ref.values[ref.nq])end
        if out.missing and data and data.yield_count then out.synths=math.ceil(out.missing/data.yield_count);out.yield_count=data.yield_count;out.recipe=data.recipe end
    end
    return out
end
function M.summary(c,guild,counts,now)
    local v=M.view(c,guild,counts,now);if not v then return end
    local r=v.record;local text=v.craft..': '..(v.balance and (v.balance..' GP') or 'GP needs a fresh check')
    if v.current and v.eligible and v.needed then
        local item=D.items[v.nq];text=text..' | '..(item and item.name or 'Requested item')..' x'..v.needed..' NQ'
        if v.missing then text=text..' | Make/buy '..v.missing..' more'end
    end
    return text..' | /pq gp'
end
return M
