local H=require('mog_house_progress')
local M={}
local function save(i,ctx,key,action,value)
 if H.edit(ctx,key,action,value,os.time())then ctx.save()else i.TextWrapped('Character changed or unavailable; no note was saved.')end
end
local function clock(i,n,phase,label)
 if not n or not H.valid_time(n[phase])then i.TextWrapped(label..': not recorded; start time unknown.');return end
 local due=H.deadline(n,phase)
 i.TextWrapped(label..': your confirmation '..os.date('%b %d %H:%M',n[phase])..' (local time).')
 if due then
  local now=os.time()
  i.TextWrapped(now>=due and 'Reference wait elapsed -> zone and check Moogle. Not proof of eligibility/completion.'or 'Reference check in '..require('wait_timers').countdown(due-now)..'. Server timing unverified.')
 elseif phase=='placed'and n.branch=='era'then
  i.TextWrapped('Periodic window: keep the bed installed through the next conquest tally. Tally time not observed; no countdown.')
 else i.TextWrapped('Server wait branch unknown; no deadline calculated.')end
end
function M.draw(i,ctx,open_quest)
 i.TextWrapped('Mog House | Mog Safe upgrades and Moghancements')
 i.TextWrapped('Active effect: not verified. Check it in game; the suggestions below are reference guidance, not a reading of your current effect. Ownership is not placement or activation.')
 if i.CollapsingHeader('Crafting: useful / not useful##mog_house_craft')then
  i.TextWrapped('Matching craft: +1 effective skill. Useful near recipe/HQ thresholds; not permanent skill or guaranteed success/HQ.')
  i.TextWrapped('Matching crystal element: reduces ingredient-loss chance on failed synths by 10 percentage points. Does not prevent the synth failing; does not improve HQ.')
  i.TextWrapped('Desynthesis: +4 percentage points to each applicable skill success check; not a guaranteed overall +4-point gain on multi-skill recipes or a normal-synthesis bonus.')
  i.TextWrapped('Gardening/Experience/storage effects are not general crafting bonuses. Keep them when that is your goal; otherwise they may replace the craft effect you want.')
  i.TextWrapped('Only one effect: first-floor placed furniture in Safe/Safe 2 contributes. Highest TOTAL element wins; a tied element total gives no effect. Within that element the strongest single furnishing decides the effect. More copies do not stack +1 craft skill.')
  if i.CollapsingHeader('Matching craft furnishings##mog_house_craft_items')then
   i.TextWrapped('Reference guild catalog: Veteran rank / 150,000 guild points. Your eligibility, balance and deployed availability are not checked.')
   i.TextWrapped('Woodworking -> Drawing Desk | Earth 9')
   i.TextWrapped('Smithing -> Mastersmith Anvil | Fire 9')
   i.TextWrapped("Goldsmithing -> Stack of Fool's Gold | Light 9")
   i.TextWrapped('Clothcraft -> Gilt Tapestry | Earth 9')
   i.TextWrapped('Leathercraft -> Golden Fleece | Ice 9')
   i.TextWrapped("Bonecraft -> Drogaroga's Fang | Dark 9")
   i.TextWrapped('Alchemy -> Copy of Emeralda | Lightning 9')
   i.TextWrapped('Cooking -> Cordon Bleu Cooking Set | Wind 9')
   i.TextWrapped('Element/number is furniture aura, NOT extra skill. Each gives the matching +1 effect only when selected. Signboards map to the same base effects here, not an additive +2; purchase is era-gated.')
  end
  if i.CollapsingHeader('Furniture that can replace your craft effect##mog_house_conflicts')then
   i.TextWrapped('If Ice dominates: Bronze Bed (Ice 10, Experience) beats Golden Fleece (Ice 9, Leathercraft). If Lightning dominates: Noble\'s Bed (Lightning 12, Experience) beats Copy of Emeralda (Lightning 9, Alchemy).')
   i.TextWrapped('If Earth dominates: Gilt Tapestry, Drawing Desk and Oak Table each have aura 9. Their equal-aura tie selects Clothcraft over Woodworking over Gardening in this source. You do not receive all three.')
   i.TextWrapped('These examples assume no stronger competing furnishing. Highest elemental total still decides which element participates; adding several small pieces can change that winner.')
  end
  i.TextWrapped('Recheck after adding a quest bed or other furniture. Modern +5 stalls are not assumed available. Reference rules, not a reading of your current effect or server settings.')
 end
 if i.CollapsingHeader('Gardening focus##mog_house_garden')then
  i.TextWrapped('Gardening Moghancement extends wilt-care grace by 36 Vana\'diel days in the reference source. It does not directly increase harvest quantity or replace examining/feeding.')
  i.TextWrapped('Gardening candidates: Water Cask | Water 2; Workbench | Earth 6; Maple Table | Earth 8; Oak Table | Earth 9. Choose for your room\'s dominant element, then check the actual effect.')
  i.TextWrapped('All give the SAME wilt-grace bonus when selected; higher aura is not extra care time. Water Cask is also directly covered by a source regression test. Availability/cost is not checked.')
  i.TextWrapped('Earth warning: Drawing Desk or Gilt Tapestry can beat Oak Table at equal aura 9. A craft-focused setup may therefore replace Gardening rather than stack with it.')
  i.TextWrapped('Aim for the Gardening effect, then verify it in game after changing furniture. It competes with craft and Experience effects: only one Moghancement is selected.')
  i.TextWrapped('Optional pot/day/moon/aura harvest settings are off in source defaults; deployed settings unknown. Aura harvest strength is a separate mechanic from the active Moghancement and can change which output you get, not guarantee more of your target. No yield bonus is assumed.')
 end
 if i.CollapsingHeader('XP-loss focus##mog_house_xp')then
  i.TextWrapped('Experience Moghancement retains an extra 5% of normal death loss, not +5% XP earned. Do not assume the same benefit for forced losses or after Raise.')
  i.TextWrapped('Experience candidates: Bronze Bed | Ice 10; Mahogany Bed | Light 6; Noble\'s Bed | Lightning 12. All give the same retention bonus when selected; stronger aura does not mean more XP saved.')
  i.TextWrapped('These quest beds can be useful for XP protection but compete with crafting/gardening. Check the active effect after installing one.')
  i.TextWrapped('Useful when death-loss protection is your priority; it is not a crafting or gardening bonus and can replace those effects.')
 end
 if not i.CollapsingHeader('Mog Safe expansion checks##mog_house_beds')then return end
 local draw_config,draw_state,draw_owner=ctx.config,ctx.state,ctx.state and ctx.state.owner
 local function change(key,action,value)
  if ctx.config~=draw_config or ctx.state~=draw_state or not ctx.state or ctx.state.owner~=draw_owner then
   i.TextWrapped('Character changed; reopen this section before recording a note.');return
  end
  save(i,ctx,key,action,value)
 end
 local observed=H.beds(ctx)
 i.TextWrapped('Bed flags below are from the last validated inventory scan (up to 60s old), not a placement timestamp. Check Layout after changing furniture. No quest steps are completed here.')
 for index,r in ipairs(H.rows)do
  local suffix='##mh_'..r.key
  if i.CollapsingHeader(r.bed_name..' -> '..r.name..suffix)then
   i.TextWrapped('Home-nation fame '..r.fame..(index>1 and '; complete the previous expansion first.'or '.'))
   i.TextWrapped('Exact requested trade: '..r.pair..'. Trade once only after acceptance; repeating it can consume another pair and reset the wait.')
   local b=observed and observed[r.bed]
   if not b then i.TextWrapped('Owned / placed: unknown.')
   else
    i.TextWrapped('Owned in observed bags: '..tostring(b.owned or 0)..' (unavailable bags may be missing).')
    i.TextWrapped('First-floor placed: '..(b.unknown and 'unknown / incomplete scan' or tostring(b.placed))..' | Second-floor observed: '..b.second)
   end
   i.TextWrapped('Recommended route: first floor of your own home-nation Mog House, then leave and return. Floor flags alone do not prove quest eligibility. Ownership alone does not start the offer wait. Removing/replacing the bed restarts placement timing; moving it does not.')
   if open_quest and i.Button('Open existing quest guide'..suffix)then open_quest(r.key)end
   local n=H.writable(ctx)and H.note(ctx.config,r.key)or nil
   clock(i,n,'placed','Placement note');clock(i,n,'handover','Handover note')
   if i.CollapsingHeader('My confirmations / wait branch'..suffix)then
    i.TextWrapped('Manual notes only. Clear placement notes if you remove/reinstall the bed. Record NOW only immediately after the named action, not for an old placement or old trade. Unknown branch is the default; selecting a branch is your choice, not server detection.')
    if H.writable(ctx)then
     for _,v in ipairs({{'unknown','Unknown'},{'base','Base: >60 seconds'},{'era','Era: conquest / Japan midnight'}})do
      if i.RadioButton(v[2]..suffix,((n and n.branch)or 'unknown')==v[1])then change(r.key,'branch',v[1])end
     end
     if i.Button('I just placed this bed on floor 1, before acceptance'..suffix)then change(r.key,'placed')end
     if i.Button('I just finished the accepted trade scene'..suffix)then change(r.key,'handover')end
     if i.Button('Clear my timing notes'..suffix)then change(r.key,'clear')end
     if n and n.undo and i.Button('Undo last note change'..suffix)then change(r.key,'undo')end
    else i.TextWrapped('Notes unavailable until your character is loaded.')end
    i.TextWrapped('Return after the wait and after zoning. Offer/reminder dialogue can require another zone. A timer expiring never confirms the quest is done. If the action was earlier, use the existing guide wait controls to record your own remaining-time estimate.')
   end
  end
 end
end
return M
