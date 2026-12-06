local M={}
local order={'nm','helm','mining','logging','harvesting','excavation','fishing','digging','chocobo','buyer','craft','collector'}
local categories={
 {'Wildhunt','Graveforge','Bloodwood','Thornhunt','Gravehunt','Tidehunt','Buried Hunt','Talonhunt','Gilded Hunt','Bloodforge','Trophy Reign'},
 {'Ironwild','Rootbound','Greenwrought','Earthbound','Tidewild','Sunken Hoard','Wildwing','Gilded Wilds','Primal Forge','Wild Reliquary'},
 {'Ironwood','Steelbloom','Deepvault','Reefforge','Golden Vein','Ironwing','Gilded Stone','Starforge','Crownforge'},
 {'Thornwood','Rootcrypt','Driftwood','Roothoard','Elderwing','Gilded Grove','Elderforge','Heartwood Vault'},
 {'Gravebloom','Tidebloom','Sunbloom','Thornwing','Gilded Bloom','Thornforge','Verdant Vault'},
 {'Drowned Relics','Lost Reliquary','Cryptwing','Gilded Ruins','Cryptforge','Ossuary'},
 {'Pearlhoard','Stormwing','Gilded Tide','Abyssforge','Abyssal Vault'},
 {'Sunwing','Gilded Trail','Hoardforge','Buried Crown'},
 {'Golden Reins','Wingforge','Crowned Talon'},
 {'Gilded Forge','Gilded Dominion'},
 {'Relicforge'},
}
M.categories={}
for n,lead in ipairs(order)do
    M.categories[lead]={}
    for j,category in ipairs(categories[n] or {})do M.categories[lead][order[n+j]]=category end
end
M.categories.cycle={nm='Eclipse Hunt',helm='Ashen Wilds',mining='Fateforge',logging='Duskwood',harvesting='Voidbloom',
    excavation='Ashen Crypt',fishing='Eclipse Tide',digging='Fatebound Hoard',chocobo='Duskwing',buyer='Ashen Fortune',craft='Reckoning Forge',collector='Eclipse Reliquary'}
