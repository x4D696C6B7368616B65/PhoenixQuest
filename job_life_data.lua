-- Cosmetic, per-main-job milestones. Never used as XP or combat modifiers.
local M={order={'deaths','revivals','bloodwarps'},thresholds={1,5,15,40,100,250,500}}
M.labels={deaths='Deaths',revivals='Confirmed revivals',raises='External Raises (source proved)',reraises='Reraises (source proved)',bloodwarps='Blood warps',unknown='Revival source unknown'}
local motifs={
 {'Warrior','Steel','Vanguard'},{'Monk','Fist','Discipline'},{'White Mage','Mercy','Benediction'},
 {'Black Mage','Ember','Mana'},{'Red Mage','Crimson','Balance'},{'Thief','Shadow','Fortune'},
 {'Paladin','Aegis','Oath'},{'Dark Knight','Dusk','Requiem'},{'Beastmaster','Wild','Kinship'},
 {'Bard','Echo','Ballad'},{'Ranger','Arrow','Horizon'},{'Samurai','Blade','Honor'},
 {'Ninja','Mist','Silence'},{'Dragoon','Lance','Sky'},{'Summoner','Pact','Astral'},
 {'Blue Mage','Azure','Memory'},{'Corsair','Dice','Destiny'},{'Puppetmaster','Thread','Artifice'},
}
local forms={
 deaths={'Fallen %s','%s in the Dust','%s of Scars','Unbroken %s','%s Beyond Defeat','Undying %s','%s Eternal'},
 raises={'%s Recalled','%s Rekindled','%s Restored','%s of Second Chances','Resurgent %s','%s Beyond the Veil','Ever-Rising %s'},
 reraises={'%s Reawakened','%s Self-Renewed','%s Reborn','Returning %s','%s of Renewal','Self-Risen %s','Endless %s'},
 bloodwarps={'%s Homebound','%s Returning','%s of the Hearth','Wayfarer of %s','%s Repatriated','%s of Homecoming','Homeward %s'},
}
function M.title(job,kind,tier)
 local m=motifs[job];local f=forms[kind=='revivals' and 'raises' or kind]
 if not m or not f or not f[tier]then return nil end
 return string.format(f[tier],m[tier%3+1])
end
return M
