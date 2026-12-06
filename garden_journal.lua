-- Observed garden records and bounded, fixed rewards. Never initiates game actions.
local R=require('mog_rank');local S=require('mastery');local D=require('garden_data')
local M={data=D,plant_cap=10,examine_cap=20,xp_cap=100,receipt_limit=80}
local int,u=S.integer,S.u
local Trace=require('mog_sync')
local function note(reason,now)Trace.note('Garden',reason,now)end
local function reject(reason,now)note(reason,now);return false end
function M.reset()M.owner=nil;M.zone=nil;M.live={};M.pending=nil;M.scan_at=nil;M.scan_capacity={} end
M.reset()
-- Totals are authoritative; incomplete historical receipts cannot allocate legacy XP.
local xp_kinds={'plant','examine','feed','harvest','unattributed'}
local function category_map(map,total)
    local out,sum={},0
    local valid=type(map)=='table'
    for _,kind in ipairs(xp_kinds)do
        local value;if valid then value=map[kind]end
        if value==nil then value=0 end
        if not int(value,0,2147483647)then valid=false;value=0 end
        out[kind]=value;sum=sum+value
    end
    if not valid or sum>total then
        for _,kind in ipairs(xp_kinds)do out[kind]=0 end
        sum=0
    end
    out.unattributed=out.unattributed+total-sum
    return out
end
function M.ensure(c,now)
    local rank=R.ensure(c);if type(rank.garden)~='table'then rank.garden={}end;local g=rank.garden
    for _,k in ipairs({'pots','cycles','receipts','counts','plant_days'})do if type(g[k])~='table'then g[k]={}end end
    for _,k in ipairs({'plant','examine','feed','harvest','uproot'})do if not int(g.counts[k],0,2147483647)then g.counts[k]=0 end end
    if not int(g.xp,0,2147483647)then g.xp=0 end
    if type(g.show)~='table' or type(g.show[1])~='boolean'then g.show={true}end
    -- The historical show default is permission, never an explicit pin.
    if type(g.pin)~='table' or type(g.pin[1])~='boolean'then g.pin={false}end
    if type(g.alerts)~='table' or type(g.alerts[1])~='boolean'then g.alerts={true}end
    require('garden_alerts').ensure(g)
    require('garden_attention').ensure(g)
    -- Start attribution prospectively. Never reconstruct lifetime sums from 80 receipts.
    local x=g.xp_sources
    if type(x)~='table' or not int(x.current,0,2147483647) or not int(x.history,0,2147483647)
        or not int(x.unattributed,0,2147483647) or x.current+x.history+x.unattributed~=g.xp then
        g.xp_sources={current=0,history=0,unattributed=g.xp}
    end
    g.xp_by_kind=category_map(g.xp_by_kind,g.xp)
    local day=R.period(c,now).key
    if type(g.day)=='table' and type(g.day.key)=='string' and type(g.day.planted_slots)=='table'then
        g.plant_days[g.day.key]={count=g.day.plantings or 0,slots=g.day.planted_slots,xp=g.day.xp or 0,
            xp_by_kind=category_map(g.day.xp_by_kind,int(g.day.xp,0,M.xp_cap) and g.day.xp or 0)}
    end
    if type(g.day)~='table' or type(g.day.key)~='string' or g.day.key<day then g.day={key=day,xp=0,examines=0}end
    for _,k in ipairs({'xp','examines'})do if not int(g.day[k],0,k=='xp' and M.xp_cap or M.examine_cap)then g.day[k]=0 end end
    if not int(g.day.plantings,0,M.plant_cap)then g.day.plantings=0 end
    if type(g.day.planted_slots)~='table'then g.day.planted_slots={}end
    g.day.xp_by_kind=category_map(g.day.xp_by_kind,g.day.xp)
    for _,ledger in pairs(g.plant_days)do
        if type(ledger)=='table'then
            ledger.xp_by_kind=category_map(ledger.xp_by_kind,int(ledger.xp,0,M.xp_cap) and ledger.xp or 0)
        end
    end
    for key in pairs(g.plant_days)do if key<require('rank_clock').day((now or os.time())-181*86400)then g.plant_days[key]=nil end end
    return g
