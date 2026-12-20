-- Current Phoenix deployment, confirmed by the player 2026-10-27: WotG is not live.
-- Read-only policy; old settings/notes cannot enable unavailable content.
-- This does not delete journal history, job ownership, or personal guide progress.
local M={}
local reason='Unavailable on Phoenix: Wings of the Goddess is not live.'
function M.job(id)return id~=19 and id~=20 end
-- Inventory above 60 is a WotG feature on Phoenix; retain these journal IDs.
local later_gobbiebag={['104:93']=true,['104:94']=true,['104:123']=true,['104:124']=true}
function M.later_gobbiebag(key)return later_gobbiebag[key]==true end
function M.quest(key)return key~='104:95' and key~='136:6' and not later_gobbiebag[key] end
function M.goal(id)return id~='dancer' and id~='scholar' end
function M.reason()return reason end
-- Explicit past-era zones only. Shared battlefield infrastructure is not inferred.
local past={
 [80]=true,[81]=true,[82]=true,[83]=true,[84]=true,[85]=true,
 [87]=true,[88]=true,[89]=true,[90]=true,[91]=true,[92]=true,
 [94]=true,[95]=true,[96]=true,[97]=true,[98]=true,[99]=true,
 [136]=true,[137]=true,[138]=true,[155]=true,[156]=true,
 [164]=true,[171]=true,[175]=true,
}
function M.zone(id)return past[id]~=true end
return M
