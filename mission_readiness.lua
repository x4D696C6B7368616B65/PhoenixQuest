-- Planning bands keep story order intact. These are recommendations for a
-- level-75-era character/party, never a new minimum-level eligibility rule.
-- Published Phoenix 197a6cf3092fa21bb08c41b8a24c1358b875bed0:
-- modules/era/lua/battlefields/mission_level_caps.lua; base battlefield
-- scripts use MAX_LEVEL. Actual activated server configuration is not read.
local M={}
local function tier(id,label,note)return {id=id,label=label,note=note}end
local intro=tier('intro','Lv 1-15 • Starter story','Starter missions: gather items, navigate local areas and tackle beginner fights. A higher-level friend can help.')
local city25=tier('city25','Lv 20-25 • Rank 2','Rank 2 travel and dragon/eye battle. Lv25 is the traditional battlefield cap when the era module is active; plan a group.')
local city40=tier('city40','Lv 30-40 • Rank 3','Suggested preparation, not a minimum. The tower and stronghold routes are dangerous; bring stealth or help.')
local city50=tier('city50','Lv 40-50 • Rank 4','Magicite stronghold travel; use the quest and key-item gates, stealth and help. No fixed mission level gate assumed.')
local city51=tier('city51','Lv 50 • Rank 5-1','Archlich party battlefield: Lv50 era cap when configured. Check the actual restriction.')
local city52=tier('city52','Lv 55-65 • Shadow Lord','Suggested party preparation for Shadow Lord and Castle Zvahl travel; the battlefield has the server maximum rather than a distinct era Lv60 cap.')
local citylate=tier('citylate','Lv 65-75 • Rank 6-10','Suggested high-level party preparation. Some tasks are travel or collection only; not every NPC or mission requires Lv65.')
local promy=tier('promy','Lv 30 • Promyvion','Three level-30 era battlefields in any order. All three Lights unlock Lufaise Meadows; Safehold access follows. Bring a level-30-capable party.')
local cop40=tier('cop40','Lv 40 • Tavnazia','Aqueducts, Mammets, fork paths and Diabolos. Lv40 party preparation; separate zone restrictions depend on configuration.')
local cop50=tier('cop50','Lv 50 • Riverne / Vahzl','Ouryu, Sacrarium, Pso’Xja and Vahzl. Prepare for level-50-era fights and dangerous field encounters; individual zone caps vary.')
local paths=tier('paths','Lv 50-60 • Three Paths','Head Wind Lv50; Flames for the Dead and A Century of Hardship Lv60 (era caps). Tenzen includes field encounters; bring help. All three routes required.')
local airship=tier('airship','Lv 60 • Airship','Suggested party preparation for the approach; One to Be Feared has a Lv60 era cap.')
local sea=tier('sea','Lv 70-75 • Sea / finale','High-level party preparation for Tenzen, Al’Taieu, Palace/Garden and Promathia; finale battlefield caps are Lv75 in the era module.')
local ziaccess=tier('ziaccess','Access • Rank 6 clear','Finish your nation’s Shadow Lord story (Rank 6), then start Zilart in Norg. Early story scenes are not a separate level requirement.')
local zihigh=tier('zihigh','Lv 65-75 • Zilart / Sky','Suggested party readiness for Uggalepih, headstones, Quicksand Caves and Delkfutt; no separate era battlefield cap below the server maximum. Sky opens at ZM13.')
local zifinale=tier('zifinale','Lv 75 • Ark Angels / finale','Suggested high-level party or alliance readiness: individual Ark Angel fights or Divine Might, then the finale. Check group and story eligibility.')
local toaaccess=tier('toaaccess','Access • Boarding Permit','Boarding Permit and mercenary registration precede early story. Travel can begin below endgame level with stealth/help. Assault and other activities have separate requirements.')
local toafight=tier('toafight','Lv 70-75 • Mercenary story','Suggested high-level party readiness for Jazaraat, Black Coffin and later story fights. Many interim missions are scenes, trades or travel, not Lv70 gates.')
local toafinale=tier('toafinale','Lv 75 • Imperial finale','Suggested party readiness for the endgame battles and final story rewards; not a minimum level to view scenes.')
local city={sandoria=true,bastok=true,windurst=true}
-- Exact era module caps, distinct from suggested tier. Shared rank 2-3 and
-- rank 5-1 are conditional, not asserted as deployed/live restrictions.
local copcap={[118]=30,[128]=30,[248]=40,[358]=40,[418]=50,[518]=50,[638]=60,[748]=75,[828]=75,[840]=75}
function M.get(r)
 local g,id=r.group,r.id;local t,cap,extra
 if city[g] then
  t=id<=2 and intro or id<=5 and city25 or id<=12 and city40 or id==13 and city50 or id==14 and city51 or id==15 and city52 or citylate
  if id==5 then cap=25 elseif id==14 then cap=50 end
 elseif g=='cop'then
  t=id<=138 and promy or id<=368 and cop40 or id<=518 and cop50 or id==530 and paths or id<=638 and airship or sea
  cap=copcap[id]
  if id==228 then extra='Minotaur NM Lv46-48; Lv40 party recommended. Do not solo at Lv33.' end
  if id==530 then extra='Head Wind: Lv50 era cap; Flames for the Dead and A Century of Hardship: Lv60 era caps.' end
 elseif g=='zilart'then t=id<=6 and ziaccess or id<=24 and zihigh or zifinale
 elseif g=='toau'then t=id<=11 and toaaccess or id<=39 and toafight or toafinale
 end
 return t,cap,extra
