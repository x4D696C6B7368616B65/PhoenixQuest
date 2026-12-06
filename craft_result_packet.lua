-- Passive packet decoder. Correlation and persistence live in craft_history.lua.
-- Source: atom0s/XiPackets world/server/0x006F; LandSandBoat combine_ans.
local M={}
local names={[0]='success',[1]='failed',[2]='interrupted',[3]='cancel_invalid_recipe',
 [4]='cancelled',[6]='cancel_skill',[7]='cancel_rare',[12]='desynth_success',
 [13]='wait',[14]='interrupted_critical'}
local failure={[1]=true,[2]=true,[14]=true}
local function u(s,o,n)local v=0;for i=n-1,0,-1 do v=v*256+s:byte(o+i+1)end;return v end
function M.parse(e)
 if type(e)~='table' or e.id~=0x06F or e.injected or e.blocked then return nil,'event' end
 local s=e.data
 if type(s)~='string' or #s~=56 or e.size and e.size~=56 then return nil,'layout' end
 if e.data_modified and e.data_modified~=s then return nil,'modified' end
 local h=u(s,0,2)
 if h%512~=0x06F or math.floor(h/512)*4~=56 then return nil,'header' end
 local code=s:byte(5);local grade=s:byte(6);if grade>=128 then grade=grade-256 end
 local out={result_code=code,outcome=names[code] or 'unknown',grade_raw=grade,
  output_id=u(s,8,2),output_count=s:byte(7),crystal_id=u(s,34,2),
  material_slots={},lost_slots={},lost_counts={},lost_units=0,
  successful=code==0 or code==12,failed=failure[code] or false,
  hq='unknown',sequence=u(s,2,2)}
 -- Grade is retained, not trusted as HQ: current LSB does not populate it.
 for i=1,8 do
  local material=u(s,36+(i-1)*2,2);local lost=u(s,10+(i-1)*2,2)
  out.material_slots[i]=material;out.lost_slots[i]=lost
  if lost~=0 then
   if lost~=material then return nil,'loss_material_mismatch' end
   out.lost_counts[lost]=(out.lost_counts[lost] or 0)+1;out.lost_units=out.lost_units+1
  end
 end
 if out.successful and (out.output_id==0 or out.output_count==0 or out.lost_units>0) then return nil,'success_fields' end
 if not out.failed and out.lost_units>0 then return nil,'unexpected_loss' end
 -- Never call output Count a material quantity or treat failure ItemNo as loot.
 if not out.successful then out.output_id=nil;out.output_count=nil end
 out.crystal_break=out.failed and out.crystal_id>0
 -- This is only a decoded packet, not an authorized/unique personal receipt.
 -- Caller must establish owner/session, ordering/correlation, and deduplication.
 return out
end
-- Animation is tentative until a matching terminal success arrives.
function M.animation(e,own)
 if type(e)~='table' or e.id~=0x030 or e.injected or e.blocked then return nil end
 local s=e.data
 if type(s)~='string' or #s~=16 or e.size and e.size~=16 or e.data_modified and e.data_modified~=s then return nil end
 local h=u(s,0,2)
 if h%512~=0x030 or math.floor(h/512)*4~=16 or u(s,4,4)~=own then return nil end
 local effect=u(s,10,2);local param=s:byte(13)
 if effect<16 or effect>23 or param>2 then return nil end
 return {actor=own,effect=effect,param=param,hq=param==2,failed=param==1,sequence=u(s,2,2)}
end
return M
