-- Reviewed Phoenix fame-checker responses; sources and limits: FAME_TRACKING.md.
local D={revision='ee129a9062320d9fc5069d0249e975fb943c5fae'}
D.areas={
    {id='sandoria',name="San d'Oria"},
    {id='bastok',name='Bastok'},
    {id='windurst',name='Windurst / Kazham'},
    {id='jeuno',name='Jeuno'},
    {id='norg',name='Norg / Tenshodo'},
    {id='selbina',name='Selbina / Rabao'},
}
D.checkers={
    {area='sandoria',npc=17719499,zone=230,name='Namonutice',where="Southern San d'Oria (K-6), Lion Springs Tavern",event=31,conversion=true},
    {area='bastok',npc=17743995,zone=236,name='Flaco',where='Port Bastok (E-6), outside the Steaming Sheep',first=211},
    {area='windurst',npc=17752146,zone=238,name='Zabirego-Hajigo',where='Windurst Waters, north map (F-10), Timbre Timbers Tavern',first=688,last=695,ninth=784},
    {area='jeuno',npc=17780796,zone=245,name='Mendi',where="Lower Jeuno (H-8), across from Waag-Deeg's",event=82,conversion=true},
    {area='norg',npc=17809492,zone=252,name='Vaultimand',where='Norg (H-8)',first=100},
    {area='selbina',npc=17788973,zone=247,name='Waylea',where='Rabao (G-9)',first=57},
    {area='windurst',npc=17801252,zone=250,name='Ney Hiparujah',where="Kazham (I-11), Pakhroib's Residence",first=252},
}
-- San d'Oria/Jeuno era overrides send display values, not raw player points.
D.conversion={[0]=1,[50]=2,[125]=3,[225]=4,[325]=5,[425]=6,[488]=7,[550]=8,[613]=9}
return D
