-- Phoenix flowerpot Extra layout and server-confirmed growth stages.
local M={epoch=1009810800}
M.pots={[216]='Porcelain Flowerpot',[217]='Brass Flowerpot',[218]='Earthen Flowerpot',
    [219]='Ceramic Flowerpot',[220]='Wooden Flowerpot',[221]='Arcane Flowerpot'}
M.seeds={{574,'Fruit Seeds'},{572,'Herb Seeds'},{575,'Grain Seeds'},{573,'Vegetable Seeds'},
    {1236,'Cactus Stems'},{1237,'Tree Cuttings'},{1238,'Tree Saplings'},{2235,'Wildgrass Seeds'}}
M.crystals={'Fire','Ice','Wind','Earth','Lightning','Water','Light','Dark'}
-- Source-confirmed windows; one-window seeds store their only feed in Crystal2.
M.feed_windows={[1]=2,[2]=1,[3]=1,[4]=1,[5]=2,[6]=2,[7]=2,[8]=1}
M.stages={[0]='Empty',[1]='Newly planted',[2]='First sprouts',[3]='Growing',
    [4]='First feed window',[5]='Growing',[6]='Growing',[7]='Final feed window',
    [8]='Growing',[9]='Final growth',[10]='Ready to harvest',[11]='Wilted'}
function M.stage_label(p)
    local windows=M.feed_windows[p.seed]
    if p.stage==7 and windows==1 then return 'Feed 1 of 1 window' end
    if p.stage==4 and windows==2 then return 'Feed 1 of 2 window' end
    if p.stage==7 and windows==2 then return 'Feed 2 of 2 window' end
    return M.stages[p.stage] or 'Unknown stage'
end
local function u(s,o)local a,b,c,d=s:byte(o+1,o+4);return a+b*256+c*65536+d*16777216 end
-- Phoenix serializes 24-byte FlowerPot Extra; Ashita item_t exposes Extra[28].
-- The verified fields below end at byte 20; retain both exact representations,
-- without truncating, shifting offsets, or treating trailing bytes as evidence.
-- Phoenix pinned layout: src/map/items/exdata/flower_pot.h (21dff3a01128c1905fd794ae667429beeae30cb4).
function M.decode(id,bag,slot,s)
    if not M.pots[id] or (bag~=1 and bag~=9) or type(slot)~='number' or slot%1~=0 or slot<1 or slot>80
        or type(s)~='string' or (#s~=24 and #s~=28) then return end
    local stage,flags,feed1,feed2,seed=s:byte(1,5)
    local planted,nextstep=u(s,12),u(s,16)
    if not M.stages[stage] or feed1>8 or feed2>8 or seed>8 then return end
    if stage==0 then
        if seed~=0 or planted~=0 or nextstep~=0 then return end
    elseif seed==0 or planted==0 or nextstep<planted then return end
    return {id=id,bag=bag,slot=slot,stage=stage,seed=seed,feed1=feed1,feed2=feed2,
        installed=math.floor(flags/64)%2==1,dried=flags>=128,examined=s:byte(6)%2==1,
        planted=planted,nextstep=nextstep,planted_at=planted>0 and planted+M.epoch or 0,
        next_at=nextstep>0 and nextstep+M.epoch or 0}
end
function M.location(p)return (p.bag==9 and 'Safe 2' or 'Safe')..' / '..p.slot end
function M.key(p)return p.bag..':'..p.slot end
function M.cycle(p)return p.id..':'..p.seed..':'..p.planted end
function M.stage_key(p)return p.stage..':'..p.nextstep end
return M
