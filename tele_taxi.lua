-- Successful spell result targets only; never infer passengers from party size.
local R=require('mog_rank');local E=require('reward_eligibility')
local M={}
M.chain_seconds=180
-- Teleport service begins in town. Field-to-field hops are travel, not new fares.
M.towns={[48]=true,[50]=true,[53]=true,[230]=true,[231]=true,[232]=true,[233]=true,
 [234]=true,[235]=true,[236]=true,[237]=true,[238]=true,[239]=true,[240]=true,[241]=true,
 [242]=true,[243]=true,[244]=true,[245]=true,[246]=true,[247]=true,[248]=true,[249]=true,[250]=true,[252]=true}
M.spells={[120]='Yhoat',[121]='Altep',[122]='Holla',[123]='Dem',[124]='Mea',[139]='Vahzl',[262]='Warp II'}
function M.service_origin(spell,zone)return M.spells[spell]~=nil and (spell==262 or M.towns[zone]==true)end
M.tiers={
 {count=0,name='Taxi Trainee',color={.60,.80,.84,1}},
 {count=5,name='Crystal Courier',color={.35,.92,.84,1}},
 {count=25,name='Gate Navigator',color={.35,.75,1,1}},
 {count=75,name='Aether Pilot',color={.70,.57,1,1}},
 {count=150,name='Voidrunner',color={1,.59,.81,1}},
 {count=300,name='Astral Vanguard',color={1,.77,.35,1}},
 {count=750,name='Riftbreaker',color={.86,.96,1,1}},
}
M.legacy_tier_count=#M.tiers
local descriptor={titles={},thresholds={},legacy_tier_count=M.legacy_tier_count}
for index,t in ipairs(M.tiers)do descriptor.titles[index]=t.name;descriptor.thresholds[index]=t.count end
require('legendary_activity_data').apply('taxi',descriptor)
for index=M.legacy_tier_count+1,#descriptor.titles do
 M.tiers[index]={count=descriptor.thresholds[index],name=descriptor.titles[index],color=M.tiers[M.legacy_tier_count].color}
end
M.goal_descriptor=descriptor
local function number(n)return type(n)=='number' and n==n and n%1==0 and n>=0 and n<=2147483647 end
local function earned(t)
    if not E.positive(t.rides) and not E.positive(t.credits)then return 0 end
    local index=1;for i,r in ipairs(M.tiers)do if t.credits>=r.count then index=i end end
    return index
end
-- Shared by Stats and the taxi page. Counts don't initialize or repair saves.
-- Taxi trips count successful casts with passengers; receiver credit belongs
-- to the current character. Neither ledger verifies or attributes fares.
function M.totals(c)
    local rank=type(c)=='table' and c.mog_rank
    local out={rides=0,teleports=0,warp2=0,passengers=0,credits=0,rentals=0,teleports_received=0,warp2_received=0}
    if type(rank)~='table' or type(rank.owner)~='string' or rank.owner=='' then return out end
    local t=type(rank.taxi)=='table' and rank.taxi or {}
    for _,key in ipairs({'rides','teleports','warp2','passengers','credits','rentals'}) do
        out[key]=number(t[key]) and t[key] or 0
    end
    local roles=rank.travel_roles
    if type(roles)=='table' and roles.owner==rank.owner and type(roles.tracks)=='table' then
        for key,track in pairs({teleports_received='teleport_receiver',warp2_received='warp_receiver'}) do
            local row=roles.tracks[track]
            out[key]=type(row)=='table' and number(row.credits) and row.credits or 0
        end
    end
    return out
end
function M.reward_tier(c)return earned(M.ensure(c))end
function M.ensure(c)
    local p=R.ensure(c);p.taxi=type(p.taxi)=='table' and p.taxi or {};local t=p.taxi
    for _,k in ipairs({'rides','teleports','warp2','passengers','credits','rentals'})do if not number(t[k])then t[k]=0 end end
    for _,k in ipairs({'cooldowns','destinations','recent'})do if type(t[k])~='table'then t[k]={}end end
    for _,k in ipairs({'show','theme'})do if type(t[k])~='table' or type(t[k][1])~='boolean'then t[k]={k=='show'}end end
    if type(t.palette)~='table' or not number(t.palette[1]) or t.palette[1]>#M.tiers then t.palette={0}end
    if earned(t)==0 then t.theme[1]=false;t.palette[1]=0 end
    return t
