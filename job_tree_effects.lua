-- Short, original descriptions of Phoenix's 75-cap job milestones.
-- Source: https://github.com/phoenixffxi/Phoenix/tree/bad97fd68132cbece5083f75a51b892dc6915b28
-- data/traits.yaml, data/merits.yaml, battleutils.cpp and the job/ability scripts.
-- These describe the effect itself, not a player's equipped gear, merits or final stats.
local M={}
local traits={
    ['Accuracy Bonus']='Raises melee and ranged accuracy so more of your attacks land.',
    ['Alertness']='Listed as a Ranger trait, but Phoenix does not give it a confirmed effect.',
    ['Assassin']='Makes a properly lined-up Trick Attack land as a critical hit even without Sneak Attack.',
    ['Attack Bonus']='Raises physical attack, which can increase the damage of your hits.',
    ['Auto Refresh']='Restores 1 MP every 3 seconds without casting a spell.',
    ['Auto Regen']='Restores 1 HP every 3 seconds without casting a spell.',
    ['Clear Mind']='Restores more MP each time you recover MP while resting.',
    ['Conserve MP']='Sometimes makes a spell cost less MP than normal.',
    ['Counter']='Sometimes strikes back and avoids the incoming melee hit.',
    ['Defense Bonus']='Raises defense, which helps reduce physical damage taken.',
    ['Divine Veil']='Use Divine Seal before a status-removal spell to apply it to nearby party members too.',
    ['Evasion Bonus']='Raises evasion so more enemy attacks miss you.',
    ['Gilfinder']='Increases gil from defeated enemies that drop gil.',
    ['Kick Attacks']='Can add a kick to an attack round when fighting hand-to-hand.',
    ['Magic Attack Bonus']='Raises the damage of your offensive magic.',
    ['Magic Defense Bonus']='Reduces the damage you take from magic.',
    ['Martial Arts']='Reduces the time between attacks when fighting bare-handed or with a hand-to-hand weapon.',
    ['Max HP Boost']='Raises your maximum HP.',
    ['Max MP Boost']='Raises your maximum MP.',
    ['Rapid Shot']='Sometimes shortens the time it takes to fire or throw a ranged attack.',
    ['Resist Bind']='Helps you resist Bind, which stops you from moving.',
    ['Resist Blind']='Helps you resist Blind, which makes your attacks miss more often.',
    ['Resist Gravity']='Helps you resist Gravity, which reduces movement speed and evasion.',
    ['Resist Paralyze']='Helps you resist Paralysis, which can make your actions fail.',
    ['Resist Petrify']='Helps you resist Petrification, which prevents you from acting.',
    ['Resist Poison']='Helps you resist Poison, which drains HP over time.',
    ['Resist Silence']='Helps you resist Silence, which prevents spellcasting.',
    ['Resist Sleep']='Helps you resist Sleep, which prevents actions until you wake.',
    ['Resist Slow']='Helps you resist Slow, which increases the time between attacks.',
    ['Resist Virus']='Helps you resist effects in the Disease family, which interfere with recovery.',
    ['Shield Mastery']='Gain extra TP on a shield block. A blocked hit is less likely to interrupt a spell.',
    ['Stealth']='Listed as a Ninja trait, but Phoenix does not give it a confirmed effect.',
    ['Store TP']='Gain more TP from the same hit, so weapon skills become ready sooner.',
    ['Subtle Blow']='Enemies gain less TP when you hit them, so they can use special moves less often.',
    ['Treasure Hunter']='Improves the chance that a monster drops items; it does not guarantee a drop.',
    ['Zanshin']='Sometimes gives you a follow-up swing after missing a melee attack.',
    ['Aggressive Aim']='Adds ranged accuracy while Aggressor is active.',
    ['Ambush']='Raises melee and ranged accuracy when attacking from behind the enemy.',
    ['Assimilation']='Increases the points available for setting Blue Magic spells.',
    ['Aura Steal']='Steal can remove a beneficial effect and sometimes give that effect to you.',
    ['Beast Affinity']='Raises the maximum level your summoned jug pets can reach.',
    ['Beast Healer']='Makes the regeneration from Reward more effective.',
    ['Desperate Blows']='Speeds up attacks with a two-handed weapon while Last Resort is active.',
    ['Empathy']='Spirit Link copies some of your beneficial effects to your wyvern.',
    ['Enchainment']='Gives physical Blue Magic more effective TP while Chain Affinity is active.',
    ['Fine Tuning']='Improves your automaton\'s accuracy, evasion and magic defense.',
    ['Guardian']='Helps you hold onto enemy attention while Sentinel is active.',
    ['Ikishoten']='Gives additional TP to attacks that connect because of Zanshin.',
    ['Invigorate']='Chakra also restores HP over time.',
    ['Iron Will']='Rampart makes it harder for incoming hits to interrupt your spells.',
    ['Loaded Deck']='Makes Random Deal more likely to pick an ability that is on cooldown.',
    ['Muted Soul']='You generate less enemy attention while Souleater is active.',
    ['Ninja Tool Expertise']='Sometimes lets you cast Ninjutsu without consuming a tool.',
    ['Optimization']='Improves your automaton\'s attack, defense and magic attack.',
    ['Overwhelm']='Increases weapon skill damage when facing the enemy from the front.',
    ['Penance']='Chi Blast reduces how much TP the enemy gains for a time.',
    ['Recycle']='Sometimes saves the ammunition you just fired.',
    ['Savagery']='Warcry also grants bonus TP for calculating weapon skill effects. It does not fill your TP bar.',
    ['Snapshot']='Reduces the time spent aiming a ranged attack.',
    ['Strafe']='Makes your wyvern\'s breath effects more likely to land.',
    ['Winning Streak']='Makes Phantom Roll bonuses last longer.',
}
local killers={
    Amorph='amorphs, such as slimes and worms',Aquan='aquatic monsters',Arcana='arcana, such as bombs and pots',
    Beast='beasts',Bird='birds',Demon='demons',Dragon='dragons',Lizard='lizards',Plantoid='plant monsters',
    Undead='undead',Vermin='vermin, such as insects',
}
local cast={10,15,20}
local dw={10,15,25,30}
function M.trait(name,rank)
    if name=='Fast Cast' then
        local v=cast[rank]
        if v then return ('Spells take %d%% less time to cast. You can cast the same spell again %g%% sooner.'):format(v,v/2) end
    elseif name=='Dual Wield' then
        local v=dw[rank]
        if v then return ('Lets you equip two one-handed weapons. With both equipped, the delay between attacks is %d%% shorter.'):format(v) end
    elseif name=='Double Attack' then
        return 'Gives melee attacks a chance to swing twice instead of once.'
    elseif name=='Triple Attack' then
        return 'Gives melee attacks a chance to swing three times instead of once.'
    end
    local family=name:match('^(.+) Killer$')
    if family and killers[family] then
        return 'When fighting '..killers[family]..', some of their attacks may fail because you intimidate them.'
    end
    return traits[name]
