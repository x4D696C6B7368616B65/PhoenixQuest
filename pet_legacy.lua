local M={}
M.titles={
 'Ryan Johnson','Ryan Johnson: Spark','Ryan Johnson: Kindled','Ryan Johnson: Aura',
 'Ryan Johnson: Flare','Ryan Johnson: Overdrive','Ryan Johnson: Limit Break','Ryan Johnson: Super',
 'Ryan Johnson: Supercharged','Ryan Johnson: Golden Fury','Ryan Johnson: Golden Storm','Ryan Johnson: Solar Fist',
 'Ryan Johnson: Sunbreaker','Ryan Johnson: Burning Halo','Ryan Johnson: Super II','Ryan Johnson: Thunderheart',
 'Ryan Johnson: Lightning Crown','Ryan Johnson: Stormforged','Ryan Johnson: Thunder God','Ryan Johnson: Skybreaker',
 'Ryan Johnson: Super III','Ryan Johnson: Crimson Surge','Ryan Johnson: Crimson Nova','Ryan Johnson: Blood Sun',
 'Ryan Johnson: Hellfire Halo','Ryan Johnson: Red Eclipse','Ryan Johnson: Worldbreaker','Ryan Johnson: Primal',
 'Ryan Johnson: Primal Roar','Ryan Johnson: Primal Wrath','Ryan Johnson: Moonfang','Ryan Johnson: Full Moon',
 'Ryan Johnson: Moonbreaker','Ryan Johnson: Astral Beast','Ryan Johnson: Godfire','Ryan Johnson: Azure',
 'Ryan Johnson: Azure Burst','Ryan Johnson: Azure Tempest','Ryan Johnson: Starfire','Ryan Johnson: Heavenbreaker',
 'Ryan Johnson: Celestial Wrath','Ryan Johnson: Cosmic Overdrive','Ryan Johnson: Ultra','Ryan Johnson: Voidfire',
 'Ryan Johnson: Violet Reign','Ryan Johnson: Phantom Halo','Ryan Johnson: Event Horizon','Ryan Johnson: Singularity',
 'Ryan Johnson: Unbound','Ryan Johnson: Silver Instinct','Ryan Johnson: Perfect Instinct','Ryan Johnson: White Eclipse',
 'Ryan Johnson: Limitless','Ryan Johnson: Eternal Halo','Ryan Johnson: Omega','Ryan Johnson: Beyond Infinity',
 'Ryan Johnson: Final Form',
}
M.thresholds={};for n=1,#M.titles do M.thresholds[n]=n*57 end
M.track={name='Ryan Johnson',color={1,.73,.20},titles=M.titles,thresholds=M.thresholds,hidden=true,
 note='A second path beside your pet ranks. Every 57 successful charms reveals another form; regular pet progression continues.'}
function M.tier(count)return math.min(#M.titles,math.max(0,math.floor((tonumber(count) or 0)/57)))end
function M.band(index)return 1+math.floor((index-1)*6/(#M.titles-1))end
local colors={{1,.73,.20},{1,.92,.32},{1,.23,.18},{.96,.25,.64},{.20,.73,1},{.66,.38,1},{.82,.96,1}}
function M.color(index)
    local position=(index-1)*6/(#M.titles-1);local low=math.min(6,1+math.floor(position));local mix=position-(low-1)
    local out={};for n=1,3 do out[n]=colors[low][n]*(1-mix)+colors[low+1][n]*mix end;out[4]=1;return out
end
function M.sync(c)
    local R=require('mog_rank');local p=R.ensure(c);if not p.owner then return false end
    local g=require('pet_journal').ensure(c);local tier=M.tier(g.counts.charm)
    if type(g.legacy)~='table'then g.legacy={tier=0}end
    local state=g.legacy
    if type(state.tier)~='number' or state.tier%1~=0 or state.tier<0 or state.tier>#M.titles then state.tier=0 end
    if tier<=state.tier then return false end
    local first=state.tier==0;state.tier=tier
    local A=require('activity_ranks');local a=A.ensure(c);local t=a.tracks.ryan
    -- New forms become the displayed choice; other title tracks keep their place.
    t.title_index=nil
    if first then A.set_title(c,'ryan',true)end
    require('rank_celebration').emit(c,{key='ryan',index=tier,title=M.titles[tier],color=M.color(tier),special=true,
        detail=tier==#M.titles and 'Every limit broken. Final form unlocked.' or 'Something just awakened. A new form is yours.'})
    return true
end
return M