end
function M.combo(t,now)
    local v=t.combo
    if type(v)~='table' or not number(v.at) or not number(v.count) or now<v.at or now-v.at>=M.chain_seconds or require('rank_clock').day(v.at)~=require('rank_clock').day(now) then return 1,0 end
    return 1+math.min(6,math.max(0,v.count-1))*.25,M.chain_seconds-(now-v.at)
end
function M.view(c,now)
    local t=M.ensure(c);local count=earned(t);local index=math.max(1,count)
    local palette=t.palette[1];local color=count>0 and M.tiers[index].color or E.neutral
    if palette>0 and palette<=#M.tiers and palette<=count then color=M.tiers[palette].color end
    local multiplier,seconds=M.combo(t,now or os.time())
    return {index=index,earned=count,name=count>0 and M.tiers[index].name or 'No title earned yet',color=color,remaining=M.tiers[index+1] and M.tiers[index+1].count-t.credits,
        multiplier=multiplier,seconds=seconds,record=t}
end
function M.set_theme(c,index)
    local t=M.ensure(c);local v=M.view(c)
    if not number(index) or v.earned==0 or index>v.earned then return false end
    t.palette[1]=index;t.theme[1]=true;R.end_preview(c);if R.ensure(c).theme[1]==11 then R.ensure(c).theme[1]=0 end;if R.ensure(c).activities then R.ensure(c).activities.active=nil end;return true
end
function M.trip(c,spell,others,now,zone)
    local t=M.ensure(c);now=now or os.time();if not R.ensure(c).owner or not M.service_origin(spell,zone) or #others==0 then return false end
    t.rides=t.rides+1;t.passengers=t.passengers+#others
    local kind=spell==262 and 'warp2' or 'teleports';t[kind]=t[kind]+1
    local key=tostring(spell);t.destinations[key]=(t.destinations[key] or 0)+1
    local eligible=0
    for _,id in ipairs(others)do
        local last=t.cooldowns[tostring(id)]
        if type(last)~='number' or now-last>=900 then eligible=eligible+1;t.cooldowns[tostring(id)]=now end
    end
    for id,at in pairs(t.cooldowns)do if type(at)~='number' or now-at>=900 then t.cooldowns[id]=nil end end
    local paid=0
    if eligible>0 then
        local _,seconds=M.combo(t,now);t.combo={count=seconds>0 and t.combo.count+1 or 1,at=now}
        t.credits=t.credits+eligible
        require('rank_boost').taxi(c,t.combo.count,M.combo(t,now),now)
        local ok,amount=R.travel_award(c,math.floor(10*eligible*M.combo(t,now)+.5),'TeleTaxi passengers',now)
        paid=ok and amount or 0
    end
    return true,{eligible=eligible,passengers=#others,xp=paid or 0}
end
function M.rental(c,now)
    local t=M.ensure(c);if not R.ensure(c).owner then return false end
    now=now or os.time();local day=R.period(c,now)
    if t.rental_day~=day.key then t.rental_day=day.key;t.rental_combo=0 end
    t.rental_combo=(t.rental_combo or 0)+1;t.rentals=t.rentals+1
    local multiplier=t.rental_combo>=10 and 1.5 or t.rental_combo>=6 and 1.2 or t.rental_combo>=3 and 1.1 or 1
    return R.travel_award(c,math.floor(10*multiplier+.5),'Chocobo rental',now)
end
function M.goal_list(c)
 local p=type(c)=='table' and c.mog_rank;local t=type(p)=='table' and p.taxi or {}
 t=type(t)=='table' and t or {};local current=number(t.credits) and t.credits or 0
 local count=0
 if current>0 or (number(t.rides) and t.rides>0)then
  for index,row in ipairs(M.tiers)do if current>=row.count then count=index end end
 end
 local out={}
 for index,row in ipairs(M.tiers)do
  local target=index==1 and 1 or row.count
  local completed=index<=count
  local measured=index==1 and (completed and 1 or 0) or current
  out[index]={key='taxi',index=index,name=row.name,current=measured,target=target,
   remaining=completed and 0 or math.max(0,target-current),fraction=completed and 1 or math.min(1,current/target),
   completed=completed,earned=count,unit=index==1 and 'first recorded TeleTaxi ride or service credit' or descriptor.goal_unit or 'eligible TeleTaxi service credits',
   legendary=index>M.legacy_tier_count,next=index==count+1}
 end
 return out
end
function M.goal_view(c,index)return M.goal_list(c)[index]end
return M
