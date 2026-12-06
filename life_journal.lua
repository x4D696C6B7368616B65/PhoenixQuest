-- Passive interaction receipts and online shell time. No actions are sent.
local R=require('mog_rank');local S=require('mastery');local D=require('life_data')
local M={data=D,timer_save_interval=30,timer_sessions=setmetatable({},{__mode='k'})};local int,u=S.integer,S.u
local Trace=require('mog_sync')
local Jobs=require('job_changes')
local function note(reason,now)Trace.note('Life',reason,now)end
local bag_names={};for _,b in ipairs(require('inventory').bags)do bag_names[b[1]]=b[2]end
-- Only passive seconds are batched. Identity, role, badge, XP and interaction
-- changes retain the normal immediate changed return. Sessions never serialize.
local function timer_session(c)
    local owner=type(c.mog_rank)=='table' and c.mog_rank.owner
    local s=M.timer_sessions[c]
    if not s or s.owner~=owner then s={owner=owner};M.timer_sessions[c]=s end
    return s
end
local function timer_changed(c,now,elapsed)
    local s=timer_session(c)
    if not s.dirty_at then s.dirty_at=now-elapsed end
end
function M.timer_pending(c)return timer_session(c).dirty_at~=nil end
function M.timer_due(c,now)
    local s=timer_session(c);now=now or os.time()
    return s.dirty_at~=nil and (now<s.dirty_at or now-s.dirty_at>=M.timer_save_interval)
end
-- Call only after the shared settings save reports success. Other immediate
-- saves also checkpoint these seconds; failures leave the retry pending.
function M.saved(c)timer_session(c).dirty_at=nil end
function M.reset()
    require('npc_interactions').reset()
    require('chocobo_interactions').reset()
    require('rental_denials').reset()
    require('guild_closed').reset()
    Jobs.reset()
    M.owner=nil;M.zone=nil;M.zone_at=nil;M.last_tick=nil;M.live={};M.moves={};M.pending={};M.recent={};M.pirate_ride=nil
end
M.reset()
function M.ensure(c)
    local p=R.ensure(c);if type(p.life)~='table'then p.life={}end;local g=p.life
    for _,k in ipairs({'counts','credits','last_credit','doors','shells','achievements','recent'})do if type(g[k])~='table'then g[k]={}end end
    for _,k in ipairs(D.order)do
        if not int(g.counts[k],0,2147483647)then g.counts[k]=0 end
        if not int(g.credits[k],0,2147483647)then g.credits[k]=0 end
    end
    for _,k in ipairs({'guild_closed','guild_colleague'})do if not int(g.counts[k],0,2147483647)then g.counts[k]=0 end end
    if type(g.enabled)~='table' or type(g.enabled[1])~='boolean'then g.enabled={true}end
    if not int(g.xp,0,2147483647)then g.xp=0 end
    for _,map in ipairs({g.last_credit,g.doors})do for key,at in pairs(map)do if not int(at,0,4102444800)then map[key]=nil end end end
    if type(g.day)~='table' or type(g.day.key)~='string' or not int(g.day.xp,0,50)then g.day=nil end
    return g
end
function M.pirate_counts(c)
    local g=M.ensure(c)
    if type(g.pirate_encounters)~='table'then g.pirate_encounters={}end
    local rows=g.pirate_encounters
    for _,key in ipairs({'227','228'})do
        if not int(rows[key],0,2147483647)then rows[key]=0 end
    end
    return rows
end
local function ready(c,ctx)
    local p=R.ensure(c);local g=M.ensure(c)
    if M.owner~=p.owner then M.reset();M.owner=p.owner end
    return type(p.owner)=='string' and ctx and ctx.owner==p.owner and int(ctx.zone,1,511) and g.enabled[1]
