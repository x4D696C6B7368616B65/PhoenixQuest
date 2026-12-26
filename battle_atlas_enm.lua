-- ENM Atlas catalog is separate from the group-level reminder/record UI.
-- No win is inferred from KI loss, cooldown, a shared ENM's reward note, or XP.
-- Source metadata: battle_atlas_enm_data.lua / pinned Phoenix battlefield scripts.
local D=require('battle_atlas_enm_data')
local R=require('recurring')
local M={data=D}
local function bound(ctx)
 local c=ctx and ctx.config;local state=ctx and ctx.state
 local owner=state and state.owner
 return c and type(owner)=='string' and owner~='' and type(c.mog_rank)=='table' and c.mog_rank.owner==owner and
  state.bound_config==c
end
local function availability(ctx,r,now)
 if not bound(ctx) then return 'Check pickup NPC; personal readiness unknown' end
 local c=ctx.config
 local manual=c.enm and c.enm.records and c.enm.records[r.enm_group]
 local live=ctx.recommendation_ready==true and R.live[r.enm_group]
 -- A fresh live false must not be overridden by a stale manual held note.
 if ctx.recommendation_ready~=true then live=nil end
 if live==true then return 'Entry KI held (live); confirm mission/party readiness' end
 local wait=type(manual)=='table' and type(manual.due)=='number' and manual.due>=now and manual.due<now+31*86400 and manual.due-now
 if live==false then
  if wait and wait>0 then
   return 'Entry KI not held (live); recorded wait '..math.ceil(wait/3600)..'h, confirm at NPC'
  end
  return 'Entry KI not held (live); check pickup NPC'
 end
 if type(manual)=='table' and manual.held==true then return 'Entry KI held (manual note); confirm in game' end
 if wait and wait>0 then return 'Recorded wait '..math.ceil(wait/3600)..'h; confirm at NPC' end
 return 'Check pickup NPC; personal readiness unknown'
end
function M.rows(ctx)
 local out={};local now=os.time()
 for _,a in ipairs(D) do
  local r={}
  for k,v in pairs(a) do
   if k=='drops' then
    r.drops={};for _,x in ipairs(v) do r.drops[#r.drops+1]=x end
   else r[k]=v end
  end
  r.availability='Phoenix source implemented; live configuration unverified'
  r.status=availability(ctx,r,now)
  r.runs=bound(ctx) and require("battle_atlas_enm_observer").read(ctx.config,r.id) or {} -- manual records injected by shared atlas.
  -- No numeric wins until a per-fight record exists.
  out[#out+1]=r
 end
 return out
end
return M