end

local abilities={
    ['Aggressor']='Raises melee accuracy but lowers evasion.',
    ['Ancient Circle']='Helps your party fight dragons and sometimes intimidate them.',
    ['Angon']='Throws an angon to lower an enemy\'s defense. Requires Angon ammunition.',
    ['Arcane Circle']='Helps your party fight arcana and sometimes intimidate them.',
    ['Assassin\'s Charge']='Makes your next melee attack strike three times.',
    ['Assault']='Commands your avatar to attack the selected enemy.',
    ['Azure Lore']='Strengthens Blue Magic while active, including physical spells that scale with TP.',
    ['Barrage']='Fires several shots during your next ranged attack.',
    ['Blade Bash']='Strikes with your weapon, can stun, and can inflict Plague to drain the enemy\'s TP over time.',
    ['Blood Pact: Rage']='Orders your avatar to use a damaging Blood Pact.',
    ['Blood Pact: Ward']='Orders your avatar to use a Blood Pact that heals, protects or weakens enemies.',
    ['Boost']='Builds up attack power for your next hit or Chi Blast.',
    ['Burst Affinity']='Lets your next magical Blue Magic spell Magic Burst after a skillchain.',
    ['Camouflage']='Makes enemies that detect by sight less likely to notice you.',
    ['Chain Affinity']='Lets your next physical Blue Magic spell join a skillchain.',
    ['Chakra']='Restores your HP and removes some status ailments, including Poison and Blind.',
    ['Chivalry']='Converts your TP into MP.',
    ['Chi Blast']='Deals ranged damage without a weapon or ammunition. Boost strengthens it.',
    ['Cover']='Stand between an ally and the enemy to take some of the ally\'s physical hits for them.',
    ['Counterstance']='Raises the chance to counter melee attacks but greatly lowers defense.',
    ['Dark Seal']='Improves the accuracy of your next dark magic spell.',
    ['Dark Shot']='Can remove a beneficial effect from the enemy and strengthen an existing dark effect such as Bio.',
    ['Deactivate']='Dismisses your automaton.',
    ['Deep Breathing']='Strengthens your wyvern\'s next breath. An offensive breath is also more likely to land.',
    ['Devotion']='Spends some of your HP to restore an ally\'s MP.',
    ['Diabolic Eye']='Raises accuracy but temporarily lowers your maximum HP.',
    ['Dismiss']='Dismisses your wyvern.',
    ['Dodge']='Temporarily raises evasion.',
    ['Eagle Eye Shot']='Fires one powerful ranged attack using your equipped ranged weapon.',
    ['Fealty']='Greatly improves resistance to several harmful status effects for a short time.',
    ['Feint']='Your next successful melee hit greatly lowers the enemy\'s evasion.',
    ['Feral Howl']='Inflicts Terror, briefly preventing the enemy from acting.',
    ['Fight']='Orders your beast pet to attack the selected enemy.',
    ['Flashy Shot']='Your next ranged attack ignores the usual damage penalty against higher-level enemies, but draws more attention.',
    ['Focus']='Temporarily raises melee accuracy.',
    ['Fold']='Removes a Bust or roll effect you applied, making room for a new roll.',
    ['Formless Strikes']='Makes your melee swings deal nonphysical damage. It does not change weapon skills.',
    ['Gauge']='Checks how difficult the monster would be to charm.',
    ['Hasso']='With a two-handed weapon, boosts strength, accuracy and attack speed. Spells take longer to cast and recast.',
    ['Heel']='Calls your beast pet back to you.',
    ['Hide']='Makes you invisible and can help lose enemies that track by sight.',
    ['High Jump']='Attacks and sheds some of the enemy\'s attention.',
    ['Holy Circle']='Helps your party fight undead and sometimes intimidate them.',
    ['Invincible']='Prevents most physical damage for a short time. It does not protect you from spells.',
    ['Jump']='Leaps in to strike the enemy.',
    ['Killer Instinct']='Shares the active beast pet\'s killer effect with nearby party members.',
    ['Leave']='Releases your current beast pet.',
    ['Light Shot']='Can put an enemy to sleep or strengthen an existing light effect. Use it after Dia to increase Dia\'s defense reduction.',
    ['Mantra']='Temporarily raises the maximum HP of nearby party members.',
    ['Martyr']='Spends some of your HP to heal an ally.',
    ['Mighty Strikes']='Makes your melee attacks critical hits while active.',
    ['Mijin Gakure']='Sacrifices yourself to deal damage based on your HP.',
    ['Mug']='Attempts to steal gil from the enemy.',
    ['Nightingale']='Shortens song casting and recast times.',
    ['Perfect Dodge']='Lets you evade most physical attacks for a short time. It does not evade spells.',
    ['Pet Commands']='Opens commands for your active beast pet.',
    ['Rampart']='Raises defense and gives nearby party members a shield against magic damage.',
    ['Release']='Dismisses your current avatar.',
    ['Retreat']='Calls your avatar back and stops it attacking.',
    ['Retrieve']='Calls your automaton back and stops it attacking.',
    ['Role Reversal']='Swaps your current HP with your automaton\'s, up to each of your maximums.',
    ['Scavenge']='Searches for items based on where you are, including ammunition in some areas.',
    ['Seigan']='With a two-handed weapon, makes Third Eye better at avoiding repeated hits. Spells take longer to cast and recast.',
    ['Sentinel']='Reduces damage from physical hits and makes your actions draw more enemy attention.',
    ['Shield Bash']='Strikes with your shield and can stun the enemy.',
    ['Shadowbind']='Pins the enemy in place. It can still attack or cast if you stay in range.',
    ['Shikikoyo']='Gives your party member the TP you have above 1,000.',
    ['Sic']='Tells your beast pet to use a special move when it has enough TP.',
    ['Sange']='Uses up shadows to add extra throws to your next ranged attack.',
    ['Sneak Attack']='Strike from behind the enemy to make the next melee hit a critical hit.',
    ['Snake Eye']='Makes your next roll or Double-Up die land on 1 under normal conditions.',
    ['Spirit Surge']='Absorbs your wyvern to strengthen you and changes what your jumps do.',
    ['Stay']='Tells your beast pet to stop and wait in place.',
    ['Steal']='Attempts to take an item from the enemy.',
    ['Stealth Shot']='Your next ranged attack draws less enemy attention.',
    ['Super Jump']='Avoids attacks while airborne and clears most of your enemy attention.',
    ['Tame']='Attempts to calm a monster and make it stop attacking you.',
    ['Tomahawk']='Throws a tomahawk to weaken the enemy\'s special damage resistances.',
    ['Troubadour']='Makes songs last longer, but they take longer to sing.',
    ['Unlimited Shot']='Your next ranged attack does not consume ammunition.',
    ['Ventriloquy']='Swaps the enemy\'s attention between you and your automaton.',
    ['Warcry']='Raises the attack of nearby party members.',
    ['Warding Circle']='Helps your party fight demons and sometimes intimidate them.',
    ['Warrior\'s Charge']='Makes your next melee attack strike twice.',
    ['Weapon Bash']='Strikes with your two-handed weapon and can stun the enemy.',
}
local shot={Fire='fire',Ice='ice',Wind='wind',Earth='earth',Thunder='lightning',Water='water'}
function M.ability(name)
    local element=name:match('^(%a+) Shot$')
    if element and shot[element] then
        return 'Deals '..shot[element]..' damage and can strengthen an existing effect of that element.'
    end
    element=name:match('^(%a+) Maneuver$')
    if element then
        return ('Improves %s attachments and guides your automaton\'s choices. Repeated maneuvers can overload it.'):format(element:lower())
    end
    return abilities[name]
