-- Phoenix beta 72d0ff1ee0fc6a468ae79b12aec0511fdf12e845, sql/fishing_fish.sql:
-- enabled rows with ranking below 99 and item=1 (GetItemPool / LoadFishItems).
-- Gil, monsters and chests have different result messages; not item catches.
return {
    [90]=true, -- Rusty Bucket
    [591]=true, -- Ripped cap
    [624]=true, -- Pamtam Kelp
    [688]=true, -- Arrowwood Log
    [887]=true, -- Coral Fragment
    [1135]=true, -- Norg Shell
    [1210]=true, -- Damp Scroll
    [1624]=true, -- Bugbear Mask
    [1638]=true, -- Moblin Mask
    [2341]=true, -- Hydrogauge
    [3965]=true, -- Adoulinian Kelp
    [4443]=true, -- Cobalt Jellyfish
    [5329]=true, -- Tarutaru Snare
    [5330]=true, -- Mithra Snare
    [5447]=true, -- Denizanasi
    [12316]=true, -- Fish Scale Shield
    [12522]=true, -- Rusty Cap
    [13454]=true, -- Copper ring
    [13456]=true, -- Silver Ring
    [14117]=true, -- Rusty Leggings
    [14242]=true, -- Rusty Subligar
    [16451]=true, -- Mythril Dagger
    [16537]=true, -- Mythril Sword
    [16606]=true, -- Rusty Greatsword
    [16655]=true, -- Rusty Pick
}