end
local function ready(c,ctx,now)
    if not int(now,0,4102444800) or not S.ready(c,ctx)then M.reset();return false end
    if M.owner~=ctx.owner or M.zone~=ctx.zone then M.reset();M.owner=ctx.owner;M.zone=ctx.zone end
    if M.pending and (now<M.pending.at or now-M.pending.at>15)then note('pending expired',now);M.pending=nil end
    return true
end
local function same(a,b)
    if not a or not b then return false end
    for _,k in ipairs({'id','bag','slot','stage','seed','feed1','feed2','installed','dried','examined','planted','nextstep'})do if a[k]~=b[k]then return false end end
    return true
end
local function record(c,p,now)
    local g=M.ensure(c,now);local key=D.key(p);local old=g.pots[key]
    p.seen_at=now;M.live[key]=p
    if same(old,p)then
        -- Persist a freshness checkpoint at most once per minute.
        if old.seen_at and now-old.seen_at<60 then return false end
    end
    g.pots[key]=p;return true
end
local function cycle(g,p,now)
    local key=D.cycle(p);local q=g.cycles[key]
    if type(q)~='table'then q={claims={},at=now};g.cycles[key]=q end
    q.at=math.max(q.at or 0,now)
    return q
end
local function capacity(p)
    -- Retained display observations may include a pot's previous slot. Only
    -- pots co-observed in the same fresh scan can establish multiple capacity.
    return math.max(1,M.scan_capacity[D.cycle(p)] or 0)
end
local function claim(g,p,key,now)
    local q=cycle(g,p,now);local a=q.claims[key]
    if type(a)~='table'then a={n=0,slots={}};q.claims[key]=a end
    local slot=D.key(p)
    -- The shared capacity also prevents moving a planted pot from repaying a stage.
    if a.slots[slot] or a.n>=capacity(p)then return false end
    a.slots[slot]=true;a.n=a.n+1;return true
end
local function receipt(c,p,kind,amount,reason,now,item,quantity,history)
    note('receipt '..kind..' candidateXP='..tostring(amount)..' reason='..reason,now)
    local g=M.ensure(c,now);g.counts[kind]=math.min(2147483647,g.counts[kind]+1)
    if amount>0 then
        local ledger=history and g.plant_days[history] or g.day
        amount=math.min(amount,M.xp_cap-(ledger.xp or 0))
        if amount==0 then reason='Daily gardening XP cap reached' end
        if amount>0 then
            R.fixed_award(c,amount,'garden','Gardening: '..kind,now,history~=nil)
            g.xp=g.xp+amount;ledger.xp=(ledger.xp or 0)+amount
            local category=g.xp_by_kind[kind]~=nil and kind or 'unattributed'
            g.xp_by_kind[category]=g.xp_by_kind[category]+amount
            ledger.xp_by_kind[category]=ledger.xp_by_kind[category]+amount
            local source=history and 'history' or 'current';g.xp_sources[source]=(g.xp_sources[source] or 0)+amount
            if history==g.day.key then
                g.day.xp=ledger.xp;g.day.xp_by_kind=category_map(ledger.xp_by_kind,ledger.xp)
            elseif not history and g.plant_days[g.day.key]then
                g.plant_days[g.day.key].xp=g.day.xp
                g.plant_days[g.day.key].xp_by_kind=category_map(g.day.xp_by_kind,g.day.xp)
            end
        end
    end
    local r={at=now,kind=kind,xp=amount,reason=reason,bag=p.bag,slot=p.slot,id=p.id,seed=p.seed,
        stage=p.stage,cycle=D.cycle(p),stage_key=D.stage_key(p),item=item,quantity=quantity,planted_at=kind=='plant' and p.planted_at or nil,history=history}
    table.insert(g.receipts,1,r);while #g.receipts>M.receipt_limit do table.remove(g.receipts)end
    return true,r
