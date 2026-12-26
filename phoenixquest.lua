require('common')
addon.name='phoenixquest'
addon.author='Phoenix Quest'
addon.version='0.44.322'
addon.desc='Read-only quest and mission detection, goals and inventory HUD'
local detector=require('detector')
local navigation_save=require('navigation_save')
local missions=require('missions')
local inventory=require('inventory')
local xp_rings=require('xp_rings')
local fame=require('fame')
local npc_marker_projection=require('npc_marker_projection').new()
local npc_quest_markers=require('npc_quest_markers').new()
local guild_points=require('guild_points')
local currency_ledger_host=require('currency_ledger_host')
local guild_reward_goals=require('guild_reward_goals')
local quest_share=require('quest_share')
local quest_assist=require('quest_assist')
local mog_rank=require('mog_rank')
local rank_boost=require('rank_boost')
local demo=require('demo_showcase')
local travel_xp=require('travel_xp')
local zone_visits=require('zone_visits')
local zone_history=require('zone_history')
local mastery=require('mastery')
local gathering=require('gathering')
local life=require('life_journal')
local commerce=require('commerce');local party_parse=require('party_parse')
local chatter=require('chat_journal');local pets=require('pet_journal')
local garden=require('garden_journal')
local nm_observer=require('nm_observer')
local monster_journal=require('monster_journal')
local alt_inventory=require('alt_inventory')
local wait_timers=require('wait_timers')
local conquest=require('conquest')
local recipe_filter=require('recipe_filter')
local recommendations=require('recommendation_notifications')
local preferences=require('preferences')
local catalog=require('catalog')
local quest_items=require('quest_items')
local item_chat=require('item_chat')
local chat_tracker=item_chat.new()
local quest_steps=require('quest_steps')
local progress_goals=require('progress_goals')
local fish_counter=require('fish_counter')
local step_detection=require('step_detection')
local chocobo_wounds_detection=require('chocobo_wounds_detection')
local mission_step_detection=require('mission_step_detection')
require('dialogue_checkpoint_detection')
local mission_chain=require('mission_chain')
local support_job_detection=require('support_job_detection')
local paladin_detection=require('paladin_detection')
local stash_sam_detection=require('stash_sam_detection')
local quest_inventory_checkpoints=require('quest_inventory_checkpoints')
local nin_drk_detection=require('nin_drk_detection')
local bst_unlock_detection=require('bst_unlock_detection')
local wildcat_observer=require('wildcat_observer')
local packet_event=require('packet_event')
local mog_sync=require('mog_sync')
local wildcat_badge=require('wildcat_badge')
local recurring=require('recurring')
local travel=require('travel')
local progression=require('progression')
local travel_observer=require('travel_observer')
local tracker=require('tracker')
local tracker_ui=require('tracker_ui')
local item_tracker=quest_items.new()
local item_matches={}
local settings=require('settings')
local journal_cache=require('journal_cache')
local ui=require('ui')
local state=detector.new()
local config=settings.load(T{visible=T{true}, goals=T{}})
local literal_ticket=require('literal_completion_history').host_boundary(config,journal_cache.owner(settings))
local artifact_ticket=require('artifact_acceptance_history').host_boundary(config,journal_cache.owner(settings))
local city_flames,city_headlines,city_capture=require('city_acceptance_history').capture(config,journal_cache.owner(settings),true)
local qualified_capture=require('qualified_checkpoint_history').capture(config,journal_cache.owner(settings),true)
    require('toau_prior_scene_detection').before_bind(config,journal_cache.owner(settings))
    require('rock_bottom_step_history').before_bind(config,journal_cache.owner(settings))
require('toau_unlock_detection').bind(config,journal_cache.owner(settings))
require('toau_prior_scene_detection').bind(config,journal_cache.owner(settings))
require('toau_quest_detection').bind(config,journal_cache.owner(settings))
require('bounded_journal_detection').bind(config,journal_cache.owner(settings),city_capture,qualified_capture,artifact_ticket,literal_ticket)
require('highest_mountains_detection').bind(config,journal_cache.owner(settings))
require('whence_wind_detection').bind(config,journal_cache.owner(settings))
require('clouds_detection').bind(config,journal_cache.owner(settings))
require('stars_detection').bind(config,journal_cache.owner(settings))
require('cloak_dagger_detection').bind(config,journal_cache.owner(settings))
require('limit_break_detection').bind(config,journal_cache.owner(settings))
require('weapon_trial_detection').bind(config,journal_cache.owner(settings))
    require('road_aht_detection').bind(config,journal_cache.owner(settings))
    require('tenshodo_detection').bind(config,journal_cache.owner(settings))
    require('loose_sam_reminder_detection').bind(config,journal_cache.owner(settings))
    require('pledge_detection').bind(config,journal_cache.owner(settings))
journal_cache.bind(state,config,journal_cache.owner(settings))
mission_step_detection.bind(config,journal_cache.owner(settings))
    mission_chain.bind(config,journal_cache.owner(settings))
    support_job_detection.bind(config,journal_cache.owner(settings))
    paladin_detection.bind(config,journal_cache.owner(settings))
    stash_sam_detection.bind(config,journal_cache.owner(settings));quest_inventory_checkpoints.bind(config,journal_cache.owner(settings),qualified_capture)
    nin_drk_detection.bind(config,journal_cache.owner(settings))
    bst_unlock_detection.bind(config,journal_cache.owner(settings))
    step_detection.bind(config,journal_cache.owner(settings))
fame.bind(config,journal_cache.owner(settings))
guild_points.bind(config,journal_cache.owner(settings))
quest_share.bind(config,journal_cache.owner(settings))
mog_rank.bind(config,journal_cache.owner(settings))
recommendations.bind(config,journal_cache.owner(settings))
recommendations.bootstrap(AshitaCore,settings)
rank_boost.bind(config,os.time())
ui.ensure(config);ui.reset(config)
local counts,last_scan=nil,0
-- Quiet inventory needs only a bounded reconciliation. Changed counters and
-- pending receipts must bypass that idle optimization on the normal one-second tick.
local inventory_last_reconcile=0
local inventory_reconcile_seconds=45
local inventory_scanned_counter=nil
local inventory_refresh_requested=false
local function inventory_receipts_pending()
    local hunts=config.mog_rank and config.mog_rank.hunts
    return gathering.helm~=nil or next(life.moves or {})~=nil or garden.pending~=nil
        or (pets.pending and (pets.pending.kind=='jug' or pets.pending.kind=='petfood'))
        or (hunts and next(hunts.receipts or {})~=nil)
end
local function inventory_update_counter(inv)
    local ok,value=pcall(function()return inv:GetContainerUpdateCounter()end)
    -- Missing/nil/non-numeric APIs are unavailable, not a permanently stable counter.
    return ok and type(value)=='number' and value==value and value>=0
        and value<math.huge and value%1==0,value