end
function M.pause(keep_route)
    require('npc_interactions').reset()
    require('chocobo_interactions').reset()
    require('rental_denials').reset()
    require('guild_closed').reset()
    Jobs.reset()
    M.last_tick=nil;M.live={};M.moves={};M.pending={}
    if not keep_route then M.zone=nil;M.zone_at=nil;M.pirate_ride=nil end
end
local function event(c,kind,now,target)
    local g=M.ensure(c);local d=D.tracks[kind];if not d then return false end
    g.counts[kind]=math.min(2147483647,g.counts[kind]+1)
    local last=g.last_credit[kind];local credit=not last or now>=last+d.interval
    if kind=='doors' and target then
        local old=g.doors[tostring(target)];credit=credit and (not old or now>=old+60)
        if credit then g.doors[tostring(target)]=now end
        for k,at in pairs(g.doors)do if type(at)~='number' or now-at>60 then g.doors[k]=nil end end
    end
    local xp=0
    if credit then
        g.last_credit[kind]=now;g.credits[kind]=math.min(2147483647,g.credits[kind]+1)
        if kind~='delivery' then
            xp=require('activity_xp').award(c,kind,now,kind..':'..now)
            local ledger=require('activity_xp').ensure(c,now)
            g.day={key=ledger.day.key,xp=ledger.day.families.life or 0};g.xp=g.xp+xp
        end
    end
    if kind=='moogle' or kind=='delivery'then note(kind..' confirmed credit='..tostring(credit)..' xp='..tostring(xp)..' dailyXP='..tostring(g.day and g.day.xp or 0),now)end
    table.insert(g.recent,1,{kind=kind,at=now,xp=xp,credit=credit});while #g.recent>12 do table.remove(g.recent)end
    return true
end
-- Preserve combined rank evidence; only the confirmed direction owns XP.
local function delivery_event(c,cmd,now)
    event(c,'delivery',now)
    local g=M.ensure(c);local kind=cmd==13 and 'delivery_send' or 'delivery_receive'
    local last=g.last_credit[kind];local credit=not last or now>=last+D.tracks[kind].interval
    g.counts[kind]=math.min(2147483647,g.counts[kind]+1)
    if credit then
        g.last_credit[kind]=now;g.credits[kind]=math.min(2147483647,g.credits[kind]+1)
    end
    local xp=credit and require('activity_xp').award(c,kind,now,kind..':'..now) or 0
    local ledger=require('activity_xp').ensure(c,now);g.day={key=ledger.day.key,xp=ledger.day.families.life or 0};g.xp=g.xp+xp
    local receipt=g.recent[1];receipt.xp=xp;receipt.aggregate_credit=receipt.credit;receipt.kind=kind;receipt.credit=credit
    note(kind..' confirmed credit='..tostring(credit)..' xp='..tostring(receipt.xp),now)
    return true
end
-- Confirmed identity changes share the bounded life allowance.
function M.refresh_jobs(c,core,ctx,now)
    if not ready(c,ctx) or not int(now,0,4102444800)then Jobs.reset();return false end
    if not Jobs.refresh(core,ctx,now)then return false end
    local g=M.ensure(c);local kind='jobchange';local last=g.last_credit[kind]
    local credit=not last or now>=last+D.tracks[kind].interval
    g.counts[kind]=math.min(2147483647,g.counts[kind]+1)
    if credit then g.last_credit[kind]=now;g.credits[kind]=math.min(2147483647,g.credits[kind]+1)end
    local xp=credit and require('activity_xp').award(c,kind,now,kind..':'..now) or 0
    local ledger=require('activity_xp').ensure(c,now);g.day={key=ledger.day.key,xp=ledger.day.families.life or 0};g.xp=g.xp+xp
    table.insert(g.recent,1,{kind=kind,at=now,xp=xp,credit=credit})
    while #g.recent>12 do table.remove(g.recent)end
    return true
end
local function fresh(s,now)
    local at=M.recent[s];if at and now-at<10 then return false end
    M.recent[s]=now;for k,t in pairs(M.recent)do if now-t>=10 then M.recent[k]=nil end end
    return true