local function words(prefix,noun)return {prefix=prefix,noun=noun}end
M.words={
 cycle=words({'Ashen','Chainbound','Duskborn','Fatebound','Voidborn','Eclipsed','Endless'},
    {'Walker','Reaver','Harbinger','Fatebreaker','Reaper','Executioner','Reckoning'}),
 nm=words({'Ashen','Marked','Blooded','Deathbound','Dread','Apex','Godforged'},
    {'Tracker','Stalker','Slayer','Reaver','Dreadhunter','Executioner','Godslayer'}),
 helm=words({'Wandering','Wild','Primal','Ironwild','Untamed','Worldscarred','Earthborn'},
    {'Forager','Scout','Harvester','Warden','Reaver','Titan','Worldbreaker'}),
 mining=words({'Stone','Copper','Iron','Mythril','Darksteel','Adamant','Starsteel'},
    {'Seeker','Prospector','Delver','Breaker','Warlord','Reaver','Earthshatterer'}),
 logging=words({'Barkbound','Timber','Rooted','Cedar','Ebony','Ironwood','Elder'},
    {'Gatherer','Scout','Woodcutter','Warden','Reaver','Executioner','Elderbane'}),
 harvesting=words({'Seedborn','Verdant','Thorned','Briar','Bloodbloom','Deathbloom','Grim'},
    {'Seeker','Gatherer','Reaper','Warden','Thornlord','Harbinger','Reaper'}),
 excavation=words({'Dustbound','Bone','Forgotten','Ruined','Gravebound','Cryptborn','Deathless'},
    {'Sifter','Seeker','Digger','Ruinwalker','Marauder','Cryptbreaker','Graveborn'}),
 fishing=words({'Shorebound','Reefborn','Tideforged','Stormbound','Deepwater','Abyssal',"Leviathan's"},
    {'Angler','Fisher','Harpooner','Tidecaller','Reaver','Dreadnought','Leviathan'}),
 digging=words({'Buried','Hidden','Trailborn','Gilded','Golden','Earthwing','Sunken'},
    {'Seeker','Finder','Digger','Treasurekeeper','Talon','Marauder','Revenant'}),
 chocobo=words({'Feathered','Trailbound','Talon','Sunwing','Sunfire','Skyfire','Hellwing'},
    {'Companion','Rider','Ranger','Captain','Cavalier','Marshal','Hellrider'}),
 buyer=words({'Stable','Trail','Silver','Golden','Gilded','Crowned','Imperial'},
    {'Visitor','Rider','Patron','Financier','Magnate','Tycoon','Baron'}),
 craft=words({'Hearth','Tempered','Forged','Runebound','Runeforge','Starforge','Hellforged'},
    {'Tinker','Maker','Artisan','Forgemaster','Runesmith','Starforger','Anvilbreaker'}),
 collector=words({'Hidden','Treasured','Runed','Relic','Gilded','Crown','Eternal'},
    {'Keeper','Seeker','Collector','Warden','Marauder','Reaver','Vaultbreaker'}),
}
local extra={
 npc_talk={{'Friendly','Familiar','Local','Talkative','Sociable','Realmwide','Renowned'},{'Initiate','Face','Regular','Gossip','Butterfly','Friend','Legend'}},
 joblevels={{'Two-Week','Between-Careers'},{'Notice','Career Wanderer'}},
 moogle={{'Kupo','Pom-Pom','Mog','Velvet','Moogle','Imperial','Apocalyptic'},{'Visitor','Companion','Confidant','Councilor','Mogul','Majesty','Kupocalypse'}},
 delivery={{'Parcel','Postal','Express','Sealed','Royal','Celestial','Eternal'},{'Scout','Courier','Messenger','Marshal','Postmaster','General','Herald'}},
 delivery_send={{'Stamped','Packed','Outbound','Express','Royal','Grand','Worldbound'},{'Starter','Packer','Runner','Courier','Marshal','Dispatcher','Sender'}},
 delivery_receive={{'Waiting','Found','Inbound','Received','Guarded','Grand','Worldborne'},{'Watcher','Finder','Regular','Receiver','Warden','Receiver','Recipient'}},
 jobchange={{'Newly-Hired','Ill-Fitting','Rebellious','Noncommittal','Heartbreaking','Moogle-Married','Moogle-Bound'},{'Newcomer','Misfit','Rebel','Free Agent','Heartbreaker','Spouse','Pilgrim'}},
 storage={{'Pocket','Stashed','Hidden','Hoarded','Vaulted','Boundless','Infinite'},{'Stuffer','Packrat','Keeper','Curator','Warden','Hoarder','Vaultkeeper'}},
 decor={{'Cozy','Pastel','Polished','Luminous','Dreambound','Grand','Extreme'},{'Flipper','Stylist','Decorator','Designer','Architect','Visionary','Remaker'}},
 doors={{'Courteous','Brass','Bronze','Iron','Runed','Astral','Unbounded'},{'Knocker','Doorman','Keeper','Gatekeeper','Warden','Keymaster','Gatebreaker'}},
 boats={{'Coastal','Saltbound','Seaborne','Stormbound','Oceanic','Horizon','Tidal'},{'Passenger','Sailor','Deckhand','Rover','Voyager','Navigator','Tidelord'}},
 linkshell={{'Pearl','Linked','Trusted','Oathbound','Unbroken','Legendary','Eternal'},{'Companion','Shellmate','Voice','Sentinel','Oathkeeper','Legacy','Legionnaire'}},
}
extra.say={{'Quiet','Friendly','Whispering','Conversational','Neighborly','Local','Streetwise'},{'Neighbor','Talker','Whisperer','Speaker','Voice','Legend','Storyteller'}}
extra.partychat={{'Quiet','Companion','Squad','Battle','Vanguard','Raid','United'},{'Teammate','Chatter','Voice','Banterer','Narrator','Broadcaster','Herald'}}
extra.shellchat={{'Silent','Pearled','Linked','Resonant','Echoing','Networked','Worldheard'},{'Listener','Chatter','Whisperer','Speaker','Broadcaster','Herald','Voice'}}
extra.shout={{'Cleared','Street','Town','Market','Zone','Thunderous','Citywide'},{'Caller','Announcer','Crier','Megaphone','Herald','Thunderer','Voice'}}
extra.yell={{'Indoor','Outside','Gabby','Citywide','Regional','Hellbound','Farheard'},{'Voice','Caller','Gabber','Chatterbox','Racket','Thunderer','Herald'}}
extra.charm={{'Gentle','Beast','Wild','Charmed','Packbound','Wildheart','Beastbound'},{'Friend','Companion','Whisperer','Charmer','Commander','Legend','Beastlord'}}
extra.tame={{'Gentle','Calming','Wild','Feral','Peaceful','Primal','Untamed'},{'Approacher','Calmer','Mediator','Diplomat','Peacemaker','Emissary','Tamer'}}
extra.jug={{'Bottled','Brewed','Pocket','Wild','Summoned','Uncorked','Unbound'},{'Carrier','Brewer','Keeper','Bottler','Summoner','Wrangler','Menagerist'}}
extra.petfood={{'Treat','Biscuit','Snack','Pack','Banquet','Wildheart','Feast'},{'Carrier','Buddy','Wrangler','Provisioner','Host','Chef','Feastmaster'}}
extra.release={{'Open','Trail','Pack','Wild','Free','Unbound','Returning'},{'Keeper','Companion','Pathfinder','Returner','Warden','Sentinel','Liberator'}}
extra.zoning={{'Newly-Stepped','Roadbound','Seasoned','Long-Road','Far-Traveled','Worldwise'},{'Walker','Wanderer','Traveler','Road Walker','Voyager','Wayfarer'}}
extra.zonevisitor={{'Curious','Exploring','Horizon','Worldbound','Atlas','Unbounded'},{'Visitor','Explorer','Seeker','Explorer','Adventurer','Atlas'}}
extra.regionvisitor={{'Regional','Roaming','Border','Far-Regional','Continental'},{'Visitor','Roamer','Crosser','Explorer','Wayfarer'}}
for key,w in pairs(extra)do M.words[key]=words(w[1],w[2])end
local names={nm='Hunt',helm='Wilds',mining='Stone',logging='Wood',harvesting='Bloom',excavation='Relic',fishing='Tide',digging='Hoard',
 chocobo='Wing',buyer='Gold',craft='Forge',collector='Treasury',cycle='Eclipse',moogle='Kupo',delivery='Post',delivery_send='Dispatch',delivery_receive='Inbox',storage='Vault',jobchange='Vocation',joblevels='Career',decor='Hearth',doors='Gate',boats='Sail',linkshell='Oath'}
