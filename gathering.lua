-- Passive, source-mapped results; no chat guessing and no historical catch estimates.
local R=require('mog_rank');local S=require('mastery');local D=require('gather_data');local CatchItems=require('fishing_catch_items')
local M={data=D,kinds={'fishing','digging','harvesting','excavation','logging','mining'}}
local labels={fishing='Fishing',digging='Chocobo digging',harvesting='Harvesting',excavation='Excavation',logging='Logging',mining='Mining'}
M.labels=labels
local int,u=S.integer,S.u
local limit=2147483647
local function catch_kind(item)
    if item==65535 or not D.fish[item] then return nil end
    return CatchItems[item] and 'items' or 'fish'
end
local function units(n)return int(n,0,limit) and n or 0 end
function M.catch_summary(g)
    local t=type(g)=='table' and g.fishing_split
    t=type(t)=='table' and t or {}
    local fish,items=units(t.fish),units(t.items)
    return {fish=fish,items=items,legacy=math.max(0,units(type(g)=='table' and g.fish_items)-fish-items),by_item=t.by_item}
end
function M.catch_rows(g,kind)
    local view=M.catch_summary(g);local rows={}
    if type(view.by_item)=='table'then
        for key,n in pairs(view.by_item)do
            local id=type(key)=='string' and tonumber(key)
            if id and tostring(id)==key and catch_kind(id)==kind and units(n)>0 then
                rows[#rows+1]={id=id,count=n}
            end
        end
    end
    table.sort(rows,function(a,b)return a.count>b.count or a.count==b.count and a.id<b.id end)
    return rows
end
function M.reset()M.owner=nil;M.zone=nil;M.helm=nil;M.digs={} end
function M.ensure(c,now)
    local p=R.ensure(c);if type(p.gathering)~='table'then p.gathering={}end;local g=p.gathering
    for _,k in ipairs({'counts','recent'})do if type(g[k])~='table'then g[k]={}end end
    for _,k in ipairs(M.kinds)do if not int(g.counts[k],0,2147483647)then g.counts[k]=0 end end
    if not int(g.fish_items,0,2147483647)then g.fish_items=0 end
    if not int(g.xp,0,2147483647)then g.xp=0 end
    local day=R.period(c,now).key
    if type(g.day)~='table' or type(g.day.key)~='string' or g.day.key<day then g.day={key=day,xp=0,results=0}end
    -- Old builds shared one 100-XP pool without per-activity attribution.
    -- Reserve that already-paid amount against both allowances until reset;
    -- do not guess prior catches or retroactively mint XP.
    if g.day.fishing_xp==nil and g.day.other_xp==nil then
        g.day.legacy_xp=int(g.day.xp,0,100) and g.day.xp or 0
        g.day.fishing_xp=0;g.day.other_xp=0
    end
    if not int(g.day.legacy_xp,0,100)then g.day.legacy_xp=100 end
    if not int(g.day.fishing_xp,0,400)then g.day.fishing_xp=400 end
    if not int(g.day.other_xp,0,100)then g.day.other_xp=100 end
    g.day.xp=g.day.legacy_xp+g.day.fishing_xp+g.day.other_xp
    if not int(g.day.results,0,2147483647)then g.day.results=0 end
    return g
end
local function ready(c,ctx,now)
    local own=S.ready(c,ctx)
    if not own then M.reset();return end
    if M.owner~=ctx.owner or M.zone~=ctx.zone then M.reset();M.owner=ctx.owner;M.zone=ctx.zone end
    if M.helm and (now<M.helm.at or now-M.helm.at>10)then M.helm=nil end
    local active={};for _,p in ipairs(M.digs or {})do if now>=p.at and now-p.at<=8 then active[#active+1]=p end end;M.digs=active
    return own
end
local function duplicate(c,s,now)
    local recent=M.ensure(c,now).recent;local key=require('sha256')(s);local at=recent[key]
    if type(at)=='number' and now-at<600 then return true end
    recent[key]=now;local n=0;local oldest,oldtime
    for k,t in pairs(recent)do
        if type(t)~='number' or now-t>=600 then recent[k]=nil
        else n=n+1;if not oldtime or t<oldtime then oldest=k;oldtime=t end end
    end
    if n>512 and oldest then recent[oldest]=nil end
    return false
end
local function result(c,kind,now,items,item,catch)
    local g=M.ensure(c,now);g.counts[kind]=math.min(2147483647,g.counts[kind]+1);g.day.results=g.day.results+1
    if kind=='fishing'then
        -- Keep the old mixed aggregate for backward compatibility and report any
        -- unsplit amount as legacy. Never guess its fish/item composition.
        g.fish_items=math.min(limit,g.fish_items+items)
        local t=g.fishing_split
        if type(t)~='table'then t={};g.fishing_split=t end
        if type(t.by_item)~='table'then t.by_item={}end
        local key=tostring(item)
        t[catch]=math.min(limit,units(t[catch])+items)
        t.by_item[key]=math.min(limit,units(t.by_item[key])+items)
    end
    local field=kind=='fishing' and 'fishing_xp' or 'other_xp'
    local cap=kind=='fishing' and 400 or 100
    local payout=kind=='fishing' and 2*(items or 1) or 2
    local amount=math.max(0,math.min(payout,cap-g.day[field]-g.day.legacy_xp))
    if amount>0 then
        g.day[field]=g.day[field]+amount;g.day.xp=g.day.xp+amount;g.xp=g.xp+amount
        R.fixed_award(c,amount,'gather',labels[kind],now,false)
    end
    return true
end
local function maincount(counts,item)
    -- Never include alt characters, storage bags, manual counts or an unavailable inventory.
    local bag=type(counts)=='table' and counts._main
    if type(bag)~='table'then return end
    local n=bag[item] or 0;return int(n,0,2147483647) and n or nil
end
function M.refresh(c,ctx,counts,now)
    if not ready(c,ctx,now)then return false end
    local p=M.helm;if not p then return false end
    local n=maincount(counts,p.item)
    if n and n>p.base then M.helm=nil;return result(c,p.kind,now)end
    return false
end
function M.incoming(c,e,ctx,now,counts)
    local own=ready(c,ctx,now);if not own or not e then return false end
    local messages=D.messages[ctx.zone] or {}
    if e.id==0x027 then
        local s=S.packet(e,0x027,112);if not s or u(s,4,4)~=own or u(s,12,2)~=0 then return false end
        local message=u(s,10,2)%32768;local offset=messages.FISHING_MESSAGE_OFFSET
        local item,count=u(s,16,4),u(s,20,4)
        local catch=catch_kind(item)
        if not offset or not catch or not int(count,1,255)
            or not (message==offset+39 and count==1 or message==offset+14 and count>1)then return false end
        if duplicate(c,s,now)then return false end
        return result(c,'fishing',now,count,item,catch)
    elseif e.id==0x02F then
        local s=S.packet(e,0x02F,12);if not s or u(s,4,4)~=own or s:byte(11)~=1 or not D.dig_zones[ctx.zone]then return false end
        if duplicate(c,s,now)then return false end
        M.digs[#M.digs+1]={at=now,result=false,level=false};if #M.digs>4 then table.remove(M.digs,1)end;return true
    elseif e.id==0x02A then
        local s=S.packet(e,0x02A,64)
        if not s or u(s,4,4)~=own or u(s,16,4)~=0 or u(s,20,4)~=0 then return false end
        local message=u(s,26,2)%32768;local value,second=u(s,8,4),u(s,12,4)
        local field=message==messages.ITEM_OBTAINED and int(value,1,65535) and second==0 and 'result'
            or messages.BEASTMEN_CACHE_OFFSET and message==messages.BEASTMEN_CACHE_OFFSET+5 and second==1 and int(value,1,100) and 'level'
        if not field then return false end
        local pending;for _,p in ipairs(M.digs)do if not p[field] and now-p.at>=2 then pending=p;break end end
        if not pending or duplicate(c,s,now)then return false end
        pending[field]=true
        if field=='result'then return result(c,'digging',now)end
        S.observe(c,'dig',1,value,now,true);return true
    elseif e.id==0x032 or e.id==0x034 then
        local s=S.packet(e,e.id,e.id==0x032 and 20 or 52);if not s then return false end
        if M.helm and M.helm.raw==s then return false end
        M.helm=nil
        if e.id==0x032 then return false end
        local node=D.helm[u(s,4,4)];local item=u(s,8,4)
        if not node or node.zone~=ctx.zone or u(s,40,2)~=node.index or u(s,42,2)~=node.zone
            or u(s,44,2)~=node.event or u(s,46,2)~=8 or u(s,48,2)~=node.zone or u(s,50,2)~=0
            or not int(item,1,65535) or u(s,12,4)>1 or u(s,16,4)~=0 then return false end
        for o=20,36,4 do if u(s,o,4)~=0 then return false end end
        local base=maincount(counts,item);if not base or duplicate(c,s,now)then return false end
        M.helm={item=item,kind=node.kind,base=base,at=now,raw=s};return true
    end
    return false
end
return M
