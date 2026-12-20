-- Read-only weapon-skill progression and teaching cards.
local D=require('job_tree_ws_data')
local M={data=D,by_job={},picks={}}
local recommended={
 WAR={{'shield_break','Party utility','Lower the enemy\'s evasion so the group can land more hits.'},{'sturmwind','Early damage','A two-hit Great Axe option before Raging Rush.'},{'raging_rush','Great Axe damage','A multi-hit physical option that can crit.'},{'rampage','Axe damage','Use when you can land its five hits reliably.'}},
 MNK={{'combo','Early damage','An early three-hit attack.'},{'raging_fists','Midgame damage','A five-hit Hand-to-Hand attack. Accuracy matters.'},{'asuran_fists','Late multi-hit','Eight hits with TP scaling accuracy; requires the weapon trial.'}},
 WHM={{'moonlight','Party MP','Restore MP to nearby party members instead of dealing damage.'},{'hexa_strike','Club damage','A six-hit attack that can crit. Use when melee is safe.'},{'spirit_taker','Personal MP','A Staff hit that turns damage into MP for you.'}},
 BLM={{'starlight','Personal MP','Restore your own MP with a Club; no melee hit required.'},{'spirit_taker','Personal MP','A Staff hit that turns damage into MP for you. It can miss.'}},
 RDM={{'fast_blade','Early sword','A two-hit physical option for early melee.'},{'spirits_within','HP-based damage','Use when your HP is high. More TP increases the damage.'},{'savage_blade','Sword closer','A later two-hit sword option, with Fragmentation for party chains.'},{'evisceration','Dagger damage','Five hits with more critical hit chance at higher TP.'}},
 THF={{'fast_blade','Before Viper Bite','An early Sword option. At THF 15, put Sneak Attack on its first hit.'},{'combo','Early alternative','Use if leveling Hand-to-Hand. Sneak Attack boosts the first hit, not all three.'},{'viper_bite','Core leveling burst','Two times attack for this weapon skill, not two times final damage. Stacks with Sneak and Trick Attack.'},{'dancing_edge','Unstacked damage','A five-hit option when your accuracy is good. Can still close on Scission.'},{'shark_bite','Stacked burst / Light','Put SATA on the strong first hit. Pair with a Fusion opener for Light.'},{'evisceration','Crit damage / Darkness','Five hits and TP-based critical hit chance. Pair with a Distortion opener for Darkness.'}},
 PLD={{'flat_blade','Utility','Try it to stun an enemy and interrupt a dangerous action.'},{'spirits_within','HP-based damage','Strongest at high HP. Extra TP increases damage.'},{'swift_blade','Darkness closer','Use with a Distortion opener, not just because it is your newest sword skill.'}},
 DRK={{'sturmwind','Early damage','A two-hit Great Axe option at low levels.'},{'guillotine','Scythe damage','Four hits and a chance to Silence.'},{'spinning_slash','Great Sword closer','Fragmentation closes Light after a Fusion opener.'},{'cross_reaper','Scythe closer','Distortion can close Darkness after Gravitation.'}},
 BST={{'smash_axe','Utility','A chance to stun an enemy. Useful when fighting alongside a pet.'},{'rampage','Axe damage','Five hits with TP-based critical hit chance.'},{'mistral_axe','Light partner','Fusion property. Use it with a Fragmentation partner.'}},
 BRD={{'viper_bite','Single-target dagger','High attack multiplier for an early physical dagger option.'},{'evisceration','Late dagger damage','Five hits with TP-based critical hit chance.'},{'spirit_taker','Personal MP','A Staff option if you need MP and can safely melee.'}},
 RNG={{'sidewinder','Bow burst','High damage when it lands. Ranged accuracy matters; more TP improves accuracy.'},{'slug_shot','Gun / crossbow burst','The marksmanship counterpart to Sidewinder. More TP improves accuracy.'},{'arching_arrow','Bow chain option','Fusion partner for Light with Fragmentation.'}},
 SAM={{'tachi_enpi','Early chain tool','Two hits and two opening properties: Transfixion and Scission.'},{'tachi_yukikaze','Utility / chain','Physical attack that can Blind and supplies Induration or Detonation.'},{'tachi_gekko','Distortion / burst','A one-hit attack with an attack bonus and Distortion for Darkness chains.'},{'tachi_kasha','Fusion / Light','A trial unlock that supplies Fusion. Pair with Fragmentation for Light.'}},
 NIN={{'blade_retsu','Early control','Two hits with a chance to Paralyze.'},{'blade_jin','Katana damage','A three-hit physical attack with TP-based critical hit chance.'},{'blade_ten','Gravitation / Darkness','Use after a Distortion opener to close Darkness.'}},
 DRG={{'penta_thrust','Polearm damage','Five hits. Good accuracy helps more of them land.'},{'wheeling_thrust','Fusion partner','A one-hit option that ignores some defense. Open for Shark Bite to make Light.'},{'impulse_drive','Gravitation closer','A two-hit weapon-trial option. Use after Distortion for Darkness.'}},
 SMN={{'starlight','Personal MP','Use a Club to restore your own MP.'},{'spirit_taker','Personal MP','A Staff hit that turns damage into MP; it can miss.'}},
 BLU={{'vorpal_blade','Sword damage','Four hits with TP-based critical hit chance.'},{'savage_blade','Sword closer','Fragmentation and higher first-hit damage with more TP.'},{'moonlight','Party MP','A Club option for restoring MP to nearby party members.'}},
 COR={{'slug_shot','Marksmanship damage','A ranged burst option. More TP improves accuracy.'},{'detonator','Marksmanship chain','A trial unlock that supplies Fusion for a Light chain.'},{'evisceration','Melee alternative','A five-hit dagger option for fights where shooting is not the plan.'}},
 PUP={{'combo','Early melee','A three-hit Hand-to-Hand option for the master.'},{'raging_fists','Midgame melee','Five hits for the master. Accuracy matters.'},{'dragon_kick','Fragmentation partner','Pair with Fusion to make Light. This is a master skill, not an automaton skill.'}},
}
local notes={
 viper_bite='Can Poison. Extra TP lengthens Poison, not the base hit. With THF main, Sneak Attack adds DEX and Trick Attack adds AGI to the first hit. Those are separate from the weapon skill\'s own modifiers.',
 dancing_edge='Sneak Attack and Trick Attack bonuses affect the first hit, not every hit.',
 evisceration='Start Cloak and Dagger with Jakoh Wahcondalo in Kazham (J-9). Dagger of Trials requires Lv 71; you also need 230 Dagger skill.',
 spirits_within='Damage starts at 6.25% / 18.75% / 46.875% of current HP at 1,000 / 2,000 / 3,000 TP, before target adjustments.',
 starlight='Restores your own MP. Higher Club skill and TP raise the amount.',
 moonlight='Restores MP to nearby party members. Higher Club skill and TP raise the amount.',
 spirit_taker='Turns damage dealt into MP for you. If you miss, there is no MP gain.',
 energy_steal='Drains MP from the enemy rather than dealing normal HP damage.',
 energy_drain='Drains MP from the enemy rather than dealing normal HP damage.',
}
M.notes=notes
function M.mods(r)
 if r==D.rows.spirits_within then return 'Current HP' end
 if r==D.rows.starlight or r==D.rows.moonlight then return 'Club skill and TP' end
 if r==D.rows.energy_steal or r==D.rows.energy_drain then return 'MP drain formula' end
 return r.stats and table.concat(r.stats,'  /  ') or 'No attribute modifier'