names.zoning='Journey';names.zonevisitor='Atlas';names.regionvisitor='Regions'
names.say='Street'
names.partychat='Squad'
names.shellchat='Pearl'
names.shout='City'
names.yell='Roar'
names.charm='Bond'
names.tame='Pact'
names.jug='Broth'
names.petfood='Feast'
names.release='Freedom'
names.ryan='Aura'
extra.ryan={{'Kindled','Golden','Thunderous','Primal','Azure','Limitless','Final'},{'Spark','Supernova','Thunderheart','Worldbreaker','Starbreaker','Halo','Form'}}
M.words.ryan=words(extra.ryan[1],extra.ryan[2])
for key,w in pairs(require('commerce_data').words)do extra[key]=w;M.words[key]=words(w[1],w[2]);names[key]=require('commerce_data').names[key]end
local travel_words={
 airships={{'First-Class','Window-Seat','Restless','Cloudbound','Skyline','Horizon','Skyborn'},{'Passenger','Guest','Traveler','Commuter','Regular','Aviator','Skylord'}},
 teleport_helper={{'Crystal','Gate','Guiding','Aether','Leyline','Astral','Worldward'},{'Assistant','Guide','Courier','Navigator','Marshal','Guide','Waykeeper'}},
 warp_helper={{'Homeward','Returning','Guiding','Rift','Homebound','Void','Ever-Returning'},{'Assistant','Guide','Courier','Navigator','Marshal','Guide','Homekeeper'}},
 teleport_receiver={{'Crystal','Gate','Commuting','Aether','Leyline','Astral','Worldbound'},{'Passenger','Guest','Commuter','Regular','Traveler','Passenger','Guest'}},
 warp_receiver={{'Homeward','Returning','Commuting','Rift','Homebound','Void','Welcomed'},{'Passenger','Guest','Commuter','Regular','Traveler','Passenger','Guest'}},
 teleport_self={{'Crystal','Gate','Wandering','Aether','Leyline','Astral','Self-Guided'},{'Initiate','Hopper','Walker','Roamer','Wanderer','Wayfarer','Pathfinder'}},
 warp_self={{'Homeward','Returning','Wandering','Rift','Homebound','Void','Homecoming'},{'Initiate','Guest','Walker','Roamer','Wanderer','Wayfarer','Pathfinder'}},
}
local travel_names={airships='Sky',teleport_helper='Guidance',warp_helper='Homecoming',teleport_receiver='Crystal Passage',warp_receiver='Return Passage',teleport_self='Crystal Way',warp_self='Homeward Way'}
for key,w in pairs(travel_words)do extra[key]=w;M.words[key]=words(w[1],w[2]);names[key]=travel_names[key]end
-- Extend only the existing supported vocabulary; old words and Ryan's seven
-- bands remain unchanged. New titles do not manufacture new pair categories.
for key,addition in pairs(require('legendary_activity_data').combo_words)do
 local w=M.words[key]
 if w and key~='ryan'then
  local offset=#w.prefix
  for index,value in ipairs(addition.prefix)do w.prefix[offset+index]=value end
  for index,value in ipairs(addition.noun)do w.noun[offset+index]=value end
 end
