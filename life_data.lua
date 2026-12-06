local M={order={'npc_talk','rental_denied','chocobo_pet','moogle','delivery','delivery_send','delivery_receive','storage','jobchange','decor','doors','boats','linkshell'}}
local function track(name,color,titles,thresholds,note,interval)
    return {name=name,color=color,titles=titles,thresholds=thresholds,note=note,interval=interval}
end
M.tracks={
 rental_denied=track('Too Short for the Saddle',{1,.67,.30},{'Forgot to Change Jobs','Wrong Uniform','Back to the Moogle','License to Walk','Professional Pedestrian','Chocobo Rejection Expert','Grand Marshal of Walking'},
    {1,3,7,15,30,60,100},'Confirmed rental refusals while you own a Chocobo License and your current main-job level is below this renter\'s minimum. No credit for missing/unknown license, other refusals, targeting, or trades. One count and rank credit per 60 seconds across renters. +1 XP, up to 5/day within shared life 50/day. New observations only.',60),
 npc_talk=track('NPC interactions',{.40,.87,.63},{'Small-Talk Initiate','Friendly Face','Local Regular','Town Gossip','Social Butterfly','Friend of the Realm',"Everybody Knows Your Name"},
    {0,10,40,120,300,750,1500},'Confirmed townfolk event openings after your interaction request. Not quest completion. One rank credit per same NPC per 60 seconds; 2-second global debounce. +1 XP, up to 20/day within shared life 50/day. Type-1 townfolk only; objects, Moogles, text-only/shop-only responses and ambiguous NPC types excluded.',60),
 chocobo_pet=track('Chocobo visits',{1,.80,.29},{'Chocobo Visitor','Feather Friend','Beak Buddy','Flock Favorite','Chocobo Whisperer','Golden Feather','Friend of the Flock'},
    {0,10,40,120,300,750,1500},'Chocobo interactions confirmed by a matching server response. One rank credit per bird per 60 seconds; 2-second global debounce. +1 XP, up to 20/day within shared life 50/day. Rentals and handler conversations add no credit. Each observed bird identity also joins your Petting Zoo; revisits do not add unique birds.',60),
 moogle=track('Moogle interactions',{.94,.47,.72},{'Kupo Visitor','Mog House Regular','Pom-Pom Pal','Moogle Confidant','Kupo Councilor','Mogul of Moogles','Kupocalypse'},
    {0,5,20,60,150,350,750},'Moogle talks and menu visits. Opening the menu after a talk counts once. Rank credit at most once per 30 seconds.',30),
 delivery=track('Delivery box',{.37,.72,.97},{'Mailbox Lurker','Parcel Scout','Courier','Mailroom Marshal','Postmaster','Postmaster General','Postmaster of Worlds'},
    {0,5,20,60,150,350,750},'Confirmed delivery-box openings, one visit per opening. Rank credit at most once per minute.',60),
 delivery_send=track('Delivery box: Send',{.39,.80,.70},{'Stamp Starter','Parcel Packer','Dispatch Runner','Outbound Courier','Dispatch Marshal','Grand Dispatcher','Sender of Worlds'},
    {0,5,20,60,150,350,750},'Confirmed Send-box openings, not parcels sent. Separate rank credit at most once per minute. Earns +1 XP, up to 10/day within the shared 50/day life allowance. New observations only; old combined history stays combined.',60),
 delivery_receive=track('Delivery box: Receive',{.56,.65,.98},{'Mailbox Watcher','Parcel Finder','Inbox Regular','Parcel Receiver','Receipt Warden','Grand Receiver','Receiver of Worlds'},
    {0,5,20,60,150,350,750},'Confirmed Receive-box openings, not parcels collected. Separate rank credit at most once per minute. Earns +1 XP, up to 10/day within the shared 50/day life allowance. New observations only; old combined history stays combined.',60),
 jobchange=track('Career Carousel',{.86,.55,.96},{'New Job, Who Dis','Nothing Fits Anymore',"It's Not a Phase, Mom",'Commitment Issues',"It's Not You, It's Me",'Married to the Moogle','All Roads Lead to Moogle'},
    {0,5,20,60,150,350,750},'Confirmed changes to your main/subjob pair, one interaction if both change together. Two matching samples on separate scans confirm each pair. Rank credit at most once per 60 seconds; +1 XP, up to 10/day within the shared life allowance. Login, reload, zone changes and interrupted reads establish a fresh baseline.',60),
 storage=track('Storage',{.92,.70,.34},{'Pocket Stuffer','Pack Rat','Stash Keeper','Hoard Curator','Vault Warden','Grand Hoarder','Infinite Inventory'},
    {0,10,40,120,300,750,1500},'Confirmed moves between your bags. Rank credit at most once per 10 seconds; stack size does not multiply it.',10),
 decor=track('Home makeover',{.36,.86,.77},{'Furniture Flipper','Accent Wall Enthusiast','Room Stylist','Mog House Makeover','Dream Home Designer','Grand Design','Extreme Mog Makeover'},
    {0,3,10,30,75,150,300},'Confirmed furniture placements, moves and removals. Closing Layout alone does not count. Rank credit at most once per 10 seconds.',10),
 doors=track('Door interactions',{.68,.54,.95},{'Knock First','Doorman','Threshold Keeper','Gatekeeper','Portal Warden','Master of Doors','Beyond All Gates'},
    {0,10,40,120,300,750,1500},'Your interactions with mapped doors, including locked-door attempts. Rank credit for the same door at most once per minute.',2),
 boats=track('Boat rides',{.24,.70,.91},{'Landlubber','Ferry Regular','Deckhand','Sea Rover','Storm Voyager','Horizon Chaser','Lord of the Tides'},
    {0,2,8,20,50,100,250},'Boardings observed from a departure port. Loading while already aboard does not add a ride.',0),
 linkshell=track('Linkshell loyalty',{.52,.86,.51},{'New Pearl','Shellmate','Trusted Voice','Inner Circle','Oathkeeper','Living Legacy','Unbroken Legion'},
    {0,3600,21600,86400,259200,604800,1800000},"Rank uses this shell's observed online equipped time.",0),
}
M.tracks.rental_denied.hidden=true
M.roles={[1]='Leader',[2]='Sackholder',[3]='Member'}
M.badges={{'member','One of Us',100},{'sackholder','Keeper of the Pearls',150},{'leader','Raise the Banner',250}}
M.bags={[0]=true,[1]=true,[2]=true,[4]=true,[5]=true,[6]=true,[7]=true,[8]=true,[9]=true,[10]=true,[11]=true,[12]=true,[13]=true,[14]=true,[15]=true,[16]=true}
-- Exact port-to-vessel transitions; no airship or battlefield credit.
M.boats={
 [220]={name='Mhaura to Selbina',ports={[249]=true}},[221]={name='Selbina to Mhaura',ports={[248]=true}},
 [227]={name='Mhaura to Selbina',ports={[249]=true},pirates={17707020,17707023}},
 [228]={name='Selbina to Mhaura',ports={[248]=true},pirates={17711116,17711119}},
 [46]={name='Mhaura to Aht Urhgan',ports={[249]=true}},[47]={name='Aht Urhgan to Mhaura',ports={[50]=true}},
 [58]={name='Whitegate to Nashmau',ports={[50]=true}},[59]={name='Nashmau to Whitegate',ports={[53]=true}},
 [3]={name='Manaclipper',ports={[4]=true}},[1]={name='Phanauet barge',ports={[2]=true}},
}
function M.time(n)
    n=math.max(0,math.floor(n or 0));local h=math.floor(n/3600);local m=math.floor(n%3600/60)
    return h>0 and (h..'h '..m..'m') or (m..'m '..(n%60)..'s')
end
return M
