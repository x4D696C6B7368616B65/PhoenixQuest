-- Unified discovery and personal progress, with manual history distinctly labeled.
local M={}
local H=require('battle_atlas_history')
local Party=require('battle_atlas_party')
M.groups={'bcnm','ksnm','enm','assault','nyzul'}
M.labels={all='Overview',bcnm='BCNM',ksnm='KSNM',enm='ENM',assault='Assault',nyzul='Nyzul Isle'}
M.descriptions={
 bcnm='Beastmen’s Seal orbs • capped battlefields • chest and enemy drops',
 ksnm='Kindred’s Seal orbs • high-level battlefields • rare gear, scrolls and materials',
 enm='Entry key items • shared cooldown groups • no seals',
 assault='Imperial tags and orders • Assault Points • rank restrictions on Phoenix',
 nyzul='Floor objectives • five-floor checkpoints • bosses at 20/40/60/80/100',
}
function M.supports_party_challenges(g) return g=='bcnm' or g=='ksnm' or g=='enm' end
local files={bcnm='battle_atlas_orbs',ksnm='battle_atlas_orbs',enm='battle_atlas_enm',assault='battle_atlas_assault',nyzul='battle_atlas_nyzul'}
local function list(ctx,g)
 local data=require(files[g]).rows(ctx,g)
 local rows={}
 for _,r in ipairs(data or {})do
  if r.id and r.name then
   local n={};for k,v in pairs(r)do n[k]=v end
   n.group=g;n.runs={}
   for _,run in ipairs(r.runs or {})do n.runs[#n.runs+1]=run end
   for _,run in ipairs(H.read(ctx.config,r.id))do n.runs[#n.runs+1]=run end
   n.observed_wins=0;n.manual_wins=0;n.matched_solo=0;n.matched_duo=0
   for _,run in ipairs(n.runs)do
    if run.result=='win' then
     local observed=run.observed==true or (run.result_source=='victory exit' or run.result_source=='verified battlefield crate') and (r.zone==nil or run.zone==r.zone)
     if observed then n.observed_wins=n.observed_wins+1
     else n.manual_wins=n.manual_wins+1 end
     local matched=false
     if M.supports_party_challenges(g) then local _,_,v=Party.summary(run);matched=v end
     if observed and matched and run.roster_victory and #run.roster_victory.members==1 then n.matched_solo=n.matched_solo+1
     elseif observed and matched and run.roster_victory and #run.roster_victory.members==2 then n.matched_duo=n.matched_duo+1 end
    end
   end
   n.cleared=(n.disk_covered==true or n.journal_cleared==true or n.observed_wins>0 or type(n.wins)=='number' and n.wins>0) and true or false
   if n.observed_wins>0 then n.display_status=n.observed_wins..' observed win'..(n.observed_wins==1 and '' or 's')
   elseif n.cleared then n.display_status=n.status or 'Journal clear'
   elseif n.manual_wins>0 then n.display_status=n.manual_wins..' self-reported win'..(n.manual_wins==1 and '' or 's')
   else n.display_status=n.status or 'No recorded clear';if g=='enm' and not n.display_status:lower():find('clear',1,true) then n.display_status='No recorded clear | '..n.display_status end end
   n.drops=type(n.drops)=='table' and n.drops or {}
   rows[#rows+1]=n
  end
 end
 return rows
end
function M.rows(ctx,g,query,filter)
 local out={};query=(query or ''):lower()
 local groups=g=='all' and M.groups or {g}
 for _,group in ipairs(groups)do
  for _,r in ipairs(list(ctx,group))do
   local show=true
   if g=='all' and query=='' and (not filter or filter=='all') then
    if group=='assault' and (r.mission_id or 0)>0 and not tostring(r.availability):find('Offered on Phoenix',1,true)then show=false end
    if group=='nyzul' and not r.checkpoint then show=false end
   end
   local search=(r.name..' '..table.concat(r.drops,' ')..' '..table.concat(r.shop_rewards or {},' ')..' '..tostring(r.cost_text or r.cost or '')..' '..tostring(r.detail or '')..' '..tostring(r.level or '')):lower()
   if show and (query=='' or search:find(query,1,true)) and (not filter or filter=='all' or filter=='cleared' and (r.cleared or r.manual_wins>0) or filter=='missing' and not r.cleared and r.manual_wins==0 or filter=='solo' and r.matched_solo>0 or filter=='duo' and r.matched_duo>0)then out[#out+1]=r end
  end
 end
 return out
end
function M.row_level(row)
 if row.group=='nyzul' then return 75 end
 if type(row.level)=='number' then return row.level>0 and row.level or 75 end
 if type(row.level)=='string'then return tonumber(row.level:match('%d+')) or (row.level:lower():find('uncap',1,true) and 75 or nil)end
end
-- Exact battlefield level cap, independent of orb/seal cost. Activities
-- without a fixed cap use their actual organizing dimension instead.
local ranks={'Private Second Class','Private First Class','Superior Private','Lance Corporal','Corporal','Sergeant','Sergeant Major','Chief Sergeant','Second Lieutenant','First Lieutenant'}
function M.tier(row)
 if row.group=='nyzul' then
  local n=math.floor(((row.floor or 1)-1)/20)
  return 'floor:'..n,'NYZUL FLOORS '..(n*20+1)..'–'..math.min(100,n*20+20),200+n
 end
 if row.group=='assault' then
  for n,v in ipairs(ranks)do if row.rank==v then return 'rank:'..n,v:upper(),100+n end end
  return 'assault:other','SEPARATE / UNVERIFIED ASSAULT',120
 end
 local lv=row.cap or (row.group=='enm' and type(row.level)=='number' and row.level)
 if lv and lv>0 then return 'cap:'..lv,'LEVEL '..lv..' CAP',lv end
 if row.level=='Uncapped' or row.level==0 then return 'uncapped','UNCAPPED • ENDGAME',90 end
 if row.level=='Server level cap' then return 'server','SERVER LEVEL CAP',91 end
 return 'unknown','LEVEL NOT CONFIRMED',99
end
function M.band(row)local _,label=M.tier(row);return label end
return M
