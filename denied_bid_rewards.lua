-- Existing cooldown-qualified denied-bid credits only; no prices or new observations.
local M={record={status='active',enabled=true,unit='denied-bid rank credits',existing_maximum=10000,goal_visibility='discovered',additions={}},palettes={},combo_words={prefix={},noun={}}}
local rows={
 {12500,'Budget Negotiator',{0.8,0.55,0.95}},
 {15000,'Counteroffer Champion',{0.47,0.73,0.97}},
 {17500,'Pocket Lint Patron',{0.77,0.65,0.47}},
 {20000,'Unpaid Invoice',{0.96,0.54,0.43}},
 {25000,'Reserve Not Met',{0.95,0.77,0.32}},
 {30000,'Last-Gil Gambit',{0.41,0.86,0.72}},
 {40000,'Rejected With Distinction',{0.91,0.42,0.65}},
 {50000,'The Price Is Wrong',{0.65,0.76,0.96}},
 {65000,'Auction House Furniture',{0.71,0.56,0.38}},
 {80000,'Master of the Walkaway',{0.46,0.85,0.51}},
 {100000,'Counteroffer Eternal',{0.56,0.51,0.99}},
 {125000,'Unshaken Underbidder',{0.96,0.66,0.34}},
 {150000,'No Deal Dynasty',{0.91,0.73,0.92}},
 {200000,'The Unbought Legend',{0.65,0.91,0.9}},
 {250000,'Final Offer: Nope',{0.97,0.89,0.54}},
}
for i,row in ipairs(rows)do
 M.record.additions[i]={id='legendary:bidder:'..row[1],threshold=row[1],title=row[2],enabled=true}
 M.palettes[i+10]=row[3]
 M.combo_words.prefix[i]='Resolute'
 M.combo_words.noun[i]=row[2]
end
return M
