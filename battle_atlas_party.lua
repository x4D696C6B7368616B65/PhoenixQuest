-- Observed entry and victory roster; party memory is NOT a server participant list.
-- No polling while idle; snapshot only for a verified receipt or explicit manual capture.
local M={}
local function integer(v,a,b)return type(v)=='number' and v==v and v%1==0 and v>=a and v<=b end
local function valid_name(n)return type(n)=='string' and #n>=3 and #n<=15 and n:match('^[A-Za-z]+$')~=nil end
function M.snapshot(core,settings,expected)
 local F=require('fame')
 local first=F.context(core,settings)
 if not first or not expected or first.owner~=expected.owner or first.zone~=expected.zone then return end
 local ok,out=pcall(function()
  local m=core:GetMemoryManager();local p=m:GetParty();local player=m:GetPlayer()
  local result={owner=first.owner,zone=first.zone,members={},complete=true,jobs_complete=true}
  local seen={}
  for i=0,17 do
   local active=p:GetMemberIsActive(i)
   if i==0 or active==1 or active==true then
    local id,name,zone=p:GetMemberServerId(i),p:GetMemberName(i),p:GetMemberZone(i)
    if not integer(id,1,4294967295) or not valid_name(name) or not integer(zone,1,65535) or seen[id] then result.complete=false
    else
     seen[id]=true
     local v={id=id,name=name,zone=zone}
     local got,j,l,s,sl=pcall(function()
      if i==0 then return player:GetMainJob(),player:GetMainJobLevel(),player:GetSubJob(),player:GetSubJobLevel() end
      return p:GetMemberMainJob(i),p:GetMemberMainJobLevel(i),p:GetMemberSubJob(i),p:GetMemberSubJobLevel(i)
     end)
     if got and integer(j,1,20) and integer(l,1,99) then v.job=j;v.level=l else result.jobs_complete=false end
     if got and integer(s,0,20) and integer(sl,0,99) and ((s==0 and sl==0) or (s>0 and sl>0)) then v.sub=s;v.sublevel=sl else result.jobs_complete=false end
     if zone~=first.zone then result.complete=false end
     -- Other team members must be visible in the local arena, not just listed in the same zone.
     local visible,local_entity=pcall(function()
      local ix=p:GetMemberTargetIndex(i)
      return integer(ix,1,4095) and m:GetEntity():GetServerId(ix)==id
     end)
     if not visible or not local_entity then result.complete=false end
     result.members[#result.members+1]=v
    end
   elseif active~=false and active~=0 then result.complete=false end
  end
  local self_id=tonumber(first.owner:match('^(%d+):'))
  if not seen[self_id] or #result.members==0 then return end
  table.sort(result.members,function(a,b)return a.id<b.id end)
  return result
 end)
 local after=F.context(core,settings)
 if ok and out and after and after.owner==first.owner and after.zone==first.zone then return out end
end
function M.capture(run,ctx,phase,at)
 if not run or not ctx or type(ctx.roster)~='function' or run.owner~=ctx.owner or run.zone~=ctx.zone then return false end
 if phase~='entry' and phase~='victory' then return false end
 local field='roster_'..phase
 if run[field] and (run[field].receipt or phase~='entry' or run.entry_observed_at~=at)then return false end
 local ok,v=pcall(ctx.roster)
 if not ok or type(v)~='table' or v.owner~=run.owner or v.zone~=run.zone or type(v.members)~='table' or #v.members<1 then return false end
 v.at=at;v.receipt=phase=='entry' and run.entry_observed_at==at or phase=='victory' and (run.win_observed_at==at or run.crate_opened_at==at) or false;run[field]=v;return true
end
local jobs={'WAR','MNK','WHM','BLM','RDM','THF','PLD','DRK','BST','BRD','RNG','SAM','NIN','DRG','SMN','BLU','COR','PUP','DNC','SCH'}
function M.job(m)
 return (jobs[m.job or 0] or '?')..(m.level and ' '..m.level or '')..'/'..(m.sub==0 and 'None' or jobs[m.sub or 0] or '?')..(m.sublevel and m.sublevel>0 and ' '..m.sublevel or '')
end
function M.match(run)
 local a,b=run.roster_entry,run.roster_victory
 if not a or not b or not a.complete or not b.complete or not a.jobs_complete or not b.jobs_complete or #a.members~=#b.members then return false end
 for i,m in ipairs(a.members)do
  local n=b.members[i]
  if m.id~=n.id or m.job~=n.job or m.sub~=n.sub then return false end
 end
 return true
end
function M.summary(run)
 local a,b=run.roster_entry,run.roster_victory
 local r=b or a
 if not r or type(r.members)~='table' then return 'Party not recorded',{},false end
 local n=#r.members
 local exact=M.match(run) and a and a.receipt and b and b.receipt and run.result=='win' and (run.result_source=='victory exit' or run.result_source=='verified battlefield crate' or run.observed==true)
 local size=n==1 and 'Solo' or n==2 and 'Duo' or n..' members'
 local label=exact and ('Matched '..size..' roster at entry + clear') or (r.complete and (size..' roster observed') or (n..' observed party slot(s); incomplete'))
 if not exact and run.result_source=='manual' then label=label..' / manual result' end
 local roles={}
 for _,m in ipairs(r.members)do roles[#roles+1]=(m.name or '?')..': '..M.job(m)end
 return label,roles,exact
end
return M
