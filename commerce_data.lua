local M={order={'moneybags','npc_sell','merchant','stockbuyer','supplier','bidder','afterhours'},tracks={}}
local function add(key,name,color,titles,thresholds,note)
 M.tracks[key]={name=name,color=color,titles=titles,thresholds=thresholds or {0,10,40,120,350,900,2500},note=note}
end
add('moneybags','Money bags',{1,.75,.20},{'Pocket Change','Coin Collector','Money Bags','Gilded Hustler','Vault Baron','Fortune Reaver','Midas Unchained'},
 {0,10000,50000,250000,1000000,5000000,20000000},'Confirmed delivery-box gil collected plus NPC/guild sale proceeds. Gross receipts, not profit; gifts may be included. XP is per confirmed receipt, never per gil or wallet change.')
add('npc_sell','Fence',{.79,.53,.22},{'Back-Alley Bargainer','No Questions Asked','Everything Must Go','Definitely Not Stolen','Under-the-Counter Kingpin','Shadow Market Legend','The Fence'},
 {0,100,500,2000,10000,50000,200000},'Confirmed NPC item units sold, not transactions or gil. A stack of 12 counts as 12 units. Guild sales, AH listings and delivery-box gil are excluded. Unknown historical quantities are not guessed. +1 XP per confirmed NPC sale, up to 20/day within the shared 50/day trade allowance; stacks never multiply XP.')
add('merchant','Trader',{.91,.49,.22},{'Stall Starter','Counter Trader','Market Regular','Exchange Broker','Market Warlord','Gilded Syndicate','Trade Imperator'},nil,'Successful AH listings and NPC/guild sales. One action per transaction, independent of units or asking price.')
add('stockbuyer','Stock buyer',{.25,.81,.69},{'Window Shopper','Put It on My Tab','Shelf Sweeper','Bulk Buyer','Stock Baron','Market Devourer','Supply Overlord'},nil,'Successful AH purchases. One action per successful bid; browsing and denied bids do not count.')
add('supplier','Ingredient buyer',{.60,.78,.30},{'Pantry Visitor','Ingredient Scout','Pantry Packer','Supply Runner','Quartermaster','Guild Provisioner','Feast Industrialist'},nil,'Successful NPC/guild/AH purchases of items used by the recipe catalog, including crystals. This does not prove they were crafted.')
add('bidder','Denied bids',{.74,.38,.91},{'Hopeful Bidder','One Gil Short','Lowball Artist','Bid Denied','Insufficient Funds','Auction House Haunt','Denied But Unbroken'},
 {0,5,20,57,150,400,1000},'Confirmed unsuccessful AH bids. One rank credit per item/stack choice every 60 seconds; all observed denials remain in totals. +1 XP per eligible credit, up to 20/day within the shared 50/day trade allowance.')
add('afterhours','After hours',{1,.36,.72},{'Golden Receipt 57','Last Call Legend','Midnight Ledger','Triple-Seven Syndicate','Five-Seven Phantom','Velvet Cashstorm','After-Hours Legend'},
 {57,114,171,228,285,342,399},'Successful deals, remembered after closing time.')
M.tracks.bidder.palettes=require('denied_bid_rewards').palettes
M.tracks.afterhours.hidden=true
M.tracks.afterhours.palettes=require('deal_reward_data').palettes
M.words={
 npc_sell={{'Back-Alley','Questionable','Clearance','Untraceable','Under-Counter','Shadow','Legendary'},{'Bargainer','Dealer','Liquidator','Peddler','Kingpin','Broker','Fence'}},
 moneybags={{'Copper','Silver','Golden','Gilded','Vaulted','Fortune','Midas'},{'Collector','Keeper','Hustler','Financier','Baron','Reaver','Magnate'}},
 merchant={{'Street','Counter','Market','Exchange','Guild','Syndicate','Imperial'},{'Trader','Dealer','Broker','Merchant','Warlord','Kingpin','Imperator'}},
 stockbuyer={{'Watchful','On-Account','Shelf','Bulk','Supply','Market','All-Consuming'},{'Shopper','Regular','Sweeper','Buyer','Baron','Devourer','Overlord'}},
 supplier={{'Pantry','Fresh','Packed','Supply','Guild','Feast','Industrial'},{'Visitor','Scout','Packer','Runner','Quartermaster','Provisioner','Alchemist'}},
 bidder={{'Hopeful','Shortchanged','Lowball','Denied','Penniless','Haunted','Unbroken'},{'Bidder','Dreamer','Artist','Bargainer','Phantom','Haunt','Survivor'}},
 afterhours={{'Golden','Neon','Midnight','Triple','Phantom','Velvet','After-Hours'},{'Receipt','Ledger','Broker','Syndicate','Phantom','Cashstorm','Legend'}},
 parse={{'Unmetered','Measured','Podium','Battle','Crimson','Eclipse','Cataclysmic'},{'Contender','Striker','Finisher','Pacesetter','Headliner','Executioner','Overdrive'}},
}
M.names={npc_sell='Bronze',moneybags='Fortune',merchant='Market',stockbuyer='Stock',supplier='Supply',bidder='Defiance',afterhours='Neon',parse='Overdrive'}
return M
