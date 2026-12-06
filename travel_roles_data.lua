-- Static source-backed observations; no travel action or schedule is sent.
local M={order={'airships','teleport_helper','warp_helper','teleport_receiver','warp_receiver','teleport_self','warp_self'},tracks={}}
local function track(key,name,color,titles,thresholds,note)
 M.tracks[key]={name=name,color=color,titles=titles,thresholds=thresholds,note=note,hidden=true}
end
local steps={1,5,25,75,150,300,750}
local service=' New observations only. Helper rank uses cooldown-eligible passengers; one shared 15-minute passenger cooldown covers both helper paths. Existing TeleTaxi amounts and combo are attributed once, without an additional award. Successful spell results are not separate arrival acknowledgements.'
local received=' Another verified party player must successfully target you. Successful results count, not separately confirmed arrivals. Attributes the existing +5 owner-target XP once; no additional award or new cap. Self-casts and unknown/nonparty casters do not enter this receiver path. New observations only.'
track('teleport_helper','Teleport helper',{.36,.83,.96},{'Crystal Assistant','Gate Guide','Crystal Courier','Aether Navigator','Leyline Marshal','Astral Guide','Keeper of the Ways'},steps,
 'Successful supported Teleports on you and other verified party targets. Town-origin services earn title credits; field casts remain observed help with no taxi credits.'..service)
track('warp_helper','Warp II helper',{.71,.48,.98},{'Return Assistant','Homeward Guide','Warp Courier','Rift Navigator','Return Marshal','Void Guide','Keeper of Homecomings'},steps,
 'Successful Warp II on other verified party targets, from town or field.'..service)
track('teleport_receiver','Teleport receiver',{.46,.87,.69},{'Passenger Princess','Gate Guest','Crystal Commuter','Aether Regular','Leyline Traveler','Astral Passenger','Worldbound Guest'},steps,'Supported Teleport received.'..received)
track('warp_receiver','Warp II receiver',{.83,.58,.96},{'Homeward Passenger','Return Guest','Warp Commuter','Rift Regular','Homeward Traveler','Void Passenger','Welcome Home'},steps,'Warp II received.'..received)
track('teleport_self','Teleport self-cast',{.38,.72,.93},{'Crystal Initiate','Gate Hopper','Crystal Walker','Aether Roamer','Leyline Wanderer','Astral Wayfarer','My Own Way'},steps,
 'Successful supported Teleports you cast on yourself without qualifying help on another party target. Attributes the existing +5 owner-target XP once. Counts successful casts, not separately confirmed arrivals. New observations only.')
track('warp_self','Warp self-cast',{.65,.56,.94},{'Homeward Initiate','Return Ticket','Warp Walker','Rift Roamer','Homeward Wanderer','Void Wayfarer','Home Sweet Home'},steps,
 'Successful Warp or Warp II you cast on yourself without qualifying help on another party target. Attributes the existing +5 owner-target XP once. Counts successful casts, not separately confirmed arrivals. New observations only.')
track('airships','Air Traveler',{.53,.79,1},{'First Boarding','Window Seat','Are We There Yet?','Cloud Commuter','Skyline Regular','Horizon Aviator','Lord of the Skies'},
 {1,2,8,20,50,100,250},
 'Observed airship boardings, separate from boats and ferries. All eight source-backed departure-port to dedicated-vessel edges are covered. Two ready observations confirm the vessel zone. Login/reload aboard, disembarking and elapsed flight time add nothing. This is boarding evidence, not a completed journey or proof of ticket payment. +5 XP, up to 20/day within shared life 50/day; the existing generic zoning +1 remains separate and can also pay. Client hidden-event fields and live deployment are unverified. New observations only.')
-- Each exact edge is backed by pinned Phoenix 21dff3a01128c1905fd794ae667429beeae30cb4.
-- Event IDs are source documentation only, never guessed client packet fields.
M.airships={
 [223]={name="San d'Oria-Jeuno",ports={[232]=700,[246]=10010}},
 [224]={name='Bastok-Jeuno',ports={[236]=71,[246]=10012}},
 [225]={name='Windurst-Jeuno',ports={[240]=10002,[246]=10011}},
 [226]={name='Kazham-Jeuno',ports={[250]=10000,[246]=10013}},
}
return M
