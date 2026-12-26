-- Source: Phoenix live 197a6cf3092fa21bb08c41b8a24c1358b875bed0.
-- scripts/globals/missions.lua and the eleven home-city NPCs calling getMissionMask.
-- No replay-only glow, no mission inference from rank alone, no game actions.
local M={}
local guards={
 [230]={{17719393,'Endracion'},{17719394,'Ambrotien'},nation=0},
 [231]={{17723426,'Grilau'},nation=0},
 [234]={{17735686,'Rashid'},nation=1},
 [235]={{17739827,'Cleades'},nation=1},
 [236]={{17743873,'Argus'},nation=1},
 [237]={{17748017,'Malduc'},nation=1},
 [238]={{17752076,'Mokyokyo'},nation=2},
 [239]={{17756171,'Zokima-Rokima'},nation=2},
 [240]={{17760269,'Janshura-Rashura'},nation=2},
 [241]={{17764368,'Rakoh Buuma'},nation=2},
}
local groups={[0]='sandoria',[1]='bastok',[2]='windurst'}
local kind={
 [0]={1,3,1,0,1,0,2,2,2,2,3,1,0,2,0,0,0,0,0,0,0,0,0,0},
 [1]={2,0,1,0,1,0,2,2,2,2,0,1,0,2,0,0,0,0,0,0,0,0,0,0},
 [2]={2,0,0,0,1,0,2,2,2,2,0,1,0,2,0,0,0,0,0,0,0,0,0,0},
}
local crystals={[3]=9,[4]=17,[5]=42,[10]=12,[11]=30,[12]=48,[13]=36,[15]=44,[16]=36,[17]=93,[18]=45,[19]=119,[20]=57,[21]=148,[22]=96,[23]=228}
local function rank_needed(id)
 if id<=2 then return 1 end
 if id<=9 then return 2 end
 if id<=12 then return 3 end
 if id==13 then return 4 end
 return math.floor((id-14)/2)+5
end
local function completed(data,id)
 return math.floor(data:byte(math.floor(id/8)+1)/2^(id%8))%2==1
end
local function int(v,low,high)
 return type(v)=='number' and v%1==0 and v>=low and v<=high
end
local function at_least_seen(j,key)
 local n=j.seen and j.seen[key]
 return type(n)=='number' and n>0
end
function M.offer(j,nation,rank,points)
 local group=groups[nation]
 if not j or not group or not int(rank,1,9) or j.nation~=nation
  or not j.current or j.current[group]~=65535 or not at_least_seen(j,0xFFFF)
  or not at_least_seen(j,0xD0) or (j.saved and j.saved[group]) then return end
 local d=j.completed and j.completed[group]
 if type(d)~='string' or #d~=8 then return end
 -- These are ordinary replacements for the default menu, not mask entries.
 if rank==1 and not completed(d,0) then return 0 end
 -- Rank 4 Magicite is not in the guard menu. The Archlich lead-in at rank 5
 -- depends on hidden city mission status. For Windurst the actual start is
 -- the Vestal Chamber door; do not make the guards look like that door.
 if rank==4 or (rank==5 and not completed(d,14)) then return end
 local prior=-1
 for i,v in ipairs(kind[nation]) do
  local id=i-1;local needed=rank_needed(id)
  if rank<needed or (prior>=0 and not completed(d,prior)) then break end
  if rank==needed then
   local n=crystals[id]
   if n then
    local cost=1024*(n-0.25)/(3*(0.372*rank^2-1.62*rank+6.2))
    if not int(points,0,4000) or points<cost then break end
   end
   if v~=2 and not completed(d,id) then return id end
  end
  if v==3 or (v==0 and not completed(d,id)) then prior=id end
 end
end
function M.has_zone(zone)return guards[zone]~=nil end
local function eligible(c,s,ctx,player,entity,list,add)
 if not ctx or not s or not ctx.owner or s.owner~=ctx.owner or s.bound_config~=c or not c.mog_rank
  or c.mog_rank.owner~=ctx.owner or player:GetIsZoning()~=0 then return end
 local nation,rank=player:GetNation(),player:GetRank()
 if nation~=list.nation then return end
 local ok,points=pcall(function()return player:GetRankPoints()end)
 if not ok then points=nil end
 if M.offer(s.missions,nation,rank,points)==nil then return end
 for _,g in ipairs(list) do
  local id,name=g[1],g[2]
  local i=id%4096
  if entity:GetServerId(i)==id and entity:GetSpawnFlags(i)==2 and entity:GetName(i)==name then
   local d=entity:GetDistance(i)
   if type(d)=='number' and d>=0 and d<=1444 then add(id,3) end
  end
 end
end
function M.append(c,s,ctx,player,entity,rows,add,max_rows)
 local list=ctx and guards[ctx.zone]
 if not list or not player or not entity or #rows>=max_rows then return rows end
 pcall(eligible,c,s,ctx,player,entity,list,function(id,code)
  if #rows<max_rows then add(id,code) end
 end)
 return rows
end
return M
