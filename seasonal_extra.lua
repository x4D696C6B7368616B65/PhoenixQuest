-- 2008 route references; Phoenix event activation/reward scripts are unverified.
-- Sources and calendar assumptions: SEASONAL_NEARBY.md.
local function loc(city,zone_id,zone,where) return {city=city,zone_id=zone_id,zone=zone,where=where} end
local stage={loc('sandoria',231,"Northern San d'Oria",'Festival Moogle (D-8)'),loc('bastok',235,'Bastok Markets','Festival Moogle (G-8)'),loc('windurst',238,'Windurst Waters (North)','Festival Moogle (F-5)')}
local shops={loc('sandoria',231,"Northern San d'Oria",'Vendor Moogle (D-8)'),loc('bastok',236,'Port Bastok','Vendor Moogle (L-8)'),loc('windurst',238,'Windurst Waters','Vendor Moogle (G-10)')}
local gifts={loc('sandoria',230,"Southern San d'Oria",'Gift Moogle (H-9)'),loc('bastok',234,'Bastok Mines','Gift Moogle (I-8)'),loc('windurst',238,'Windurst Waters (North)','Gift Moogle (F-9)')}
local cards={loc('sandoria',231,"Northern San d'Oria",'Card Moogle (J-8)'),loc('bastok',235,'Bastok Markets','Card Moogle (G-8)'),loc('windurst',241,'Windurst Woods','Card Moogle (H-11)')}
local redemption={loc('sandoria',231,"Northern San d'Oria",'Gift-token Moogle (D-8)'),loc('bastok',235,'Bastok Markets','Gift-token Moogle (G-8), by the fountain'),loc('windurst',238,'Windurst Waters (North)','Gift-token Moogle near the West Sarutabaruta exit')}
local smiles={loc('sandoria',231,"Northern San d'Oria",'Charmealaut (J-9)'),loc('bastok',234,'Bastok Mines','Christina (I-9)'),loc('windurst',238,'Windurst Waters (North)','Atagei-Portagei (F-5)')}
local fields={loc('sandoria',100,'West Ronfaure','Astral Boxes, if spawned'),loc('sandoria',101,'East Ronfaure','Astral Boxes, if spawned'),loc('bastok',106,'North Gustaberg','Astral Boxes, if spawned'),loc('bastok',107,'South Gustaberg','Astral Boxes, if spawned'),loc('windurst',115,'West Sarutabaruta','Astral Boxes, if spawned'),loc('windurst',116,'East Sarutabaruta','Astral Boxes, if spawned')}
local function step(id,title,note,locations) return {id=id,title=title,note=note,locations=locations} end
return {
 {key='seasonal:summer_mumor',event='summer',name='Summerfest / Sunbreeze: Mumor',locations=stage,
  summary='Stage show | race-appropriate swimwear',rewards={},
  steps={step('event','Talk to the Festival Moogle about Mumor','Check whether Phoenix is running this stage show.'),
         step('show','Cheer for Mumor and follow the dance prompts','Follow the active event instructions; participation is manual.'),
         step('reward','Return to the Festival Moogle for your reward','Collect the swimwear available for your character. Check the repeat/HQ option with the Moogle.') }},
 {key='seasonal:summer_goldfish',event='summer',name='Summerfest: goldfish scooping',rewards={},summary='Scooping equipment and festival prizes',
  locations={loc('sandoria',100,'West Ronfaure','Goldfish-scooping vendor (G-10)'),loc('bastok',107,'South Gustaberg','Goldfish-scooping vendor (E-8)'),loc('windurst',116,'East Sarutabaruta','Goldfish-scooping vendor (H-8)'),loc('rabao',247,'Rabao','Mei (F-7)')},
  steps={step('event','Ask the scooping vendor for equipment','Confirm the game is offered; obtain the basket and scoops requested by the vendor.'),
         step('fish','Scoop fish at the event water','Use the event equipment and follow the vendor instructions.'),
         step('prize','Return to the vendor to exchange your catch','Choose from the prizes actually offered on Phoenix.') }},
 {key='seasonal:summer_shops',event='summer',name='Summerfest: yukata and festival shops',locations=shops,rewards={},summary='Optional clothing and fireworks',
  steps={step('browse','Visit the festival Vendor Moogle','Check the available yukata, swimwear and fireworks.'),step('shop','Buy the festival items you want','Prices and stock are not read; skip unwanted purchases.') }},
 {key='seasonal:starlight_gifts',event='starlight',name='Christmas / Starlight: gift deliveries',locations=gifts,rewards={},summary='NPC deliveries | Snow-themed gift token',
  steps={step('accept','Ask the Gift Moogle for a delivery assignment','Record the recipients named in the current dialogue.'),
         step('deliver1','Deliver the first present','Confirm this recipient in the Moogle assignment; avoid zoning during the round.',{loc('sandoria',230,"Southern San d'Oria",'Ullasa (B-6), manor'),loc('bastok',234,'Bastok Mines','Tall Mountain (J-7)'),loc('windurst',238,'Windurst Waters (South)','Honoi-Gomoi (E-7), upstairs')}),
         step('deliver2','Deliver the next present','Follow the current Moogle assignment.',{loc('sandoria',230,"Southern San d'Oria",'Balasiel (F-7), upper balcony'),loc('bastok',234,'Bastok Mines','Tami (J-8)'),loc('windurst',238,'Windurst Waters (North)','Kayeel-Payeel (G-7), behind Optistery')}),
         step('deliver3','Deliver the next present','Follow the current Moogle assignment.',{loc('sandoria',230,"Southern San d'Oria",'Chanpau (E-7)'),loc('bastok',234,'Bastok Mines',"Virnage (I-5), Bat's Lair Inn"),loc('windurst',238,'Windurst Waters (North)','Angelica (F-10), upstairs')}),
         step('deliver4','Deliver the last present','Follow the current Moogle assignment.',{loc('sandoria',230,"Southern San d'Oria",'Femitte (I-8), by Rouva'),loc('bastok',234,'Bastok Mines','Christina (I-9)'),loc('windurst',238,'Windurst Waters (South)','Kenapa-Keppa (J-9), Rhinostery')}),
         step('return','Return to the Gift Moogle','Claim the delivery reward and token; repeat timing must be checked in game.') }},
 {key='seasonal:starlight_cards',event='starlight',name='Christmas / Starlight: cards and Dream Boots',locations=cards,summary='Card exchange with another player',
  rewards={{15752,'Dream Boots'},{15753,'Dream Boots +1',15752}},
  steps={step('card','Ask the Card Moogle for a Cassiopeia Card','Find the player race/sex requested by the Moogle.'),
         step('exchange','Exchange cards with the matching player','They turn in your card, return the signed Perseus Card, and you turn that in.'),
         step('reward','Redeem your Star-themed gift token','Check the available Dream Boots reward; repeats may be needed.',redemption) }},
 {key='seasonal:starlight_boxes',event='starlight',name='Christmas / Starlight: boxes and Dream Bell',locations=fields,summary='Astral Boxes | three gift-token types',
  rewards={{14519,'Dream Robe'},{14520,'Dream Robe +1',14519},{18863,'Dream Bell'},{18864,'Dream Bell +1',18863}},
  steps={step('boxes','Find and break the event Astral Boxes','Check for a Bell-themed gift token from the smallest boxes.'),
         step('tokens','Collect Snow-, Star- and Bell-themed gift tokens','Use delivery, card and box activities respectively.'),
         step('redeem','Ask the gift-token Moogle about Dream rewards','For the era Bell +1 route, carry Dream Bell and redeem all three token types together. Confirm Phoenix rules.',redemption) }},
 {key='seasonal:starlight_smiles',event='starlight',name='Christmas / Starlight: Smilebringers',locations=smiles,summary='Dream Hat | presents for children | holiday travel',
  rewards={{15178,'Dream Hat'},{15179,'Dream Hat +1',15178}},
  steps={step('hat','Check the Vendor Moogle for a Dream Hat','Retrieve an owned hat or buy one if available.',shops),
         step('present','Talk to the Smilebringer for a Kiddie Present','Deliver presents to children while wearing Dream Hat or Dream Hat +1.'),
         step('travel','Return to the Smilebringer','Check holiday fame and available city warps. These are seasonal services, not permanent travel unlocks.'),
         step('upgrade','Check the Dream Hat +1 opportunity','The era route uses high holiday fame and a city tree in your Mog House. Confirm the current event requirements.') }},
 {key='seasonal:starlight_shops',event='starlight',name='Christmas / Starlight: holiday shops',locations=shops,rewards={},summary='Trees, Dream Hat and fireworks',
  steps={step('browse','Visit the holiday Vendor Moogle','Check the seasonal clothing, city trees and fireworks.'),step('shop','Buy or skip your holiday shopping','Mark this route done after checking the selection; no purchase is required.') }},
}