end
local function planting(c,p,now,imported)
    local g=M.ensure(c,now)
    if not claim(g,p,'plant',now)then return false end
    local date=require('rank_clock').day(p.planted_at);local today=date==g.day.key
    local ledger
    if today then ledger={count=g.day.plantings,slots=g.day.planted_slots,xp=g.day.xp,
        xp_by_kind=category_map(g.day.xp_by_kind,g.day.xp)};g.plant_days[date]=ledger
    else ledger=g.plant_days[date] or {count=0,slots={},xp=0,xp_by_kind=category_map(nil,0)};g.plant_days[date]=ledger end
    local slot=D.key(p);local amount,reason=0,'Plant and seed recorded'
    if ledger.slots[slot]then reason='This pot slot already earned planting XP on its planting date'
    elseif ledger.count>=M.plant_cap then reason='10 planting credits reached for the original JP date'
    elseif ledger.xp>=M.xp_cap then reason='Gardening XP cap reached for the original JP date'
    else
        amount=2;ledger.count=ledger.count+1;ledger.slots[slot]=true
        reason=imported and ('Planting history confirmed | JP '..date) or 'Confirmed planting; first credit for this pot slot today'
    end
    if today then g.day.plantings=ledger.count end
    return receipt(c,p,'plant',amount,reason,now,nil,nil,(imported or not today) and date or nil)
end
-- Legacy claims did not record whether they paid. Release only a known zero
-- care-flag rejection when the complete lifetime examine receipt set survives,
-- and no paid receipt can belong to this plant/stage (including moved pots).
local function legacy_unpaid(g,p)
    local n,zero=0,false
    for _,r in ipairs(g.receipts)do
        if r.kind=='examine'then
            n=n+1
            if not int(r.xp,0,2147483647)then return false end
            local candidate=r.id==p.id and r.seed==p.seed and r.stage==p.stage
                and (type(r.at)~='number' or r.at>=p.planted_at)
                and (r.cycle==nil or r.cycle==D.cycle(p))
            if candidate and r.xp>0 then return false end
            if candidate and r.xp==0 and r.bag==p.bag and r.slot==p.slot
                and r.reason=='Stage already examined before this action; no repeat XP'then zero=true end
        end
    end
    return zero and n==g.counts.examine
end
local function used(g,p,key)
    local q=g.cycles[D.cycle(p)];local a=q and q.claims and q.claims[key]
    return type(a)=='table' and (a.slots[D.key(p)] or a.n>=capacity(p)) or false
end
local function legacy_used(g,p)
    local q=g.cycles[D.cycle(p)]
    for key in pairs(q and q.claims or {})do
        if tonumber(key:match('^examine:(%d+):'))==p.stage and used(g,p,key)then return true end
    end
    return false
end
-- One read-only decision for both confirmed care awards and journal visibility.
-- A zero-valued duplicate is a check only, not another receipt.
local function examine_policy(g,p,day)
    if used(g,p,'care:'..p.stage)then
        return 0,'This growth stage already earned examine XP',true
    end
    if legacy_used(g,p) and not legacy_unpaid(g,p)then
        return 0,'Existing stage claim retained; legacy history cannot prove it unpaid',true
    end
    if not p.installed then return 0,'Pot is no longer placed; no care XP'
    elseif p.stage==0 then return 0,'Empty pot; no care XP'
    elseif p.stage==1 then return 0,'New planting; care XP starts after its first growth stage'
    elseif p.stage>=10 or p.dried then return 0,'Plant is not growing; no care XP'
    elseif day.examines>=M.examine_cap then return 0,'20 credited examines reached for this JP day'
    elseif day.xp>=M.xp_cap then return 0,'Daily gardening XP cap reached' end
    return 2,'First confirmed examine for this growth stage'
end
local function examine(c,p,now)
    local g=M.ensure(c,now)
    -- This is an acknowledged touch, even when the daily XP cap pays zero.
    g.attention_touched[D.key(p)]={cycle=D.cycle(p),stage=p.stage}
    local amount,reason,duplicate=examine_policy(g,p,g.day)
    if duplicate then
        g.last_check={at=now,bag=p.bag,slot=p.slot,reason=reason};note(reason,now);return true
    end
    if amount>0 then
        if not claim(g,p,'care:'..p.stage,now)then return false end
        g.day.examines=g.day.examines+1
    end
    g.last_check={at=now,bag=p.bag,slot=p.slot,reason=reason}
    return receipt(c,p,'examine',amount,reason,now)
