-- Local preview only; never queries a live NPC, writes preferences, or calls HeadsUp.
local Resolver=require('npc_interaction_priority')
local Fixture=require('npc_glow_test_fixture')
local Theme=require('theme')
local Travel=require('npc_travel_glow')
local M={}
local colors={teal={.27,.94,.77,1},gold={1,.77,.27,1},blue={.32,.74,1,1},gray={.62,.66,.73,1},none={.68,.71,.76,1}}
local labels={teal='Teal | Travel available',gold='Gold | Quest start',blue='Blue | Pinned step',gray='Gray | Known blocker',none='No glow'}
M.names={'Quest offer takes priority','Pinned step goes first','Known blocker','Order unclear','Zoning / stale context','Nanaa Mihgo: tied scenes'}
local travel_examples={
    {'Rottata: registered outpost, foreign control','Rottata | Port Windurst','outpost_out',
        {registered=true,service_enabled=true,level_ok=true,gil=3000,quoted_gil=900}},
    {'Outpost vendor: return option available','Outpost vendor | Return to your nation','outpost_home',
        {registered=true,service_enabled=true,return_offered=true,gil=3000,quoted_gil=300}},
    {'Outpost vendor: return option uncertain','Outpost vendor | Return to your nation','outpost_home',
        {registered=true,service_enabled=true,gil=3000,quoted_gil=900}},
    {'Wildcat recruiter: Whitegate warp','Ibwam | Windurst Woods','wildcat',
        {city_quest_done=true,past_immortal_sentries=true,gil=300}},
    {'Free Taru: Astral Candescence missing','Shihu-Danhu | Al Zahbi','shihu',{astral_held=false}},
    {'Free Taru: service available','Shihu-Danhu | Al Zahbi','shihu',{astral_held=true}},
    {'Paid Taru: Jeuno and home options','Kaduru-Haiduru | Aht Urhgan Whitegate','kaduru',
        {service_offered=true,inventory_silver=true,nation_option=true}},
    {'Paid Taru: lockout uncertain','Kaduru-Haiduru | Aht Urhgan Whitegate','kaduru',
        {inventory_silver=true}},
    {'Windurst Woods: free warp to Waters','Pattsu-Yabittsu | Windurst Woods','windurst_district',{zone=241,server_id=17764542}},
    {'Windurst Waters: free warp to Woods','Tonana | Windurst Waters','windurst_district',{zone=238,server_id=17752222}},
    {'Windurst Walls: free warp to Port','Komulili | Windurst Walls','windurst_district',{zone=239,server_id=17756262}},
    {'Port Windurst: free warp to Walls','Machu-Kuchu | Port Windurst','windurst_district',{zone=240,server_id=17760402}},
}
for _,example in ipairs(travel_examples) do M.names[#M.names+1]=example[1] end
local details={
    'The Moonlit Path is offered before the Tuning Out turn-in. Tuning Out stays pinned.',
    'The example rules out competing offers. The Tuning Out turn-in wins.',
    'The Moonlit Path needs Windurst fame 6 in this example. No pinned interaction is ready.',
    'Food for Thought may compete with The Moonlit Path. The next scene is not known.',
    'This snapshot belongs to the previous zone visit. Clear the preview highlight immediately.',
    'Windurst 2-1 and Rock Racketeer can both take the next click. Their order depends on a server-side rotation. The pinned mission stays pinned.',
}
local reasons={
    confirmed_start='Verified in the example: the quest offer goes first.',
    confirmed_pinned_step='Verified in the example: the next click advances your pinned step.',
    known_blocker='A starter requirement is known to be unmet.',
    unknown_order='The next click is not predictable from the evidence.',
    blocked_hidden='Blocked starts are hidden.',
    unverified_context='The NPC state no longer matches this zone visit.',
}
function M.sample(which,show_blocked)
    which=M.names[which] and which or 1
    local travel=travel_examples[which-6]
    if travel then
        local facts={fresh=true,exact_npc=true}
        for k,v in pairs(travel[4]) do facts[k]=v end
        return Travel.resolve(travel[3],facts),'Travel test uses sample status and fare, not your live character.',travel[2]
    end
    -- Demo token only for Nanaa, never looked up in the game. Both actions
    -- are Progress in the cited Phoenix scripts; the server cycle is unknown.
    local plan=which==6 and {
        coverage='reviewed',zone=241,server_id=2,branches={
            {id='mission',kind='step',name='Lost for Words',quest='preview:windurst-2-1',step='talk_to_nanaa',rank=1000},
            {id='racketeer',kind='start',name='Rock Racketeer',quest='preview:rock-racketeer',rank=1000},
        },
    } or Fixture
    local where={owner='1:Preview',epoch=2,zone=plan.zone,server_id=plan.server_id,now=102,visible=true,ready=true}
    local facts={owner=where.owner,epoch=where.epoch,zone=where.zone,server_id=where.server_id,at=101,branches={}}
    for _,b in ipairs(plan.branches) do facts.branches[b.id]={status='absent'} end
    local branches=facts.branches
    if which~=3 then branches.tuningout_897={status='ready'} end
    if which==1 or which==4 then branches.moonlit_842={status='ready'} end
    if which==3 then branches.moonlit_842={status='blocked',reason='Requires Windurst fame 6.'} end
    if which==4 then branches.food_311={status='unknown'} end
    if which==5 then facts.epoch=1 end
    local pin={owner=where.owner,epoch=where.epoch,quest='96:91',step='review_finish'}
    if which==6 then
        facts.branches={mission={status='ready'},racketeer={status='ready'}}
        pin.quest='preview:windurst-2-1';pin.step='talk_to_nanaa'
    end
    local v=Resolver.resolve(plan,where,facts,pin,{show_blocked=show_blocked==true})
    return v,details[which],which==6 and 'Nanaa Mihgo | Windurst Woods (J-3)' or 'Leepe-Hoppe | Windurst Waters'
end
local function rgba(c,a)
    return math.floor(255*c[1])+math.floor(255*c[2])*256+math.floor(255*c[3])*65536+math.floor(255*a)*16777216
end
local function point(v,b)
    if type(v)=='number' then return v,b end
    if v then return v.x or v[1],v.y or v[2] end
end
-- Stylized silhouette, deliberately confined to the Settings card. It
-- previews color/suppression rather than pretending to render the game model.
local function swatch(i,v)
    if type(i.GetCursorScreenPos)~='function' or type(i.GetWindowDrawList)~='function' or type(i.Dummy)~='function' then return end
    local d=i.GetWindowDrawList()
    if not d or not d.AddRectFilled or not d.AddCircleFilled or not d.AddLine then return end
    local x,y=point(i.GetCursorScreenPos())
    if type(x)~='number' or type(y)~='number' then return end
    local w=type(i.GetContentRegionAvail)=='function' and point(i.GetContentRegionAvail()) or 200
    if type(w)~='number' or w<80 then return end
    w=math.min(w,340);local mid=x+w/2
    d:AddRectFilled({x,y},{x+w,y+104},0xFF181311,9)
    local color=colors[v.color] or colors.none
    local function draw(expansion,ink)
        d:AddCircleFilled({mid,y+29},10+expansion/2,ink,20)
        d:AddLine({mid,y+46},{mid,y+68},ink,25+expansion)
        d:AddLine({mid-8,y+46},{mid-20,y+58},ink,8+expansion)
        d:AddLine({mid+8,y+46},{mid+20,y+58},ink,8+expansion)
        d:AddLine({mid-5,y+64},{mid-10,y+86},ink,8+expansion)
        d:AddLine({mid+5,y+64},{mid+10,y+86},ink,8+expansion)
    end
    if v.color~='none' then draw(12,rgba(color,.13));draw(7,rgba(color,.27));draw(3,rgba(color,.75)) end
    draw(0,0xFF655A50)
    i.Dummy({w,106})
end
function M.draw(i,state)
    i.TextColored(Theme.colors.accent,'NPC Glow Preview')
    i.TextWrapped('Sample NPCs only. Live model glow is not enabled. No quest progress changes.')
    i.Combo('Scenario##npc_glow_review',state.scenario,table.concat(M.names,'\0')..'\0\0')
    if state.scenario[1]<6 then i.Checkbox('Show blocked starters##npc_glow_review',state.show_blocked) end
    local v,detail,npc=M.sample(state.scenario[1]+1,state.show_blocked[1])
    swatch(i,v)
    i.TextColored(colors[v.color],labels[v.color])
    i.TextWrapped(npc)
    i.TextWrapped(v.text or reasons[v.reason] or detail)
    if v.text or reasons[v.reason] then i.TextWrapped(detail) end
    return v
end
function M.new()return {scenario={0},show_blocked={true}}end
return M
