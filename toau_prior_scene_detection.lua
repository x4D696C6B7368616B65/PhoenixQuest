-- Sixteen pinned later offers prove eighteen prior objectives only, never their own finish.
-- Phoenix 21dff3a01128c1905fd794ae667429beeae30cb4: snapshot evidence, not live parity.
-- Target indices are extra fail-closed compatibility restrictions. Dataset
-- ActIndex construction is unverified; actor low bits alone are not that proof.
local Packet=require('packet_event')
local D=require('step_detection')
local J=require('detector')
local M={rules={},events={
 {id="led-pillar-tohka-prior",key="128:65",steps={"pillar"},npc=16982135,target_index=119,zone=50,event=810,reason="Tohka’s Led Astray offer requires the earlier pillar scene to have finished. This Tohka conversation is not yet confirmed."},
 {id="led-tohka-rubahah-prior",key="128:65",steps={"tohka"},npc=16982090,target_index=74,zone=50,event=811,reason="Rubahah’s Led Astray offer requires Tohka’s earlier quest conversation to have finished. This Rubahah conversation is not yet confirmed."},
 {id="led-informants-tataroon-prior",key="128:65",steps={"rubahah","cacaroon"},npc=16994365,target_index=61,zone=53,event=305,reason="Tataroon’s Led Astray offer requires both earlier Rubahah and Cacaroon conversations to have finished. It does not confirm this scene, the letter, delivery, or reward."},
 {id="rat-ququroon-reminder-prior",key="128:66",steps={"ququroon"},npc=16994382,target_index=78,zone=53,event=315,reason="Ququroon’s later Rat Race reminder requires his earlier Rat Race conversation to have finished. It does not confirm a current trade, stew, reward, or this reminder finishing."},
 {id="prankster-first-ahaadah-prior",key="128:60",steps={"first-scene"},npc=16982261,target_index=245,zone=50,event=16,reason="Ahaadah’s later reminder requires the earlier barrel-shelter scene to have finished. It does not confirm the second scene, battle, or reward."},
 {id="prankster-second-ahaadah-prior",key="128:60",steps={"second-scene"},npc=16982261,target_index=245,zone=50,event=17,reason="Ahaadah’s later reminder requires the second Whitegate scene to have finished. It does not confirm the battle, its outcome, or the reward."},
}}
-- Keep the original seven-pair migration independent from the next seven.
local original_events=M.events
local next_events={
 {id="moment_prior_teahouse",key="128:30",steps={"teahouse"},npc=16982446,target_index=430,zone=50,event=803,reason="Mishhar’s later Moment of Truth scene requires the earlier teahouse scene to have finished. It does not confirm this report scene finishing."},
 {id="moment_prior_report_mamook",key="128:30",steps={"report","mamook"},npc=16982446,target_index=430,zone=50,event=804,reason="Mishhar’s later Moment of Truth reminder requires both the earlier report and Mamook marker scenes to have finished. It does not prove the Jade scene, battle, current reminder finishing or reward."},
 {id="balance_prior_wazyih",key="128:63",steps={"wazyih"},npc=16982276,target_index=260,zone=50,event=689,reason="Wazyih’s later Striking a Balance reminder requires his first required postacceptance conversation to have finished. It does not confirm the boxes scene or this reminder finishing."},
 {id="balance_prior_wazyih_again",key="128:63",steps={"wazyih-again"},npc=16982276,target_index=260,zone=50,event=694,reason="Wazyih’s later Striking a Balance reminder requires his second required conversation to have finished. It does not confirm the package, return scene, reward or this reminder finishing."},
 {id="not_meant_prior_report",key="128:64",steps={"report"},npc=16994353,target_index=49,zone=53,event=296,reason="Fhe’s later Not Meant to Be reminder requires her earlier report conversation to have finished. It does not confirm either kill, the post-battle scene, reward or this reminder finishing."},
 {id="not_meant_prior_postbattle",key="128:64",steps={"postbattle"},npc=16994353,target_index=49,zone=53,event=297,reason="Fhe’s final Not Meant to Be scene requires the earlier post-battle marker scene to have finished after both credited defeats. It does not confirm this final scene finishing or the reward."},
}
-- Got It All is a separate migration generation. Legacy dispatch can reach
-- 535 without 522/523, so each later offer proves ONLY its named prior scene.
local got_events={
 {id="got_it_all_prior_ekhu",key="128:3",steps={"ekhu"},npc=16982314,target_index=298,zone=50,event=536,historical_only=true,reason="Ekhu’s later Got It All reminder requires his earlier quest conversation to have finished. It does not confirm another scene or the luminous water."},
 {id="got_it_all_prior_zabahf",key="128:3",steps={"zabahf"},npc=16982314,target_index=298,zone=50,event=524,historical_only=true,reason="Ekhu’s Got It All water scene requires Zabahf’s earlier conversation to have finished. The water has not yet been confirmed."},
 {id="got_it_all_prior_archway",key="128:3",steps={"archway"},npc=16982319,target_index=303,zone=50,event=527,historical_only=true,reason="Tehf’s next Got It All conversation requires the earlier archway scene to have finished. It does not confirm this report conversation finishing."},
 {id="got_it_all_prior_report",key="128:3",steps={"tehf-report"},npc=16982316,target_index=300,zone=50,event=535,historical_only=true,reason="Zabahf’s later Got It All reminder requires Tehf’s earlier report conversation to have finished. It does not confirm zoning, the reward or other earlier objectives."},
}

