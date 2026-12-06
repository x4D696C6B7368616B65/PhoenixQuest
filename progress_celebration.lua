-- Cosmetic only. No XP, saved title/theme changes, chat messages, or replay queue.
local R=require('mog_rank')
local M={live=setmetatable({},{__mode='k'}),duration=4,cooldown=4}
local clock_source
function M.clock()
    if not clock_source then
        local ok,i=pcall(require,'imgui')
        clock_source=ok and type(i.GetTime)=='function' and i.GetTime or os.time
    end
    return clock_source()
end
function M.ensure(c)
    local p=R.ensure(c)
    if type(p.progress_party)~='table' or type(p.progress_party[1])~='boolean'then p.progress_party={true}end
    if type(p.reduced_motion)~='table' or type(p.reduced_motion[1])~='boolean'then p.reduced_motion={false}end
    return p
end
function M.state(c)
    local owner=M.ensure(c).owner;local s=M.live[c]
    if not s or s.owner~=owner then s={owner=owner,packets={},order={}};M.live[c]=s end
    return s
end
function M.reset()M.live=setmetatable({},{__mode='k'})end
function M.enabled(c)
    local p=M.ensure(c)
    return p.owner and p.effects and p.effects[1] and p.progress_party[1] and not p.reduced_motion[1]
end
function M.cancel(c)local s=M.state(c);s.event=nil end
-- Existing HELP COMBO XP multiplier only; skills do not add steps. Caps at x2.5.
function M.parameters(multiplier)
    local bonus=type(multiplier)=='number' and multiplier==multiplier and math.max(1,math.min(2.5,multiplier)) or 1
    local n=(bonus-1)/1.5
    return .20+.20*n,.22+.20*n
end
function M.emit(c,kind,title,now)
    local s=M.state(c);now=now or M.clock()
    if not M.enabled(c)then s.event=nil;return false end
    if s.event and now>=s.event.at and now<s.event.at+M.duration then
        -- Merge concurrent gains without extending duration or making a log.
        s.event.kinds[kind]=true
        if title then s.event.title=title end
        return true
    end
    if s.next_at and now<s.next_at then return false end
    s.event={at=now,kinds={[kind]=true},title=title}
    s.next_at=now+M.duration+M.cooldown
    return true
end
function M.effect(c,base,now,combo)
    local s=M.state(c);now=now or M.clock()
    if not M.enabled(c)then s.event=nil;return end
    local e=s.event;if not e then return end
    local age=now-e.at
    if age<0 or age>=M.duration then s.event=nil;return end
    local speed,saturation=M.parameters(combo)
    local envelope=math.sin(math.pi*age/M.duration)^2
    local color={0,0,0,base[4] or 1}
    for n=1,3 do
        -- Equal-value gentle hues; never on/off brightness flashing.
        local target=.63+saturation*.5*math.cos(2*math.pi*(age*speed+(n-1)/3))
        color[n]=base[n]+(target-base[n])*.65*envelope
    end
    return {color=color,event=e,phase=age/M.duration,strength=.3*envelope,speed=speed,saturation=saturation}
end
function M.job(c,job,level,now)
    local s=M.state(c);local old=s.job
    s.job={id=job,level=level}
    if old and old.id==job and level>old.level then
        return M.emit(c,'job','Congratulations! Job level '..level,now)
    end
    return false
end
-- Validated 0x029 / message 38 carries skill id and gain in tenths.
-- Source contracts are recorded in PROGRESS_CELEBRATION_README.txt.
function M.skill_packet(c,e,ctx,now)
    local owner=M.ensure(c).owner
    if not owner or not ctx or ctx.owner~=owner or type(ctx.zone)~='number' or ctx.zone<=0 then return false end
    local own=tonumber(owner:match('^(%d+):'));if not own then return false end
    local A=require('mastery');local raw=A.packet(e,0x029,28)
    if not raw or A.u(raw,4,4)~=own or A.u(raw,8,4)~=own or A.u(raw,24,2)%32768~=38 or raw:byte(27)~=0 then return false end
    local id,gain=A.u(raw,12,4),A.u(raw,16,4)
    local craft=id>=48 and id<=56
    if not (craft or A.data.skills[id]) or gain<1 or gain>100 then return false end
    local s=M.state(c);now=now or M.clock()
    -- Include packet sequence bytes. Identical retransmissions cannot restart a pulse.
    if s.packets[raw] and now-s.packets[raw]<30 then return false end
    s.packets[raw]=now;s.order[#s.order+1]={raw=raw,at=now}
    while #s.order>128 or (#s.order>0 and now-s.order[1].at>=30)do
        local old=table.remove(s.order,1);if s.packets[old.raw]==old.at then s.packets[old.raw]=nil end
    end
    return M.emit(c,craft and 'craft' or 'combat',craft and ('Congratulations! '..A.crafts[id-47]..' skill up') or nil,now)
end
return M
