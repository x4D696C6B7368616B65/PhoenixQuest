-- Phoenix source references; runtime never fetches these URLs.
-- Live/2008 conflicts are kept beside the affected records. CHOCOBOS.md has
-- the primary-source inventory and the remaining validation checklist.
local revision='ee129a9062320d9fc5069d0249e975fb943c5fae'
local base=''..revision..'/'
local M={revision=revision,source=base..'scripts/globals/hobbies/chocobo_raising/settings.lua'}
M.eggs={
 {id=2312,name='Faintly warm',sources={"Dabih Jajalioh, Ru'Lude Gardens: public shop stage 2 or higher; reference base price 1,040 gil.","Chocobo on the Loose (Brutus, Upper Jeuno): public code rewards this egg, with a TODO to verify it."},note='EGG-01: Older quest references say A bit warm instead. Confirm the description of the actual reward; do not assume either source matches live Phoenix.'},
 {id=2314,name='Slightly warm',sources={"Dabih Jajalioh, Ru'Lude Gardens: public shop stage 3 or higher; reference base price 1,040 gil."}},
 {id=2317,name='A bit warm',sources={"Dabih Jajalioh, Ru'Lude Gardens: public shop stage 4; reference base price 1,040 gil.","Older Chocobo on the Loose references list this reward; public code currently differs.","Finbarr breeding: public Jeuno Tour output."},note='EGG-01 / BREED-02: Reward and breeding egg type need live confirmation.'},
 {id=2318,name='A little warm',sources={'Level-60 ISNM: Making a Mockery (Jade Sepulcher), Tough Nut to Crack (Navukgo Execution Chamber), Call to Arms (Talacca Cove).','Finbarr breeding: public Sports / Hiking outputs.'},note='BREED-02: The source explicitly calls the Sports/Hiking egg assignments guesses. Battlefield availability and rewards still need Phoenix confirmation.'},
 {id=2319,name='Somewhat warm',sources={'ISNM: Happy Caster (Navukgo Execution Chamber), Compliments to the Chef (Talacca Cove), Shadows of the Mind (Jade Sepulcher). Era references describe these as level-75 fights.','Finbarr breeding: public Gourmet output.'},note='BREED-02: Confirm the egg description actually awarded. Do not interpret warmth as a guaranteed colour or ability.'},
}
M.plans={
 {name='Gourmet',effect='Strength bias; male bias in references.',egg='Somewhat warm in public code'},
 {name='Sports',effect="Endurance bias; favours the male parent's abilities in public code.",egg='A little warm in public code (explicit guess)'},
 {name='Hiking',effect='Discernment bias; female bias in references.',egg='A little warm in public code (explicit guess)'},
 {name='Jeuno Tour',effect="Receptivity bias; favours the female parent's abilities in public code.",egg='A bit warm in public code'},
}
M.steps={
 {id='parents',title='Choose the two parents',text='Obtain one Chococard (M) and one Chococard (F). Ask the VCS trainer about an adult chocobo; cards from other players can supply a parent. A VCS Registration Card is a different item. Public card fee: 300 gil; confirm the live offer.'},
 {id='ticket',title='Choose a honeymoon plan',text='Speak to Finbarr in Upper Jeuno (G-7; source x -52, z 98). Choose a plan and buy its VCS Honeymoon Ticket. Public base price: 3,500 gil. Read the offered plan before paying.'},
 {id='date',title='Trade the ticket and both cards',text='Trade exactly one ticket, one male card and one female card together to Finbarr. Finish the date scene. Only then start the breeding pickup timer here. The source consumes the trade.'},
 {id='pickup',title='Collect the resulting egg',text='Return after the wait and speak to Finbarr with Inventory space. Confirm receipt and the egg description. The source uses the next midnight JST; the timer is an editable reference, not a live readiness check.'},
 {id='stable',title='Begin raising at a VCS stable',text="Trade the egg to Hantileon in Southern San d'Oria (source x -3, z -105), Zopago in Bastok Mines, or Pulonono in Windurst Woods. Raising stays with that stable; an existing active chocobo blocks another egg. Start the raising clock after the egg is accepted."},
 {id='care',title='Set care and check each raising day',text='Check the trainer report, appetite, affection and condition. Choose an appropriate care plan and feed only while the chocobo can eat. Record the reported day here when correcting a timer. Medicines can be wasted if it cannot eat; do not force-feed to meet this checklist.'},
 {id='adult',title='Confirm adulthood and optional breeding',text='Confirm the adult stage with the trainer before ordering a new Chococard. The forecast does not verify age, gender, parent genetics, abilities or job/quest completion.'},
}
M.step_ids={};for _,s in ipairs(M.steps)do M.step_ids[s.id]=true end
M.breeding_items={{id=2339,name='Chococard (M)',count=1},{id=2342,name='Chococard (F)',count=1},{id=2344,name='VCS Honeymoon Ticket',count=1}}
M.milestones={{day=4,name='Hatching check'},{day=19,name='Adolescent check'},{day=29,name='Adult check'},
 {day=43,name='Prime growth reference'},{day=64,name='Growth stabilisation reference'},{day=129,name='Retirement check'}}
