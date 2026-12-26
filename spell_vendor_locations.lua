-- Spell vendor map/floor reference; exact NPC + zone, never world-coordinate
-- conversion. Phoenix Wiki location wins over inconsistent retail coordinates.
-- Inventory/price conditions are separate from these location references.
local M={}
local rows={}
local function key(n,z)return tostring(n or ''):lower():gsub('[^%w]','')..'|'..tostring(z or ''):lower():gsub('[^%w]','')end
local function add(n,z,g,landmark,url,phoenix)
 local r={name=n,zone=z,grid=g,landmark=landmark,location=z..' ('..g..')'..(landmark~='' and (' — '..landmark) or ''),location_ref=url,phoenix=phoenix==true}
 rows[key(n,z)]=r
end
local P='https://wiki.phoenix-xi.com/'
local F='https://ffxi.gamerescape.com/wiki/'
add('Amalasanda','Lower Jeuno','J-8','Neptune’s Spire; Tenshodo area',P..'Amalasanda',true)
add('Aroro','Port Windurst','H-8','Kususu’s Hoodoos',F..'Aroro')
add('Boncort',"Northern San d'Oria",'F-8','Phoenix Perch Inn, second floor',F..'Boncort')
add('Champalpieu','Upper Jeuno','H-6','M & P’s Market',P..'Champalpieu',true)
add('Chiyo','Norg','I-8','Merchant','https://wiki.zenithxi.com/index.php/Chiyo')
add('Creepstix','Lower Jeuno','H-9','Muckvix’s Junk Shop, lower level',F..'Creepstix')
add('Ferdoulemiont',"Southern San d'Oria",'I-11','Outside the chocobo stables',P..'Ferdoulemiont',true)
add('Hortense','Bastok Markets','K-10','Harmodios’s Music Shop',P..'Hortense',true)
add('Jabbar','Port Bastok','F-6','Warehouse 2',P..'Jabbar',true)
add('Khaf Jhifanm','Aht Urhgan Whitegate','H-11','Merchant',P..'Khaf_Jhifanm',true)
add('Leyla','Port Jeuno','H-8','Duty-Free Shop, lower level',P..'Leyla',true)
add('Lusiane',"Southern San d'Oria",'F-8','Outside Taumila’s Sundries',P..'Lusiane',true)
add('Manyny','Windurst Woods','H-13','Nchaa’s Good Goods',F..'Manyny')
add('Mazween','Aht Urhgan Whitegate','G-7','Merchant',F..'Mazween')
add('Mjoll','Bastok Markets','E-11','Mjoll’s Goods, Krautz Bridge',P..'Mjoll',true)
add('Mono Nchaa','Windurst Woods','H-13','Nchaa’s Good Goods',P..'Mono_Nchaa',true)
add('Pikini-Mikini','Mhaura','G-9','Warehouse, bottom floor',P..'Pikini-Mikini',true)
add('Regine',"Port San d'Oria",'J-8','Regine’s Magicmart',P..'Regine',true)
add('Solby-Maholby','Norg','H-9','Tenshodo merchant',F..'Solby-Maholby')
add('Taza','Lower Jeuno','H-9','Waag-Deeg’s Magic Shop',F..'Taza')
add('Thadiene',"Southern San d'Oria",'K-7','Helbort’s Blades',P..'Thadiene',true)
add('Toji Mumosulah','Kazham','I-8','M & P’s Market',P..'Toji_Mumosulah',true)
add('Tya Padolih','Mhaura','G-9','Magic merchant',F..'Mhaura')
add('Valeriano','Port Bastok','K-8','Traveling troupe; check conquest',P..'Valeriano_(Port_Bastok)',true)
add('Valeriano',"Southern San d'Oria",'H-9','Traveling troupe; check conquest (Phoenix map; retail listings vary)',P..'Valeriano_(Southern_San_d%27Oria)',true)
add('Valeriano','Windurst Woods','H-10','Traveling troupe; check conquest',P..'Valeriano_(Windurst_Woods)',true)
add('Wije Tiren','Windurst Woods','I-8','Merchant',P..'Wije_Tiren',true)
add('Yoskolo','Lower Jeuno','H-8','Merry Minstrel Meadhouse (published map references vary at H-8/I-8 boundary)',F..'Yoskolo')
add('Zaira','Bastok Markets','H-5','Sororo, Scribe and Notary',P..'Zaira',true)
-- Previously mapped spell vendors are included so the popup may use one lookup.
add('Chutarmire','Selbina','H-9','Magic scroll merchant',F..'Chutarmire')
add('Dohdjuma','Selbina','G-10','Beach level beside the fishing nets',F..'Dohdjuma')
add('Ensasa','Windurst Waters','H-9','North map, Catalyst Shop','https://ff11db.sakura.ne.jp/database/shop/win_m.html')
add('Gekko','Port Jeuno','H-8','Lower level, Duty-Free Shop','https://wiki.ffo.jp/html/17174.html')
add('Hasim','Lower Jeuno','H-9','Waag-Deeg’s Magic Shop',F..'Hasim')
add('Kususu','Port Windurst','H-8','Kususu’s Hoodoos',F..'Kususu')
add('Quelpia','Selbina','H-9','Magic scroll merchant','https://www.ffxiah.com/item/4637/banish-ii')
add('Shohrun-Tuhrun','Windurst Waters','G-7','South map, Federal Magic Reserve',F..'Shohrun-Tuhrun')
M.rows=rows
function M.get(n,z)return rows[key(n,z)]end
return M