end
local function stored(counts,id)
    if type(counts)~='table' or type(counts._locations)~='table'then return end
    for _,bag in ipairs(counts._unavailable or {})do if bag=='SAFE' or bag=='SAFE2'then return end end
    local loc=counts._locations[id] or {};return (loc[1] or 0)+(loc[9] or 0)
end
local function finish(c,now,counts)
    local pending=M.pending
    if pending then note('finish '..pending.kind..' ack='..tostring(pending.ack==true)..' potConfirmed='..tostring(pending.confirmed==true)..' harvestResult='..tostring(pending.result~=nil)..' inventorySnapshot='..tostring(counts~=nil),now)end
    if not pending or not (pending.ack or (pending.kind=='examine' and pending.confirmed)) then return false end
    local old=pending.pot;local current=M.live[D.key(old)]
    if not current or current.id~=old.id then return false end
    local g=M.ensure(c,now)
    if pending.kind=='examine' then
        -- An examination must be confirmed by a successful action acknowledgement
        -- or a matching server pot update. Do not count outgoing clicks alone.
        if not (pending.ack or pending.confirmed) then return false end
        M.pending=nil
        -- The acknowledgement identifies a pot slot, not its plant or growth stage.
        -- Never apply an earlier stage's care flag to a newer stage, or consume
        -- that newer stage's claim when the action context is ambiguous.
        if D.cycle(current)~=D.cycle(old) or D.stage_key(current)~=D.stage_key(old)then
            local reason='Plant growth stage changed during this check; examine again'
            g.last_check={at=now,bag=current.bag,slot=current.slot,reason=reason}
            note('examine deferred: plant/stage changed before confirmation',now)
            return true
        end
        return examine(c,current,now)
    end
    if pending.kind=='plant' and pending.confirmed and current.seed==pending.seed and current.stage==1
        and current.planted~=old.planted and current.planted_at>=pending.at-5 and current.planted_at<=now+5 then
        M.pending=nil
        return planting(c,current,now,false)
    elseif pending.kind=='feed' and pending.confirmed and D.cycle(old)==D.cycle(current)
        and current.stage>old.stage and ((old.stage==4 and current.feed1==pending.crystal)
            or (old.stage==7 and current.feed2==pending.crystal))then
        M.pending=nil
        if not claim(g,old,'feed:'..old.stage,now)then return false end
        return receipt(c,current,'feed',5,'Confirmed crystal feed',now,pending.crystal+4095,1)
    elseif (pending.kind=='harvest' or pending.kind=='uproot') and pending.confirmed and current.stage==0 then
        if pending.kind=='harvest'then
            local result=pending.result;if not result then return false end
            local count=stored(counts,result.item);local baseline=stored(pending.counts,result.item)
            if not count or not baseline or count<=baseline then return false end
            M.pending=nil
            if not claim(g,old,'harvest',now)then return false end
            return receipt(c,old,'harvest',10,'Harvest confirmed in Mog Safe',now,result.item,math.min(result.quantity,count-baseline))
        end
        M.pending=nil
        if not claim(g,old,'uproot',now)then return false end
        return receipt(c,old,'uproot',0,'Plant removed; no XP',now)
    end
    return false