end
function M.summary(r)
 local parts={}
 if r==D.rows.starlight or r==D.rows.moonlight then parts[1]='MP recovery'
 elseif r==D.rows.energy_steal or r==D.rows.energy_drain then parts[1]='MP drain'
 elseif r==D.rows.spirits_within then parts[1]='HP-based damage'
 else
  if r.hits>0 then parts[#parts+1]=r.hits..(r.hits==1 and ' hit' or ' hits') end
  if r.mode then parts[#parts+1]=r.mode end
 end
 if r.aoe then parts[#parts+1]='Area effect' end
 return table.concat(parts,'  /  ')
end
function M.gate(r,job,level)
 local earliest=r.min[job:lower()]
 if not earliest then return nil end
 local gate=D.weapons[r.weapon]..' skill '..r.skill..'  /  Lv '..earliest..'+'
 if r.quest then gate=gate..' + quest' end
 if level and level<earliest then return gate..'  /  Later',true end
 return gate,false
end
for k,row in pairs(D.rows)do
 row.key=k
 for j in pairs(row.min)do
  local job=j:upper()
  M.by_job[job]=M.by_job[job] or {}
  local weapons=M.by_job[job]
  weapons[row.weapon]=weapons[row.weapon] or {}
  table.insert(weapons[row.weapon],row)
 end
end
for job,weapons in pairs(M.by_job)do
 for _,rows in pairs(weapons)do
  table.sort(rows,function(a,b)return a.skill==b.skill and a.name<b.name or a.skill<b.skill end)
 end
 M.picks[job]={}
 for _,rec in ipairs(recommended[job] or {})do
  local row=assert(D.rows[rec[1]],rec[1]);assert(row.min[job:lower()],job..':'..rec[1])
  M.picks[job][#M.picks[job]+1]={row=row,tag=rec[2],why=rec[3]}
 end
end
return M
