-- Review fixture only. Not a complete or live-approved NPC rule table.
-- "reviewed" below lets the test exercise the reviewed scenario, not production.
-- Branch ranks reflect interaction_lookup for this specifically supplied state:
-- managed Progress > legacy fallback. Other available Progress actions tie.
-- Legacy fallback and ordinary managed events can alternate; assign the
-- same effective rank until click history resolves that case.
-- The framework cycles coequal actions using a server-local counter that a
-- PhoenixQuest pin/journal flag does not establish.
return {
    coverage='reviewed',zone=238,server_id=17752112,
    branches={
        {id='moonlit_842',name='The Moonlit Path',kind='start',quest='96:9',rank=1000},
        {id='moonlit_active_or_repeat',name='The Moonlit Path dialogue',kind='other',rank=1000},
        {id='food_311',name='Food for Thought',kind='other',rank=1000},
        {id='windurst_mission',name='Windurst mission dialogue',kind='other',rank=1000},
        {id='toraimarai',name='Toraimarai Turmoil dialogue',kind='other',rank=20},
        {id='tuningout_897',name='Tuning Out',kind='step',quest='96:91',step='review_finish',rank=20},
        {id='other_legacy',name='Other Leepe-Hoppe dialogue',kind='other',rank=20},
    },
}