end
function M.max(a,b)
 local first,second=M.words[a],M.words[b]
 if not first or not second or not M.category(a,b)then return 0 end
 return math.min(#first.prefix,#first.noun,#second.prefix,#second.noun)
end
function M.tier(key,index)return key=='ryan' and require('pet_legacy').band(index) or index end
function M.category(a,b)
    local known=M.categories[a] and M.categories[a][b] or M.categories[b] and M.categories[b][a]
    if known then return known end
    if a~=b and names[a] and names[b] and (extra[a] or extra[b])then
        if a>b then a,b=b,a end
        return names[a]..' & '..names[b]
    end
end
function M.view(lead,echo)
    if type(lead)~='table' or type(echo)~='table'then return end
    local category=M.category(lead.key,echo.key);if not category then return end
    local tier=math.min(M.tier(lead.key,lead.index),M.tier(echo.key,echo.index))
    if tier%1~=0 or tier<1 or tier>M.max(lead.key,echo.key) then return end
    local color={};for n=1,3 do color[n]=lead.color[n]*.65+echo.color[n]*.35 end;color[4]=1
    return {combo=true,category=category,name=M.words[lead.key].prefix[tier]..' '..M.words[echo.key].noun[tier],
        index=tier,earned=math.min(M.tier(lead.key,lead.earned or lead.index),M.tier(echo.key,echo.earned or echo.index)),
        color=color,preview=lead.preview or echo.preview,lead=lead,echo=echo}
end
return M
