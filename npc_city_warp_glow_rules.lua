-- Source: PhoenixXI beta 72d0ff1ee0fc6a468ae79b12aec0511fdf12e845.
-- Supplemental city warp eligibility for .259; no duplicates, automation or network writes.
local M={by_id={},by_zone={},EF_BADGE=250,receipt_lifetime=90}
local function add(r)
    M.by_id[r.server_id]=r
    local entries=M.by_zone[r.zone] or {}
    entries[#entries+1]=r
    M.by_zone[r.zone]=entries
end
-- Genuine mini-avatar travel, rather than a generic warp or an automatic quest offer.
add{kind='mini_trial',server_id=17723593,zone=231,name='Castilchat',quest='80:107',fork=1545,destination='Cloister of Frost'}
add{kind='mini_trial',server_id=17744009,zone=236,name='Ferrol',quest='88:72',fork=1547,destination='Cloister of Tremors'}
-- The one normal Maat actor, not any of his three cutscene duplicates.
add{kind='maat',server_id=17772593,zone=243,name='Maat',target_index=49,quest='104:132'}
-- Exact HOME city gate guards. Foreign overseers and Jeuno guards are not eligible.
add{kind='expeditionary',server_id=17719397,zone=230,nation=0,event=32762,target_index=101,name='Aravoge, T.K.'}
add{kind='expeditionary',server_id=17719398,zone=230,nation=0,event=32763,target_index=102,name='Arpevion, T.K.'}
add{kind='expeditionary',server_id=17723471,zone=231,nation=0,event=32762,target_index=79,name='Achantere, T.K.'}
add{kind='expeditionary',server_id=17735687,zone=234,nation=1,event=32761,target_index=7,name='Crying Wind, I.M.'}
add{kind='expeditionary',server_id=17739828,zone=235,nation=1,event=32761,target_index=52,name='Rabid Wolf, I.M.'}
add{kind='expeditionary',server_id=17743877,zone=236,nation=1,event=32761,target_index=5,name='Flying Axe, I.M.'}
local supported_ef_rows={[6]=true,[7]=true,[9]=true,[11]=true,[12]=true,[13]=true,[14]=true,[15]=true,[16]=true,[17]=true,[18]=true,[19]=true,[20]=true}
local receipt,maat_receipt
local function int(n,min,max)return type(n)=='number' and n>=min and n<=max and n%1==0 end
local function u(s,o,n)
    local v=0
    for i=n-1,0,-1 do v=v*256+s:byte(o+i+1) end
    return v
end
function M.clear() receipt=nil;maat_receipt=nil end

-- Inbound-only capture. This is a receipt for an already-signed-up EF warp
-- (argument 8), never the sign-up list (arg 2) or stored CP reward (arg 8 0x400).
function M.read_ef_event(e,live,now)
    if not live or type(live.owner)~='string' or live.owner=='' or not int(now,0,4294967295) then return false end
    e=require('packet_event').read(e)
    if not e or e.id~=0x034 or e.size~=52 then return false end
    local b=e.data
    local r=M.by_id[u(b,4,4)]
    if not r or r.kind~='expeditionary' or live.zone~=r.zone or live.nation~=r.nation
        or u(b,40,2)~=r.target_index or u(b,42,2)~=r.zone or u(b,44,2)~=r.event
        or u(b,46,2)~=8 or u(b,48,2)~=r.zone or u(b,50,2)~=0 then return false end
    local a1,a6,a8=u(b,8,4),u(b,28,4),u(b,36,4)
    local rank=a6-r.nation*32
    local selection=(a8-2147483648)/32
    if a1%65536~=r.nation*16+1 or not int(rank,3,10) or not supported_ef_rows[selection] then
        -- A newer ordinary menu for the same guard supersedes the receipt.
        if receipt and receipt.owner==live.owner and receipt.server_id==r.server_id then receipt=nil end
        return false
    end
    receipt={owner=live.owner,nation=live.nation,zone=r.zone,server_id=r.server_id,seen=now,region_row=selection}
    return true
end

-- Positive Maat briefing (or exact testimony offer) proves the active arena
-- warp branch; merely being on Shattering Stars does not prove he will warp.
function M.read_maat_event(e,live,now)
    local r=M.by_id[17772593]
    if not live or live.zone~=r.zone or type(live.owner)~='string' or live.owner=='' or not int(now,0,4294967295) then return false end
    e=require('packet_event').read(e)
    if not e or not ((e.id==0x032 and e.size==20) or (e.id==0x034 and e.size==52)) then return false end
    local b=e.data
    local o=e.id==0x032 and 8 or 40
    if u(b,4,4)~=r.server_id or u(b,o,2)~=r.target_index or u(b,o+2,2)~=r.zone
        or u(b,o+6,2)~=(e.id==0x032 and 0 or 8) or u(b,o+8,2)~=r.zone or u(b,o+10,2)~=0 then return false end
    local ev=u(b,o+4,2)
    if e.id~=0x034 or (ev~=63 and ev~=64 and ev~=91) or not int(live.job,1,15) or u(b,8,4)~=live.job then
        if maat_receipt and maat_receipt.owner==live.owner then maat_receipt=nil end
        return false
    end
    maat_receipt={owner=live.owner,job=live.job,seen=now}
    return true
end
function M.read_event(e,live,now)
    if live and live.zone==243 then return M.read_maat_event(e,live,now) end
    return M.read_ef_event(e,live,now)
end

-- On unsupported APIs / partial buff arrays, no gate becomes ready.
function M.has_ef_badge(player)
    local ok,v=pcall(function()
        if player:GetIsZoning()~=0 then return end
        local buffs=player:GetBuffs()
        if not buffs then return end
        local first=buffs[0]==nil and 1 or 0
        local found=false
        for i=first,first+31 do
            local id=buffs[i]
            if not int(id,-1,65535) then return end
            if id==M.EF_BADGE then found=true end
        end
        return found
    end)
    return ok and v==true
end

function M.eligible(r,f)
    if type(r)~='table' or M.by_id[r.server_id]~=r or type(f)~='table'
        or type(f.owner)~='string' or f.owner=='' or f.zone~=r.zone or f.visible~=true then return false end
    if r.kind=='mini_trial' then
        -- These NPCs trade only on the active quest while SMN is main.
        -- Require Lv20+ for the destination battle's entry as well; the
        -- NPC itself does not recheck level after acceptance.
        if f.main_job~=15 or not int(f.main_level,20,99) or type(f.active_quest)~='function'
            or f.active_quest(r.quest)~=true or type(f.main_inventory)~='table' then return false end
        return int(f.main_inventory[r.fork],1,999)
    end
    if r.kind=='maat' then
        local a=maat_receipt
        if a==nil or a.owner~=f.owner or not int(f.now,0,4294967295) or f.now<a.seen or f.now-a.seen>M.receipt_lifetime
            or not int(f.main_job,1,15) or f.main_job~=a.job or not int(f.main_level,66,99)
            or type(f.active_quest)~='function' or f.active_quest(r.quest)~=true or type(f.main_inventory)~='table' then return false end
        -- Testimony item IDs for the fifteen supported jobs start at WAR 1426.
        return int(f.main_inventory[1425+f.main_job],1,999)
    end
    local a=receipt
    return f.ef_badge==true and int(f.now,0,4294967295) and a~=nil
        and a.owner==f.owner and a.nation==f.nation and a.zone==r.zone and a.server_id==r.server_id
        and f.now>=a.seen and f.now-a.seen<=M.receipt_lifetime
end
function M.for_zone(zone,f)
    local out={}
    for _,r in ipairs(M.by_zone[zone] or {}) do if M.eligible(r,f) then out[#out+1]=r end end
    return out
end
return M
