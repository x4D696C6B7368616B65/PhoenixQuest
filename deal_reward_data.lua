-- Additive cosmetics only. Existing successful-deal totals remain authoritative.
local M={record={status='active',enabled=true,unit='successful deals',existing_maximum=399,additions={}},palettes={},combo_words={prefix={},noun={}}}
local rows={
 {500,'Closing Time Collector',{0.95,0.68,0.3}},
 {750,'Neon Negotiator',{0.25,0.9,0.83}},
 {1000,'Thousand-Deal Tycoon',{0.9,0.74,0.36}},
 {1250,'Velvet Vaultkeeper',{0.72,0.5,0.95}},
 {1500,'Midnight Marketmaker',{0.38,0.64,1}},
 {2000,'Gilded Exchange',{0.98,0.6,0.24}},
 {2500,'After-Dark Aristocrat',{0.96,0.43,0.63}},
 {3000,'Moonlit Magnate',{0.68,0.8,1}},
 {4000,'Black-Tie Broker',{0.77,0.78,0.89}},
 {5000,'Emerald Syndicate',{0.28,0.86,0.59}},
 {7500,'Sapphire Speculator',{0.34,0.51,0.98}},
 {10000,'Crimson Cashkeeper',{0.96,0.32,0.4}},
 {15000,'Platinum Patron',{0.82,0.89,0.96}},
 {20000,'Obsidian Exchange',{0.65,0.56,0.82}},
 {25000,'Crown of the Ledger',{0.99,0.82,0.3}},
 {35000,'Aurora Financier',{0.41,0.95,0.81}},
 {50000,'Astral Market Monarch',{0.77,0.58,1}},
 {75000,'Keeper of Endless Receipts',{0.98,0.63,0.79}},
 {100000,'Empire After Midnight',{0.93,0.93,0.68}},
}
for i,row in ipairs(rows)do
 M.record.additions[i]={id='legendary:afterhours:'..row[1],threshold=row[1],title=row[2],enabled=true}
 M.palettes[i+7]=row[3]
 M.combo_words.prefix[i]=row[2]
 M.combo_words.noun[i]='Dealmaker'
end
return M
