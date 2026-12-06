-- Ashita v4 public memory-manager accessors only; no raw offsets or game input.
local M={}
local function uint(n,max)return type(n)=='number' and n==n and n%1==0 and n>=0 and n<=max end
local function equipped(inventory,slot)
 local e=inventory:GetEquippedItem(slot);local encoded=e and e.Index
 if not uint(encoded,65535)then return nil,encoded,'unknown' end
 if encoded==0 then return nil,encoded,'empty' end
 local bag=math.floor(encoded/256);local index=encoded%256
 if bag>17 or index==0 or index>80 then return nil,encoded,'unknown' end
 local item=inventory:GetContainerItem(bag,index)
 local id=item and item.Id;local count=item and item.Count
 if not uint(id,65534)or id==0 or not uint(count,65535)or count==0 then return nil,encoded,'unknown' end
 return id,encoded,'equipped'
end
function M.snapshot(core,context)
 if type(context)~='function'then return end
 local ok,out=pcall(function()
  local before=context();if type(before)~='table' or type(before.owner)~='string' or before.owner=='' then return end
  local memory=core:GetMemoryManager();local player=memory:GetPlayer()
  if not player or player:GetMainJobLevel()<=0 or player:GetIsZoning()~=0 then return end
  local skill=player:GetCraftSkill(0):GetSkill()
  if not uint(skill,110)then skill=nil end
  local inv=memory:GetInventory();local rod,ri,rs;local bait,bi,bs
  if inv then rod,ri,rs=equipped(inv,2);bait,bi,bs=equipped(inv,3)end
  local after=context()
  if type(after)~='table' or after.owner~=before.owner or after.zone~=before.zone or player:GetIsZoning()~=0 then return end
  if inv then
   local rr,rri,rrs=equipped(inv,2);local bb,bbi,bbs=equipped(inv,3)
   if rr~=rod or rri~=ri or rrs~=rs then rod=nil;rs='unknown' end
   if bb~=bait or bbi~=bi or bbs~=bs then bait=nil;bs='unknown' end
  end
  return {owner=before.owner,zone=before.zone,skill=skill,rod_id=rod,bait_id=bait,rod_status=rs or 'unknown',bait_status=bs or 'unknown'}
 end)
 if ok then return out end
end
return M
