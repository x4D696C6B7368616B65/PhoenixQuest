-- Explicit checkpoint-to-wait mappings; never infer a delay from NPC contact.
-- References and conflicts are documented in notes/v0.44.3-waits-and-alts.md.
local M={quest={},mission={}}
local function add(kind,key,step,trigger,clock,seconds,zone,note,trigger_key)
    M[kind][key]=M[kind][key] or {}
    M[kind][key][step]={trigger=trigger,trigger_key=trigger_key or key,kind=clock,seconds=seconds,zone=zone,note=note}
end
for n=2,6 do add('quest','104:4','feed-'..n,'feed-'..(n-1),'duration',3600,nil,'One real hour between confirmed feeding attempts (target-era rule).') end
add('quest','104:91','wait','items','vana',nil,245,'Item route only. Start after Faursel accepts the full set. The paid route has different follow-up scenes.')
M.quest['104:91'].wait.manual_only=true -- The authored items checkpoint also permits the paid route.
M.quest['104:91'].wait.manual_note='Start only after the item-route hand-in.'
add('quest','104:92','day-and-zone','report-hantileon','vana',nil,244,'Starts at the second Brutus report, after Hantileon.')
add('quest','112:29','assembly-wait','trade-parts','jst',nil,nil,'Era estimate: next midnight JST. Public-code timing conflicts; Fyi Chalmwoh confirms readiness.')
add('quest','120:129','wait','materials','duration',10368,nil,'Public-source estimate: 2h 52m 48s after both materials. Jaucribaix confirms Phoenix timing.')
add('quest','128:5','day-and-zone','divination','vana',nil,50,'Starts when An Empty Vessel is accepted, before the date-and-zone return. Offering identity is a separate checkpoint.')
add('quest','128:7','day-change','repair','vana',nil,nil,'Starts when Ghatsad takes Antique Automaton. No separate must-zone condition in the reviewed source.')
add('mission','cop:728','wait','cid','vana',nil,nil,'Report to Cid first; return after the next Vana midnight.')
add('mission','cop:840','midnight','promathia','jst',nil,nil,'Start only after receiving the Tear of Altana.')
-- Retire inaccurate clocks without deleting old character settings.
-- Ranperre needs a zone change, not a clock. Coming of Age needs the real
-- handoff time; a historical checkmark is not that time. Keep its prose only.
function M.retired(kind,key,step)
    return kind=='mission' and (key=='sandoria:17' and step=='wait' or key=='sandoria:20' and step=='followup'
        or key=='toau:32' and step=='wait' -- Sentinels’ Honor: old JST/zone clock is not source-supported.
        or key=='toau:39' and step=='wait') -- Unraveling Reason: old clock assumes every player must zone.
end
add('mission','toau:2','wait','naja','jst',nil,50,'Conditional JST estimate; check Naja to confirm readiness.')
M.mission['toau:2'].wait.manual_only=true
M.mission['toau:2'].wait.manual_note='Start just after the explanation, only if the JST wait applies. Older scene? Set known remaining time; do not guess its start.'
for _,v in ipairs({{5,4,'halver','jst',233},{7,6,'naja','jst',50},{10,9,'naja','vana',50},{17,16,'audience','jst',50},{23,22,'naja','vana',50},{24,23,'naja','jst',50},{37,36,'followup','jst',50}}) do
    add('mission','toau:'..v[1],'wait',v[3],v[4],nil,v[5],'Starts after the preceding mission checkpoint. Zone and pass the stated reset.','toau:'..v[2])
end
-- Halver completion alone does not identify the access route or active era rules.
-- Preserve existing clocks, but never create a new estimate from that checkbox.
M.mission['toau:5'].wait.manual_only=true
M.mission['toau:5'].wait.zone=nil -- The reviewed Easterly trigger has no separate must-zone gate.
M.mission['toau:5'].wait.note='Conditional JST estimate; try the Ru\'Lude palace approach first.'
M.mission['toau:5'].wait.manual_note='Start just after the normal Halver handover, only if the JST wait applies. Special entry may need no wait. Older scene? Set known remaining time; do not guess its start.'
-- Base requires zoning; the era variant adds JST. Do not assume deployment.
-- Keep existing recorded clocks; the preceding checkbox cannot start a new one.
M.mission['toau:7'].wait.manual_only=true
M.mission['toau:7'].wait.note='Conditional JST estimate; zone and try the reception-platform scene first.'
M.mission['toau:7'].wait.manual_note='Start just after the final Westerly Winds report, only if the JST wait applies. Older scene? Set known remaining time; do not guess its start.'
-- Passing Glory uses Vana-day in base and JST in the reviewed era variant.
-- Preserve recorded clocks; an audience check cannot identify the active regime.
M.mission['toau:17'].wait.manual_only=true
M.mission['toau:17'].wait.note='Conditional JST estimate; base uses next Vana-day. Zone and check Naja.'
M.mission['toau:17'].wait.manual_note='This clock records JST estimates only. Start just after the palace audience only if JST applies; for an older applicable JST wait, set known remaining time. On the base route, follow the next Vana-day and check Naja manually.'
-- Playing the Part: base Vana-day versus era JST; preserve existing clocks.
M.mission['toau:24'].wait.manual_only=true
M.mission['toau:24'].wait.note='Conditional JST estimate; base uses next Vana-day. Zone and check Naja.'
M.mission['toau:24'].wait.manual_note='This clock records JST estimates only. Start just after Foiled Ambition only if JST applies; for an older applicable JST wait, set known remaining time. On the base route, follow the next Vana-day and check Naja manually.'
-- Stirrings of War: base Vana-day versus era JST; preserve recorded clocks.
M.mission['toau:37'].wait.manual_only=true
M.mission['toau:37'].wait.note='Conditional JST estimate; base uses next Vana-day. Zone and check the teahouse.'
M.mission['toau:37'].wait.manual_note='This clock records JST estimates only. Start just after the Path of Blood follow-up only if JST applies; for an older applicable JST wait, set known remaining time. On the base route, follow the next Vana-day manually. Deployed timing regime is unverified.'
return M