-- Exact later offers prove only the two preceding Die is Cast conversations.
-- The Whitegate wording describes order before onward travel, not an assertion
-- that Whitegate was never departed. Neither current scene is complete here.
local die_events={
 {id="die_cast_prior_ekhu",key="128:16",steps={"ekhu"},npc=16994342,target_index=38,zone=53,event=245,historical_only=true,reason="Jijiroon’s The Die is Cast offer requires Ekhu’s earlier quest conversation to have finished before onward travel. It does not confirm this Jijiroon conversation finishing or a never-departed Whitegate history."},
 {id="die_cast_prior_jijiroon",key="128:16",steps={"jijiroon"},npc=16999051,target_index=139,zone=54,event=212,historical_only=true,reason="The Arrapago Reef marker’s The Die is Cast scene requires Jijiroon’s earlier quest conversation to have finished. It does not confirm this scene finishing, route, key, door, battle, gold or reward."},
}
M.events={}
for _,r in ipairs(original_events)do M.events[#M.events+1]=r end
for _,r in ipairs(next_events)do M.events[#M.events+1]=r end
for _,r in ipairs(got_events)do M.events[#M.events+1]=r end
for _,r in ipairs(die_events)do M.events[#M.events+1]=r end
for _,r in ipairs(M.events)do
 r.no_xp=true;r.prior_state_confirmation=true;r.respect_mode=true
 assert(D.register(r),'Invalid/duplicate isolated ToAU prior-scene rule');M.rules[r.id]=r
end
-- Persisted ownership/Undo reconciliation includes exactly six already
-- registered acceptance pairs. This table grants no live observer authority and
-- does not register or alter their existing bounded-journal rules.
local families,provenance={},{}
for _,r in ipairs(M.events)do if r.key~='128:16'then families[#families+1]=r;provenance[r.id]=r end end
for _,id in ipairs({60,65,66,30,63,64})do
 local r={id='bounded-journal-128-'..id..'-accepted',key='128:'..id,steps={'accept'},acceptance=true}
 families[#families+1]=r;provenance[r.id]=r
end
-- Explicitly approved fourth old shared-history pair; no live registration.
local mire={id='not-meant-mire-prior',key='128:64',steps={'mire-scene'}}
families[#families+1]=mire;provenance[mire.id]=mire
-- Independently reproduced .122 shared-history loss warrants only these
-- three ownership/Undo additions. Their live registrations and observers are
-- unchanged; retained water history is never a fresh Inventory receipt.
local got_families={}
for _,r in ipairs(got_events)do got_families[#got_families+1]=r end
for _,row in ipairs({
 {id='bounded-journal-128-3-accepted',key='128:3',steps={'accept'}},
 {id='quest-possession-128-3-water',key='128:3',steps={'water'}},
 {id='bounded-journal-128-3-completed',key='128:3',steps={'reward'}},
})do families[#families+1]=row;got_families[#got_families+1]=row;provenance[row.id]=row end
local function integer(v,lo,hi)return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
local function u16(s,o)local a,b=s:byte(o+1,o+2);return a+b*256 end
local function u32(s,o)local a,b,c,d=s:byte(o+1,o+4);return a+b*256+c*65536+d*16777216 end
local function raw(t,k)if type(t)=='table'then return rawget(t,k)end;return nil end
local function owner_ok(s)return type(s)=='string'and s~=''end
-- Old Undo can erase the only checked snapshot, leaving the same representation
-- as an opened guide. Capture all existing unchecked records conservatively,
-- but only these seven pairs. Never-seen guides remain eligible. Capture before
-- generic/rank ownership binding and apply suppression only once for that owner.
local got_manual_bindings=setmetatable({},{__mode='k'})
local got_manual_current=nil
local function reconcile_manual_binding(c)
 local b=got_manual_bindings[c];if not b then return nil end
 local rank=raw(c,'mog_rank');local e=raw(c,'step_detection');local q=raw(c,'quest_steps');local progress=raw(q,'progress')
 if raw(rank,'owner')~=b.owner or raw(e,'evidence_owner')~=b.owner or
  not rawequal(b.rank,rank)or not rawequal(b.detector,e)or not rawequal(b.progress,q)or
  not rawequal(b.records,progress)or not rawequal(b.record,raw(progress,'128:3'))then
  got_manual_bindings[c]=nil;if rawequal(got_manual_current,c)then got_manual_current=nil end;return nil
 end
 return b
end
local function got_manually_bound(c,owner)
 local b=reconcile_manual_binding(c);return b and rawequal(got_manual_current,c)and b.owner==owner
end
local function capture(c)
 local e=raw(c,'step_detection');local prior=raw(e,'toau_prior_scene_legacy')
 if type(prior)=='table'and prior.version==1 then return prior end
 local saved={version=1,owner=raw(raw(c,'mog_rank'),'owner')or false,steps={},previous=prior}
 local progress=raw(raw(c,'quest_steps'),'progress')
 for _,r in ipairs(original_events)do local p=raw(progress,r.key)
  if type(p)=='table'then for _,step in ipairs(r.steps)do
   if raw(raw(p,'done'),step)~=true and not M.historical(c,r.key,step)then saved.steps[r.key..':'..step]=true end
  end end
 end
 if type(e)=='table'then e.toau_prior_scene_legacy=saved end;return saved
end
local function migrate(c,owner,saved)
 local e=D.ensure(c)
 if saved.applied or not owner_ok(owner)or saved.owner~=owner or e.evidence_owner~=owner or raw(raw(c,'mog_rank'),'owner')~=owner then return false end
 local changed=false;local progress=raw(raw(c,'quest_steps'),'progress')
 for _,r in ipairs(original_events)do local p=raw(progress,r.key)
  if type(p)=='table'then for _,step in ipairs(r.steps)do
   if raw(saved.steps,r.key..':'..step)==true and raw(raw(p,'done'),step)~=true then changed=D.suppress(c,r.key,step)or changed end
  end end
 end
 saved.applied=true;return changed
end
-- Existing .121 saves already carry the original version-1 marker. A separate
-- capture-once marker covers ONLY this batch, including represented old unchecked
-- records and Undo. Rank-first/UI/generic binding must not replace the original
-- identity before capture. The separate root marker survives module reload even
-- when the detector is absent or malformed, without normalizing its raw data.
local function capture_next(c)
 local e=raw(c,'step_detection');local prior=raw(c,'toau_next_prior_scene_legacy')
 if type(prior)=='table'and prior.version==1 then return prior end
 local saved={version=1,owner=raw(raw(c,'mog_rank'),'owner')or false,
  evidence_owner=raw(e,'evidence_owner'),trusted_shape=e==nil or type(e)=='table',steps={},previous=prior}
 local progress=raw(raw(c,'quest_steps'),'progress')
 for _,r in ipairs(next_events)do local p=raw(progress,r.key)
  if type(p)=='table'then for _,step in ipairs(r.steps)do
   if raw(raw(p,'done'),step)~=true and not M.historical(c,r.key,step)then saved.steps[r.key..':'..step]=true end
  end end
 end
 c.toau_next_prior_scene_legacy=saved
 return saved
end
-- A real manual uncheck/Undo/Reset can occur after capture but before the first
-- generic bind. Retain only that explicit action, never rescan old saved state.
local function suppress_next(c,key,step)
 local matched=false
 for _,r in ipairs(next_events)do if r.key==key then for _,id in ipairs(r.steps)do if id==step then matched=true end end end end
 if not matched or type(c)~='table'then return false end
 local saved=capture_next(c);local owner=raw(raw(c,'mog_rank'),'owner')
 if saved.applied or not saved.trusted_shape or not owner_ok(owner)or saved.owner~=owner or
  saved.evidence_owner~=nil and saved.evidence_owner~=owner then return false end
 saved.intent=type(saved.intent)=='table'and saved.intent or {};saved.intent[key..':'..step]=true
 return true
end
local function migrate_next(c,owner,saved)
 local e=D.ensure(c)
 if saved.applied or not saved.trusted_shape or not owner_ok(owner)or saved.owner~=owner or
  saved.evidence_owner~=nil and saved.evidence_owner~=owner or e.evidence_owner~=owner or raw(raw(c,'mog_rank'),'owner')~=owner then return false end
 local changed=false;local progress=raw(raw(c,'quest_steps'),'progress')
 for _,r in ipairs(next_events)do local p=raw(progress,r.key)
  if type(p)=='table'then for _,step in ipairs(r.steps)do
   if (raw(saved.steps,r.key..':'..step)==true or raw(saved.intent,r.key..':'..step)==true)and raw(raw(p,'done'),step)~=true then changed=D.suppress(c,r.key,step)or changed end
  end end
 end
 saved.applied=true;return changed
end
-- This third capture-once marker covers exactly the four Got It All rows.
-- Applied .121/.122 markers do not skip it or re-suppress either older batch.
local function got_expected(c)
 local p=raw(raw(raw(c,'quest_steps'),'progress'),'128:3')
 local value={present=type(p)=='table',checked={}}
 for _,r in ipairs(got_events)do for _,step in ipairs(r.steps)do value.checked[step]=raw(raw(p,'done'),step)==true end end
 return value
end
local function reconcile_got(c,saved)
 if saved.applied or saved.invalidated then return saved end
 local e=raw(c,'step_detection');local rank=raw(raw(c,'mog_rank'),'owner')or false
 local evidence=raw(e,'evidence_owner')
 -- Validate before rank/UI/generic helpers can normalize an imported profile.
 -- Once revoked, a later rebind to the old owner never revives this capture.
 if rank~=saved.owner or not saved.trusted_shape or e~=nil and type(e)~='table'or
  evidence~=nil and evidence~=saved.owner or saved.evidence_owner~=nil and saved.evidence_owner~=saved.owner then
  saved.invalidated=true;return saved
 end
 local current=got_expected(c);local previous=saved.expected
 local changed=type(previous)~='table'or previous.present~=current.present
 for step,value in pairs(current.checked)do if raw(raw(previous,'checked'),step)~=value then changed=true end end
 if changed then
  -- Semantic projection survives save/restart and deep cloning. A same-owner
  -- imported unchecked record is captured conservatively; no stale prior
  -- absence/checkbox projection can overwrite it. This grants only denial.
  saved.steps={}
  if current.present then for _,r in ipairs(got_events)do for _,step in ipairs(r.steps)do
   if not current.checked[step]and not M.historical(c,r.key,step)then saved.steps[r.key..':'..step]=true end
  end end end
  saved.expected=current
 end
 return saved
end
local function capture_got(c)
 local e=raw(c,'step_detection');local prior=raw(c,'toau_got_prior_scene_legacy')
 if type(prior)=='table'and prior.version==1 then return reconcile_got(c,prior) end
 local saved={version=1,owner=raw(raw(c,'mog_rank'),'owner')or false,
  evidence_owner=raw(e,'evidence_owner'),trusted_shape=e==nil or type(e)=='table',steps={},previous=prior}
 c.toau_got_prior_scene_legacy=saved
 return reconcile_got(c,saved)
end
-- A real manual uncheck/Undo/Reset can occur after capture but before the first
-- generic bind. Retain only that explicit action, never rescan old saved state.
-- Ordinary record creation and explicit checklist edits update the expected
-- projection without rescanning imported/manual history. Their uncheck/Undo
-- intent is already captured by suppress_got. Only external state changes are
-- reconciled by capture_got on the next entry.
function M.after_steps_edit(c,key,undo)
 reconcile_manual_binding(c)
 if key~='128:3'or type(c)~='table'then return end
 if type(undo)=='table'then
  local e=raw(c,'step_detection');local owner=raw(raw(c,'mog_rank'),'owner')
  local p=raw(raw(raw(c,'quest_steps'),'progress'),key);local outer=raw(undo,'detected')
  if owner_ok(owner)and (e==nil or type(e)=='table')and (raw(e,'evidence_owner')==nil or raw(e,'evidence_owner')==owner)and (outer==nil or type(outer)=='table')then
   for _,r in ipairs(got_families)do for _,step in ipairs(r.steps)do
    if raw(raw(p,'done'),step)==true and raw(raw(undo,'done'),step)==true and raw(outer,step)==nil and M.historical(c,key,step)then
     D.suppress(c,key,step)
     -- Before the first generic bind, keep this explicit original-profile
     -- choice; normal ownership repair still rejects a foreign/unknown import.
     e=D.ensure(c);e.manual_overrides=type(e.manual_overrides)=='table'and e.manual_overrides or {}
     e.manual_overrides[key]=type(e.manual_overrides[key])=='table'and e.manual_overrides[key]or {};e.manual_overrides[key][step]=true
    end
   end end
  end
 end
 local saved=raw(c,'toau_got_prior_scene_legacy')
 if type(saved)~='table'or saved.version~=1 or saved.applied or saved.invalidated then return end
 local e=raw(c,'step_detection')
 if raw(raw(c,'mog_rank'),'owner')~=saved.owner or e~=nil and type(e)~='table'or
  raw(e,'evidence_owner')~=nil and raw(e,'evidence_owner')~=saved.owner then reconcile_got(c,saved);return end
 saved.expected=got_expected(c)
end
local function suppress_got(c,key,step)
 local matched=false
 for _,r in ipairs(got_events)do if r.key==key then for _,id in ipairs(r.steps)do if id==step then matched=true end end end end
 if not matched or type(c)~='table'then return false end
 local saved=capture_got(c);local owner=raw(raw(c,'mog_rank'),'owner')
 if saved.applied or saved.invalidated or not saved.trusted_shape or not owner_ok(owner)or saved.owner~=owner or
  saved.evidence_owner~=nil and saved.evidence_owner~=owner then return false end
 saved.intent=type(saved.intent)=='table'and saved.intent or {};saved.intent[key..':'..step]=true
 return true
end
local function migrate_got(c,owner,saved)
 local e=D.ensure(c)
 if saved.applied or saved.invalidated or not saved.trusted_shape or not owner_ok(owner)or saved.owner~=owner or
  saved.evidence_owner~=nil and saved.evidence_owner~=owner or e.evidence_owner~=owner or raw(raw(c,'mog_rank'),'owner')~=owner then return false end
 local changed=false;local progress=raw(raw(c,'quest_steps'),'progress')
 for _,r in ipairs(got_events)do local p=raw(progress,r.key)
  if type(p)=='table'then for _,step in ipairs(r.steps)do
   if (raw(saved.steps,r.key..':'..step)==true or raw(saved.intent,r.key..':'..step)==true)and raw(raw(p,'done'),step)~=true then changed=D.suppress(c,r.key,step)or changed end
  end end
 end
 saved.applied=true;return changed
end
function M.suppress(c,key,step)
 reconcile_manual_binding(c)
 local a=suppress_next(c,key,step);local b=suppress_got(c,key,step)
 local manual=M.retain_manual_suppression(c,key,step)
 return a or b or manual
end
-- Persisted provenance is denial-only until fresh live receipts arrive. Capture
-- it before ANY generic owner/rank rebind can erase the original identity.
local function relevant(row,key,step)
 local r=type(row)=='table'and provenance[row.rule_id]
 if not r or r.key~=key then return false end
 for _,id in ipairs(r.steps)do if id==step then return true end end
 return false
end
local function clone(v,seen)
 if type(v)~='table'then return v end;seen=seen or {};if seen[v]then return seen[v]end
 local out={};seen[v]=out;for k,x in pairs(v)do out[k]=clone(x,seen)end;return out
end
local function each_row(c,key,step,fn)
 local e=raw(c,'step_detection');local p=raw(raw(raw(c,'quest_steps'),'progress'),key)
 fn(raw(raw(raw(e,'observations'),key),step));fn(raw(raw(raw(e,'historical_steps'),key),step));fn(raw(raw(p,'detected'),step))
 for _,snap in pairs(type(raw(p,'history'))=='table'and p.history or {})do fn(raw(raw(snap,'detected'),step))end
end
local function remember_no_xp(c,key,step,rule_id)
 local e=raw(c,'step_detection');if type(e)~='table'then return end
 local h=e.toau_prior_scene_history
 if type(h)~='table'or h.version~=1 or type(h.steps)~='table'then h={version=1,steps={},previous=h};e.toau_prior_scene_history=h end
 h.steps[key]=type(h.steps[key])=='table'and h.steps[key]or {}
 if not relevant(h.steps[key][step],key,step)then h.steps[key][step]={rule_id=rule_id,no_xp=true}else h.steps[key][step].no_xp=true end
end
-- Read lineage without normalizing detector containers: raw unknown/malformed
-- identity must reach the scoped archive before a helper can replace it.
local function got_lineage(c,key,step)
 local h=raw(raw(raw(raw(c,'step_detection'),'toau_prior_scene_history'),'steps'),key)
 if relevant(raw(h,step),key,step)and raw(raw(h,step),'no_xp')==true then return true end
 local found=false;local function inspect(row)if relevant(row,key,step)then found=true end end
 each_row(c,key,step,inspect)
 local entries=raw(raw(c,'toau_prior_scene_owner_recovery'),'entries')
 for _,entry in pairs(type(entries)=='table'and entries or {})do if type(entry)=='table'and entry.key==key then
  inspect(raw(entry.observations,step));inspect(raw(entry.historical_steps,step));inspect(raw(raw(entry.record,'detected'),step))
  for _,snap in pairs(type(raw(entry.record,'history'))=='table'and entry.record.history or {})do inspect(raw(raw(snap,'detected'),step))end
 end end
 return found
end
function M.historical(c,key,step)
 reconcile_manual_binding(c)
 local found=false
 for _,r in ipairs(families)do if r.key==key then for _,id in ipairs(r.steps)do if id==step then found=true end end end end
 if not found then return false end
 local h=raw(raw(raw(raw(c,'step_detection'),'toau_prior_scene_history'),'steps'),key)
 if relevant(raw(h,step),key,step)and raw(raw(h,step),'no_xp')==true then return true end
 found=false;local function inspect(row)if relevant(row,key,step)then remember_no_xp(c,key,step,row.rule_id);found=true end end
 each_row(c,key,step,inspect)
 if not found then
  local entries=raw(raw(c,'toau_prior_scene_owner_recovery'),'entries')
  for _,entry in pairs(type(entries)=='table'and entries or {})do if type(entry)=='table'and entry.key==key then
   inspect(raw(entry.observations,step));inspect(raw(entry.historical_steps,step));inspect(raw(raw(entry.record,'detected'),step))
   for _,snap in pairs(type(raw(entry.record,'history'))=='table'and entry.record.history or {})do inspect(raw(raw(snap,'detected'),step))end
  end end
 end
 return found
end
local function persisted(c,owner,preflight,scope)
 local managed=scope or families
 local original_e=raw(c,'step_detection');local original_q=raw(c,'quest_steps')
 local original_observations=raw(original_e,'observations');local original_historical=raw(original_e,'historical_steps');local original_overrides=raw(original_e,'manual_overrides')
 local rank_owner=raw(raw(c,'mog_rank'),'owner');local evidence_owner=raw(original_e,'evidence_owner');local e=D.ensure(c)
 local trusted=owner_ok(owner)and(original_e==nil or type(original_e)=='table')and rank_owner==owner and (evidence_owner==owner or evidence_owner==nil)
 local restore={observations={},historical_steps={},records={},overrides={},histories={},history_keys={}};local changed=false
 if not owner_ok(owner)and not(preflight and scope==got_families)then return restore,false end
 local progress=raw(raw(c,'quest_steps'),'progress')
 -- Retain malformed outer-container presence across all managed pairs before
 -- any row is repaired. Otherwise fixing the first pair could make a sibling's
 -- original malformed container look like genuine nil manual evidence.
 local broken={}
 local function inspect_container(record)
  if type(record)=='table'then local value=raw(record,'detected');if value~=nil and type(value)~='table'then broken[record]=true end end
 end
 for _,r in ipairs(managed)do local record=raw(progress,r.key);inspect_container(record)
  for _,snap in pairs(type(raw(record,'history'))=='table'and record.history or{})do inspect_container(snap)end
 end
 local function valid(row)return trusted and raw(row,'owner')==owner end
 local archived={}
 local function archive(key)
  if archived[key]then return end;archived[key]=true
  local old=c.toau_prior_scene_owner_recovery
  if type(old)~='table'or old.version~=1 or type(old.entries)~='table'then old={version=1,entries={},previous=old};c.toau_prior_scene_owner_recovery=old end
  local containers={}
  if type(original_observations)~='table'then containers.observations=original_observations end
  if type(original_historical)~='table'then containers.historical_steps=original_historical end
  if type(original_overrides)~='table'then containers.manual_overrides=original_overrides end
  if type(original_e)~='table'then containers.step_detection=original_e end
  if type(original_q)~='table'then containers.quest_steps=original_q end
  old.entries[#old.entries+1]={target_owner=owner,rank_owner=rank_owner,evidence_owner=evidence_owner,key=key,
   record=clone(raw(progress,key)),observations=clone(raw(original_observations,key)),historical_steps=clone(raw(original_historical,key)),manual_overrides=clone(raw(original_overrides,key)),
   raw_containers=containers,
   rank_owner_present=rank_owner~=nil,evidence_owner_present=evidence_owner~=nil}
 end
 for _,r in ipairs(managed)do for _,step in ipairs(r.steps)do
  local key=r.key;local p=raw(progress,key);local observation=raw(raw(e.observations,key),step);local history=raw(raw(e.historical_steps,key),step)
  local detected=raw(raw(p,'detected'),step);local override=raw(raw(e.manual_overrides,key),step)==true
  local found,bad=false,false
  each_row(c,key,step,function(row)if relevant(row,key,step)then found=true;if not valid(row)then bad=true end end end)
  local lineage=found or M.historical(c,key,step)
  local malformed=broken[p]==true
  for _,snap in pairs(type(raw(p,'history'))=='table'and p.history or{})do if broken[snap]then malformed=true end end
  if lineage and malformed then found=true;bad=true end
  if key=='128:3'and lineage then
   local function ambiguous(snap)
    local outer=raw(snap,'detected');local proof=raw(outer,step)
    return outer~=nil and type(outer)~='table'or proof~=nil and
     (type(proof)~='table'or type(raw(proof,'rule_id'))~='string'or raw(proof,'rule_id')=='')
   end
   local live=relevant(detected,key,step)and valid(detected)or
    relevant(observation,key,step)and valid(observation)or relevant(history,key,step)and valid(history)
   if ambiguous(p)or raw(raw(p,'done'),step)==true and detected==nil and not override and not live then found=true;bad=true end
   for _,snap in pairs(type(raw(p,'history'))=='table'and p.history or{})do
    if ambiguous(snap)or not trusted and raw(raw(snap,'done'),step)==true then found=true;bad=true end
   end
  end
  if found then
   if original_e~=nil and type(original_e)~='table'or original_observations~=nil and type(original_observations)~='table'or original_historical~=nil and type(original_historical)~='table'or original_overrides~=nil and type(original_overrides)~='table'then archive(key);changed=true end
   remember_no_xp(c,key,step,r.id)
  end
  if lineage and trusted and override then restore.overrides[key]=restore.overrides[key]or {};restore.overrides[key][step]=true end
  if lineage and trusted and not broken[p]and override and detected==nil and raw(raw(p,'done'),step)==true then
   restore.records[key]=restore.records[key]or {};restore.records[key][step]={done=true,manual=true}
  end
  if not trusted and not found and (raw(raw(p,'done'),step)==true or override)and lineage then found=true;bad=true end
  if bad then
   archive(key);changed=true
   if not trusted and override then e.manual_overrides[key][step]=nil end
   local function clear(snap,current)
    if type(snap)~='table'then return end
    local proof=raw(raw(snap,'detected'),step)
    -- A manual recheck is owned only when original profile identity is trusted.
    -- An ownerless override cannot transfer a foreign profile's choice.
    if current and trusted and not broken[snap]and proof==nil and override then return end
    if type(proof)=='table'and type(raw(proof,'rule_id'))=='string'and raw(proof,'rule_id')~=''and not relevant(proof,key,step)then return end
    if relevant(proof,key,step)and valid(proof)then return end
    local orphan=current and (relevant(observation,key,step)and not valid(observation)and observation.status=='applied'or relevant(history,key,step)and not valid(history))
    -- Nil is the genuine shape of an owned manual Undo snapshot. A present
    -- malformed value is not that shape and cannot restore quarantined proof.
    if relevant(proof,key,step)or orphan or current and bad or (proof~=nil or broken[snap])and bad or not trusted and found then
     if type(snap.done)=='table'then snap.done[step]=nil end
     if broken[snap]then snap.detected={}elseif type(snap.detected)=='table'then snap.detected[step]=nil end
    end
   end
   clear(p,true);for _,snap in pairs(type(raw(p,'history'))=='table'and p.history or {})do clear(snap,false)end
   for _,field in ipairs({'observations','historical_steps'})do local rows=raw(e[field],key);local row=raw(rows,step)
    if relevant(row,key,step)and not valid(row)then rows[step]=nil end
   end
  end
  -- A missing evidence-owner field is repairable for these already saved
  -- checks only when both saved rank and each explicit row owner match. Never
  -- use the newly rebound generic evidence owner to make that decision.
  if trusted and evidence_owner~=owner and not preflight then
   if found then archive(key);restore.history_keys[key]=true end
   for _,field in ipairs({'observations','historical_steps'})do local row=raw(raw(e[field],key),step)
    if relevant(row,key,step)and valid(row)then restore[field][key]=restore[field][key]or {};if not (key=='128:3'and step=='water'and field=='observations'and row.status=='pending')then restore[field][key][step]=clone(row)end;e[field][key][step]=nil end
   end
   if relevant(raw(raw(p,'detected'),step),key,step)and valid(raw(raw(p,'detected'),step))then
    restore.records[key]=restore.records[key]or {};restore.records[key][step]={done=raw(raw(p,'done'),step),detected=clone(raw(raw(p,'detected'),step))}
    p.detected[step]=nil -- Keep generic rebind from erasing this validated own Undo history.
   end
  end
 end end
 for key in pairs(restore.history_keys)do
  local p=raw(progress,key);restore.histories[key]={snapshots=clone(raw(p,'history'))}
 end
 return restore,changed
end
-- Synchronous positive manual actions capture their original profile before
-- checklist normalization. This token is never saved or reused after the call.
-- Automatic mark_detected enters with a different source and cannot obtain it.
function M.manual_check_profile(c,key,step,done,source)
 reconcile_manual_binding(c)
 if key~='128:3'or done~=true or source~=nil and source~='manual checkpoint'or type(c)~='table'then return nil end
 local target=false;for _,r in ipairs(got_families)do for _,id in ipairs(r.steps)do if id==step then target=true end end end
 if not target then return nil end
 local e=raw(c,'step_detection');local rank=raw(c,'mog_rank');local owner=raw(rank,'owner')
 local trusted=owner_ok(owner)and(e==nil or type(e)=='table')and(raw(e,'evidence_owner')==nil or raw(e,'evidence_owner')==owner)
 local record=raw(raw(raw(c,'quest_steps'),'progress'),key);local outer=raw(record,'detected');local proof=raw(outer,step)
 local malformed=outer~=nil and type(outer)~='table'or proof~=nil and
  (type(proof)~='table'or type(raw(proof,'rule_id'))~='string'or raw(proof,'rule_id')=='')
 local conflicting=type(proof)=='table'and raw(proof,'owner')~=owner and(not malformed or raw(proof,'owner')~=nil)
 if not trusted or malformed or conflicting then
  local live=false
  for _,row in ipairs({raw(raw(raw(e,'observations'),key),step)or false,raw(raw(raw(e,'historical_steps'),key),step)or false})do
   if relevant(row,key,step)and raw(row,'owner')==owner then live=true end
  end
  -- A fresh correction in a genuinely bound own session remains allowed after
  -- safe quarantine. Imported matching strings alone are not that session.
  local bound=trusted and malformed and not conflicting and raw(e,'evidence_owner')==owner and live and got_manually_bound(c,owner)
  if bound then return {config=c,owner=owner,rank=rank,detector=e,record=record,verified_bound=true}end
  return nil,got_lineage(c,key,step)
 end
 return {config=c,owner=owner,rank=rank,detector=e,record=record}
end
function M.confirm_manual_check(c,key,step,profile)
 if type(profile)=='table'and profile.verified_bound and not got_manually_bound(c,profile.owner)then return false end
 if type(profile)~='table'or not rawequal(profile.config,c)or not rawequal(raw(c,'mog_rank'),profile.rank)or raw(profile.rank,'owner')~=profile.owner then return false end
 if profile.detector~=nil and not rawequal(raw(c,'step_detection'),profile.detector)then return false end
 if type(profile.record)=='table'and not rawequal(raw(raw(raw(c,'quest_steps'),'progress'),key),profile.record)then return false end
 local kept=M.retain_manual_suppression(c,key,step)
 -- A genuine ordinary manual check with no historical lineage needs no flag.
 return kept or not M.historical(c,key,step)
end
-- An actual uncheck/Undo/Reset is meaningful before the generic owner's
-- cache has rebound. Keep only its scoped denial flag, using the raw profile
-- identity; never restore a checkbox or infer current ownership from history.
function M.retain_manual_suppression(c,key,step)
 if key~='128:3'or type(c)~='table'then return false end
 local target=false;for _,r in ipairs(got_families)do for _,id in ipairs(r.steps)do if id==step then target=true end end end
 if not target then return false end
 local e=raw(c,'step_detection');local owner=raw(raw(c,'mog_rank'),'owner')
 if not owner_ok(owner)or e~=nil and type(e)~='table'or raw(e,'evidence_owner')~=nil and raw(e,'evidence_owner')~=owner then return false end
 local p=raw(raw(raw(c,'quest_steps'),'progress'),key);local outer=raw(p,'detected');local proof=raw(outer,step)
 if outer~=nil and type(outer)~='table'or proof~=nil and
  (type(proof)~='table'or type(raw(proof,'rule_id'))~='string'or raw(proof,'rule_id')==''or raw(proof,'owner')~=owner)then return false end
 if not M.historical(c,key,step)then return false end
 e=raw(c,'step_detection');local overrides=raw(e,'manual_overrides');local rows=raw(overrides,key)
 if overrides~=nil and type(overrides)~='table'or rows~=nil and type(rows)~='table'then
  -- Preserve displaced raw containers before recording the new explicit choice.
  local old=raw(c,'toau_prior_scene_owner_recovery')
  if type(old)~='table'or old.version~=1 or type(old.entries)~='table'then old={version=1,entries={},previous=old};c.toau_prior_scene_owner_recovery=old end
  local containers={};if overrides~=nil and type(overrides)~='table'then containers.manual_overrides=clone(overrides)end
  old.entries[#old.entries+1]={target_owner=owner,rank_owner=owner,evidence_owner=raw(e,'evidence_owner'),key=key,
   record=clone(p),observations=clone(raw(raw(e,'observations'),key)),historical_steps=clone(raw(raw(e,'historical_steps'),key)),manual_overrides=clone(rows),raw_containers=containers,
   rank_owner_present=true,evidence_owner_present=raw(e,'evidence_owner')~=nil}
 end
 if type(e)~='table'then e={};c.step_detection=e end
 e.manual_overrides=type(e.manual_overrides)=='table'and e.manual_overrides or {}
 e.manual_overrides[key]=type(e.manual_overrides[key])=='table'and e.manual_overrides[key]or {}
 e.manual_overrides[key][step]=true
 return true
end
local function restore_persisted(c,owner,saved)
 local e=D.ensure(c);if not owner_ok(owner)or e.evidence_owner~=owner then return end
 for _,field in ipairs({'observations','historical_steps'})do
  -- An empty scoped restore is not permission to normalize unrelated data.
  if next(saved[field])~=nil then
   e[field]=type(e[field])=='table'and e[field]or {}
   for key,rows in pairs(saved[field])do e[field][key]=type(e[field][key])=='table'and e[field][key]or {};for step,row in pairs(rows)do e[field][key][step]=row end end
  end
 end
 local progress=raw(raw(c,'quest_steps'),'progress')
 for key,rows in pairs(saved.records)do local p=raw(progress,key);if type(p)=='table'then
  p.done=type(p.done)=='table'and p.done or {};p.detected=type(p.detected)=='table'and p.detected or {}
  for step,row in pairs(rows)do p.done[step]=row.done;p.detected[step]=row.detected end
 end end
 -- Generic owner repair may legitimately clear shared old-rule history.
 -- Preserve only the managed-pair Undo projection in that case: every other
 -- check, evidence row, timer and whole-guide flag stays at post-cleanup state.
 -- Unchanged histories remain verbatim; the raw original is archived above.
 for key,h in pairs(saved.histories)do local p=raw(progress,key)
  if type(p)=='table'and type(h.snapshots)=='table'and #h.snapshots>0 and type(p.history)=='table'and #p.history==0 then
   local history={}
   for i,snap in ipairs(h.snapshots)do
    local row={done=clone(p.done or {}),detected=clone(p.detected or {}),timers=clone(p.timers),manual_complete=p.manual_complete==true,repeat_run=p.repeat_run==true}
    for _,r in ipairs(families)do if r.key==key then for _,step in ipairs(r.steps)do
     row.done[step]=raw(raw(snap,'done'),step);row.detected[step]=clone(raw(raw(snap,'detected'),step))
    end end end
    history[i]=row
   end
   p.history=history
  end
 end
 for key,rows in pairs(saved.overrides)do for step in pairs(rows)do if raw(raw(e.manual_overrides,key),step)~=true then D.suppress(c,key,step)end end end
end
-- Reconcile ONLY Got It All before generic checkbox normalization or a new
-- snapshot can erase malformed-present proof or copy unsupported current state
-- into a nil-proof manual Undo entry. Existing genuine manual history remains
-- intact. This is synchronous denial-only cleanup, with no deferred restore.
function M.before_steps_normalize(c)
 reconcile_manual_binding(c)
 if type(c)~='table'then return false end
 capture_got(c)
 local owner=raw(raw(c,'mog_rank'),'owner')
 if not owner_ok(owner)then owner=nil end
 local found,bad=false,false
 local e=raw(c,'step_detection');local p=raw(raw(raw(c,'quest_steps'),'progress'),'128:3')
 for _,r in ipairs(got_families)do for _,step in ipairs(r.steps)do
  local present=false
  each_row(c,r.key,step,function(row)if relevant(row,r.key,step)then present=true;if raw(row,'owner')~=owner then bad=true end end end)
  local lineage=present or got_lineage(c,r.key,step)
  if lineage then
   found=true
   local function ambiguous(record)
    local outer=raw(record,'detected');local proof=raw(outer,step)
    return outer~=nil and type(outer)~='table'or proof~=nil and
     (type(proof)~='table'or type(raw(proof,'rule_id'))~='string'or raw(proof,'rule_id')=='')
   end
   local live=false
   for _,row in ipairs({raw(raw(raw(e,'observations'),r.key),step)or false,raw(raw(raw(e,'historical_steps'),r.key),step)or false,raw(raw(p,'detected'),step)or false})do
    if relevant(row,r.key,step)and raw(row,'owner')==owner then live=true end
   end
   if ambiguous(p)or raw(raw(p,'done'),step)==true and raw(raw(p,'detected'),step)==nil and
    raw(raw(raw(e,'manual_overrides'),r.key),step)~=true and not live then bad=true end
   for _,snap in pairs(type(raw(p,'history'))=='table'and p.history or{})do if ambiguous(snap)then bad=true end end
  end
 end end
 if not found then return false end
 if e~=nil and type(e)~='table'or raw(e,'evidence_owner')~=nil and raw(e,'evidence_owner')~=owner then bad=true end
 if not owner then bad=true end
 if not bad then return false end
 local _,changed=persisted(c,owner,true,got_families);return changed
end
-- Direct rank-first entry reconciles before any original identity can be lost.
-- Preflight never detaches/restores owned evidence and never imports XP.
function M.before_rank_bind(c,owner)
 require('die_cast_step_history').normalize(c)
 reconcile_manual_binding(c)
 if type(c)~='table'or not owner_ok(owner)then return false end
 capture_next(c);capture_got(c)
 local found=false
 for _,r in ipairs(families)do for _,step in ipairs(r.steps)do
  each_row(c,r.key,step,function(row)if relevant(row,r.key,step)then found=true end end)
  if not found and M.historical(c,r.key,step)then found=true end
 end end
 if not found then return false end
 local _,changed=persisted(c,owner,true);return changed
end
local prepared=setmetatable({},{__mode='k'})
local binding=setmetatable({},{__mode='k'})
local session,serial,busy={},0,false
local receipts,seals={},{}
local last_time,current_anchor,anchor_seal
local intact
function M.reset_journal_receipts()
 session={};serial=serial+1
 receipts={};seals={};last_time=nil;current_anchor=nil;anchor_seal=nil;prepared=setmetatable({},{__mode='k'});binding=setmetatable({},{__mode='k'})
 M.config=nil;M.owner=nil;M.zone=nil;M.last_time=nil;M.receipts=receipts;M.anchor=nil
end
function M.reset()
 for c in pairs(got_manual_bindings)do reconcile_manual_binding(c)end
 M.reset_journal_receipts()
end
M.reset()
-- The host calls this before historical migration bind hooks. It must not
-- invoke D.bind: those helpers still need their own original saved provenance.
function M.before_bind(c,owner)
 require('die_cast_step_history').normalize(c)
 reconcile_manual_binding(c)
 if busy or intact and not intact()or M.config and (not rawequal(M.config,c)or M.owner~=owner)then M.reset()end
 if type(c)~='table'then M.reset();return false end
 capture_next(c);capture_got(c)
 local _,cleaned=persisted(c,owner,true)
 local saved=capture(c)
 prepared[c]={owner=owner,saved=saved,detector=raw(c,'step_detection'),progress=raw(c,'quest_steps')}
 return cleaned
end
function M.bind(c,owner)
 if busy or intact and not intact()then M.reset()end
 if type(c)~='table'then M.reset();return false end
 local ticket=prepared[c]
 if not ticket or ticket.owner~=owner or not rawequal(ticket.detector,raw(c,'step_detection'))or not rawequal(ticket.progress,raw(c,'quest_steps'))then M.before_bind(c,owner);ticket=prepared[c]end
 local saved=ticket.saved
 if not rawequal(M.config,c)or M.owner~=owner then M.reset();M.config=c;M.owner=owner end
 local changed=D.bind(c,owner)
 prepared[c]=nil
 local e=D.ensure(c);if e.toau_prior_scene_legacy==nil then e.toau_prior_scene_legacy=saved end
 local a=M.anchor;local e=raw(c,'step_detection');local mode=raw(e,'mode')
 if a and (not rawequal(a.detector,e)or not rawequal(a.mode,mode)or a.mode_value~=raw(mode,1))then M.reset();M.config=c;M.owner=owner end
 return migrate(c,owner,saved)or changed
end
-- Each outer generic bind reconciles synchronously before normalization.
-- Recursive binds share that ticket; no restore ticket survives a public call.
local function got_participates(c)
 -- An existing guide record also participates in the four-row unchecked
 -- migration. A mere global marker or another quest does not broaden scope.
 if type(raw(raw(raw(c,'quest_steps'),'progress'),'128:3'))=='table'then return true end
 for _,r in ipairs(got_families)do for _,step in ipairs(r.steps)do
  local found=false;each_row(c,r.key,step,function(row)if relevant(row,r.key,step)then found=true end end)
  if found or got_lineage(c,r.key,step)then return true end
 end end
 return false
end
function M.before_generic_bind(c,owner)
 require('die_cast_step_history').normalize(c)
 if binding[c]then return nil end
 if got_manual_current then got_manual_bindings[got_manual_current]=nil;got_manual_current=nil end
 got_manual_bindings[c]=nil
 local guarded=got_participates(c)
 local ticket={owner=owner,next_saved=capture_next(c),got_saved=capture_got(c)};binding[c]=ticket
 if guarded then
  local ok,retained,changed=pcall(persisted,c,owner)
  if not ok then
   -- No failed preflight ticket may skip the next import/current-state read.
   -- Abort discards authority; it never restores a captured snapshot.
   M.abort_generic_bind(c,ticket);error(retained,0)
  end
  ticket.retained,ticket.changed=retained,changed
 else ticket.retained,ticket.changed=persisted(c,owner)end
 return ticket
end
function M.abort_generic_bind(c,ticket)
 if ticket and binding[c]==ticket then binding[c]=nil end
 M.reset() -- An interrupted bind never restores partial evidence or authority.
end
function M.after_generic_bind(c,ticket)
 if not ticket or binding[c]~=ticket then return false end
 binding[c]=nil;restore_persisted(c,ticket.owner,ticket.retained)
 local a=migrate_next(c,ticket.owner,ticket.next_saved)
 local b=migrate_got(c,ticket.owner,ticket.got_saved)
 if got_participates(c)and owner_ok(ticket.owner)and raw(raw(c,'mog_rank'),'owner')==ticket.owner and raw(raw(c,'step_detection'),'evidence_owner')==ticket.owner then
  if got_manual_current and not rawequal(got_manual_current,c)then got_manual_bindings[got_manual_current]=nil end
  got_manual_current=c
  got_manual_bindings[c]={owner=ticket.owner,rank=raw(c,'mog_rank'),detector=raw(c,'step_detection'),progress=raw(c,'quest_steps'),records=raw(raw(c,'quest_steps'),'progress'),record=raw(raw(raw(c,'quest_steps'),'progress'),'128:3')}
 end
 return a or b or ticket.changed
end
-- A pulse never observes. In-flight calls and observed loading, Off, settings or
-- journal/table changes invalidate authority even without a matching NPC offer.
function M.suspend()M.reset();return false end
local function watch(list,t)
 if type(t)~='table'then return end
 local copy={};local n=0;for k,v in next,t do copy[k]=v;n=n+1 end
 list[#list+1]={value=t,copy=copy,size=n,meta=getmetatable(t)}
end
local function same(a,b)return rawequal(a,b)or type(a)=='number'and type(b)=='number'and a~=a and b~=b end
local function unchanged(list)
 for i=1,#list do local row=list[i];local t=row.value
  if not rawequal(getmetatable(t),row.meta)then return false end
  local n=0;for k,v in next,t do if not same(v,rawget(row.copy,k))then return false end;n=n+1 end
  if n~=row.size then return false end
 end
 return true
end
-- Check seals at every observed lifecycle boundary, not just when an offer
-- arrives. A replaced receipt observed by a scan/bind/unrelated ingress must
-- remain revoked even if its original public object is subsequently restored.
intact=function()
 if not rawequal(M.receipts,receipts)or M.last_time~=last_time or not rawequal(M.anchor,current_anchor)then return false end
 if current_anchor then
  local a=current_anchor
  if not unchanged(anchor_seal)or not rawequal(M.config,a.config)or M.owner~=a.owner or
   not rawequal(raw(a.config,'step_detection'),a.detector)or not rawequal(raw(a.detector,'mode'),a.mode)or raw(a.mode,1)~=a.mode_value or
   not rawequal(raw(a.config,'mog_rank'),a.rank)or raw(a.rank,'owner')~=a.owner or raw(a.detector,'evidence_owner')~=a.owner or
   raw(a.settings,'name')~=a.name or raw(a.settings,'server_id')~=a.id or raw(a.state,'owner')~=a.owner or not rawequal(raw(a.state,'bound_config'),a.config)then return false end
  for _,key in ipairs({'active','completed','saved','seen'})do if not rawequal(raw(a.state,key),a[key])then return false end end
 end
 for _,kind in ipairs({'active','completed'})do
  local r=raw(receipts,kind);local seal=seals[kind]
  if seal then
   if not rawequal(r,seal[1].value)or raw(r,'zone')~=M.zone or not unchanged(seal)then return false end
  elseif r~=nil then return false end
 end
 return true
end
local function anchor(c,state,settings,now)
 if not intact()then M.reset();return nil end
 local name,id=raw(settings,'name'),raw(settings,'server_id')
 local owner=type(name)=='string'and name~=''and integer(id,1,4294967295)and tostring(id)..':'..name or nil
 local e=raw(c,'step_detection');local mode=raw(e,'mode');local value=raw(mode,1)
 if type(c)~='table'or type(state)~='table'or not owner or raw(state,'owner')~=owner or not rawequal(raw(state,'bound_config'),c)or
  raw(e,'evidence_owner')~=owner or raw(raw(c,'mog_rank'),'owner')~=owner or not integer(value,1,2)or not integer(now,0,4102444800)then M.reset();return nil end
 local a={config=c,state=state,settings=settings,owner=owner,name=name,id=id,detector=e,mode=mode,mode_value=value,
  rank=raw(c,'mog_rank'),active=raw(state,'active'),completed=raw(state,'completed'),saved=raw(state,'saved'),seen=raw(state,'seen')}
 for _,key in ipairs({'active','completed','saved','seen'})do if type(a[key])~='table'then M.reset();return nil end end
 if M.last_time~=last_time or last_time and now<last_time then M.reset();return nil end
 if M.anchor then
  for k,v in next,a do if not same(v,raw(M.anchor,k))then M.reset();break end end
 end
 M.config=c;M.owner=owner;M.anchor=a;current_anchor=a;anchor_seal={};watch(anchor_seal,a);last_time=now;M.last_time=now
 return a
end
function M.pulse(c,state,settings,now)
 if busy then M.reset();return false end
 anchor(c,state,settings,now);return false
end
local function snapshot(a)
 local list={};local c,state,e=a.config,a.state,a.detector
 watch(list,M);watch(list,M.rules);watch(list,M.events);watch(list,M.anchor);watch(list,M.receipts);watch(list,raw(M.receipts,'active'));watch(list,raw(M.receipts,'completed'))
 watch(list,c);watch(list,a.settings);watch(list,state);watch(list,a.active);watch(list,a.completed);watch(list,a.saved);watch(list,a.seen)
 watch(list,e);watch(list,a.mode);watch(list,a.rank);watch(list,D);watch(list,J);watch(list,Packet)
 local steps=raw(c,'quest_steps');local progress=raw(steps,'progress');local shares=raw(c,'quest_shares');local sessions=raw(shares,'sessions')
 watch(list,steps);watch(list,progress);watch(list,shares);watch(list,sessions)
 for _,field in ipairs({'observations','manual_overrides','historical_steps'})do
  local rows=raw(e,field);watch(list,rows)
  for _,r in ipairs(M.events)do local row=raw(rows,r.key);watch(list,row);for _,step in ipairs(r.steps)do watch(list,raw(row,step))end end
 end
 for _,r in ipairs(M.events)do
  watch(list,r);watch(list,r.steps);local p=raw(progress,r.key);watch(list,p);watch(list,raw(p,'done'));watch(list,raw(p,'detected'));watch(list,raw(p,'history'));watch(list,raw(sessions,r.key))
 end
 require('die_cast_step_history').watch(c,watch,list)
 return list
end
local function native(core)
 local ok,r=pcall(function()
  local mem=core:GetMemoryManager();local p=mem:GetPlayer();local party=mem:GetParty()
  local name,id,zone=party:GetMemberName(0),party:GetMemberServerId(0),party:GetMemberZone(0)
  local zoning,level=p:GetIsZoning(),p:GetMainJobLevel()
  if type(name)~='string'or name==''or not integer(id,1,4294967295)or not integer(zone,1,511)or zoning~=0 or not integer(level,1,99)then return nil end
  return {owner=tostring(id)..':'..name,zone=zone}
 end)
 return ok and r or nil
end
local function received(a,kind,quest)
 local r=raw(M.receipts,kind);local section=kind=='active'and 128 or 192
 if not rawequal(M.receipts,receipts)or not rawequal(r,raw(receipts,kind))or not seals[kind]or not rawequal(r,seals[kind][1].value)or not unchanged(seals[kind])then return false end
 local receipt_anchor=raw(r,'anchor')
 if type(receipt_anchor)~='table'then return false end
 for k,v in next,a do if not same(v,rawget(receipt_anchor,k))then return false end end
 local data=raw(a[kind],128)
 return type(r)=='table'and rawequal(raw(r,'session'),session)and raw(r,'owner')==a.owner and rawequal(raw(r,'config'),a.config)and
  rawequal(raw(r,'state'),a.state)and rawequal(raw(r,'settings'),a.settings)and raw(r,'zone')==M.zone and
  integer(raw(r,'generation'),1,4294967295)and raw(r,'generation')==raw(a.seen,section)and
  raw(r,'seen_at')<=last_time and type(data)=='string'and #data==16 and raw(r,'data')==data and
  math.floor(data:byte(math.floor(quest/8)+1)/2^(quest%8))%2==(kind=='active'and 1 or 0)
end
local function handle(c,state,event,core,settings,now)
 local e=Packet.read(event)
 if not e then M.reset();return false end
 if e.id==0x00A or e.id==0x00B then M.reset();return false end
 if not intact()then M.reset()end
 if e.id~=0x056 and e.id~=0x032 and e.id~=0x034 then return false end
 local a=anchor(c,state,settings,now);if not a then return false end
 local kind,rule
 if e.id==0x056 then
  if e.size~=40 or e.raw_length~=40 or e.raw_modified_length and e.raw_modified_length~=40 then M.reset();return false end
  local section=u16(e.data,36);if section~=128 and section~=192 then return false end
  kind=section==128 and 'active'or'completed'
  local s=J.new();if not J.ingest(s,e)or raw(a[kind],128)~=s[kind][128]or not integer(raw(a.seen,section),1,4294967295)then M.reset();return false end
 else
  if e.id~=0x032 then return false end
  if e.size~=20 or e.raw_length~=20 or e.raw_modified_length and e.raw_modified_length~=20 then M.reset();return false end
  local s=e.data;if u16(s,14)~=0 or u16(s,18)~=0 then return false end
  for _,r in ipairs(M.events)do
   if u32(s,4)==r.npc and u16(s,8)==r.target_index and u16(s,10)==r.zone and u16(s,12)==r.event and u16(s,16)==r.zone then rule=r;break end
  end
  if not rule then return false end
  local quest=tonumber(rule.key:match(':(%d+)$'))
  if raw(a.saved,128)or not received(a,'active',quest)or not received(a,'completed',quest)then M.reset();return false end
 end
 local ticket=session;local generation=serial;local guards=snapshot(a);local observe=D.observe
 -- All native getters are inside this bounded sample. The final guard is pure
 -- raw Lua state. Sequential native reads are not claimed to be atomic against
 -- arbitrary changes after a getter's last sample.
 local who=native(core)
 if not who or who.owner~=a.owner or rule and who.zone~=rule.zone or
  not rawequal(ticket,session)or generation~=serial or not intact()or not unchanged(guards)then M.reset();return false end
 -- No native read or dynamic eligibility lookup may intervene after this guard.
 if M.zone and who.zone~=M.zone then
  M.reset();if not kind then return false end
  -- This packet is itself a new authenticated receipt in the new native zone;
  -- old-zone authority is discarded before keeping this first fresh section.
  M.config=c;M.owner=a.owner;M.anchor=a;current_anchor=a;anchor_seal={};watch(anchor_seal,a);last_time=now;M.last_time=now
 end
 if kind then
  M.zone=who.zone;serial=serial+1
  local section=kind=='active'and 128 or 192
  M.receipts[kind]={session=session,serial=serial,anchor=a,owner=a.owner,config=c,state=state,settings=settings,zone=who.zone,
   seen_at=now,generation=raw(a.seen,section),data=raw(a[kind],128)}
  receipts=M.receipts;seals[kind]={};watch(seals[kind],M.receipts[kind]);watch(seals[kind],a)
  return false
 end
 return observe(c,rule,now,a.owner)
end
function M.incoming(...)
 if busy then M.reset();return false end
 busy=true;local ok,result=pcall(handle,...);busy=false
 if not ok then M.reset();return false end
 return result
end
return M