end
-- Phoenix Linkshell Extra occupies 24 bytes; Ashita item_t.Extra exposes 28.
-- The trailing four bytes are not interpreted or used as equipment evidence.
function M.decode_shell(item)
    if not item or not int(item.id,513,515) or type(item.extra)~='string' or (#item.extra~=24 and #item.extra~=28) then return end
    local s=item.extra;local id=u(s,0,4);local role=s:byte(9)
    if id==0 or not D.roles[role]then return end
    local name={};local packed=s:sub(10,24)
    for at=0,19 do
        local v=0
        for bit=0,5 do local n=at*6+bit;v=v+math.floor(packed:byte(math.floor(n/8)+1)/2^(n%8))%2*2^bit end
        if v==63 then break elseif v==0 then if #name>0 then table.remove(name)end;break end
        name[#name+1]=v<=26 and string.char(96+v) or v<=52 and string.char(65+v-27) or string.char(48+v-53)
    end
    name=table.concat(name);if name=='' or #name>20 or not name:match('^[A-Za-z0-9]+$')then return end
    return {id=tostring(id),name=name,role=role,equipped=item.flags==0x13}
end
local function badge(c,g,key,now)
    if g.achievements[key]then return false end
    for _,b in ipairs(D.badges)do if b[1]==key then
        g.achievements[key]=now;g.xp=g.xp+b[3];R.fixed_award(c,b[3],'life',b[2],now,false);return true
    end end
    return false
end
function M.refresh(c,ctx,counts,now)
    if not ready(c,ctx) or not int(now,0,4102444800)then M.pause(false);return false end
    local g=M.ensure(c);local changed=false
    if M.zone~=ctx.zone then
        M.pirate_ride=nil
        local boat=D.boats[ctx.zone]
        if M.zone and M.zone_at and now>=M.zone_at and now-M.zone_at<=300 and boat and boat.ports[M.zone]then
            changed=event(c,'boats',now) or changed
            -- Selection of a pirate variant is not itself an encounter.
            if boat.pirates then M.pirate_ride={zone=ctx.zone,at=now}end
        end
    end
    M.zone=ctx.zone;M.zone_at=now
    if type(counts)~='table' or type(counts._shell_instances)~='table'then M.last_tick=nil;M.live={};return changed end
    local live={};local elapsed=M.last_tick and now-M.last_tick or 0
    if elapsed<0 or elapsed>15 then elapsed=0 end
    for _,item in ipairs(counts._shell_instances)do
        local shell=M.decode_shell(item)
        if shell and shell.equipped and not live[shell.id]then
            live[shell.id]=shell
            local row=g.shells[shell.id]
            if type(row)~='table'then row={name=shell.name,seconds=0,first_seen=now,roles={}};g.shells[shell.id]=row;changed=true end
            if not int(row.seconds,0,2147483647)then row.seconds=0 end
            row.roles=type(row.roles)=='table' and row.roles or {}
            if not row.roles[tostring(shell.role)]then row.roles[tostring(shell.role)]=now;changed=true end
            if row.role~=shell.role or row.name~=shell.name then row.role=shell.role;row.name=shell.name;changed=true end
            if M.live[shell.id] and elapsed>0 then row.seconds=math.min(2147483647,row.seconds+elapsed);timer_changed(c,now,elapsed) end
            if not g.selected or not g.shells[g.selected]then g.selected=shell.id;changed=true end
            changed=badge(c,g,'member',now) or changed
            if shell.role==1 then changed=badge(c,g,'leader',now) or changed
            elseif shell.role==2 then changed=badge(c,g,'sackholder',now) or changed end
        end
    end
    M.live=live;M.last_tick=math.max(now,M.last_tick or now)
    local pending={}
    for _,p in ipairs(M.moves)do
        if now>=p.at and now-p.at<=10 then
            local loc=counts._locations and counts._locations[p.id]
            local unavailable={};for _,b in ipairs(counts._unavailable or {})do unavailable[b]=true end
            if not unavailable[bag_names[p.from]] and not unavailable[bag_names[p.to]] and (not loc or (loc[p.from] or 0)<=p.before-p.quantity) and loc and (loc[p.to] or 0)>=p.dest+p.quantity then
                changed=event(c,'storage',now) or changed
                -- A cumulative snapshot is evidence for quantities, not for every
                -- request that happens to fit it. Reserve this matched decrease
                -- and increase against overlapping pending requests, including
                -- earlier requests that have not matched their other endpoint.
                -- Requests captured after this movement already have advanced
                -- baselines, so min/max leave those legitimate baselines intact.
                for _,other in ipairs(M.moves)do
                    if other~=p and other.id==p.id then
                        if other.from==p.from then other.before=math.min(other.before,p.before-p.quantity)end
                        if other.to==p.to then other.dest=math.max(other.dest,p.dest+p.quantity)end
                    end
                end
            else pending[#pending+1]=p end
        end
    end
    M.moves=pending
    return changed
end
function M.capture_move(inv,s,now)
    local from,to,slot=s:byte(9,11);local quantity=u(s,4,4)
    if not D.bags[from] or not D.bags[to] or from==to or not int(slot,1,80) or quantity==0 then return end
    local ok,result=pcall(function()
        local item=inv:GetContainerItem(from,slot)
        if not item or not int(item.Id,1,65535) or not int(item.Count,1,2147483647) then return end
        local amount=quantity==4294967295 and item.Count or quantity
        if amount>item.Count then return end
        local totals={}
        for _,bag in ipairs({from,to})do
            local n=0;local max=inv:GetContainerCountMax(bag);if not int(max,1,80)then return end
            for i=1,max do local v=inv:GetContainerItem(bag,i);if v and v.Id==item.Id then n=n+(v.Count or 0)end end
            totals[bag]=n
        end
        return {id=item.Id,from=from,to=to,quantity=amount,before=totals[from],dest=totals[to],at=now}
    end)
    return ok and result or nil
end
function M.outgoing(c,e,ctx,now,inv)
    if not ready(c,ctx) or not int(now,0,4102444800)then note('handler rejected: character/zone/enabled/time',now);return false end
    local s
    if e.id==0x01A then
        s=S.packet(e,0x01A,28);if not s or u(s,10,2)~=0 then note('NPC request rejected: packet shape/action',now);return false end
        local id=u(s,4,4)
        if math.floor(id/4096)%512~=ctx.zone or u(s,8,2)~=id%4096 then note('NPC request rejected: zone/index mismatch',now);return false end
        note('NPC whitelist='..tostring(require('life_moogles')[id]==true)..' zone='..tostring(ctx.zone),now)
        if require('life_doors')[id] and fresh('door:'..s,now)then return event(c,'doors',now,id)end
        if require('life_moogles')[id] and fresh('moogle:'..s,now)then
            -- Request observed; credit only on a matching server response.
            M.pending.mog={at=now,zone=ctx.zone,id=id};note('Moogle request matched; awaiting response',now)
            return false
        end
        return false
    elseif e.id==0x04D then
        s=S.packet(e,0x04D,32);if not s then note('delivery request rejected: packet shape',now);return false end
        local cmd=s:byte(5)
        if (cmd==13 or cmd==14) and s:sub(6,12)==string.rep('\255',7) and fresh('mail:'..s,now)then
            M.pending.mail={cmd=cmd,at=now,zone=ctx.zone};note('delivery opening request matched',now)
        elseif cmd==15 then M.pending.mail=nil;note('delivery close; pending cleared',now)
        else note('delivery request is not a matched opening (command/pattern/duplicate)',now)end
    elseif e.id==0x0FA or e.id==0x0FB then
        s=S.packet(e,e.id,e.id==0x0FA and 16 or 8);if not s then return false end
        local id=u(s,4,2);local slot,bag=s:byte(7,8)
        if id>0 and int(slot,1,80) and (bag==1 or bag==9) and fresh('layout:'..s,now)then
            M.pending.layout={id=id,slot=slot,bag=bag,at=now,zone=ctx.zone}
        end
    elseif e.id==0x029 then
        s=S.packet(e,0x029,12);if not s or not inv or not fresh('move:'..s,now)then return false end
        local p=M.capture_move(inv,s,now)
        if p then M.moves[#M.moves+1]=p;if #M.moves>32 then table.remove(M.moves,1)end end
    end
    return false
end
-- Phoenix pirate-zone tables: only these four scripted Crossbones on each
-- route are wave evidence. Ordinary deck mobs, Sea Horror and fish do not count.
-- Look at the already-received entity update; never query or target a mob.
function M.pirate_incoming(c,e,ctx,now)
    local ride=M.pirate_ride
    if not ride or ride.seen or not ctx or ctx.zone~=ride.zone or ctx.owner~=M.owner
        or not int(now,0,4102444800) or now<ride.at then return false end
    local data=e and e.data
    if type(data)~='string' or #data<48 or #data>88 then return false end
    local ids=D.boats[ride.zone].pirates
    local id=u(data,4,4)
    if id<ids[1] or id>ids[2] then return false end
    local s=S.packet(e,0x00E,#data)
    if not s or u(s,8,2)~=id%4096 then return false end
    -- General update, not despawn; HPP and the live-mob flag are meaningful.
    local mask,hp=s:byte(11),s:byte(31)
    if math.floor(mask/4)%2~=1 or math.floor(mask/32)%2==1 or hp<1 or hp>100
        or math.floor(s:byte(38)/8)%2~=1 or not ready(c,ctx) or M.pirate_ride~=ride then return false end
    ride.seen=true
    local key=tostring(ride.zone);local totals=M.pirate_counts(c)
    totals[key]=math.min(2147483647,totals[key]+1)
    return true
end
function M.incoming(c,e,ctx,now)
    if not ready(c,ctx) or not int(now,0,4102444800)then note('handler rejected: character/zone/enabled/time',now);return false end
    if e.id==0x02E then
        local s=S.packet(e,0x02E,4)
        if not s then note('Moogle response rejected: packet shape',now)end
        if s and fresh('mog:'..s,now)then
            local p=M.pending.mog;M.pending.mog=nil
            if p and p.zone==ctx.zone and now>=p.at and now-p.at<=10 then
                return event(c,'moogle',now)
            end
            note('Moogle response unmatched/expired/wrong zone',now)
            -- Unmatched responses are diagnostics only; never award blindly.
        end
    elseif e.id==0x04B then
        local p=M.pending.mail;local s=S.packet(e,0x04B,20)
        if p and s and now>=p.at and now-p.at<=10 and ctx.zone==p.zone and s:byte(5)==p.cmd and s:byte(13)==1
            and s:byte(6)==(p.cmd==13 and 2 or 1)then
            M.pending.mail=nil;return delivery_event(c,p.cmd,now)
        end
        note('delivery response not credited: pending='..tostring(p~=nil)..' shape='..tostring(s~=nil)..' (command/status/type/time/zone must match)',now)
    elseif e.id==0x0FA then
        local p=M.pending.layout;local s=S.packet(e,0x0FA,16)
        if p and s and now>=p.at and now-p.at<=10 and ctx.zone==p.zone and u(s,4,2)==p.id
            and s:byte(11)==p.slot and s:byte(12)==p.bag and s:byte(7)==0 then
            M.pending.layout=nil;return event(c,'decor',now)
        end
    end
    return false
end
function M.selected(c)
    local g=M.ensure(c);return g.selected and g.shells[g.selected],g.selected
end
function M.count(c,key)
    if key=='linkshell'then local row=M.selected(c);return row and row.seconds or 0 end
    return M.ensure(c).credits[key] or 0
end
return M
