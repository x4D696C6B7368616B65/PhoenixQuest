-- Passive boundary adapter. Never requests a packet or awards gameplay progress.
local L=require('currency_ledger')
local Fame=require('fame')
local Packet=require('packet_event')
local M={}
local session=1
local bound=nil
function M.reset()
 session=session%2147483647+1;bound=nil;L.reset()
end
local function context(core,settings)
 local ctx=Fame.context(core,settings)
 -- Fame's compatibility context only excludes level zero. This observer needs
 -- affirmative ready-player evidence, including readable, integral level data.
 local ok,ready=pcall(function()
  local player=core:GetMemoryManager():GetPlayer();local level=player:GetMainJobLevel()
  return player:GetIsZoning()==0 and type(level)=='number'and level==level and level%1==0 and level>=1 and level<=99
 end)
 if not ok or not ready then return nil end
 if ctx then ctx.session=session end
 return ctx
end
-- Called only on the host's existing one-second readiness scan, never per frame.
function M.refresh(c,core,settings,now)
 local ctx=context(core,settings)
 if not ctx then if bound then M.reset()end;return false end
 if bound and (bound.config~=c or bound.owner~=ctx.owner or bound.zone~=ctx.zone)then M.reset();ctx.session=session end
 if not L.bind(c,ctx,now)then bound=nil;return false end
 bound={config=c,owner=ctx.owner,zone=ctx.zone,session=session}
 return true
end
function M.incoming(c,e,core,settings,now)
 e=Packet.read(e);if not e then return false end
 if e.id==0x00A or e.id==0x00B then M.reset();return false end
 if e.id~=L.packet_id then return false end
 local ctx=context(core,settings)
 if not ctx or not bound or bound.config~=c or bound.owner~=ctx.owner or bound.zone~=ctx.zone or bound.session~=ctx.session then
  M.reset();return false
 end
 return L.incoming(c,e,ctx,now)
end
return M