end
function M.branch_cap(key,index)
 if key=='cop:128' then return 30 end
 if key=='cop:530' then return index==1 and 'Lv60 era cap*' or index==3 and 'Lv50 + Lv60 era caps*' or nil end
 if key=='cop:638' then return 60 end
 if key:match('^%a+:5$') and index>=3 then return 25 end
end
-- Field targets are from the source spawn instance levels, not player
-- entry requirements. Keep them separate from suggested party readiness.
-- data/zones/{phomiuna_aqueducts,carpenters_landing,attohwa_chasm,
-- sacrarium,psoxja,promyvion_vahzl,lower_delkfutts_tower,misareaux_coast,
-- bibiki_bay,grand_palace_of_huxzoi,caedarva_mire,ghelsba_outpost}/mobs.yaml
local field={
 ['cop:228']='Minotaur Lv46-48',
 ['cop:325']='NMs Lv50-52',
 ['cop:428']='Mariselle Lv55; Keremet Lv56-57',
 ['cop:448']='Nunyunuwi Lv56-58',
 ['cop:618']='Warders Lv62-63',
 ['cop:738']='NMs Lv65-70',
 ['cop:818']='Ix’ghrah Lv76-77',
 ['toau:12']='Jazaraat Lv67-70',
}
local field_branches={
 ['cop:325']={'Overgrown Ivy Lv50-52','Lioumere Lv51-52'},
 ['cop:518']={'Propagator Lv56-58','Solicitor Lv56-58','Ponderer Lv56-58'},
 ['cop:530']={[2]='Disaster Idol Lv55'},
 ['cop:738']={'Boggelmann Lv70','Cryptonberries Lv65-68','Dalham Lv65'},
 ['zilart:10']={[5]='Carthi / Tipha Lv65',[6]='Axesarion Lv68',[7]='Weapons Lv66',[8]='Doomed Pilgrims Lv68'},
}
-- Recommendations are editorial and explicitly labeled, not new hard
-- eligibility rules. Capped battlefields get the actual era cap; field
-- fights/uncapped arenas keep a party readiness range even offscreen from
-- their broader tier header. No recommendation is needed on story-only nodes.
local function is_combat(kind)
 kind=tostring(kind):lower();return kind:find('fight',1,true) or kind:find('raid',1,true)
end
function M.level_label(r,kind,t,cap,index,branch_name)
 if not is_combat(kind) then return nil end
 local exact=M.cap_text(cap)
 if exact then return exact end
 local key=r.key
 local rec=t and t.label:match('^Lv ([%d%-]+)')
 if key=='cop:325' then rec='40-50' end
 if key=='cop:530' and not index then return 'Lv50 / Lv60 era caps*; Lv60 party recommended' end
 if key=='cop:530' and index==2 then rec='55-60' end
 if index and (key=='bastok:5' or key=='windurst:5') and index==1 and (branch_name or ''):find('San d',1,true)then
  return 'Lv16+ suggested • Vatgit Lv16'
 end
 local info=index and field_branches[key] and field_branches[key][index] or (not index and field[key])
 local label=rec and 'Lv'..rec..(kind:find('raid',1,true) and ' alliance recommended' or ' party recommended') or 'Recommended level not confirmed'
 if info then label=label..' • '..info end
 return label
end
function M.cap_text(cap)
 return type(cap)=='number' and ('Lv'..cap..' era cap*') or cap
end
return M