end
function M.refresh(c,ctx,counts,now,import_history)
    if not ready(c,ctx,now) or type(counts)~='table' or type(counts._garden_instances)~='table'then return false end
    local g=M.ensure(c,now);local live,changed={},false;local capacities={}
    for _,v in ipairs(counts._garden_instances)do
        local p=D.decode(v.id,v.bag,v.slot,v.extra)
        if not p and Trace.active(now) then note('inventory pot decode rejected: bag='..tostring(v.bag)..' slot='..tostring(v.slot)..' ExtraType='..type(v.extra)..' ExtraLength='..tostring(type(v.extra)=='string' and #v.extra or 0),now)end
        if p then
            live[D.key(p)]=true
            if p.installed then local key=D.cycle(p);capacities[key]=(capacities[key] or 0)+1 end
            if record(c,p,now)then changed=true end
        end
    end
    -- A normal container snapshot is NOT a complete furnishing/gardening registry.
    -- Keep previously observed plants when they are absent from the latest bag scan.
    -- Only an explicit confirmed removal/harvest event may retire a pot record.
    -- This is essential when viewing the same Mog House garden from another nation.

    M.scan_at=now;M.scan_capacity=capacities
    local result,award=finish(c,now,counts)
    local imports,total=0,0
    for _,p in pairs(import_history and M.live or {})do
        if live[D.key(p)] and p.stage>0 and p.planted_at<=now and now-p.planted_at<=180*86400
            and not (M.pending and D.key(M.pending.pot)==D.key(p))then
            local added,r=planting(c,p,now,true)
            if added then changed=true;imports=imports+1;total=total+(r.xp or 0)end
        end
    end
    if total>0 and not award then award={kind='planting history',xp=total,imported=true}end
    -- No care action can pay again after its plant's ledger expires: old plants
    -- outside this history horizon are observation-only below.
    for key,q in pairs(g.cycles)do if type(q.at)=='number' and now-q.at>180*86400 then g.cycles[key]=nil;changed=true end end
    return result or changed,award
end
function M.outgoing(c,e,ctx,now,counts)
    if not ready(c,ctx,now)then return reject('request rejected: character/zone not ready',now) end
    local size=e.id==0x0FD and 8 or (e.id==0x0FC or e.id==0x0FE) and 12
    if not size then return false end
    local s=S.packet(e,e.id,size);if not s then return reject('request rejected: packet size/header/modified/injected',now) end
    M.refresh(c,ctx,counts,now);M.pending=nil
    if not M.scan_at or now-M.scan_at>5 or now<M.scan_at then return reject('request rejected: no fresh pot scan',now) end
    local id=u(s,4,2);local slot,bag
    if e.id==0x0FC then slot,bag=s:byte(9),s:byte(11)else slot,bag=s:byte(7),s:byte(8)end
    local p=M.live[tostring(bag)..':'..tostring(slot)]
    if not p then return reject('request rejected: no decoded pot for bag/slot',now) end
    note(string.format('pot bag=%d slot=%d item=%d stage=%d seed=%d feed1=%d feed2=%d installed=%s examined=%s age=%d',p.bag,p.slot,p.id,p.stage,p.seed,p.feed1,p.feed2,tostring(p.installed),tostring(p.examined),now-p.seen_at),now)
    if p.id~=id or not p.installed or now-p.seen_at>5 or now<p.seen_at then return reject('request rejected: pot identity/install/freshness',now) end
    local kind,seed,crystal
    if e.id==0x0FD then kind='examine'
    elseif e.id==0x0FC then
        local item=u(s,6,2)
        for i,v in ipairs(D.seeds)do if v[1]==item then seed=i;kind='plant';break end end
        if item>=4096 and item<=4103 and (p.stage==4 or p.stage==7)then kind='feed';crystal=item-4095 end
    elseif e.id==0x0FE and p.stage>0 and s:byte(9)<=1 then kind=s:byte(9)==0 and p.stage==10 and 'harvest' or 'uproot'end
    if not kind then return reject('request rejected: action/item/stage not recognized',now) end
    -- Old or implausibly future plant timestamps may be displayed, never rewarded.
    if p.stage>0 and (p.planted_at>now+5 or now-p.planted_at>180*86400)then return reject('request rejected: plant timestamp outside horizon',now) end
    M.pending={kind=kind,pot=p,at=now,seed=seed,crystal=crystal,counts=counts};note('pending '..kind..'; awaiting server confirmation',now);return true
end
function M.incoming(c,e,ctx,now)
    if not ready(c,ctx,now)then return reject('incoming rejected: character/zone not ready',now)end
    local pending=M.pending
    if e.id==0x020 then
        local s=S.packet(e,0x020,44);if not s then if pending then note('pot update rejected: packet shape',now)end;return false end
        local id,bag,slot=u(s,12,2),s:byte(15),s:byte(16)
        if u(s,4,4)~=1 then if pending then note('pot update rejected: count is not one',now)end;return false end
        local p=D.decode(id,bag,slot,s:sub(18,41));if not p then if pending then note('pot update rejected: identity/Extra decode',now)end;return false end
        local changed=record(c,p,now)
        if pending then note(string.format('server pot bag=%d slot=%d stage=%d seed=%d examined=%s',p.bag,p.slot,p.stage,p.seed,tostring(p.examined)),now)end
        if pending and D.key(p)==D.key(pending.pot) and id==pending.pot.id then
            -- The garden examine reply can arrive as a pot update rather than
            -- the generic action acknowledgement on some server builds.
            if pending.kind=='examine' then
                pending.confirmed = (p.examined and not pending.pot.examined) or false
            else
                pending.confirmed=true
            end
        end
        local done,award=finish(c,now);return changed or done,award
    elseif e.id==0x0FA and pending then
        local s=S.packet(e,0x0FA,16);if not s or u(s,4,2)~=pending.pot.id or s:byte(11)~=pending.pot.slot
            or s:byte(12)~=pending.pot.bag or s:byte(7)~=0 then return reject('ack rejected: shape/pot identity/status',now) end
        pending.ack=true;note('matching success acknowledgement',now);local done,award=finish(c,now);return done,award
    elseif e.id==0x009 and pending and pending.kind=='harvest'then
        local s=S.packet(e,0x009,72)
        if not s or u(s,4,4)~=0 or u(s,8,2)~=0 or u(s,10,2)~=134 or s:byte(13)~=0 then return false end
        local item,quantity=s:sub(14):match('^Para0 (%d+) Para1 (%d+)%z')
        item,quantity=tonumber(item),tonumber(quantity)
        if not int(item,1,65535) or not int(quantity,1,255)then return false end
        pending.result={item=item,quantity=quantity};return false
    end
    return false
end
function M.pots(c,now)
    local rows={};for _,p in pairs(M.ensure(c,now).pots)do rows[#rows+1]=p end
    table.sort(rows,function(a,b)return a.bag==b.bag and a.slot<b.slot or a.bag<b.bag end);return rows
end
-- Project the same non-rewinding day as ensure/period, without writing settings.
local function display_day(rank,g,now)
    local key=require('rank_clock').day(now)
    if type(rank.day)=='table' and type(rank.day.key)=='string' and rank.day.key>key then key=rank.day.key end
    local day=g.day
    if type(day)~='table' or type(day.key)~='string' or day.key<key then return {key=key,xp=0,examines=0}end
    return {key=day.key,xp=int(day.xp,0,M.xp_cap) and day.xp or 0,
        examines=int(day.examines,0,M.examine_cap) and day.examines or 0}
end
local function fresh_context(rank,ctx,now)
    return ctx and type(rank.owner)=='string' and tonumber(rank.owner:match('^(%d+):'))
        and ctx.owner==rank.owner and M.owner==rank.owner and int(ctx.zone,1,65535) and M.zone==ctx.zone
        and int(M.scan_at,0,4102444800) and now>=M.scan_at and now-M.scan_at<=5
end
local function fresh_pot(p,now)
    local live=M.live[D.key(p)]
    return live and same(p,live) and int(live.seen_at,0,4102444800)
        and now>=live.seen_at and now-live.seen_at<=5
        and int(p.planted_at,0,4102444800) and p.planted_at<=now+5 and now-p.planted_at<=180*86400
end
-- Display current care, never the reward ledger. A saved claim cannot establish
-- current plant health after the observed flag, cycle, owner or check changes.
function M.status(c,p,now,ctx)
    now=now or os.time();local label=D.stage_label(p)
    if not p.installed then return label..' | not placed' end
    if p.dried then return label..' | dried' end
    if p.stage==0 or p.stage>=10 then return label end
    local rank=type(c)=='table' and c.mog_rank
    if type(rank)~='table' or not int(now,0,4102444800)
        or not fresh_context(rank,ctx,now) or not fresh_pot(p,now)
        or not D.seeds[p.seed] or not int(p.stage,1,9)
        or type(p.examined)~='boolean'
        or not int(p.nextstep,1,4102444800) or p.next_at~=p.nextstep+D.epoch
        or not int(p.planted,1,4102444800) or p.planted_at~=p.planted+D.epoch
        or p.nextstep<p.planted then return label..' | Care unknown' end
    if not p.examined or now>=p.next_at then return label..' | Examine now' end
    return label..' | ✓'
end
-- Attention is separate from XP eligibility and from the journal visibility setting.
-- The flags below are observed-stage prompts, never a biological neglect deadline.
function M.attention_state(c,ctx,now)
    local rank=type(c)=='table' and c.mog_rank
    local g=type(rank)=='table' and rank.garden
    if type(g)~='table' or not int(now,0,4102444800) or not fresh_context(rank,ctx,now) then return end
    local out={}
    for key,p in pairs(g.pots or {})do
        if fresh_pot(p,now) then
            local active=p.installed and not p.dried and int(p.stage,2,9)
            local touched=type(g.attention_touched)=='table' and g.attention_touched[key]
            local done=type(touched)=='table' and touched.cycle==D.cycle(p) and touched.stage==p.stage
            if not done then
                for _,r in ipairs(g.receipts or {})do
                    if r.kind=='examine' and r.bag==p.bag and r.slot==p.slot
                        and r.cycle==D.cycle(p) and r.stage==p.stage then done=true;break end
                end
            end
            if active and not done and type(g.cycles)=='table' then
                done=used(g,p,'care:'..p.stage) or (legacy_used(g,p) and not legacy_unpaid(g,p))
            end
            out[key]={cycle=D.cycle(p),stage=p.stage,examine=active and not done or false,
                feed=active and (p.stage==4 or p.stage==7) or false}
        end
    end
    return out
end
function M.set_summary_visible(c,visible)
    local g=type(c)=='table' and type(c.mog_rank)=='table' and c.mog_rank.garden
    if type(g)~='table' or type(visible)~='boolean' then return false end
    if type(g.show)=='table' and g.show[1]==visible then return false end
    g.show={visible};return true
end
-- No ensure(), ready(), claims, receipts, rank awards, or clock-driven stage changes.
function M.journal_state(c,ctx,now)
    now=now or os.time()
    local rank=type(c)=='table' and c.mog_rank
    local g=type(rank)=='table' and rank.garden
    if type(g)~='table' or not int(now,0,4102444800)then return end
    if type(g.show)=='table' and g.show[1]==false then return end
    local pinned=type(g.pin)=='table' and g.pin[1]==true
    local day=display_day(rank,g,now);local planted,eligible,stale=0,0,false;local eligible_pots,care_pots={},{}
    local fresh=fresh_context(rank,ctx,now)
    for _,p in pairs(g.pots or {})do
        if p.installed and p.stage>0 then
            planted=planted+1
            local verified=fresh and fresh_pot(p,now)
            if not verified then stale=true end
            if verified and int(p.stage,2,9) and not p.dried then
                care_pots[D.key(p)]={cycle=D.cycle(p),stage_key=D.stage_key(p)}
            end
            if verified and int(p.stage,2,9) and type(g.cycles)=='table'
                and type(g.receipts)=='table' and type(g.counts)=='table'
                and examine_policy(g,p,day)>0 then
                eligible=eligible+1;eligible_pots[D.key(p)]={cycle=D.cycle(p),stage_key=D.stage_key(p)}
            end
        end
    end
    local suffix=eligible>0 and (' | examine: '..eligible)
        or (stale and ' | saved / stale' or '')
    return {pinned=pinned,eligible=eligible,stale=stale,fresh=fresh==true,day_key=day.key,
        eligible_pots=eligible_pots,care_pots=care_pots,care_count=type(g.counts)=='table' and int(g.counts.examine,0,2147483647) and g.counts.examine or 0,
        last_receipt=type(g.receipts)=='table' and g.receipts[1],summary=string.format(
        'GARDEN  %d plants%s',planted,suffix)}
end
function M.journal_view(c,ctx,now)
    local view=M.journal_state(c,ctx,now)
    return view and (view.pinned or view.eligible>0) and view or nil
end
function M.summary(c,now,ctx)
    local view=M.journal_view(c,ctx,now);return view and view.summary
end
return M
