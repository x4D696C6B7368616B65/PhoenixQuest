-- Source-derived item modifiers: show known player-facing units directly.
-- Uninterpreted internal values remain explicit rather than invented bonuses.
local M={}
local D
local cache,order={},{}
local function data()
 if D then return D end
 local ok,d=pcall(require,'gear_effects_source')
 if ok and type(d)=='table' and type(d.get)=='function' and type(d.mods)=='table' and type(d.latents)=='table' then D=d
 else D={mods={},latents={},get=function()return nil,'index unavailable'end}end
 return D
end
local simple={
 def='Defense',hp='HP',mp='MP',str='STR',dex='DEX',vit='VIT',agi='AGI',int='INT',mnd='MND',chr='CHR',
 att='Attack',acc='Accuracy',ratt='Ranged attack',racc='Ranged accuracy',eva='Evasion',macc='Magic accuracy',matt='Magic attack bonus',mdef='Magic defense bonus',meva='Magic evasion',
 enmity='Enmity',storetp='Store TP',subtle_blow='Subtle Blow',hpheal='HP recovered while resting',mpheal='MP recovered while resting',
 regen='Regen (HP/tick)',refresh='Refresh (MP/tick)',regain='Regain (TP/tick)',
 convmptohp='MP converted to HP',convhptomp='HP converted to MP',
 h2h='Hand-to-hand skill',dagger='Dagger skill',sword='Sword skill',gsword='Great sword skill',axe='Axe skill',gaxe='Great axe skill',scythe='Scythe skill',polearm='Polearm skill',katana='Katana skill',gkatana='Great katana skill',club='Club skill',staff='Staff skill',archery='Archery skill',marksman='Marksmanship skill',throw='Throwing skill',guard='Guard skill',evasion='Evasion skill',shield='Shield skill',parry='Parrying skill',divine='Divine magic skill',healing='Healing magic skill',enhance='Enhancing magic skill',enfeeble='Enfeebling magic skill',elem='Elemental magic skill',dark='Dark magic skill',summoning='Summoning magic skill',ninjutsu='Ninjutsu skill',singing='Singing skill',string='String instrument skill',wind='Wind instrument skill',blue='Blue magic skill',fish='Fishing skill',wood='Woodworking skill',smith='Smithing skill',goldsmith='Goldsmithing skill',cloth='Clothcraft skill',leather='Leathercraft skill',bone='Bonecraft skill',alchemy='Alchemy skill',cook='Cooking skill',
}
local percent={
 hpp='HP',mpp='MP',fastcast='Fast Cast',cure_potency='Cure potency',double_attack='Double Attack',triple_attack='Triple Attack',quad_attack='Quadruple Attack',crithitrate='Critical hit rate',crit_dmg_increase='Critical hit damage',dual_wield='Dual Wield',snapshot='Snapshot',rapid_shot='Rapid Shot',
}
local hundred={
 haste_gear='Gear haste',dmg='Damage taken',dmgphys='Physical damage taken',dmgmagic='Magic damage taken',dmgbreath='Breath damage taken',dmgrange='Ranged damage taken',dmgphys_ii='Physical damage taken II',dmgmagic_ii='Magic damage taken II'
}
local function title(s)return (s:gsub('_',' '):gsub('^%l',string.upper))end
local function signed(v)if v>=0 then return '+'..tostring(v)end;return tostring(v)end
function M.mod(id,v)
 local k=data().mods[id] or ('mod_'..id)
 if simple[k] then return simple[k]..' '..signed(v),true end
 if percent[k]then return percent[k]..' '..signed(v)..'%',true end
 if hundred[k]then return hundred[k]..' '..signed(v/100)..'%',true end
 if k:match('^[a-z]+_meva$')then return title(k:gsub('_meva',''))..' magic evasion '..signed(v),true end
 if k:match('^[a-z]+_killer$')then return title(k:gsub('_killer',''))..' Killer '..signed(v),true end
 if k=='max_swings'then return 'Occasional attacks: up to '..v..' swings',true end
 return title(k)..' = '..tostring(v)..' (source units)',false
end
local petnames={[0]='All pets',[1]='Avatar',[2]='Wyvern',[3]='Automaton',[4]='Harlequin',[5]='Valoredge',[6]='Sharpshot',[7]='Stormwaker',[8]='Luopan'}
function M.get(id)
 id=tonumber(id);if not id then return nil end
 if cache[id] then return cache[id] end
 local r,err=data().get(id)
 if not r then return nil,err end
 local result={base={},conditional={},technical={}}
 if r.w then
  result.base[#result.base+1]='Weapon damage '..r.w[1]..' • Delay '..r.w[2]..(r.w[3]>1 and ' • up to '..r.w[3]..' base swings' or '')
 end
 for _,a in ipairs(r.m or {})do local s,known=M.mod(a[1],a[2]);local t=known and result.base or result.technical;t[#t+1]=s end
 for _,a in ipairs(r.p or {})do local s,known=M.mod(a[1],a[2]);local t=known and result.base or result.technical;t[#t+1]=(petnames[a[3]]or ('Pet type '..a[3]))..': '..s end
 for _,a in ipairs(r.l or {})do
  local s=M.mod(a[1],a[2])
  local kind=data().latents[a[3]] or ('latent_'..a[3])
  local cond=title(kind)
  if kind=='hp_under_percent' or kind=='hp_over_percent' or kind=='mp_under_percent' then cond=cond..' '..a[4]..'%'
  elseif kind=='weapon_drawn' or kind=='weapon_sheathed' or kind=='in_dynamis' or kind=='no_food_active'then
  elseif kind=='time_of_day' then cond=({[0]='Daytime',[1]='Nighttime',[2]='Dusk/dawn'})[a[4]]or (cond..' '..a[4])
  else cond=cond..' (parameter '..a[4]..')'end
  result.conditional[#result.conditional+1]=cond..': '..s
 end
 if #order>=512 then cache[table.remove(order,1)]=nil end
 cache[id]=result;order[#order+1]=id
 return result
end
return M