end

-- The same roll is available at different strengths depending on the dice.
local rolls={
    ['Beast Roll']='Raises pet attack.',
    ['Chaos Roll']='Raises physical attack.',
    ['Choral Roll']='Makes it harder for hits to interrupt party members\' spells.',
    ['Corsair\'s Roll']='Increases experience earned from defeating enemies.',
    ['Drachen Roll']='Raises pet magic attack and magic accuracy.',
    ['Evoker\'s Roll']='Restores MP to party members over time.',
    ['Fighter\'s Roll']='Raises the chance of striking twice in a melee attack.',
    ['Gallant\'s Roll']='Returns some physical damage to the enemy that dealt it.',
    ['Healer\'s Roll']='Restores more MP while resting.',
    ['Hunter\'s Roll']='Raises melee and ranged accuracy.',
    ['Magus\'s Roll']='Reduces magic damage the party takes.',
    ['Monk\'s Roll']='Enemies gain less TP from the party\'s hits.',
    ['Ninja Roll']='Raises evasion.',
    ['Puppet Roll']='Raises pet melee and ranged accuracy.',
    ['Rogue\'s Roll']='Raises critical hit rate.',
    ['Samurai Roll']='Grants more TP per hit, so weapon skills are ready sooner.',
    ['Warlock\'s Roll']='Makes spells more likely to land.',
    ['Wizard\'s Roll']='Raises magic damage dealt.',
}
local pacts={
    ['Aerial Armor']='Gives nearby party members Blink shadows that can absorb attacks.',
    ['Axe Kick']='Delivers a physical kick to one enemy.',
    ['Barracuda Dive']='Deals physical damage to one enemy.',
    ['Burning Strike']='Deals physical damage to one enemy.',
    ['Camisado']='Deals physical damage to one enemy.',
    ['Chaotic Strike']='Strikes three times and can stun.',
    ['Claw']='Deals physical damage to one enemy.',
    ['Crescent Fang']='Deals a physical hit that can paralyze the enemy.',
    ['Crimson Howl']='Raises the physical attack of nearby party members.',
    ['Double Punch']='Strikes one enemy twice.',
    ['Double Slap']='Strikes one enemy twice.',
    ['Dream Shroud']='Raises nearby allies\' magic attack and magic defense. Their strengths change with Vana\'diel time.',
    ['Earthen Ward']='Gives nearby party members Stoneskin to absorb damage.',
    ['Eclipse Bite']='Bites one enemy up to three times.',
    ['Ecliptic Growl']='Raises party attributes. Which stats get the bigger boost depends on the moon phase.',
    ['Ecliptic Howl']='Raises party accuracy and evasion. The amounts depend on the moon phase.',
    ['Flaming Crush']='Combines physical hits with fire damage against one enemy.',
    ['Frost Armor']='Gives nearby allies Ice Spikes that damage melee attackers.',
    ['Geocrush']='Deals earth damage and can stun the enemy.',
    ['Glittering Ruby']='Raises one randomly chosen attribute for nearby allies.',
    ['Hastega']='Speeds up attacks and spell recasts for nearby party members.',
    ['Healing Ruby']='Restores one party member\'s HP.',
    ['Healing Ruby II']='Restores HP to nearby party members.',
    ['Lightning Armor']='Gives nearby allies Shock Spikes that damage melee attackers.',
    ['Lunar Cry']='Lowers enemy accuracy and evasion. The amounts depend on the moon phase.',
    ['Lunar Roar']='Removes beneficial effects from nearby enemies.',
    ['Megalith Throw']='Hits an enemy at range and can slow its attacks.',
    ['Meteorite']='Deals light damage to one enemy.',
    ['Moonlit Charge']='Deals physical damage and can blind the enemy.',
    ['Mountain Buster']='Deals a powerful physical hit to one enemy.',
    ['Nether Blast']='Deals dark breath damage to one enemy.',
    ['Nightmare']='Puts nearby enemies to sleep and damages them over time with Bio.',
    ['Noctoshield']='Gives nearby allies Phalanx, taking a flat amount off incoming hits.',
    ['Poison Nails']='Deals physical damage and can poison the enemy.',
    ['Predator Claws']='Strikes one enemy up to three times.',
    ['Punch']='Deals a physical hit to one enemy.',
    ['Rock Buster']='Deals physical damage and can stop the enemy from moving.',
    ['Rock Throw']='Deals physical damage at range and can slow the enemy\'s attacks.',
    ['Rolling Thunder']='Adds lightning damage to nearby allies\' melee attacks.',
    ['Ruinous Omen']='Listed as an Astral Flow pact; Phoenix does not implement its effect.',
    ['Rush']='Strikes one enemy up to five times.',
    ['Shining Ruby']='Raises defense and reduces magic damage for nearby party members.',
    ['Shock Strike']='Deals a physical hit and can stun the enemy.',
    ['Sleepga']='Puts nearby enemies to sleep.',
    ['Slowga']='Makes nearby enemies attack less often.',
    ['Somnolence']='Deals dark damage and can slow the enemy\'s movement.',
    ['Spinning Dive']='Deals a powerful physical hit to one enemy.',
    ['Spring Water']='Heals nearby party members and can remove one status ailment from each.',
    ['Tail Whip']='Hits the enemy and can reduce its movement speed.',
    ['Thunderspark']='Deals lightning damage to nearby enemies and can paralyze them.',
    ['Ultimate Terror']='Listed as a Ward pact; Phoenix does not implement its effect.',
    ['Whispering Wind']='Restores HP to nearby party members.',
}
local function element_lines(element,area,names)
    for _,name in ipairs(names)do
        pacts[name]=('Deals %s damage to %s.'):format(element,area)
    end
end
element_lines('wind','one enemy',{'Aero II','Aero IV','Wind Blade'})
element_lines('ice','one enemy',{'Blizzard II','Blizzard IV','Heavenly Strike'})
element_lines('fire','one enemy',{'Fire II','Fire IV','Meteor Strike'})
element_lines('earth','one enemy',{'Stone II','Stone IV'})
element_lines('lightning','one enemy',{'Thunder II','Thunder IV','Thunderstorm'})
element_lines('water','one enemy',{'Water II','Water IV','Grand Fall'})
for n,element in pairs({['Aerial Blast']='wind',['Diamond Dust']='ice',['Earthen Fury']='earth',['Howling Moon']='dark',
    Inferno='fire',['Judgment Bolt']='lightning',['Searing Light']='light',['Tidal Wave']='water'})do
    element_lines(element,'nearby enemies',{n})
end
function M.specialty(kind,name)
    if kind=='pact' then return pacts[name] end
    if kind=='roll' then return rolls[name] end
end
return M