end
local function inventory_live_observations(inv,snapshot)
    -- Shell flags and pot Extra need real observations even with a quiet counter.
    -- Reread only known shell/pot bags; never replay cached equipped/care evidence.
    -- New/moved items are found by counter/packet invalidation or reconciliation.
    -- Until then, missing evidence cannot earn time or a receipt.
    local bags={}
    for id=513,515 do
        for bag in pairs(snapshot and snapshot._locations and snapshot._locations[id] or {})do bags[bag]=true end
    end
    for _,pot in ipairs(snapshot and snapshot._garden_instances or {})do bags[pot.bag]=true end
    for _,pot in pairs(garden.live or {})do bags[pot.bag]=true end
    local before_ok,before=inventory_update_counter(inv)
    local shells,pots={},{}
    local ok=pcall(function()
        for bag in pairs(bags)do
            local capacity=inv:GetContainerCountMax(bag)
            assert(type(capacity)=='number' and capacity>=0 and capacity<=80 and capacity%1==0)
            for slot=1,capacity do
                local item=inv:GetContainerItem(bag,slot)
                if item and item.Id and item.Id>=513 and item.Id<=515 and item.Count and item.Count>0 then
                    shells[#shells+1]={id=item.Id,flags=item.Flags,extra=item.Extra}
                end
                if item and item.Id and item.Id>=216 and item.Id<=221 and item.Count and item.Count>0
                    and (bag==1 or bag==9)then
                    pots[#pots+1]={id=item.Id,bag=bag,slot=slot,extra=item.Extra}
                end
            end
        end
    end)
    local after_ok,after=inventory_update_counter(inv)
    if not ok or not before_ok or not after_ok or before~=after then return nil end
    return {_shell_instances=shells,_garden_instances=pots}
end
local recommendation_ready=false
local journal_dirty=mog_rank.refresh(config,state,os.time())
local share_notice=false
local notified_ready={}
local function msg(s) print('[PQ] '..s) end
local function garden_result(changed,receipt)
    if changed then journal_dirty=true end
    if receipt and receipt.xp>0 and garden.ensure(config).alerts[1]then
        msg(string.format('Garden: %s +%d XP | %s | /pq garden',receipt.kind,receipt.xp,receipt.imported and 'Original planting dates credited once' or garden.data.location(receipt)))
    end
end
local function sorted(t)
    local keys={}; for k in pairs(t) do keys[#keys+1]=k end
    table.sort(keys); return keys
end
local function key(p,id) return string.format('%d:%d',p,id) end
local function quest_name(p,id)
    return catalog[key(p,id)] or ('Unknown quest #'..id)
end
local function goal_name(g)
    if not g.label or g.label==('Quest #'..g.id) then return quest_name(g.port,g.id) end
    return g.label
end
local function navigation_clock()
    local imgui=require('imgui')
    if type(imgui.GetTime)=='function'then
        local ok,value=pcall(imgui.GetTime)
        if ok and type(value)=='number' and value==value and value>=0 and value<math.huge then return value end
    end
    return os.time()
end
local function save()
    tracker_ui.invalidate_model()
    require('progression_handoff_host').control_saved(config) -- Negative accounting only; never saves recursively.
    local trace_revision=require('quest_pipeline_trace').save_request(config)
    local nav_record,nav_revision=navigation_save.capture(config,journal_cache.owner(settings))
    rank_boost.checkpoint(config,os.time())
    local ok,err=pcall(require('frame_trace').call,'settings_save',settings.save);ok=ok and err~=false
    require('quest_pipeline_trace').save_result(config,trace_revision,ok)
    if not ok then msg('Save failed: '..tostring(err))else rank_boost.saved(config,os.time());life.saved(config);navigation_save.saved(config,journal_cache.owner(settings),nav_record,nav_revision)end
    return ok
end
save=require('frame_trace').wrap('save',save)
settings.register('settings','phoenixquest_settings',function(s)
    require('mission_fight_history').zone_changed(config,os.time());require('quest_fight_history').zone_changed(config,os.time())
    require('job_life_host').reset(config) -- No transient revival attribution survives settings reload.
    require('chaosbringer_progress').reset()
    require('progression_handoff_host').reset(config)
    local paladin_detection=require('paladin_detection') -- Callback-local: keep LuaJIT below its 60-upvalue limit.
    navigation_save.reset()
    require('quest_pipeline_trace').reset()
    local bst_unlock_detection=require('bst_unlock_detection') -- Callback-local: preserve LuaJIT's 60-upvalue budget.
    bst_unlock_detection.reset()
    require('toau_unlock_detection').reset()
    require('toau_prior_scene_detection').reset()
    require('toau_quest_detection').reset()
    require('bounded_journal_detection').reset()
    require('highest_mountains_detection').reset()
    require('whence_wind_detection').reset()
    require('clouds_detection').reset()
    require('stars_detection').reset()
    require('cloak_dagger_detection').reset()
    require('limit_break_detection').reset()
    require('weapon_trial_detection').reset()
    require('early_toau_detection').reset()
    require('immortal_handover_detection').reset()
    require('support_job_detection').reset()
    require('road_aht_detection').reset();require('waoud_answer_coach').reset()
    require('tenshodo_detection').reset()
    require('loose_sam_reminder_detection').reset()
    require('pledge_detection').reset()
    currency_ledger_host.reset();guild_reward_goals.reset();require('quest_reward_tail').reset();stash_sam_detection.reset();quest_inventory_checkpoints.reset()
    zone_history.reset('settings changed')
    require('trail_markings').reset()
    demo.stop();demo.panel=false;demo.private_panel=false
    -- Ashita saves the old cached table before switching identity, then invokes
    -- this callback. Never save here: settings now targets the new owner.
    if s then config=s end
    local literal_ticket=require('literal_completion_history').host_boundary(config,journal_cache.owner(settings))
local artifact_ticket=require('artifact_acceptance_history').host_boundary(config,journal_cache.owner(settings))
local city_flames,city_headlines,city_capture=require('city_acceptance_history').capture(config,journal_cache.owner(settings),true)
    local qualified_capture=require('qualified_checkpoint_history').capture(config,journal_cache.owner(settings),true)
    require('toau_prior_scene_detection').before_bind(config,journal_cache.owner(settings))
    require('rock_bottom_step_history').before_bind(config,journal_cache.owner(settings))
    require('step_detection').invalidate_history(config)
    config.goals=config.goals or T{}
    ui.ensure(config); ui.reset(config); require('invite_notifications').reset(); recipe_filter.reset(); conquest.reset(); recurring.reset_live(); travel.reset_live(); progression.reset_live(); tracker_ui.reset()
    wildcat_observer.reset();chocobo_wounds_detection.reset();paladin_detection.reset();alt_inventory.reset();wait_timers.reset_live();xp_rings.reset_live();require('town_prep').reset()
    item_tracker=quest_items.new();item_matches={};item_chat.reset(chat_tracker)
    counts=nil; last_scan=0; inventory_scanned_counter=nil; inventory_last_reconcile=0; inventory_refresh_requested=false; notified_ready={};recommendation_ready=false;recommendations.reset();require('quest_progress_notifications').reset()
    require('toau_unlock_detection').bind(config,journal_cache.owner(settings))
    require('toau_prior_scene_detection').bind(config,journal_cache.owner(settings))
    require('toau_quest_detection').bind(config,journal_cache.owner(settings))
    require('bounded_journal_detection').bind(config,journal_cache.owner(settings),city_capture,qualified_capture,artifact_ticket,literal_ticket)
    require('highest_mountains_detection').bind(config,journal_cache.owner(settings))
    require('whence_wind_detection').bind(config,journal_cache.owner(settings))
    require('clouds_detection').bind(config,journal_cache.owner(settings))
    require('stars_detection').bind(config,journal_cache.owner(settings))
    require('cloak_dagger_detection').bind(config,journal_cache.owner(settings))
    require('limit_break_detection').bind(config,journal_cache.owner(settings))
    require('weapon_trial_detection').bind(config,journal_cache.owner(settings))
    require('road_aht_detection').bind(config,journal_cache.owner(settings))
    require('tenshodo_detection').bind(config,journal_cache.owner(settings))
    require('loose_sam_reminder_detection').bind(config,journal_cache.owner(settings))
    require('pledge_detection').bind(config,journal_cache.owner(settings))
    journal_cache.bind(state,config,journal_cache.owner(settings))
    mission_step_detection.bind(config,journal_cache.owner(settings))
    mission_chain.bind(config,journal_cache.owner(settings))
    support_job_detection.bind(config,journal_cache.owner(settings))
    paladin_detection.bind(config,journal_cache.owner(settings))
    stash_sam_detection.bind(config,journal_cache.owner(settings));quest_inventory_checkpoints.bind(config,journal_cache.owner(settings),qualified_capture)
    nin_drk_detection.bind(config,journal_cache.owner(settings))
    bst_unlock_detection.bind(config,journal_cache.owner(settings))
    step_detection.bind(config,journal_cache.owner(settings))
    fame.bind(config,journal_cache.owner(settings))
    guild_points.reset(true);guild_points.bind(config,journal_cache.owner(settings))
    quest_share.bind(config,journal_cache.owner(settings))
mog_rank.bind(config,journal_cache.owner(settings))
    recommendations.bind(config,journal_cache.owner(settings))
    rank_boost.bind(config,os.time())
    mog_rank.end_preview(config);mog_rank.reset_live();mog_rank.baselines={};travel_xp.reset();zone_visits.reset();mastery.reset();require('craft_history').reset();gathering.reset();garden.reset();nm_observer.reset();require('bcnm_ledger').reset();require('battle_atlas_assault').reset(config);require('battle_atlas_nyzul').reset(config);monster_journal.reset();life.pause(true);pets.reset();require('pet_deaths').reset();chatter.reset();commerce.reset();party_parse.reset()
    life.reset();chatter.reset();pets.reset();require('pet_deaths').reset();commerce.reset();party_parse.reset();journal_dirty=mog_rank.refresh(config,state,os.time());share_notice=false
end)
local function item_name(id)
    local ok,res=pcall(function() return AshitaCore:GetResourceManager():GetItemById(id) end)
    if ok and res and res.Name and res.Name[1] and res.Name[1]~='' then return res.Name[1] end
    return 'Item #'..id
end
-- Keep scan below LuaJIT/Lua 5.1's 60-upvalue limit. These are the same
-- cached module instances loaded above, in one private read-only reference table.
-- Mutable host state remains in its original shared locals.
local scan_modules={
    craft_history=require('craft_history'),
    alt_inventory=alt_inventory,
    bst_unlock_detection=bst_unlock_detection,
    chatter=chatter,
    chocobo_wounds_detection=chocobo_wounds_detection,
    commerce=commerce,
    conquest=conquest,
    currency_ledger_host=currency_ledger_host,
    detector=detector,
    fame=fame,
    garden=garden,
    gathering=gathering,
    guild_reward_goals=guild_reward_goals,
    inventory=inventory,
    item_chat=item_chat,
    life=life,
    mastery=mastery,
    mog_rank=mog_rank,
    monster_journal=monster_journal,
    nin_drk_detection=nin_drk_detection,
    nm_observer=nm_observer,
    paladin_detection=paladin_detection,
    party_parse=party_parse,
    pets=pets,
    preferences=preferences,
    progression=progression,
    quest_inventory_checkpoints=quest_inventory_checkpoints,
    quest_items=quest_items,
    rank_boost=rank_boost,
    recipe_filter=recipe_filter,
    recurring=recurring,
    settings=settings,
    stash_sam_detection=stash_sam_detection,
    step_detection=step_detection,
    travel=travel,
    wait_timers=wait_timers,
    xp_rings=xp_rings,
    zone_history=zone_history,
    zone_visits=zone_visits,
}
local function scan()
    if require('job_life_host').refresh(config,AshitaCore,scan_modules.settings,os.time())then journal_dirty=true end
    if require('progression_handoff_host').refresh(config,state,AshitaCore,scan_modules.settings,counts,require('demo_showcase').live~=nil) then journal_dirty=true end
    scan_modules.currency_ledger_host.refresh(config,AshitaCore,scan_modules.settings,os.time())
    scan_modules.guild_reward_goals.clear_live()
    scan_modules.zone_history.poll(config,scan_modules.zone_history.context(AshitaCore,scan_modules.settings),os.time())
    recommendation_ready=false
    require('travel_xp').receiver_poll(config,AshitaCore,scan_modules.settings,os.time())
    scan_modules.progression.refresh(AshitaCore)
    scan_modules.recipe_filter.refresh(AshitaCore)
    scan_modules.conquest.refresh(AshitaCore)
    if scan_modules.rank_boost.refresh(config,AshitaCore,os.time())then journal_dirty=true end
    if scan_modules.conquest.nation~=nil then state.missions.nation=scan_modules.conquest.nation end
    scan_modules.recurring.refresh(AshitaCore)
    scan_modules.travel.refresh(AshitaCore,config) -- Visit notes persist with normal settings saves / unload.
    if scan_modules.zone_visits.observe(config,scan_modules.zone_visits.context(AshitaCore,scan_modules.settings),os.time())then journal_dirty=true end
    if require('trail_markings').observe_zone(config,scan_modules.fame.context(AshitaCore,scan_modules.settings),os.time())then journal_dirty=true end
    local player_ok,player_ready,player_level=pcall(function()
        local player=AshitaCore:GetMemoryManager():GetPlayer()
        local level=player:GetMainJobLevel()
        return level>0 and player:GetIsZoning()==0,level
    end)
    if not player_ok or player_level==0 then scan_modules.mog_rank.reset_live()end
    if not player_ok or not player_ready then if player_ok and player_level>0 then scan_modules.nin_drk_detection.suspend(config,state,os.time())else scan_modules.nin_drk_detection.reset()end;if player_ok and player_level>0 then scan_modules.stash_sam_detection.suspend(config,state,AshitaCore,scan_modules.settings,os.time())else scan_modules.stash_sam_detection.reset()end;scan_modules.paladin_detection.reset();require('quest_reward_tail').reset();scan_modules.guild_reward_goals.reset();require('invite_sound').cancel();require('invite_notifications').reset()end
    if not player_ok or not player_ready then if player_ok and player_level>0 then scan_modules.quest_inventory_checkpoints.suspend(config,state,AshitaCore,scan_modules.settings,os.time())else scan_modules.quest_inventory_checkpoints.reset()end end
    if not player_ok or not player_ready then scan_modules.bst_unlock_detection.reset()end
    if not player_ok or not player_ready then require('toau_unlock_detection').suspend(config,state,AshitaCore,scan_modules.settings,os.time())end
    if not player_ok or not player_ready then require('toau_prior_scene_detection').suspend()end
    require('toau_prior_scene_detection').pulse(config,state,scan_modules.settings,os.time())
    if not player_ok or not player_ready then require('toau_quest_detection').suspend(config,state,AshitaCore,scan_modules.settings,os.time())end
    if not player_ok or not player_ready then require('bounded_journal_detection').suspend(config,state,AshitaCore,scan_modules.settings,os.time())end
    if not player_ok or not player_ready then require('highest_mountains_detection').suspend(config,state,AshitaCore,scan_modules.settings,os.time())end
    if not player_ok or not player_ready then require('whence_wind_detection').suspend(config,state,AshitaCore,scan_modules.settings,os.time())end
    if not player_ok or not player_ready then require('clouds_detection').suspend(config,state,AshitaCore,scan_modules.settings,os.time())end
    if not player_ok or not player_ready then require('stars_detection').suspend(config,state,AshitaCore,scan_modules.settings,os.time())end
    if not player_ok or not player_ready then require('cloak_dagger_detection').suspend(config,state,AshitaCore,scan_modules.settings,os.time())end
    if not player_ok or not player_ready then require('limit_break_detection').suspend(config,state,AshitaCore,scan_modules.settings,os.time())end
    if not player_ok or not player_ready then require('weapon_trial_detection').suspend(config,state,AshitaCore,scan_modules.settings,os.time())end
    if not player_ok or not player_ready then require('immortal_handover_detection').suspend(config,state,AshitaCore,scan_modules.settings,os.time())end
    if not player_ok or not player_ready then require('early_toau_detection').suspend(config,state,AshitaCore,scan_modules.settings,os.time())end
    if not player_ok or not player_ready then require('support_job_detection').suspend(config,state,AshitaCore,scan_modules.settings,os.time())end
    if not player_ok or not player_ready then require('road_aht_detection').reset();require('waoud_answer_coach').reset()end
    if not player_ok or not player_ready then require('tenshodo_detection').reset()end
    if not player_ok or not player_ready then require('loose_sam_reminder_detection').reset()end
    if not player_ok or not player_ready then require('pledge_detection').reset()end
    if scan_modules.rank_boost.update(config,os.time(),player_ok and player_ready)then journal_dirty=true end
    if player_ok and not player_ready then if require('mission_fight_history').zone_changed(config,os.time())then journal_dirty=true end;if require('quest_fight_history').zone_changed(config,os.time())then journal_dirty=true end;if scan_modules.life.timer_pending(config)then save()end;scan_modules.item_chat.reset(chat_tracker);counts=nil;item_matches={};last_scan=os.time();scan_modules.xp_rings.reset_live();require('town_prep').reset();scan_modules.mog_rank.reset_live();scan_modules.mastery.reset();require('craft_history').reset();scan_modules.gathering.reset();scan_modules.garden.reset();scan_modules.nm_observer.reset();require('bcnm_ledger').reset();require('battle_atlas_assault').reset(config);require('battle_atlas_nyzul').reset(config);scan_modules.monster_journal.reset();scan_modules.life.pause(true);scan_modules.pets.reset();require('pet_deaths').reset();scan_modules.chatter.reset();scan_modules.commerce.reset();scan_modules.party_parse.reset();return end
    if scan_modules.wait_timers.refresh(config,AshitaCore,os.time()) then save() end
    local inv=AshitaCore:GetMemoryManager():GetInventory()
    local counter_ok,counter=inventory_update_counter(inv)
    local now=os.time()
    local due=now<inventory_last_reconcile or now-inventory_last_reconcile>=inventory_reconcile_seconds
    -- Do not wait for a changing counter to settle: storage/HELM receipts expire
    -- in ten seconds. A coherent scan is already checked by inventory.scan.
    local needs_scan=not counts or due or not counter_ok or counter~=inventory_scanned_counter
        or inventory_refresh_requested or inventory_receipts_pending()
    local observed_counts
    local toau_inventory_receipt
    if needs_scan then
        toau_inventory_receipt=require('toau_quest_detection').inventory_begin(config,state,AshitaCore,scan_modules.settings,now)
        local holdings_before=scan_modules.fame.context(AshitaCore,scan_modules.settings)
        local ok,fresh=pcall(require('frame_trace').call,'inventory_snapshot',scan_modules.inventory.scan,inv)
        if ok and fresh then
            counts=fresh;observed_counts=fresh
            local holdings_after=scan_modules.fame.context(AshitaCore,scan_modules.settings)
            fresh._holdings_context=holdings_before and holdings_after
                and holdings_before.owner==holdings_after.owner and holdings_before.zone==holdings_after.zone
                and holdings_after or nil
            inventory_scanned_counter=counter_ok and counter or nil
            inventory_last_reconcile=now
            inventory_refresh_requested=false
        else
            -- Failed/incoherent evidence cannot confirm a receipt, equipped time
            -- or readiness. Retry next tick rather than replaying an old snapshot.
            counts=nil;inventory_refresh_requested=true
        end
    end
    -- The adapter has its own ten-second poll and bounded parsed-cache reuse.
    -- Explicit Refresh, enable/disable and age metadata must not await live changes.
    scan_modules.alt_inventory.scan(config,AshitaCore,scan_modules.settings.name,now)
    counts=scan_modules.alt_inventory.attach(config,counts)
    if require('progression_handoff_host').refresh(config,state,AshitaCore,scan_modules.settings,counts,require('demo_showcase').live~=nil) then journal_dirty=true end
    local live_counts=observed_counts
    if not needs_scan then live_counts=inventory_live_observations(inv,counts) end
    local progress_context=scan_modules.fame.context(AshitaCore,scan_modules.settings)
    scan_modules.guild_reward_goals.refresh(config,AshitaCore,scan_modules.settings,counts,now)
    recommendation_ready=player_ok and player_ready and progress_context~=nil and progress_context.owner==state.owner
    if require('quest_reward_tail').refresh(config,state,AshitaCore,progress_context,require('quest_steps').guides)then journal_dirty=true end
    require('quest_pipeline_trace').source(config,'refresh')
    if scan_modules.step_detection.refresh(config,state,AshitaCore,progress_context,os.time())then journal_dirty=true end
    if require('mission_step_detection').refresh(config,state,AshitaCore,progress_context,os.time())then journal_dirty=true end
    if progress_context and progress_context.owner==state.owner then
        local ok,player=pcall(function()return AshitaCore:GetMemoryManager():GetPlayer()end)
        if ok and require('dialogue_checkpoint_detection').refresh(config,state,progress_context,player,os.time())then journal_dirty=true end
    end

    require('immortal_handover_detection').tick(config,state,AshitaCore,progress_context,os.time())
    if require('mission_step_detection').early_refresh(config,state,AshitaCore,progress_context,os.time())then journal_dirty=true end
    if scan_modules.stash_sam_detection.refresh(config,state,AshitaCore,progress_context,os.time())then journal_dirty=true end
    if scan_modules.quest_inventory_checkpoints.refresh(config,state,AshitaCore,progress_context,os.time(),counts,inventory_scanned_counter)then journal_dirty=true end
    if scan_modules.chocobo_wounds_detection.refresh(config,state,AshitaCore,progress_context,os.time())then journal_dirty=true end
    if scan_modules.paladin_detection.refresh(config,state,AshitaCore,progress_context,os.time())then journal_dirty=true end
    if scan_modules.nin_drk_detection.refresh(config,state,AshitaCore,progress_context,os.time(),counts,inventory_scanned_counter)then journal_dirty=true end
    if scan_modules.bst_unlock_detection.refresh(config,state,AshitaCore,progress_context,os.time())then journal_dirty=true end
    if require('toau_unlock_detection').refresh(config,state,AshitaCore,progress_context,os.time())then journal_dirty=true end
    if require('toau_quest_detection').refresh(config,state,AshitaCore,progress_context,os.time(),observed_counts,toau_inventory_receipt)then journal_dirty=true end
    if require('bounded_journal_detection').refresh(config,state,AshitaCore,progress_context,os.time())then journal_dirty=true end
    if require('highest_mountains_detection').refresh(config,state,AshitaCore,progress_context,os.time())then journal_dirty=true end
    if require('whence_wind_detection').refresh(config,state,AshitaCore,progress_context,os.time())then journal_dirty=true end
    if require('clouds_detection').refresh(config,state,AshitaCore,progress_context,os.time())then journal_dirty=true end
    if require('stars_detection').refresh(config,state,AshitaCore,progress_context,os.time())then journal_dirty=true end
    if require('cloak_dagger_detection').refresh(config,state,AshitaCore,progress_context,os.time())then journal_dirty=true end
    if require('limit_break_detection').refresh(config,state,AshitaCore,progress_context,os.time())then journal_dirty=true end
    if require('weapon_trial_detection').refresh(config,state,AshitaCore,progress_context,os.time())then journal_dirty=true end
    if require('support_job_detection').refresh(config,state,AshitaCore,require('support_job_detection').context(AshitaCore,scan_modules.settings),os.time())then journal_dirty=true end
    if require('road_aht_detection').refresh(config,state,AshitaCore,progress_context,os.time())then journal_dirty=true end
    if require('tenshodo_detection').refresh(config,state,AshitaCore,progress_context,os.time())then journal_dirty=true end
    require('quest_pipeline_trace').finish(config)
    if require('blue_collection').scan(config,progress_context,scan_modules.progression.live,os.time())then journal_dirty=true end
    if scan_modules.mastery.refresh(config,AshitaCore,progress_context,os.time())then journal_dirty=true end
    if scan_modules.gathering.refresh(config,progress_context,observed_counts,os.time())then journal_dirty=true end
    if scan_modules.life.refresh(config,progress_context,live_counts,os.time())then journal_dirty=true end
    if scan_modules.life.refresh_jobs(config,AshitaCore,progress_context,os.time())then journal_dirty=true end
    require('guild_closed').refresh(config,progress_context,os.time(),AshitaCore)
    if scan_modules.commerce.refresh(config,progress_context,AshitaCore:GetMemoryManager():GetInventory(),os.time())then journal_dirty=true end
    scan_modules.party_parse.refresh(config,scan_modules.party_parse.context(AshitaCore,scan_modules.settings),os.time())
    if scan_modules.pets.refresh(config,scan_modules.pets.context(AshitaCore,scan_modules.settings),observed_counts,os.time())then journal_dirty=true end
    garden_result(scan_modules.garden.refresh(config,progress_context,live_counts,os.time(),true))
    if scan_modules.nm_observer.refresh(config,progress_context,observed_counts,os.time())then journal_dirty=true end
    scan_modules.xp_rings.refresh(AshitaCore,config,os.time())
    if require('town_prep').refresh(config,state,AshitaCore,progress_context,os.time())then journal_dirty=true end
    last_scan=os.time()
    local alerts
    item_matches,alerts=require('frame_trace').call('item_goal_evaluate',scan_modules.quest_items.evaluate,item_tracker,counts,state,config.ui.show_crafts[1],config)
    for _,line in ipairs(scan_modules.item_chat.lines(chat_tracker,alerts,counts,recommendation_ready,config.ui.item_alerts[1],os.time(),scan_modules.quest_items.definitions)) do msg(line) end
    for k in pairs(notified_ready) do
        if not config.goals[k] then notified_ready[k]=nil end
    end
    for k,g in pairs(config.goals) do
        local rows,ready,main_ready=scan_modules.inventory.requirements(g.requirements,counts,g.requirement_mode)
        local active=scan_modules.detector.flag(state,'active',g.port,g.id)
        local done=scan_modules.detector.flag(state,'completed',g.port,g.id)
        -- Wait for both logs and inventory before making readiness claims.
        -- Unknown data during zoning does not rearm an already delivered alert.
        if counts and active~=nil and done~=nil then
            local def=scan_modules.quest_items.definitions[k]
            local eligible=ready and ((def and def.repeatable and (active or done)) or (active and not done))
            if eligible and not notified_ready[k] and config.ui.notifications[1] and not scan_modules.preferences.aggregate_silent(config,k,g.requirements) then
                local details={}
                for _,r in ipairs(rows) do
                    details[#details+1]=string.format('%s %d/%d %s',item_name(r.id),r.have,r.need,scan_modules.inventory.location(counts,r.id))
                end
                msg(scan_modules.inventory.ready_label(ready,main_ready)..': '..goal_name(g)..' | '..table.concat(details,', '))
            end
            notified_ready[k]=eligible
        end
    end
end
scan=require('frame_trace').wrap('scan',scan)
local function title(g)
    return string.format('%s | %s #%d',goal_name(g),detector.logs[g.port].name,g.id)
end
local function summary()
    local a,c=0,0
    for _ in pairs(state.active) do a=a+1 end
    for _ in pairs(state.completed) do c=c+1 end
    return string.format('Logs: %d active / %d completed sections | 0x056 received: %d | ignored: %d | malformed: %d',a,c,state.received or 0,state.ignored or 0,state.rejected)
end
local function inspect(p,id,kind)
    if not detector.logs[p] then msg('Unknown region; use /pq regions'); return end
    if id~=nil then
        if not detector.valid(p,id) then msg('Quest ID out of range for this log.'); return end
        msg(quest_name(p,id)..' | '..detector.logs[p].name..' #'..id..': '..detector.status(state,p,id))
        return
    end
    if not state[kind][p] then msg(detector.logs[p].name..': awaiting '..kind..' packet; zone once.'); return end
    local ids=detector.ids(state,kind,p)
    msg(detector.logs[p].name..' '..kind..' quests: '..#ids)
    for _,v in ipairs(ids) do msg(quest_name(p,v)..' (#'..v..')') end
end
ashita.events.register('packet_in','phoenixquest_quest_packet',require('frame_trace').wrap('packet_in',function(e)
    commerce.ingress_begin() -- Complete raw callback order, before normalization or early returns.
    mog_sync.ingress('in',e,os.time())
    local normalized,packet_reason,rejected_snapshot=packet_event.read(e)
    if require('chocobo_trace').active()then require('chocobo_trace').ingress(config,journal_cache.owner(settings),normalized or rejected_snapshot,'in',normalized~=nil,os.time())end
    if require('quest_pipeline_trace').enabled(config) then require('quest_pipeline_trace').ingress(config,normalized or rejected_snapshot,'in',normalized~=nil,journal_cache.owner(settings)) end
    require('frame_trace').tag('packet_in',normalized and normalized.id)
    local ingress_id=normalized and normalized.id
    if ingress_id==0x044 and normalized.data:byte(5)==16 then
        local c=config
        local who=fame.context(AshitaCore,settings,true)
        if c==config then require('blue_equipped').observe(c,state,who,normalized) end
    elseif ingress_id==0x00A or ingress_id==0x00B then
        local equipped=package.loaded.blue_equipped
        if equipped then equipped.reset() end
    end
    if not normalized then
        require('job_life_host').invalid(config)
        commerce.rejected('in',rejected_snapshot,packet_reason)
        require('guild_closed').invalid(os.time())
        ingress_id=require('quest_ingress_guard').invalid(rejected_snapshot)
        require('toau_unlock_detection').invalid(rejected_snapshot)
        require('toau_quest_detection').invalid(rejected_snapshot)
        require('toau_prior_scene_detection').reset()
        require('bounded_journal_detection').invalid(rejected_snapshot)
        require('highest_mountains_detection').invalid(rejected_snapshot)
        require('whence_wind_detection').invalid(rejected_snapshot)
        require('clouds_detection').invalid(rejected_snapshot)
        require('stars_detection').invalid(rejected_snapshot)
        require('cloak_dagger_detection').invalid(rejected_snapshot)
        require('limit_break_detection').invalid(rejected_snapshot)
        require('weapon_trial_detection').invalid(rejected_snapshot)
        require('early_toau_detection').invalid(rejected_snapshot)
        require('immortal_handover_detection').invalid(rejected_snapshot)
        require('pet_deaths').reset();zone_history.reset('invalid ingress')
    end
    if not normalized and (ingress_id==nil or ingress_id==0x056 or ingress_id==0x00A or ingress_id==0x00B)then require('progression_handoff_host').reset(config)end
    if ingress_id==nil or ingress_id==0x00A or ingress_id==0x00B then travel_xp.reset_receiver();recommendation_ready=false;recommendations.reset();require('quest_progress_notifications').suspend(config);item_chat.reset(chat_tracker)end
    e=normalized
    if e and (e.id==0x00A or e.id==0x00B) then recommendations.incoming(e,zone_history.parse_login,os.time())end
    if not e and (ingress_id==0x00A or ingress_id==0x00B)then recommendations.cancel_login()end
    if not normalized then travel_xp.reset_receiver()end
    if not normalized then require('waoud_answer_coach').reset()end
    mog_sync.adapter('in',e,os.time(),packet_reason);if not e then require('cop_lost_city_detection').reset();require('dialogue_checkpoint_detection').invalid(rejected_snapshot,false);return end
    -- Read Sanction against the pre-bind owner; never repair ownership to accept a receipt.
    if e.id==0x02A and require('sanction_activity').incoming(config,e,AshitaCore,fame.context(AshitaCore,settings),os.time())then journal_dirty=true end
    local prepare_journal=require('packet_journal_work').required(e,config,state,journal_cache.owner(settings))
    local literal_ticket,artifact_ticket,city_flames,city_headlines,city_capture,qualified_capture
    if prepare_journal then
        literal_ticket=require('literal_completion_history').host_boundary(config,journal_cache.owner(settings))
        artifact_ticket=require('artifact_acceptance_history').host_boundary(config,journal_cache.owner(settings))
        city_flames,city_headlines,city_capture=require('city_acceptance_history').capture(config,journal_cache.owner(settings),true)
        qualified_capture=require('qualified_checkpoint_history').capture(config,journal_cache.owner(settings),true)
        require('toau_prior_scene_detection').before_bind(config,journal_cache.owner(settings))
        require('rock_bottom_step_history').before_bind(config,journal_cache.owner(settings))
        require('toau_unlock_detection').bind(config,journal_cache.owner(settings))
        require('toau_prior_scene_detection').bind(config,journal_cache.owner(settings))
        require('toau_quest_detection').bind(config,journal_cache.owner(settings))
        require('bounded_journal_detection').bind(config,journal_cache.owner(settings),city_capture,qualified_capture,artifact_ticket,literal_ticket)
        require('highest_mountains_detection').bind(config,journal_cache.owner(settings))
        require('whence_wind_detection').bind(config,journal_cache.owner(settings))
        require('clouds_detection').bind(config,journal_cache.owner(settings))
        require('stars_detection').bind(config,journal_cache.owner(settings))
        require('cloak_dagger_detection').bind(config,journal_cache.owner(settings))
        require('limit_break_detection').bind(config,journal_cache.owner(settings))
        require('weapon_trial_detection').bind(config,journal_cache.owner(settings))
        require('road_aht_detection').bind(config,journal_cache.owner(settings))
        require('tenshodo_detection').bind(config,journal_cache.owner(settings))
        require('loose_sam_reminder_detection').bind(config,journal_cache.owner(settings))
        require('pledge_detection').bind(config,journal_cache.owner(settings))
    end
    mog_sync.observe('in',e,os.time())
    if e.id==0x032 or e.id==0x034 or e.id==0x00A or e.id==0x00B then require('waoud_answer_coach').incoming(config,state,e,AshitaCore,os.time())end
    -- Schedule after the client has applied incoming inventory/receipt updates;
    -- never rescan once per packet or accept injected/blocked/malformed events.
    if (e.id==0x01E and e.size==12) or (e.id==0x020 and e.size==44)
        or (e.id==0x0FA and e.size==16) or (e.id==0x0D3 and e.size==60)then
        inventory_refresh_requested=true
    end
    if prepare_journal then
        journal_cache.bind(state,config,journal_cache.owner(settings))
        mission_step_detection.bind(config,journal_cache.owner(settings))
        mission_chain.bind(config,journal_cache.owner(settings))
        support_job_detection.bind(config,journal_cache.owner(settings))
        paladin_detection.bind(config,journal_cache.owner(settings))
        stash_sam_detection.bind(config,journal_cache.owner(settings));quest_inventory_checkpoints.bind(config,journal_cache.owner(settings),qualified_capture)
        nin_drk_detection.bind(config,journal_cache.owner(settings))
        bst_unlock_detection.bind(config,journal_cache.owner(settings))
        step_detection.bind(config,journal_cache.owner(settings))
        fame.bind(config,journal_cache.owner(settings))
        guild_points.bind(config,journal_cache.owner(settings))
        quest_share.bind(config,journal_cache.owner(settings))
        mog_rank.bind(config,journal_cache.owner(settings))
        recommendations.bind(config,journal_cache.owner(settings))
    end
    if (e.id==0x028 or e.id==0x029 or e.id==0x00A or e.id==0x00B) and
        require('chaosbringer_progress').incoming(config,state,e,AshitaCore,settings,os.time())then journal_dirty=true end
    if ({[0x029]=true,[0x037]=true,[0x028]=true,[0x00A]=true,[0x00B]=true,[0x0F9]=true,[0x061]=true})[e.id] and require('job_life_host').incoming(config,e,AshitaCore,settings,os.time())then journal_dirty=true end
    if e.id==0x113 or e.id==0x00A or e.id==0x00B then
        if currency_ledger_host.incoming(config,e,AshitaCore,settings,os.time())then journal_dirty=true end
    end
    if e.id==0x055 or e.id==0x00A or e.id==0x00B then guild_reward_goals.incoming(config,e,AshitaCore,settings,os.time())end
    if zone_history.wants(e) and zone_history.incoming(config,e,zone_history.context(AshitaCore,settings),os.time())then journal_dirty=true end
    local craft=require('craft_history')
    if (e.id==0x030 or e.id==0x06F or e.id==0x00A or e.id==0x00B or craft.has_pending(config))
        and craft.incoming(config,e,fame.context(AshitaCore,settings),os.time()) then save() end
    local progression_context
    if e.id==0x056 or e.id==0x00A or e.id==0x00B then
        progression_context=require('progression_handoff_host').prepare(config,state,AshitaCore,settings,require('demo_showcase').live~=nil)
    end
    if e.id==0x056 and not progression_context then require('progression_handoff_host').reset(config)end
    if e.id==0x00A or e.id==0x00B then require('npc_model_glow').clear(AshitaCore);require('npc_op_glow_rules').clear_return_offer();require('npc_whitegate_glow_rules').clear();require('npc_city_warp_glow_rules').clear();npc_quest_markers:fence(state);require('progression_handoff_host').zone(config,state,e)end
    local journal_admitted=true
    local journal_updated,reward_updated=false,false
    if e.id==0x056 then
        -- Ordinary journal ownership is independent of gameplay readiness. This is
        -- local host admission, not a caller-provided proof or a cache repair policy.
        local journal_admission={}
        function journal_admission.identity(c,name,id,owner)
            if type(name)~='string' or name=='' or not owner then return false end
            local ok,native_name,native_id=pcall(function()
                local party=AshitaCore:GetMemoryManager():GetParty()
                return party:GetMemberName(0),party:GetMemberServerId(0)
            end)
            if not ok or type(native_name)~='string' or native_name=='' or type(native_id)~='number'
                or native_id~=native_id or native_id%1~=0 or native_id<1 or native_id>4294967295
                or native_name~=name or native_id~=id then return false end
            -- Native getters may deliver a settings callback. Recheck actual host state
            -- after all reads; no native/callback work follows before decode and capture.
            return rawequal(config,c) and settings.name==name and settings.server_id==id
                and journal_cache.owner(settings)==owner and state.owner==owner and rawequal(state.bound_config,c)
        end
        function journal_admission.reject(original_config)
            for _,name in ipairs({'quest_reward_tail','stash_sam_detection','quest_inventory_checkpoints',
                'support_job_detection','chocobo_wounds_detection','nin_drk_detection','paladin_detection',
                'bst_unlock_detection','toau_unlock_detection','toau_quest_detection','bounded_journal_detection',
                'highest_mountains_detection','whence_wind_detection','clouds_detection','stars_detection',
                'cloak_dagger_detection','limit_break_detection','weapon_trial_detection','road_aht_detection',
                'tenshodo_detection','loose_sam_reminder_detection','pledge_detection',
                'early_toau_detection','immortal_handover_detection'})do require(name).reset()end
            require('toau_prior_scene_detection').reset_journal_receipts()
            require('progression_handoff_host').reset(original_config)
            if not rawequal(original_config,config)then require('progression_handoff_host').reset(config)end
        end
        local journal_config=config
        local journal_name,journal_id=settings.name,settings.server_id
        local journal_owner=journal_cache.owner(settings)
        local reward=require('quest_reward_tail')
        local reward_context=fame.context(AshitaCore,settings)
        local reward_handle
        journal_admitted=journal_admission.identity(journal_config,journal_name,journal_id,journal_owner)
        if journal_admitted then
            reward_handle=reward.prepare_journal(journal_config,state,e,AshitaCore,reward_context,require('quest_steps').guides)
            local now=os.time()
            journal_admitted=journal_admission.identity(journal_config,journal_name,journal_id,journal_owner)
            if journal_admitted then
                -- Fixed Lua-only region: pre-state receipt, reward application,
                -- decoder and capture all belong to this same admitted owner.
                if progression_context and mission_chain.before(journal_config,state,e,journal_owner,now)then journal_dirty=true end
                reward_updated=reward.apply_journal_before(reward_handle)
                journal_updated=require('detector').ingest(state,e)
                if journal_updated and require('battle_atlas_assault').journal(journal_config,state,e,journal_owner,now) then journal_dirty=true end
                if journal_updated and journal_cache.capture(state,journal_config)then journal_dirty=true end
                reward_updated=reward.apply_journal_after(reward_handle,journal_updated) or reward_updated
            end
        end
        if not journal_admitted then
            reward.apply_journal_after(reward_handle,false) -- Revoke; never apply a rejected sample.
            journal_admission.reject(journal_config)
        end
    else
        if progression_context and mission_chain.before(config,state,e,journal_cache.owner(settings),os.time())then journal_dirty=true end
        journal_updated,reward_updated=require('quest_reward_tail').ingest(config,state,e,AshitaCore,nil,require('quest_steps').guides)
        if journal_updated and journal_cache.capture(state,config) then journal_dirty=true end
    end
    if reward_updated then journal_dirty=true end
    if journal_admitted then
        if journal_updated and progression_context and mission_chain.incoming(config,state,e,journal_cache.owner(settings),os.time())then journal_dirty=true end
        if e.id==0x032 or e.id==0x034 or e.id==0x052 or e.id==0x00A or e.id==0x00B then
            if mission_step_detection.lost_city_incoming(config,state,e,fame.context(AshitaCore,settings),os.time()) then journal_dirty=true end
        end
        if e.id==0x032 or e.id==0x034 or e.id==0x052 or e.id==0x056 or e.id==0x00A or e.id==0x00B then
            if require('dialogue_checkpoint_detection').incoming(config,state,e,fame.context(AshitaCore,settings),os.time())then journal_dirty=true end
        end
        if mission_step_detection.incoming(config,state,e,journal_cache.owner(settings),os.time(),(e.id==0x032 or e.id==0x034 or e.id==0x056) and fame.context(AshitaCore,settings) or nil,AshitaCore)then journal_dirty=true end
        if e.id==0x032 or e.id==0x034 or e.id==0x056 or e.id==0x055 or e.id==0x02A or e.id==0x052 or e.id==0x00A or e.id==0x00B then
            if mission_step_detection.handover_incoming(config,state,e,AshitaCore,require('toau_unlock_detection').journal_context(AshitaCore,settings),os.time())then journal_dirty=true end
        end
        if e.id==0x032 or e.id==0x034 or e.id==0x056 or e.id==0x00A or e.id==0x00B then
            if mission_step_detection.early_incoming(config,state,e,AshitaCore,e.id==0x056 and require('toau_unlock_detection').journal_context(AshitaCore,settings) or fame.context(AshitaCore,settings),os.time())then journal_dirty=true end
        end
        if e.id==0x056 or e.id==0x02A or e.id==0x00A or e.id==0x00B then
            if stash_sam_detection.incoming(config,state,e,AshitaCore,fame.context(AshitaCore,settings),os.time())then journal_dirty=true end
            if e.id~=0x02A then quest_inventory_checkpoints.incoming(config,state,e,AshitaCore,fame.context(AshitaCore,settings),os.time())end
        end
        if e.id==0x032 or e.id==0x034 or e.id==0x056 or e.id==0x01B or e.id==0x00A or e.id==0x00B then
            if support_job_detection.incoming(config,state,e,AshitaCore,support_job_detection.context(AshitaCore,settings),os.time())then journal_dirty=true end
        end
        if e.id==0x032 or e.id==0x034 or e.id==0x056 or e.id==0x00A or e.id==0x00B then
            if chocobo_wounds_detection.incoming(config,state,e,fame.context(AshitaCore,settings),os.time())then journal_dirty=true end
        end
        if e.id==0x032 or e.id==0x034 or e.id==0x056 or e.id==0x00A or e.id==0x00B then
            if nin_drk_detection.incoming(config,state,e,AshitaCore,fame.context(AshitaCore,settings),os.time())then journal_dirty=true end
        end
        if e.id==0x056 or e.id==0x00A or e.id==0x00B then
            if paladin_detection.incoming(config,state,e,AshitaCore,fame.context(AshitaCore,settings),os.time())then journal_dirty=true end
        end
        if e.id==0x056 or e.id==0x00A or e.id==0x00B then
            if bst_unlock_detection.incoming(config,state,e,AshitaCore,fame.context(AshitaCore,settings),os.time())then journal_dirty=true end
        end
        if e.id==0x032 or e.id==0x034 or e.id==0x056 or e.id==0x00A or e.id==0x00B then
            if require('toau_unlock_detection').incoming(config,state,e,AshitaCore,e.id==0x056 and require('toau_unlock_detection').journal_context(AshitaCore,settings) or fame.context(AshitaCore,settings),os.time())then journal_dirty=true end
            if require('toau_prior_scene_detection').incoming(config,state,e,AshitaCore,settings,os.time())then journal_dirty=true end
            if require('toau_quest_detection').incoming(config,state,e,AshitaCore,e.id==0x056 and require('toau_quest_detection').journal_context(AshitaCore,settings) or fame.context(AshitaCore,settings),os.time())then journal_dirty=true end
            if require('bounded_journal_detection').incoming(config,state,e,AshitaCore,e.id==0x056 and require('bounded_journal_detection').journal_context(AshitaCore,settings) or fame.context(AshitaCore,settings),os.time())then journal_dirty=true end
            if require('highest_mountains_detection').incoming(config,state,e,AshitaCore,e.id==0x056 and require('highest_mountains_detection').journal_context(AshitaCore,settings) or fame.context(AshitaCore,settings),os.time())then journal_dirty=true end
            if require('whence_wind_detection').incoming(config,state,e,AshitaCore,e.id==0x056 and require('whence_wind_detection').journal_context(AshitaCore,settings) or fame.context(AshitaCore,settings),os.time())then journal_dirty=true end
            if require('clouds_detection').incoming(config,state,e,AshitaCore,e.id==0x056 and require('clouds_detection').journal_context(AshitaCore,settings) or fame.context(AshitaCore,settings),os.time())then journal_dirty=true end
            if require('stars_detection').incoming(config,state,e,AshitaCore,e.id==0x056 and require('stars_detection').journal_context(AshitaCore,settings) or fame.context(AshitaCore,settings),os.time())then journal_dirty=true end
            if require('cloak_dagger_detection').incoming(config,state,e,AshitaCore,e.id==0x056 and require('cloak_dagger_detection').journal_context(AshitaCore,settings) or fame.context(AshitaCore,settings),os.time())then journal_dirty=true end
            if require('limit_break_detection').incoming(config,state,e,AshitaCore,e.id==0x056 and require('limit_break_detection').journal_context(AshitaCore,settings) or fame.context(AshitaCore,settings),os.time())then journal_dirty=true end
            if require('weapon_trial_detection').incoming(config,state,e,AshitaCore,e.id==0x056 and require('weapon_trial_detection').journal_context(AshitaCore,settings) or fame.context(AshitaCore,settings),os.time())then journal_dirty=true end
        end
        if e.id==0x032 or e.id==0x034 or e.id==0x056 or e.id==0x00A or e.id==0x00B then
            if require('road_aht_detection').incoming(config,state,e,AshitaCore,fame.context(AshitaCore,settings),os.time())then journal_dirty=true end
        end
        if e.id==0x032 or e.id==0x034 or e.id==0x056 or e.id==0x00A or e.id==0x00B then
            if require('tenshodo_detection').incoming(config,state,e,AshitaCore,fame.context(AshitaCore,settings),os.time())then journal_dirty=true end
        end
        if e.id==0x032 or e.id==0x034 or e.id==0x056 or e.id==0x00A or e.id==0x00B then
            if require('loose_sam_reminder_detection').incoming(config,state,e,AshitaCore,fame.context(AshitaCore,settings),os.time())then journal_dirty=true end
            if require('pledge_detection').incoming(config,state,e,AshitaCore,fame.context(AshitaCore,settings),os.time())then journal_dirty=true end
        end
        if journal_updated and require('progression_handoff_host').accepted(config,state,e,AshitaCore,settings,counts,require('demo_showcase').live~=nil)then journal_dirty=true end
        require('quest_progress_notifications').observe(config,state)
    end
    if e.id==0x032 or e.id==0x034 or e.id==0x05C or e.id==0x00A or e.id==0x00B then
        local changed,receipt=guild_points.incoming(config,e,fame.context(AshitaCore,settings),os.time())
        if changed then journal_dirty=true end
        if receipt and guild_points.ensure(config).alerts[1]then
            if receipt.kind=='trade'then msg(guild_points.data.crafts[receipt.guild+1]..' turn-in: +'..receipt.gp..' GP | /pq gp')
            elseif receipt.kind=='check'then local line=guild_points.summary(config,receipt.guild,counts,os.time());if line then msg(line)end end
        end
    end
    -- Ordinary entity and movement updates cannot change the quest log. The
    -- periodic scan still refreshes manual or timed changes without a packet.
    if journal_admitted and (journal_updated or e.id==0x00A or e.id==0x00B) then
        if quest_assist.refresh(config,state) then journal_dirty=true end
        if require('mission_assist').refresh(config,state) then journal_dirty=true end
    end
    if e.id==0x028 or e.id==0x032 or e.id==0x034 or e.id==0x00A or e.id==0x037 or e.id==0x00B then
        if travel_xp.incoming(config,e,travel_xp.context(AshitaCore,settings),os.time())then journal_dirty=true end
    end
    if e.id==0x01B or e.id==0x029 or e.id==0x062 then
        if mastery.incoming(config,e,fame.context(AshitaCore,settings,true),os.time())then journal_dirty=true end
    end
    if e.id==0x027 or e.id==0x02F or e.id==0x02A or e.id==0x032 or e.id==0x034 then
        local bag=counts
        if e.id==0x034 then
            local ok,fresh=pcall(function()return inventory.scan(AshitaCore:GetMemoryManager():GetInventory())end)
            bag=ok and fresh or nil
        end
        if gathering.incoming(config,e,fame.context(AshitaCore,settings),os.time(),bag)then journal_dirty=true end
    end
    if ({[0x00E]=true,[0x01E]=true,[0x029]=true,[0x0D2]=true,[0x0D3]=true})[e.id] then
        local context=nm_observer.context(AshitaCore,settings,e.id==0x00E);local now=os.time()
        if nm_observer.incoming(config,e,context,now)then journal_dirty=true end
        if e.id==0x00E and life.pirate_incoming(config,e,context,now)then journal_dirty=true end
        if (e.id==0x00E or e.id==0x029) and monster_journal.incoming(config,e,context,now)then journal_dirty=true end
    end
    -- Exact instanced story receipts: one lazy, owner/zone-checked context for
    -- both observers, and no per-frame roster polling.
    if e.id==0x02A or e.id==0x032 or e.id==0x034 then
        local Mission=require('mission_fight_history')
        local Quest=require('quest_fight_history')
        local mw,qw=Mission.wants(e),Quest.wants(e)
        if mw or qw then
            local cx=require('bcnm_ledger').context(AshitaCore,settings,'receipt')
            if cx and state.owner==cx.owner and state.bound_config==config then
                local now=os.time()
                if mw and Mission.zone_supported(cx.zone) and Mission.incoming(config,state,e,cx,now)then journal_dirty=true end
                if qw and Quest.zone_supported(cx.zone) and Quest.incoming(config,state,e,cx,now)then journal_dirty=true end
            end
        end
    elseif e.id==0x029 then
        local Field=require('story_field_fight_history')
        if Field.wants(e)then
            local cx=require('bcnm_ledger').context(AshitaCore,settings)
            if cx and state.owner==cx.owner and state.bound_config==config and Field.incoming(config,state,e,cx,os.time())then journal_dirty=true end
        end
    end
    if e.id==0x02A or e.id==0x032 or e.id==0x034 then
        local E=require('battle_atlas_enm_observer')
        if E.wants(e) then
            local ctx=require('bcnm_ledger').context(AshitaCore,settings,e.id==0x02A and 'receipt' or 'scene')
            if ctx and E.zone_supported(ctx.zone) and E.incoming(config,e,ctx,os.time()) then journal_dirty=true end
        end
    end
    if e.id==0x027 or e.id==0x02A or e.id==0x034 then
        local N=require('battle_atlas_nyzul')
        if N.wants(e) and N.incoming(config,e,require('bcnm_ledger').context(AshitaCore,settings,'receipt'),os.time())then journal_dirty=true end
    end
    if e.id==0x02A then
        local A=require('battle_atlas_assault')
        if A.wants(e) and A.incoming(config,state,e,require('bcnm_ledger').context(AshitaCore,settings,'receipt'),os.time())then journal_dirty=true end
    end
    if ((e.id==0x032 or e.id==0x034 or e.id==0x02A) and require('bcnm_ledger').wants(e))
        or ((e.id==0x029 or e.id==0x038 or e.id==0x0D2 or e.id==0x0D3) and require('bcnm_ledger').wants_live(config,e)) then
        local L=require('bcnm_ledger')
        local mode=e.id==0x02A and 'receipt' or (e.id==0x032 or e.id==0x034) and 'scene' or (e.id==0x038 or e.id==0x0D2) and 'target' or nil
        local cx=mode and fame.context(AshitaCore,settings)
        if not mode or cx and L.zone_supported(cx.zone) then
            local ctx=L.context(AshitaCore,settings,mode)
            if L.incoming(config,e,ctx,os.time())then journal_dirty=true end
        end
    end
    if e.id==0x020 or e.id==0x0FA or e.id==0x009 then
        garden_result(garden.incoming(config,e,fame.context(AshitaCore,settings),os.time()))
    end
    if e.id==0x017 then
        local context=nm_observer.context(AshitaCore,settings);local now=os.time()
        if chatter.incoming(config,e,context,now)then journal_dirty=true end
    elseif e.id==0x028 then
        if pets.incoming(config,e,pets.context(AshitaCore,settings),os.time())then journal_dirty=true end
    end
    if ({[0x01E]=true,[0x01F]=true,[0x020]=true,[0x03C]=true,[0x03D]=true,[0x03F]=true,[0x04C]=true,[0x04B]=true,[0x009]=true,[0x082]=true,[0x083]=true,[0x084]=true,[0x085]=true})[e.id]then
        if commerce.incoming(config,e,fame.context(AshitaCore,settings),os.time())then journal_dirty=true end
    end
    if e.id==0x028 or e.id==0x068 or e.id==0x00E or e.id==0x029 then
        if require('pet_deaths').incoming(config,e,pets.context(AshitaCore,settings),os.time())then journal_dirty=true end
    end
    if e.id==0x028 or e.id==0x029 then
        if party_parse.incoming(config,e,party_parse.context(AshitaCore,settings),os.time())then journal_dirty=true end
    end
    if e.id==0x086 then
        if require('guild_closed').incoming(config,e,fame.context(AshitaCore,settings),os.time(),AshitaCore)then journal_dirty=true end
    elseif e.id==0x032 or e.id==0x034 then require('guild_closed').invalid(os.time())end
    if e.id==0x032 or e.id==0x034 then
        if require('rental_denials').incoming(config,e,fame.context(AshitaCore,settings),os.time(),AshitaCore)then journal_dirty=true end
        local choco_changed=require('chocobo_interactions').incoming(config,e,fame.context(AshitaCore,settings),os.time())
        if choco_changed then journal_dirty=true end
        if require('chocobo_trace').active()then require('chocobo_trace').incoming_result(config,choco_changed,os.time())end
        if require('npc_interactions').incoming(config,e,fame.context(AshitaCore,settings),os.time())then journal_dirty=true end
    end
    if e.id==0x02E or e.id==0x04B or e.id==0x0FA then
        if life.incoming(config,e,fame.context(AshitaCore,settings),os.time())then journal_dirty=true end
    end
    if e.id==0x00B and not e.injected and not e.blocked and type(e.data)=='string' and #e.data>=5 and e.data:byte(5)~=2 then require('trail_markings').reset();life.pause(false)end
    conquest.ingest(e)
    if e.id==0x02A and require('signet_activity').incoming(config,e,AshitaCore,fame.context(AshitaCore,settings),os.time())then journal_dirty=true end
    if e.id==0x037 then mog_rank.ingest_gm(config,e,fame.context(AshitaCore,settings),os.time())end
    if e.id==0x017 then
        local now=os.time();local received,invite=quest_share.ingest(config,e,fame.context(AshitaCore,settings),now)
        if received then
            journal_dirty=true;share_notice=true
            require('invite_sound').notify(config,invite,now)
            require('invite_notifications').enqueue(config,invite)
        end
    end
    if e.id==0x032 or e.id==0x034 then
        if fame.ingest(config,e,fame.context(AshitaCore,settings),os.time()) then save() end
    end
    if travel_observer.ingest(config,e,travel.live,os.time()) then save() end
    if e.id==0x034 or e.id==0x032 then
        local live=travel.live
        if live.owner and live.owner==state.owner and state.bound_config==config and journal_cache.owner(settings)==live.owner then
            if e.id==0x034 then
                require('npc_op_glow_rules').read_return_event(e,live,os.time())
                require('npc_city_warp_glow_rules').read_event(e,live,os.time())
            end
            require('npc_whitegate_glow_rules').read_offer(e,live,os.time())
        end
    end
    if (e.id==0x032 or e.id==0x034) and travel_observer.runic(config,state,e,fame.context(AshitaCore,settings)) then journal_dirty=true end
    local observation=fish_counter.parse(e)
    if observation and progress_goals.observe_fish(config,observation,os.time()) then save() end
    if step_detection.ingest(config,e,os.time()) then save() end
    if wildcat_observer.incoming(config,state,e,os.time()) then save() end
    require('quest_pipeline_trace').finish(config)
    if (e.id==0x00A or e.id==0x00B) and not e.injected and not e.blocked then require('battle_atlas_assault').zone_changed(config);require('battle_atlas_nyzul').reset(config);if require('battle_atlas_enm_observer').zone_changed(config,os.time())then journal_dirty=true end;if require('mission_fight_history').zone_changed(config,os.time())then journal_dirty=true end;if require('quest_fight_history').zone_changed(config,os.time())then journal_dirty=true end;guild_reward_goals.reset();if life.timer_pending(config)then save()end;if rank_boost.pause(config,os.time())then journal_dirty=true end;counts=nil; last_scan=0; recipe_filter.reset(); conquest.reset(); recurring.reset_live(); travel.reset_live(); progression.reset_live();xp_rings.reset_live();require('town_prep').reset();mog_rank.reset_live();mastery.reset();require('craft_history').reset();gathering.reset();garden.reset();nm_observer.reset();require('bcnm_ledger').reset();monster_journal.reset();life.pause(true);pets.reset();require('pet_deaths').reset();chatter.reset();commerce.reset();party_parse.reset()end
end))
ashita.events.register('packet_out','phoenixquest_wildcat_finish',function(e)
    mog_sync.ingress('out',e,os.time())
    -- Capture host fields once before the outgoing prehooks. Rejected events
    -- retain their plain snapshot for existing prehooks and scoped invalidation.
    local normalized,packet_reason,rejected_snapshot=packet_event.read(e)
    if require('chocobo_trace').active()then require('chocobo_trace').ingress(config,journal_cache.owner(settings),normalized or rejected_snapshot,'out',normalized~=nil,os.time())end
    if not normalized then require('job_life_host').invalid(config);commerce.rejected('out');require('guild_closed').invalid(os.time())end
    if require('quest_pipeline_trace').enabled(config) then require('quest_pipeline_trace').ingress(config,normalized or rejected_snapshot,'out',normalized~=nil,journal_cache.owner(settings)) end
    e=normalized or rejected_snapshot
    if e and e.id==0x096 and require('craft_history').outgoing(config,e,fame.context(AshitaCore,settings),os.time())then save()end
    if e and ({[0x01A]=true,[0x04E]=true,[0x04D]=true,[0x083]=true,[0x084]=true,[0x085]=true,[0x0AA]=true,[0x0AC]=true})[e.id]then
        commerce.outgoing(config,e,fame.context(AshitaCore,settings),os.time(),AshitaCore:GetMemoryManager():GetInventory())
    end
    if e and e.id==0x01A then
        local raw=mastery.packet(e,0x01A,28)
        if raw and mastery.u(raw,10,2)==9 then
            local bag=counts;local ability=mastery.u(raw,12,4)
            if ability==78 or ability==85 then
                local ok,fresh=pcall(function()return inventory.scan(AshitaCore:GetMemoryManager():GetInventory())end)
                bag=ok and fresh or nil
            end
            pets.outgoing(config,e,pets.context(AshitaCore,settings),bag,os.time())
        end
    end
    e=normalized
    mog_sync.adapter('out',e,os.time(),packet_reason);if not e then require('cop_lost_city_detection').reset();require('dialogue_checkpoint_detection').invalid(rejected_snapshot,true);require('immortal_handover_detection').invalid(rejected_snapshot,true);require('quest_ingress_guard').invalid_stash_outgoing(rejected_snapshot);require('waoud_answer_coach').reset();return end
    mog_sync.observe('out',e,os.time())
    if e.id==0x0B5 and chatter.outgoing(config,e,fame.context(AshitaCore,settings),os.time())then journal_dirty=true end
    if (e.id==0x01A or e.id==0x0E7) and require('job_life_host').outgoing(config,e,AshitaCore,settings,os.time())then journal_dirty=true end
    if e.id==0x05B then require('dialogue_checkpoint_detection').outgoing(config,state,e,fame.context(AshitaCore,settings),os.time())end
    if e.id==0x05B then mission_step_detection.lost_city_outgoing(config,state,e,fame.context(AshitaCore,settings),os.time()) end
    if e.id==0x05B then require('immortal_handover_detection').outgoing(config,state,e,AshitaCore,require('toau_unlock_detection').journal_context(AshitaCore,settings),os.time())end
    if e.id==0x01A and require('bcnm_ledger').is_live(config) then
        local L=require('bcnm_ledger');L.touch(config,e,L.context(AshitaCore,settings,'target'),os.time())
    end
    if e.id==0x05B and require('bcnm_ledger').shami then
        require('bcnm_ledger').outgoing(config,e,fame.context(AshitaCore,settings),os.time())
    end
    if e.id==0x05B then require('waoud_answer_coach').outgoing(config,state,e,AshitaCore,os.time())end
    if e.id==0x01A or e.id==0x036 then stash_sam_detection.outgoing(config,state,e,AshitaCore,fame.context(AshitaCore,settings),os.time())end
    if e.id==0x036 then
        local inv
        if require('nm_pops').needs_inventory(e)then
            local ok,value=pcall(function()return AshitaCore:GetMemoryManager():GetInventory()end)
            if ok then inv=value end
        end
        nm_observer.outgoing(config,e,fame.context(AshitaCore,settings),inv,os.time())
    end
    if e.id==0x05B and guild_points.outgoing(config,e,fame.context(AshitaCore,settings),os.time())then journal_dirty=true end
    if e.id==0x0FC or e.id==0x0FD or e.id==0x0FE then
        local ok,fresh=pcall(function()return inventory.scan(AshitaCore:GetMemoryManager():GetInventory())end)
        local context=fame.context(AshitaCore,settings)
        garden_result(garden.refresh(config,context,ok and fresh or nil,os.time()))
        garden.outgoing(config,e,context,os.time(),ok and fresh or nil)
    end
    if e.id==0x01A or e.id==0x04D or e.id==0x0FA or e.id==0x0FB or e.id==0x029 then
        local inv;if e.id==0x029 then local ok,v=pcall(function()return AshitaCore:GetMemoryManager():GetInventory()end);if ok then inv=v end end
        if life.outgoing(config,e,fame.context(AshitaCore,settings),os.time(),inv)then journal_dirty=true end
    end
    if ({[0x01A]=true,[0x036]=true,[0x04E]=true,[0x04D]=true,[0x083]=true,[0x084]=true,[0x085]=true,[0x0AA]=true,[0x0AC]=true})[e.id]then
        require('guild_closed').outgoing(config,e,fame.context(AshitaCore,settings),os.time(),AshitaCore)
    end
    -- Initialize life owner/reset state before arming specialized interaction receipts.
    -- A trade interrupts a pending rental talk; its failure scene must not earn denial XP.
    if e.id==0x01A or e.id==0x036 then require('rental_denials').outgoing(config,e,fame.context(AshitaCore,settings),os.time(),AshitaCore)end
    if e.id==0x01A then local choco_ctx=fame.context(AshitaCore,settings);local choco_tracker=require('chocobo_interactions');choco_tracker.outgoing(config,e,choco_ctx,os.time(),AshitaCore);if require('chocobo_trace').active()then require('chocobo_trace').outgoing_result(config,choco_ctx,AshitaCore,choco_tracker,os.time())end;require('npc_interactions').outgoing(config,e,fame.context(AshitaCore,settings),os.time(),AshitaCore);if require('trail_markings').outgoing(config,e,fame.context(AshitaCore,settings),os.time(),AshitaCore)then journal_dirty=true end end
    travel_xp.outgoing(config,e,os.time())
    wildcat_observer.outgoing(config,e,os.time()) -- Passive observation only.
    require('quest_pipeline_trace').finish(config)
end)
local function live_garden_owner()
    local context=fame.context(AshitaCore,settings)
    local owner=context and context.owner==state.owner and settings.name or nil
    return require('garden_chat_observer').bind(owner)
end
ashita.events.register('text_in','phoenixquest_garden_chat',function(e)
    if require('quest_pipeline_trace').enabled(config) then require('quest_pipeline_trace').text(config,journal_cache.owner(settings)) end
    -- Observe only relevant system text; no chat storage, game actions, or XP credit.
    local owner=live_garden_owner()
    local ok,msg=pcall(function()
        if e.injected or e.blocked then return nil end
        return e.message
    end)
    if ok and type(msg)=='string' and type(owner)=='string' then
        require('garden_chat_observer').observe(owner,msg,os.time())
    end
end)
ashita.events.register('text_in','phoenixquest_wildcat_badge',function(e)
    if not wildcat_badge.player(e) then return end
    local context=wildcat_badge.context(AshitaCore)
    -- The library owner guards against a previous character's settings during
    -- a login transition. Do not log/print inside a text callback.
    if not context or context.player~=settings.name then return end
    if wildcat_badge.incoming(config,state,e,context,os.time()) then journal_dirty=true end
end)
ashita.events.register('unload','phoenixquest_save',function()require('mission_fight_history').zone_changed(config,os.time());require('quest_fight_history').zone_changed(config,os.time());require('toau_prior_scene_detection').reset();stash_sam_detection.reset();quest_inventory_checkpoints.reset();require('npc_model_glow').clear(AshitaCore);require('job_life_host').reset(config);mog_rank.reset_live();require('craft_item_icons').reset();require('ffxi_window_skin').reset();npc_quest_markers:stop('Unloaded');npc_marker_projection:stop('Unloaded');require('progression_handoff_host').reset(config);require('immortal_handover_detection').reset();travel_xp.reset_receiver();currency_ledger_host.reset();guild_reward_goals.reset();zone_history.reset('unload');require('trail_markings').reset();require('invite_sound').stop();demo.stop();life.pause(false);rank_boost.pause(config,os.time());save()end)
local help={
    '/pq status | savestatus | regions | logs | ports | hud | show | hide',
    '/pq frametrace start | stop | report (temporary CPU timing diagnostics)',
    '/pq perf quiet | normal | status (session-only display isolation; tracking stays on)',
    '/pq missions (open mission stories in the same window)',
    '/pq atlas [missions|quests|cop|bcnm|ksnm|enm|assault|nyzul] (unified progression atlas)',
    '/pq questtree (visual prerequisite quest progression)',
    '/pq missiontree [sandy|bastok|windy|zilart|cop|toau] (visual mission progress)',
    '/pq items [name or ID] | craft (item catalog / crafting)',
    '/pq gp (guild-point NPC readings and daily turn-in quantities)',
    '/pq gear [JOB] (leveling gear and AF roadmap)',
    '/pq progress [JOB] | spells [JOB] | songs | pup (job progression)',
    '/pq blu (open BLU Learning; /pq blue still works)',
    '/pq tree [job] (open the Job Tree)',
    '/pq travel (nearby unlocks, services and Expeditionary Force)',
    '/pq travelstatus (party-departure fallback diagnostic)',
    '/pq toaustatus (read-only BLU/COR progress diagnostic)',
    '/pq chocotrace start | stop | report [page] | clear (optional 60-second Chocobo diagnostic)',
    '/pq questtrace on [port:id] | off | clear | status [1-20] (optional session trace)',
    '/pq fame (last NPC-reported fame levels and checker locations)',
    '/pq activities (activity titles/themes) | life | linkshell (interaction history)',
    '/pq chat | pets (chat ranks and pet journal)',
    '/pq money | trader | parse (gil ledger, commerce titles and observed party damage)',
    '/pq nms | monsters | trophies [blue] (journals and collections)',
    '/pq stats (character progression counts) | rank | taxi | mastery',
    '/pq garden (pots, seeds, growth timing and gardening XP receipts)',
    '/pq mogsync start | stop | report [page] | clear (status alone does not start recording)',
    '/pq shares (review quest, mission and recipe invitations)',
    '/pq volume [0-100|stop] (local notification volume)',
    '/pq share <Name> <region> <quest-id> (send a private tell)',
    '/pq share <Name> recipe <recipe-id> | mission <campaign:id>',
    '/pq route [destination] (plan travel from your current zone)',
    '/pq markertest start|stop|status (explicit NPC projection diagnostic; not quest markers)',
    '/pq glowtest (local NPC priority and color preview; no live rendering)',
    '/pq glowstatus (current mission NPC and native renderer diagnostic)',
    '/pq dialoguestatus (recent NPC scene receipt diagnosis)',
    '/pq markers show|hide|status; /pq markers pulse on|off (target-only !; default on)',
    '/pq markers style classic|glow|sparkle | size 14-32 | brightness 40-100 | speed 0.5-2 | reset',
    '/pq mogjournal [show|hide|lock|unlock|next|prev|size 1-12] (objective overlay; aliases: mj, tracker)',
    'Regions: sandy, bastok, windy, jeuno, other, outlands, toau, wotg',
    '/pq list <region> [active|completed]',
    '/pq check <region> <quest-id>',
    '/pq track <region> <quest-id> [quest name]',
    '/pq untrack <region> <quest-id> | goals',
    '/pq need <region> <quest-id> <item-id> <quantity> (0 removes)',
    '/pq lookup <quest name> | item <item-id> | save',
    '/pq next <region> <quest-id> (saved personal next step)',
    '/pq wildcat (conversation detection status)',
    '/pq chaosbringer [set <0-100>] (local Blade of Darkness kill tally)',
    '/pq suggestions (open item recommendations on demand)',
}
ashita.events.register('command','phoenixquest_commands',function(e)
    local args={}; for w in (e.command or ''):gmatch('%S+') do args[#args+1]=w end
    if args[1]~='/pq' and args[1]~='/phoenixquest' then return end
    e.blocked=true; table.remove(args,1)
    local blu_shortcut=args[1]=='blu'
    local op=blu_shortcut and 'blue' or args[1] or 'status'
    local regional={list=true,check=true,track=true,untrack=true,need=true,next=true}
    -- Also accept unquoted full two-word region names, e.g. San d'Oria.
    if regional[op] and args[2] and args[3] then
        local combined=args[2]..' '..args[3]
        if detector.aliases[combined:lower():gsub("[%s'%-]",'')] then
            args[2]=combined; table.remove(args,3)
        end
    end
    local p,id=detector.region(args[2]),tonumber(args[3])
    if op=='item' then p=tonumber(args[2]) end
    if op=='suggestions' then
        if require('perf_quiet').quiet then msg('Display isolation is active. Use /pq perf normal first.')
        else require('recommendation_notifications').open(config)end
    elseif op=='chaosbringer' then
        local line,changed=require('chaosbringer_progress').command(config,state,AshitaCore,settings,args[2],args[3]);msg(line)
        if changed then save()end
    elseif op=='questtree' or op=='qt' then
        require('progression_atlas_hub').open(config,'quests')
    elseif op=='atlas' or op=='battleatlas' then
        if not require('progression_atlas_hub').command(config,args[2])then msg('Usage: /pq atlas [missions|quests|cop|bcnm|ksnm|enm|assault|nyzul]') end
    elseif op=='bcnm' then
        local lines,changed=require('bcnm_ledger').command(config,args,require('bcnm_ledger').context(AshitaCore,settings),os.time())
        for _,line in ipairs(lines)do msg(line)end
        if changed then save()end
    elseif op=='dialoguestatus' then
        for _,line in ipairs(require('dialogue_checkpoint_detection').diagnostic(fame.context(AshitaCore,settings)))do msg(line)end
    elseif op=='glowstatus' then
        for _,line in ipairs(require('npc_model_glow').diagnostic(AshitaCore,settings,config,state,os.time()))do msg(line)end
    elseif op=='glowtest' then
        ui.open_glow_test(config)
    elseif op=='markertest' then
        local action=args[2]
        if action=='start' then local _,message=npc_marker_projection:start(AshitaCore,settings);msg(message)
        elseif action=='stop' then npc_marker_projection:stop();msg(npc_marker_projection:status())
        else msg(npc_marker_projection:status());msg('Usage: /pq markertest start|stop|status. Target one nearby town NPC. Test only; no quest states; may show through walls.') end
    elseif op=='markers' then
        local Style=require('npc_marker_style')
        if args[2]=='hide' then require('npc_marker_projection').ensure(config).enabled=false;npc_quest_markers:stop();npc_marker_projection:stop();save()
        elseif args[2]=='show' then require('npc_marker_projection').ensure(config).enabled=true;npc_quest_markers:retry();save()
        elseif args[2]=='pulse' then
            if args[3]=='on' or args[3]=='off' then if Style.set(config,'pulse',args[3]=='on')then save()end
            else msg('Usage: /pq markers pulse on|off. Off keeps a balanced static style; gold/blue meaning stays fixed.') end
        elseif args[2]=='style' then
            local style=type(args[3])=='string' and args[3]:lower()
            if style=='classic' or style=='glow' or style=='sparkle' then if Style.set(config,'style',style)then save()end
            else msg('Usage: /pq markers style classic|glow|sparkle.')end
        elseif args[2]=='size' or args[2]=='brightness' or args[2]=='speed' then
            local value=tonumber(args[3])
            if value and value==value and value~=math.huge and value~=-math.huge then if Style.set(config,args[2],value)then save()end
            else msg('Usage: /pq markers size 14-32 | brightness 40-100 | speed 0.5-2.')end
        elseif args[2]=='reset' then if Style.reset(config)then save()end
        end
        msg('Target-only Jeuno markers: '..(require('npc_quest_markers').enabled(config) and 'on' or 'off')..'. Twelve quests only: gold ! possible quest; blue ! current NPC guide interaction. Eligibility/server substage unverified. No wall occlusion.');msg(npc_quest_markers:status())
        local style,size,brightness,speed,animated=Style.read(config)
        msg(string.format('Marker appearance: %s | size %d | effect brightness %d%% | speed %.1fx | animation %s. Settings > NPC marker appearance.',style,size,brightness,speed,animated and 'on' or 'off'))
    elseif op=='status' then msg('v'..addon.version..' '..summary()); msg(require('build_info').format()); msg('/pq help for commands')
    elseif op=='chocotrace' then
        for _,line in ipairs(require('chocobo_trace').command(config,journal_cache.owner(settings),args[2],args[3],os.time()))do msg(line)end
    elseif op=='questtrace' then
        for _,line in ipairs(require('quest_pipeline_trace').command(config,journal_cache.owner(settings),args[2],args[3]))do msg(line)end
    elseif op=='toaustatus' or op=='corstatus' then
        for _,line in ipairs(require('toau_progress_status').lines(config,state,AshitaCore,settings,os.time()))do msg(line)end
    elseif op=='travelstatus' then msg(travel_xp.receiver_status())
    elseif op=='savestatus' then
        msg(settings._phoenix_serializer and 'Settings serializer: Buffered (addon-local).' or 'Settings serializer: Standard (buffered optimization inactive).')
    elseif op=='volume' then
        local Audio=require('invite_sound')
        if args[2]=='stop' then local _,message=Audio.stop();msg(message)
        elseif args[2] then local ok,message=Audio.set_volume(config,tonumber(args[2]));if ok then save()end;msg(message)
        else msg('Notification volume: '..Audio.ensure(config).volume[1]..'%. Use /pq volume 0-100; /pq shares > Invitation sounds for controls.')end
    elseif op=='demo' then
        local action=args[2] or 'panel'
        if action=='stop' then demo.stop();demo.panel=false
        elseif action=='pause' then demo.pause()
        elseif action=='public' or action=='gm' then
            demo.private_panel=false;demo.panel_mode=action
            local ok,reason=demo.start(config,action,tonumber(args[3]));if not ok then msg(reason)end
        elseif ({features=true,tasks=true,travel=true,gear=true,progress=true})[action]then
            local ok,reason=demo.start_features(config,action);if not ok then msg(reason)end
        elseif action=='panel' then demo.panel=true;demo.private_panel=false
        else msg('/pq demo public [seconds] | gm [seconds] | features | tasks | travel | gear | progress | panel | pause | stop')end
    elseif op=='forge' then
        if args[2]=='demo' and mog_rank.author(config)then
            demo.private_panel=true;demo.panel=true
            if args[3]=='play'then demo.start(config,'private',tonumber(args[4]))end
            return
        end
        if args[2]=='unlock' then
            msg(mog_rank.unlock(config,args[3]) and 'Ascendant Forge unlocked. Open /pq rank.' or 'Command unavailable.')
        elseif args[2]=='lock' and mog_rank.author(config) then mog_rank.lock(config);msg('Ascendant Forge sealed.')
        elseif mog_rank.author(config) and args[2]=='level' then msg(mog_rank.set_level(config,tonumber(args[3])) and 'Ascendant display rank set.' or 'Use a level from 1 to 75.')
        elseif mog_rank.author(config) and args[2]=='theme' then msg(mog_rank.set_theme(config,tonumber(args[3])) and 'Ascendant color set.' or 'Use a color from 0 to 11.')
        elseif args[2]=='lock' or args[2]=='level' or args[2]=='theme' or args[2]=='demo' then msg('Unlock again for this session.')
        else msg('Unavailable in this session.')end
        save()
    elseif op=='life' or op=='linkshell' then
        config.visible[1]=true;ui.task_menu=false
        if op=='linkshell'then require('rank_unlocks_ui').open({config=config},0,'linkshell')
        else ui.tab='Tasks';ui.task_view='Mog life' end
        config.ui.navigation=require('navigation').capture(ui);save()
    elseif op=='activities' then
        config.visible[1]=true;ui.task_menu=false;require('rank_unlocks_ui').open({config=config},0)
        config.ui.navigation=require('navigation').capture(ui);save()
    elseif op=='money' or op=='trader' or op=='parse' then
        config.visible[1]=true;ui.tab='Tasks';ui.task_view=op=='parse' and 'Party parse' or 'Money & trade';ui.task_menu=false
        config.ui.navigation=require('navigation').capture(ui);save()
    elseif op=='chat' or op=='pets' then
        config.visible[1]=true;ui.tab='Tasks';ui.task_view=op=='chat' and 'Chat ranks' or 'Pets & chocobos';ui.task_menu=false
    elseif op=='nms' or op=='monsters' or op=='trophies' then
        config.visible[1]=true;ui.tab='Tasks';ui.task_view=op=='nms' and 'NM journal' or op=='monsters' and 'Monster journal' or 'Treasures & relics';ui.task_menu=false
        if op=='trophies'then require('trophies').ensure(config).wing={args[2]=='blue' and 1 or 0};config.ui.navigation=require('navigation').capture(ui);save()end
    elseif op=='perf' then
        local perf=require('perf_quiet')
        if args[2]=='quiet'then
            perf.quiet=true
            require('recommendation_notifications').cancel_login();require('recommendation_notifications').hide(config)
            npc_quest_markers:stop('Performance quiet mode')
            npc_marker_projection:stop('Performance quiet mode')
            require('npc_model_glow').clear(AshitaCore)
            tracker_ui.reset()
            msg('Performance quiet: game overlays and popups hidden. Quest detection, tracking, and saves remain on. /pq perf normal restores display.')
        elseif args[2]=='normal'then
            perf.quiet=false
            tracker_ui.reset()
            msg('Performance normal: display restored.')
        elseif args[2]==nil or args[2]=='status'then
            msg(perf.quiet and 'Performance quiet: display hidden, tracking on.' or 'Performance normal: display and tracking on.')
        else msg('Usage: /pq perf quiet | normal | status')end
    elseif op=='frametrace' then
        local trace=require('frame_trace');local action=args[2]
        if action=='start'then trace.start();msg('Frame timing recording for up to 120 seconds. Reproduce one hitch, then /pq frametrace stop and /pq frametrace report. Use report 2 for more rows.')
        elseif action=='stop'then trace.stop();msg('Frame timing stopped.')
        else msg('Settings serializer: '..tostring(settings._phoenix_serializer or 'external/unmarked'));for _,line in ipairs(trace.report(tonumber(args[3])))do msg(line)end end
    elseif op=='zonetrace' then
        local trace=require('zone_visit_trace');local action=args[2]
        if action=='start'then trace.start(os.time());msg('Zone diagnostics recording for up to 180 seconds / 60 observations. Zone once, then /pq zonetrace report.')
        elseif action=='stop'then trace.stop();msg('Zone diagnostics stopped.')
        else for _,line in ipairs(trace.lines())do msg(line)end end
    elseif op=='mogsync' then
        local action=args[2]
        if action=='start' then mog_sync.start(os.time());msg('Mog Sync recording for up to 180 seconds / 160 records. Perform one action, then /pq mogsync stop.')
        elseif action=='clear' then mog_sync.reset();msg('Mog Sync trace cleared.')
        elseif action=='stop' then mog_sync.stop(os.time());msg(mog_sync.summary(os.time()))
        elseif action=='report' then for _,line in ipairs(mog_sync.page(os.time(),args[3]))do msg(line)end
        else msg(mog_sync.summary(os.time()))end
    elseif op=='garden' or op=='gardening' then
        config.visible[1]=true;ui.tab='Tasks';ui.task_view='Gardening';ui.task_menu=false
        config.ui.navigation=require('navigation').capture(ui);save()
    elseif op=='mastery' then
        config.visible[1]=true;ui.tab='Tasks';ui.task_view='Skills & gathering';ui.task_menu=false
        config.ui.navigation=require('navigation').capture(ui);save()
    elseif op=='taxi' then
        config.visible[1]=true;ui.tab='Tasks';ui.task_view='TeleTaxi';ui.task_menu=false
        config.ui.navigation=require('navigation').capture(ui);save()
    elseif op=='rank' then
        config.visible[1]=true;ui.tab='Tasks';ui.task_view='PhoenixQuest rank';ui.task_menu=false
        config.ui.navigation=require('navigation').capture(ui);save()
    elseif op=='shares' or op=='notifications' then
        config.visible[1]=true;ui.tab='Notifications';ui.task_menu=false;require('quest_share_ui').inbox()
        config.ui.navigation=require('navigation').capture(ui);save()
    elseif op=='share' then
        if args[3]=='recipe' or args[3]=='mission' then
            local target=args[3]=='recipe' and ('craft:'..tostring(args[4] or '')) or args[4]
            local ref=quest_share.targets.get(target)
            if #args~=4 or not ref or ref.kind~=args[3] then msg('Usage: /pq share <Name> recipe <recipe-id> | mission <campaign:id>');return end
            local _,message=quest_share.send(AshitaCore,config,fame.context(AshitaCore,settings),args[2],target,os.time(),quest_share.anchor(config,state,target))
            msg(message);return
        end
        local region=table.concat(args,' ',3,#args-1);local port=detector.region(region);local id=tonumber(args[#args])
        if #args<4 or not detector.valid(port,id) then msg('Usage: /pq share <Name> <region> <quest-id>');return end
        local _,message=quest_share.send(AshitaCore,config,fame.context(AshitaCore,settings),args[2],key(port,id),os.time(),quest_share.anchor(config,state,key(port,id)))
        msg(message)
    elseif op=='fame' then
        config.visible[1]=true;ui.tab='Tasks';ui.task_view='Fame';ui.task_menu=false
        config.ui.navigation=require('navigation').capture(ui);save()
    elseif op=='wildcat' or op=='conversations' then
        msg('v'..addon.version)
        for _,line in ipairs(wildcat_observer.diagnostics(config)) do msg(line) end
    elseif op=='travel' or op=='route' then
        travel.ensure(config).panel[1]=op=='route' and 5 or 0
        if op=='route' and args[2] then
            local planner=require('travel_planner');local destination=planner.resolve(table.concat(args,' ',2))
            if destination then planner.ensure(config).destination=destination else msg('Destination not recognized; choose a mapped destination in Travel.') end
        end
        config.visible[1]=true;ui.tab='Tasks';ui.task_view='Travel';ui.task_menu=false
        config.ui.navigation.tab='Tasks';config.ui.navigation.task_view='Travel';save()
    elseif op=='gp' then
        config.visible[1]=true;ui.tab='Crafting';ui.craft_panel={1};ui.use_focus=false
        config.ui.navigation.tab='Crafting';config.ui.navigation.craft_panel=1;save()
    elseif op=='items' or op=='craft' or op=='crafting' then
        config.visible[1]=true
        if op=='items' then
            ui.tab='Items';ui.item_mode='catalog';local view=require('item_catalog_ui')
            view.reset();view.config=config;view.search={table.concat(args,' ',2)}
            local id=tonumber(args[2]);if id then view.open(id) end
        else ui.tab='Crafting';ui.craft_panel={0};ui.use_focus=false;config.ui.navigation.craft_panel=0 end
        config.ui.navigation.tab=ui.tab;save()
    elseif op=='stats' then
        config.visible[1]=true;ui.tab='Stats'
        if config.ui.navigation.tab~='Stats' then
            config.ui.navigation.tab='Stats'
            if not navigation_save.mark(config,journal_cache.owner(settings),navigation_clock()) then save() end
        end
    elseif op=='tree' or op=='jobtree' then
        local job=args[2] and args[2]:upper()
        if not require('progression_ui').open_tree(config,job) then msg('Usage: /pq tree [job abbreviation] (example: /pq tree BRD)');return end
    elseif op=='progress' or op=='spells' or op=='songs' or op=='blue' or op=='pup' then
        local p=progression.ensure(config)
        p.kind[1]=({progress=0,spells=3,songs=2,blue=4,pup=5})[op]
        local job=blu_shortcut and 'BLU' or args[2] and args[2]:upper() or ({songs='BRD',blue='BLU',pup='PUP'})[op]
        if job then
            local found=false
            for i,j in ipairs(progression.data.jobs) do if job==j then p.job[1]=i;found=true;break end end
            if not found then msg('Unknown current-era job. Example: /pq spells WHM');return end
        else p.job[1]=0 end
        require('progression_ui').focus_goals(config,blu_shortcut)
        config.visible[1]=true;ui.tab='Tasks';ui.task_view='Progress';ui.task_menu=false
        config.ui.navigation.tab='Tasks';config.ui.navigation.task_view='Progress';save()
    elseif op=='gear' then
        local gear=require('gear');local g=gear.ensure(config)
        if args[2] then
            local job=args[2]:upper();local found=false
            for i,j in ipairs(gear.data.jobs) do if job==j then g.job[1]=i-1;g.future[1]=i>18;found=true;break end end
            if not found then msg('Unknown job. Example: /pq gear SAM');return end
        end
        config.visible[1]=true;ui.tab='Tasks';ui.task_view='Gear';ui.task_menu=false
        config.ui.navigation.tab='Tasks';config.ui.navigation.task_view='Gear';save()
    elseif op=='missiontree' or op=='mt' then
        local group=args[2] and args[2]:lower()
        local aliases={sandy='sandoria',windy='windurst',zm='zilart',pm='cop',au='toau'}
        if not require('progression_atlas_hub').open(config,'missions',aliases[group] or group) then msg('Usage: /pq missiontree [sandy|bastok|windy|zilart|cop|toau]') end
    elseif op=='missions' then
        config.visible[1]=true;ui.tab='Missions';config.ui.navigation.tab='Missions';save()
    elseif op=='logs' or op=='regions' then
        msg('v'..addon.version..' '..summary())
        for _,port in ipairs(sorted(detector.logs)) do
            local l=detector.logs[port]
            msg(string.format('%s: active %s | completed %s',l.name,state.active[port] and 'received' or 'waiting',state.completed[port] and (#detector.ids(state,'completed',port)..(state.saved[port] and ' saved' or ' received')) or 'waiting'))
        end
        if op=='logs' then
            for _,story in ipairs(missions.data.campaigns) do
                local current,raw=missions.current(state,story.key)
                local completion=story.key=='cop' and (state.missions.completion_progress and 'progress received' or 'waiting')
                    or (state.missions.completed[story.key] and (#missions.rows(config,state,story.key,'completed','')..' received') or 'waiting')
                if state.missions.saved[story.key] then completion=completion..' (saved history)' end
                msg(story.name..' missions: '..(current and current.name or raw==65535 and 'none current' or raw and ('unmapped #'..raw) or 'current waiting / other nation')..' | completion '..completion)
            end
        end
    elseif op=='ports' then
        msg('v'..addon.version..' '..summary())
        if next(state.seen)==nil then msg('No live journal sections received since loading / character switch. Zone once with the addon loaded, then run /pq logs.') end
        if state.last_size then msg('Last journal packet: size '..tostring(state.last_size)..' | data length '..tostring(state.last_length)) end
        for _,port in ipairs(sorted(state.seen)) do msg(string.format('%s: %d update(s)',detector.section_name(port),state.seen[port])) end
    elseif op=='list' then
        local kind=args[3] or 'active'
        if kind~='active' and kind~='completed' then msg('List kind must be active or completed.'); return end
        inspect(p,nil,kind)
    elseif op=='check' then
        if not id then msg('Usage: /pq check <region> <quest-id>'); return end
        inspect(p,id)
    elseif op=='next' then
        if not detector.valid(p,id) then msg('Usage: /pq next <region> <quest-id>');return end
        local progress=quest_assist.view(config,state,key(p,id))
        msg(quest_name(p,id)..' | '..progress.label)
        if progress.completed then msg('No next step while marked completed. Manual progress does not alter your journal.')
        elseif progress.next_step then
            local step=progress.next_step
            msg(string.format('Step %d/%d: %s',progress.next_index,progress.total,step.title))
            if p==88 and id==28 and step.id=='kills' and not progress.helping then msg(require('chaosbringer_progress').line(config,state))end
            msg(step.text);msg((progress.helping and 'Check helper step after: ' or 'Mark done yourself after: ')..step.complete_when)
            for _,warning in ipairs(step.warnings or {}) do msg(quest_steps.warning_text(warning)) end
        elseif progress.helping then msg('Open the helper controls and choose Finish helping when your friend is done.')
        elseif progress.guide then msg('All steps checked. Confirm the reward, then mark complete in Quests; journal confirmation is separate.')
        else msg('No ordered step guide mapped yet. Pin the quest and open Quests for reference details.') end
    elseif op=='track' or op=='untrack' or op=='need' then
        if not detector.valid(p,id) then msg('Use a region name and valid quest ID; /pq regions'); return end
        local k=key(p,id)
        if op=='track' then
            local g=config.goals[k] or quest_items.goal(k) or {port=p,id=id,requirements={}}
            local label=table.concat(args,' ',4)
            g.label=label~='' and label or g.label or quest_name(p,id)
            config.goals[k]=g; save(); msg('Tracking '..title(g))
        elseif op=='untrack' then config.goals[k]=nil; save(); msg('Goal removed.')
        else
            local item,qty=tonumber(args[4]),tonumber(args[5])
            if not item or item%1~=0 or item<1 or item>65535 or not qty or qty%1~=0 or qty<0 or qty>99999 then
                msg('Usage: /pq need <region> <quest-id> <item-id> <quantity>; quantity 0 removes.'); return
            end
            local g=config.goals[k]
            if not g then msg('Track the quest first.'); return end
            g.requirements=g.requirements or {}
            g.requirements[tostring(item)]=qty>0 and qty or nil
            save(); msg('Requirement updated: '..item_name(item))
        end
    elseif op=='lookup' then
        local query=table.concat(args,' ',2):lower()
        if query=='' then msg('Usage: /pq lookup <quest name>'); return end
        local n=0
        for _,k in ipairs(sorted(catalog)) do
            if catalog[k]:lower():find(query,1,true) then
                n=n+1
                if n<=50 then
                    local rp,qi=k:match('^(%d+):(%d+)$'); rp=tonumber(rp); qi=tonumber(qi)
                    msg(catalog[k]..' | '..detector.logs[rp].name..' #'..qi..' | '..detector.status(state,rp,qi))
                end
            end
        end
        if n==0 then msg('No catalog matches.') elseif n>50 then msg(n..' matches; showing 50. Narrow your search.') end
    elseif op=='goals' then
        local query=table.concat(args,' ',2):lower(); local n=0
        for _,k in ipairs(sorted(config.goals)) do
            local g=config.goals[k]
            if op=='goals' or title(g):lower():find(query,1,true) then
                msg(title(g)..': '..detector.status(state,g.port,g.id)); n=n+1
            end
        end
        if n==0 then msg('No matching saved goals. Use /pq track to name and pin a quest.'); end
    elseif op=='item' then
        if not p or p%1~=0 or p<1 or p>65535 then msg('Usage: /pq item <item-id>'); return end
        scan(); msg(item_name(p)..': '..(counts and tostring(counts[p] or 0) or 'unknown')..' across bags '..inventory.location(counts,p))
    elseif op=='tracker' or op=='mogjournal' or op=='mj' then
        local h=tracker.ensure(config);local action=args[2]
        if action=='next' or action=='prev' then tracker_ui.page(action=='next' and 1 or -1,config);return
        elseif action=='size' then
            local n=tonumber(args[3]);local pages=require('tracker_pages')
            if not n or n~=pages.limit(n) then msg('Usage: /pq mogjournal size <1-12>');return end
            if h.page_rows[1]~=n then h.page_rows[1]=n;save() end
            msg(('MogJournal: %d card%s per page.'):format(n,n==1 and '' or 's'));return
        elseif action=='show' then h.enabled[1]=true
        elseif action=='hide' then h.enabled[1]=false
        elseif action=='unlock' then h.enabled[1]=true;h.locked[1]=false;h.clickthrough[1]=false
        elseif action=='lock' then h.locked[1]=true
        else h.enabled[1]=not h.enabled[1] end
        save()
    elseif op=='hud' or op=='show' or op=='hide' then
        if op=='hud' then config.visible[1]=not config.visible[1] else config.visible[1]=op=='show' end
        save()
    elseif op=='save' then save()
    else for _,line in ipairs(help) do msg(line) end end
end)
ashita.events.register('d3d_present','phoenixquest_hud',require('frame_trace').wrap('d3d_present',function()
    -- Availability fence only: do not enter scan with a missing native bridge.
    local bridge_ok,bridge_memory=pcall(function()return AshitaCore:GetMemoryManager()end)
    if not bridge_ok or not bridge_memory then if require('job_life_host').unavailable(config,os.time())then journal_dirty=true end;mog_rank.reset_live();npc_quest_markers:fence(state);npc_marker_projection:stop('Character API unavailable');return end
    -- Preserve timers, detector refresh, and settings writes in quiet mode.
    local quiet=require('perf_quiet').quiet
    if not quiet then
        -- Hide old output before other UI work can fail; resolve fresh progress last.
        npc_quest_markers:begin_frame()
        require('craft_item_icons').check_device();require('craft_item_icons').begin_frame()
        npc_marker_projection:tick(AshitaCore,settings)
    end
    if share_notice then share_notice=false;msg('Shared invitation received. Open /pq notifications to review it.')end
    if os.time()<last_scan or os.time()-last_scan>=1 then
        scan()
        if require('frame_trace').call('rank_refresh',mog_rank.refresh,config,state,os.time(),counts)then journal_dirty=true end
        if quest_assist.refresh(config,state) then journal_dirty=true end
    if require('mission_assist').refresh(config,state) then journal_dirty=true end
        if recommendation_ready and require('rank_celebration').refresh(config)then journal_dirty=true end
        local garden_changed,garden_warning=require('garden_alerts').poll(config,recommendation_ready and fame.context(AshitaCore,settings) or nil,os.time())
        if garden_changed then journal_dirty=true end
        if garden_warning then msg(garden_warning) end
        if require('bcnm_ledger').tick(config,os.time())then journal_dirty=true end
        if require('battle_atlas_enm_observer').tick(config,os.time())then journal_dirty=true end
        if require('mission_fight_history').tick(config,os.time())then journal_dirty=true end
        if require('quest_fight_history').tick(config,os.time())then journal_dirty=true end
        if journal_dirty or life.timer_due(config,os.time())then
            if save()then journal_dirty=false end
        end
    end
    if quiet then
        if navigation_save.has_pending()then navigation_save.poll(config,journal_cache.owner(settings),navigation_clock(),save)end
        return
    end
    local live_context=fame.context(AshitaCore,settings)
    local garden_owner=require('garden_chat_observer').bind(live_context and live_context.owner==state.owner and settings.name or nil)
    local ctx={config=config,garden_owner=garden_owner,garden_context=recommendation_ready and live_context or nil,state=state,catalog=catalog,counts=counts,item_matches=item_matches,save=save,recommendation_ready=recommendation_ready,
        quest_name=quest_name,goal_name=goal_name,item_name=item_name,summary=summary}
    -- Garden chat observations use settings.name; planner writes require the
    -- canonical live character ID:name, revalidated when a control is clicked.
    ctx.garden_plan_context=function()
        if not recommendation_ready then return nil end
        local live=fame.context(AshitaCore,settings)
        return live and live.owner==state.owner and live or nil
    end
    ctx.card_demo_context=ctx.garden_plan_context
    ctx.battle_context=function()return require('bcnm_ledger').context(AshitaCore,settings,'receipt')end
    -- Exact native acquisition links, never perform a purchase or game input.
    -- Retain Job Tree selection so Back returns to the same spell node.
    local function hide_job_tree()
        local tree=package.loaded.job_tree_ui
        if tree then tree.visible[1]=false end
    end
    ctx.return_job_tree=function()
        local tree=require('job_tree_ui')
        return tree.open(config,tree.state and tree.state.job)
    end
    ctx.open_battle_reward=function(id,group)
        if require('progression_atlas_hub').open_reward(config,ctx,id,group)then hide_job_tree();return true end
        return false
    end
    ctx.open_item_source=function(id,kind,target,zone)
        if require('item_acquisition_ui').open(config,id,kind,target,zone)then hide_job_tree();return true end
        return false
    end
    ctx.mission_tree_key_snapshot=function(ids)
        local first=ctx.garden_plan_context();if not first then return nil end
        local ok,held=pcall(function()
            local player=AshitaCore:GetMemoryManager():GetPlayer()
            if player:GetIsZoning()~=0 then return nil end
            local result={}
            for _,id in ipairs(ids)do if player:HasKeyItem(id)==true then result[id]=true end end
            return result
        end)
        local after=ctx.garden_plan_context()
        if ok and held and after and after.owner==first.owner and after.zone==first.zone then return held end
    end
    -- One lazy, current sample for all pinned BLU use-level labels in this draw.
    -- The existing active-job fields are distinct from the unrestricted roster.
    ctx.blue_level_context=function()
        if not recommendation_ready then return nil end
        local live=fame.context(AshitaCore,settings,true)
        return live and live.owner==state.owner and live or nil
    end
    require('invite_sound').context=ctx
    require('invite_sound').guard(config)
    ctx.treasure_holdings_snapshot=function()
        return require('treasure_holdings').snapshot(AshitaCore,settings,config,counts,
            counts and counts._holdings_context,inventory_scanned_counter,inventory_last_reconcile,os.time())
    end
    ctx.job_nearby_context=function()
        local first=ctx.garden_plan_context();if not first then return nil end
        -- Job suggestions include the two supported past-era jobs as current
        -- main jobs, without broadening the older observers' context schema.
        local ok,job,level=pcall(function()
            local player=AshitaCore:GetMemoryManager():GetPlayer()
            return player:GetMainJob(),player:GetMainJobLevel()
        end)
        local after=ctx.garden_plan_context()
        if not after or after.owner~=first.owner or after.zone~=first.zone then return nil end
        if ok and type(job)=='number' and job%1==0 and job>=1 and job<=20
            and type(level)=='number' and level%1==0 and level>=1 and level<=75 then
            after.main_job=job;after.main_level=level
        else after.main_job=nil;after.main_level=nil end
        return after
    end
    ctx.save_navigation=function()
        if not navigation_save.mark(config,journal_cache.owner(settings),navigation_clock())then save()end
    end
    ctx.send_quest=function(recipient,key)return quest_share.send(AshitaCore,config,fame.context(AshitaCore,settings),recipient,key,os.time(),quest_share.anchor(config,state,key),state)end
    ctx.fishing_context=function()return require('fishing_routes_context').snapshot(AshitaCore,ctx.job_nearby_context)end
    ctx.open_fishing=function()return ui.open_fishing(ctx)end
    ctx.open_fishing_travel=function(zone)return ui.open_fishing(ctx,zone)end
    ctx.open_tracker_row=function(row)ui.open_tracker_row(ctx,row)end
    if demo.live then
        require('rank_celebration').current(config,true)
        require('demo_ui').showcase(require('imgui'),ctx)
    else
        if require('frame_trace').call('handoff_refresh',require('progression_handoff_host').refresh,config,state,AshitaCore,settings,counts,false) then journal_dirty=true end
        require('frame_trace').call('ui_draw',ui.draw,ctx);require('frame_trace').call('tracker_draw',tracker_ui.draw,ctx)
        do
            local tree=package.loaded.job_tree_ui
            if tree and tree.visible[1] then require('frame_trace').call('job_tree_draw',tree.draw,require('imgui'),ctx) end
            local atlas=package.loaded.progression_atlas_hub
            if atlas and atlas.visible[1] then require('frame_trace').call('progression_atlas_draw',atlas.draw,require('imgui'),ctx) end
            local acquisition=package.loaded.item_acquisition_ui
            if acquisition and acquisition.visible[1] then require('frame_trace').call('item_acquisition_draw',acquisition.draw,require('imgui'),ctx) end
        end
        local invitation_open=require('invite_notifications_ui').draw(require('imgui'),ctx)
        local discovery_open=require('rank_celebration_ui').popup(require('imgui'),ctx,invitation_open)
        local progress_open=require('quest_progress_notifications_ui').draw(require('imgui'),ctx,invitation_open or discovery_open)
        if require('recommendation_notifications').active()then
            ctx.recommendation_safe=function()
                return require('recommendation_notifications').safe_to_show(AshitaCore,state.owner)
            end
            require('recommendation_notifications_ui').draw(require('imgui'),ctx,progress_open or invitation_open or discovery_open)
        end
    end
    if require('bcnm_ledger').open[1]then require('bcnm_ledger').draw(require('imgui'),config,item_name,recommendation_ready and fame.context(AshitaCore,settings) or nil,save)end
    require('audio_sequence_test').draw(require('imgui'),ctx)
    require('demo_ui').panel(require('imgui'),ctx)
    if navigation_save.has_pending()then
        navigation_save.poll(config,journal_cache.owner(settings),navigation_clock(),save)
    end
    -- Resolve after detection and UI checks, never from a stale selected step.
    local glow=require('npc_model_glow')
    require('frame_trace').call('model_glow_tick',glow.tick,AshitaCore,settings,config,state,counts,os.time(),demo.live~=nil)
    require('frame_trace').call('marker_tick',npc_quest_markers.tick,npc_quest_markers,AshitaCore,settings,config,state,npc_marker_projection.active or require('npc_model_glow').active==true)
end))
msg('v'..addon.version..' loaded. Zone once for quest / mission logs; /pq help. Completion requires in-game validation.')
