-- Original vector sigils for the Job Tree. A few cheap line primitives per
-- visible node; no textures, animation timers, image fonts or external assets.
local M={}
local forms={
    blade={{-.75,.65,.64,-.68,.76,-.4,.38,-.04,-.54,.81},{-.46,.28,-.18,.57},{-.77,.72,-.61,.86},{-.58,.51,.42,-.45}},
    dual={{-.72,.7,.4,-.63,.72,-.78,.57,-.42,-.5,.77},{-.58,.27,-.22,.6},{.72,.7,-.4,-.63,-.72,-.78,-.57,-.42,.5,.77},{.58,.27,.22,.6}},
    flame={{-.68,.30,-.56,-.16,-.22,-.42,-.17,-.73,.24,-.42,.36,-.06,.57,-.28,.69,.19,.55,.56,.22,.76,-.23,.78,-.55,.61,-.68,.30},{-.24,.43,-.15,.19,.04,-.03,.28,.33,.18,.60,-.02,.70,-.24,.43}},
    frost={{0,-.82,0,.82},{-.71,-.41,.71,.41},{-.71,.41,.71,-.41},{-.2,-.56,0,-.38,.2,-.56},{-.2,.56,0,.38,.2,.56},{-.65,-.13,-.42,-.24,-.46,-.48},{.65,.13,.42,.24,.46,.48},{-.65,.13,-.42,.24,-.46,.48},{.65,-.13,.42,-.24,.46,-.48}},
    wave={{0,-.80,-.38,-.27,-.62,.10,-.58,.42,-.34,.67,0,.76,.34,.67,.58,.42,.62,.10,.38,-.27,0,-.80},{-.4,.25,-.28,.45,-.11,.51}},
    gale={{-.78,-.24,.27,-.24,.53,-.34,.53,-.55,.34,-.63,.14,-.57},{-.75,.05,.62,.05,.76,.19,.7,.35,.47,.42},{-.60,.35,.03,.35,.23,.49,.19,.64,-.02,.72}},
    spark={{.16,-.82,-.58,.10,-.03,.10,-.16,.82,.58,-.12,.05,-.12,.16,-.82}},
    stone={{-.72,-.2,-.31,-.69,.29,-.72,.72,-.18,.5,.53,0,.77,-.57,.54,-.72,-.2},{-.31,-.69,-.21,-.07,.29,-.72},{-.21,-.07,.72,-.18},{-.21,-.07,0,.77}},
    orbit={{-.77,-.32,-.46,-.65,.03,-.72,.48,-.55,.68,-.24,.51,.14,.14,.42,-.24,.37,-.42,.12,-.23,-.09,.02,-.10,.17,.04},{.38,.64,.68,.47,.78,.17}},
    shadow={{-.69,.18,-.59,-.33,-.22,-.68,.20,-.67,.48,-.44,.55,.09,.30,.57,-.10,.73,-.46,.55,-.69,.18},{-.5,.03,-.18,-.07,.07,.03},{.15,.03,.42,-.06},{.33,-.65,.63,-.47,.77,-.04,.64,.36,.40,.58}},
    heal={{-.68,-.08,-.59,-.45,-.31,-.57,0,-.34,.31,-.57,.59,-.45,.68,-.08,.48,.29,0,.72,-.48,.29,-.68,-.08},{-.24,.13,.24,.13},{0,-.1,0,.36}},
    ward={{-.67,-.49,0,-.73,.67,-.49,.59,.22,.37,.53,0,.8,-.37,.53,-.59,.22,-.67,-.49},{-.33,.03,-.1,.27,.35,-.25}},
    eye={{-.82,0,-.49,-.31,0,-.44,.49,-.31,.82,0,.49,.31,0,.44,-.49,.31,-.82,0},{-.2,0,0,-.23,.2,0,0,.23,-.2,0}},
    fang={{-.74,-.56,-.31,-.56,-.18,-.2,-.26,.26,-.58,.68,-.48,.12,-.74,-.56},{.74,-.56,.31,-.56,.18,-.2,.26,.26,.58,.68,.48,.12,.74,-.56}},
    petal={{0,.62,-.14,.27,-.58,.21,-.69,-.08,-.34,-.28,-.3,-.59,0,-.75,.3,-.59,.34,-.28,.69,-.08,.58,.21,.14,.27,0,.62},{0,.42,0,-.33},{-.28,-.08,0,.05,.28,-.08}},
    star={{0,-.80,.19,-.24,.75,-.22,.31,.14,.49,.70,0,.35,-.49,.70,-.31,.14,-.75,-.22,-.19,-.24,0,-.80}},
    time={{-.58,-.66,.58,-.66,.41,-.35,0,-.02,.41,.34,.58,.66,-.58,.66,-.41,.34,0,-.02,-.41,-.35,-.58,-.66},{-.31,.43,.31,.43}},
    swap={{-.68,-.25,.64,-.25,.27,-.58},{.64,-.25,.27,.06},{.68,.30,-.64,.30,-.27,-.02},{-.64,.30,-.27,.61}},
    scroll={{-.52,-.66,.55,-.66,.68,-.46,.49,-.3,.46,.59,-.48,.71,-.68,.47,-.5,.26,-.52,-.66},{-.25,-.34,.30,-.34},{-.25,-.11,.29,-.11},{-.25,.11,.13,.11}},
    merge={{-.69,-.56,-.36,-.56,0,-.14,.36,-.56,.69,-.56},{0,-.14,0,.60},{-.22,.34,0,.60,.22,.34}},
    music={{-.22,.58,-.22,-.46,.64,-.69,.64,.29},{-.22,-.2,.64,-.43},
        {-.22,.52,-.34,.73,-.65,.74,-.77,.57,-.66,.39,-.39,.36,-.22,.52},
        {.64,.25,.51,.48,.20,.49,.09,.32,.20,.14,.48,.11,.64,.25}},
    dice={{-.66,-.66,.66,-.66,.66,.66,-.66,.66,-.66,-.66},{-.35,-.36,-.26,-.36},
        {.27,-.36,.36,-.36},{-.05,0,.05,0},{-.35,.36,-.26,.36},{.27,.36,.36,.36}},
    mask={{-.72,-.22,-.56,-.64,.56,-.64,.72,-.22,.54,.43,.22,.70,-.22,.70,-.54,.43,-.72,-.22},
        {-.42,-.07,-.15,-.07},{.15,-.07,.42,-.07},{-.24,.28,.24,.28},{0,-.64,0,-.91}},
    paw={{-.53,.42,-.31,.10,0,-.06,.31,.10,.53,.42,.37,.63,0,.51,-.37,.63,-.53,.42},
        {-.63,-.08,-.73,-.34,-.56,-.47,-.38,-.26,-.44,-.05,-.63,-.08},
        {-.27,-.25,-.31,-.60,-.13,-.69,-.04,-.49,-.10,-.24,-.27,-.25},
        {.27,-.25,.31,-.60,.13,-.69,.04,-.49,.10,-.24,.27,-.25},
        {.63,-.08,.73,-.34,.56,-.47,.38,-.26,.44,-.05,.63,-.08}},
    crystal={{0,-.8,.62,-.24,.39,.49,0,.78,-.39,.49,-.62,-.24,0,-.8},{0,-.8,-.23,-.21,0,.78,.23,-.21,0,-.8},{-.62,-.24,.62,-.24}},
}
local colors={
    flame={1,.52,.36},frost={.50,.88,1},wave={.39,.72,1},gale={.52,.90,.72},spark={1,.81,.38},
    stone={.83,.67,.53},orbit={.66,.69,1},shadow={.73,.66,.98},heal={.51,.96,.71},ward={.53,.82,1},
    eye={.87,.57,.95},fang={.48,.86,1},petal={.68,.95,.57},star={1,.81,.47},
    time={.73,.73,1},swap={1,.62,.65},scroll={.68,.82,1},merge={.99,.78,.48},
    music={.97,.73,.44},dice={.97,.81,.52},mask={.77,.73,.99},paw={.69,.92,.61},
    crystal={.72,.65,1},dual={.88,.77,1},blade={.85,.71,1},
}
local function starts(s,p)return s:sub(1,#p)==p end
function M.resolve(job,n,g)
    if n.tag=='gate'then return 'merge',colors.merge end
    local row=n.row
    local name=(n.tag=='trait' and g.group.name or row and row.name or ''):lower()
    local k
    if row and (row.specialty=='roll' or name=='wild card' or name=='double-up' or name=='phantom roll')then k='dice'
    elseif row and row.spell and row.spell.kind=='song' or job=='BRD' and name=='soul voice'then k='music'
    elseif row and row.specialty=='frame' or job=='PUP' and row and row.lane==2 then k='mask'
    elseif row and row.specialty=='pact' then k='orbit'
    elseif row and (row.specialty=='pet' or row.spell and row.spell.method=='avatar') then k='paw'
    elseif name:find('dual wield',1,true)then k='dual'
    elseif name:find('utsusemi',1,true) or name:find('tonko',1,true) or name=='stealth' or name=='blink'then k='shadow'
    elseif name=='convert'then k='swap'
    elseif name:find('fast cast',1,true) or name=='chainspell' or name=='chain affinity'then k='time'
    elseif name:find('regen',1,true) or starts(name,'cure') or name:find('heal',1,true) or name=='pollen' or name=='magic fruit'then k='heal'
    elseif name:find('refresh',1,true) or name:find('conserve mp',1,true) or name=='manafont' or name:find('clear mind',1,true) then k='crystal'
    elseif starts(name,'fire') or starts(name,'firaga') or starts(name,'katon') or name:find('flare',1,true) or name:find('blaze',1,true)then k='flame'
    elseif starts(name,'blizz') or starts(name,'hyoton') or name:find('freeze',1,true) or name:find('ice',1,true)then k='frost'
    elseif starts(name,'water') or starts(name,'suiton') or name:find('flood',1,true)then k='wave'
    elseif starts(name,'aero') or starts(name,'huton') or name:find('tornado',1,true)then k='gale'
    elseif starts(name,'thund') or starts(name,'raiton') or name:find('burst',1,true) or name:find('shock',1,true)then k='spark'
    elseif starts(name,'stone') or starts(name,'doton') or name:find('quake',1,true)then k='stone'
    elseif name:find('warp',1,true) or name=='escape' or name=='tractor'then k='orbit'
    elseif name:find('protect',1,true) or name:find('shell',1,true) or name:find('resist',1,true) or name:find('defense',1,true) then k='ward'
    elseif name:find('killer',1,true) or name:find('bite',1,true) then k='fang'
    elseif n.tag=='trait' or row and row.lane==3 then k='petal'
    elseif row and row.lane==2 then k=job=='NIN' and 'blade' or 'star'
    elseif job=='BLU'then k='fang'
    elseif row and row.spell and row.spell.role=='Enfeebling'then k='eye'
    else k=job=='NIN' and 'blade' or 'scroll' end
    return k,colors[k]
end
function M.draw(d,id,x,y,r,color,w)
    local shape=forms[id] or forms.star
    for _,path in ipairs(shape)do
        for n=1,#path-2,2 do
            d:AddLine({x+path[n]*r,y+path[n+1]*r},{x+path[n+2]*r,y+path[n+3]*r},color,w)
        end
    end
end
M.shapes=forms
return M