local crops={
 [4545]={feed='Fire Crystal',yield='12-24'},[2202]={feed='Fire Crystal',yield='8-16'},
 [5608]={feed='Ice Crystal',yield='6-12'},[5606]={feed='Ice Crystal',yield='6-12'},
 [5607]={feed='Earth Crystal',yield='8-16'},[5605]={feed='Lightning Crystal',yield='8-16'},
 [2201]={feed='Water Crystal',yield='8-16'},[2203]={feed='Light Crystal',yield='1-5'},
 [2204]={feed='Dark Crystal',yield='1-5'},[2205]={feed='No crystal (skip feed)',yield='1-5'},
}
M.crops=crops
M.foods={
 {id=2210,name='Vegetable Paste',effect='Chick feed; hunger and affection support in public code.',recipes={'craft:71003'}},
 {id=2208,name='Herb Paste',effect='Chick feed with illness/injury/stomachache care in public code.',recipes={'craft:70503'},note='FEED-01: Age matters. The current source penalises adult affection; do not assume chick and adult effects match.'},
 {id=2211,name='Carrot Paste',effect='Chick feed; current code has variable stat effects.',recipes={'craft:71502'},note='FEED-01: Older references describe physical gains, but public code permits mixed stat changes. Do not treat this as a guaranteed strength feed.'},
 {id=2209,name='Worm Paste',effect='Chick feed; hunger and affection support.',recipes={'craft:70001'},note='FEED-01: Current source can lower a random stat. Check live behaviour before using for training.'},
 {id=4545,name='Gysahl Greens',effect='Basic food for hunger and some affection.',where="Buy from Pourette in Southern San d'Oria or Taraihi-Perunhi in Windurst Woods; existing vendor references are not live stock checks."},
 {id=5605,name='Sharug Greens',effect='Food and affection; current source also gives a small random physical-stat chance.'},
 {id=5606,name='Azouph Greens',effect='Food and affection; current source also gives a small random mental-stat chance.'},
 {id=5607,name='Vomp Carrot',effect='Physical training reference: strength/endurance up, discernment/receptivity down in current source.',note='FEED-01: Opposing-stat loss and exact gains need live/era confirmation.'},
 {id=5608,name='Zegham Carrot',effect='Mental training reference: discernment/receptivity up, strength/endurance down in current source.',note='FEED-01: Opposing-stat loss and exact gains need live/era confirmation.'},
 {id=4389,name="San d'Orian Carrot",effect='General carrot feed; current source uses a small random-stat chance.',where='Check the existing ingredient/vendor references or player market.'},
 {id=534,name='Gausebit Wildgrass',effect='Injury care in public raising code.',where='Era drop references: Wadi Hare in Dangruf Wadi; Crane Fly in Meriphataud Mountains. Drop rates and live availability are unverified.'},
 {id=2201,name='Tokopekko Wildgrass',effect='Illness care in public raising code.'},
 {id=2202,name='Garidav Wildgrass',effect='Stomachache care in public raising code.'},
 {id=2203,name='Cupid Worm',effect='Large affection increase with physical-stat loss in current source.',note='FEED-01: Use the condition report; do not assume no trade-off.'},
 {id=2204,name='Parasite Worm',effect='Current source changes genes and lowers a random stat.',note='FEED-02: Genetics effects are especially uncertain for live/2008 Phoenix. No colour-change guarantee.'},
 {id=2205,name='Gregarious Worm',effect='Energy/hunger support with mental-stat loss in current source.',note='FEED-01: Confirm the trade-off before use.'},
 {id=2207,name='Celerity Salad',effect='Broad condition care in public code.',recipes={'craft:73521','craft:73519'}},
 {id=2346,name='Tornado Salad',effect='HQ Celerity Salad; broad condition care in public code.',recipes={'craft:73521','craft:73519'},hq=true},
 {id=2206,name='Chocolixir',effect='Energy recovery in public code.',recipes={'craft:64007'}},
 {id=2345,name='Hi-Chocolixir',effect='HQ Chocolixir; energy recovery in public code.',recipes={'craft:64007'},hq=true},
}
M.ingredient_notes={
 [2343]="La Theine Millet: Ferdoulemiont, Southern San d'Oria (I-11 in era references). Verify shop offer/price.",
 [4362]='Lizard Egg: era drop references include Steam Lizards in Dangruf Wadi; obtain through farming or the player market. Exact live drop tables are unverified.',
 [2235]='Wildgrass Seeds: Khaf Jhifanm, southern Whitegate port (source x -22, z -117); public shop base price 320 gil.',
}
M.notes={
 'CLOCK-01: Raising uses 24 real hours per day in the public default, anchored to egg acceptance. It is separate from midnight JST breeding pickup and the one-hour Chocobo quest feed wait. Server settings can change these values.',
 'CLOCK-02: Public raising starts at elapsed day 0 and checks stages at days 4/19/29/43/64/129. Older guides may number the first day differently. Correct the clock to the trainer report; forecasts never confirm a stage.',
 'BREED-01: Egg warmth never guarantees a colour. The public model uses genetics and random outcomes; exact odds, sex bias and inheritance are not verified live or for 2008.',
 'BREED-02: Sports/Hiking egg types are explicitly guesses in public code; older references describe additional egg outcomes. Confirm your awarded description.',
 'EGG-01: Chocobo on the Loose has a reward conflict: public source says Faintly warm with a verification TODO; older wiki says A bit warm.',
 'GARDEN-01: Wildgrass seed/crystal combinations and yields come from public gardening tables. Other outcomes can occur, pot effects may alter quantities, and no harvest time is inferred. Inspect/feed only when the plant prompts.',
 'FEED-01/02: Current feed effects can differ from older guides, including stat losses and age-dependent effects. Numerical effect sizes and genetics effects are not treated as confirmed Phoenix rules.',
}
M.sources={
 base..'scripts/globals/hobbies/chocobo_raising/breeding.lua',M.source,
 base..'scripts/globals/hobbies/chocobo_raising/constants.lua',
 base..'scripts/globals/hobbies/chocobo_raising/model.lua',
 base..'scripts/zones/RuLude_Gardens/npcs/Dabih_Jajalioh.lua',
 base..'scripts/quests/jeuno/Chocobo_on_the_Loose.lua',
 base..'sql/gardening_results.sql',base..'sql/synth_recipes.sql',
 '',
 '',
 '',
 '',
}
return M
