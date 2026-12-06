-- Read-only, personal repeat projection for two explicitly reviewed quests.
-- Canonical guide rows/history stay intact; helpers and invitation anchors use
-- the original route. Never infer a run from journal, inventory or helper state.
local M={}
local keys={['128:15']={'ingredients','outcome'},['128:14']={'wings','repeat-result'}}
local result={id='repeat-result',title='Inspect this repeat turn-in result manually',
    zone='Al Zahbi',zone_id=48,where='Suldiran, J-10, tower second floor; gil balance',
    text='Trade exactly two Imp Wings with no extras → finish the exchange → check your gil and Inventory. Check this step only after confirming this turn-in succeeded.',
    complete_when='This run\'s successful turn-in and actual result are manually confirmed; old journal completion is not proof. Leave unchecked after a failed or partial turn-in.'}
local views=setmetatable({},{__mode='k'})
local function copy(t)local out={};for k,v in pairs(t or {})do out[k]=v end;return out end
function M.supported(key)return keys[key]~=nil end
function M.is_repeat(c,key)
    if not keys[key] or type(c)~='table' then return false end
    local q=c.quest_steps;local progress=type(q)=='table' and q.progress
    local r=type(progress)=='table' and progress[key]
    return type(r)=='table' and r.repeat_run==true
end
-- A consumed exact-ID policy, not guide metadata. New result credit is denied
-- even outside repeat context, on direct rank calls and saved-check import.
function M.no_step_xp(key,id)return key=='128:14' and id=='repeat-result' end
function M.manual_only(key,id)return M.no_step_xp(key,id) end
function M.guide(c,key,g,context)
    if context=='helper' or not g or g.repeatable~=true or not M.is_repeat(c,key) then return g end
    local cached=views[g];if cached then return cached end
    local out=copy(g);out.steps={}
    local by_id={};for _,step in ipairs(g.steps or {})do by_id[step.id]=step end
    for _,id in ipairs(keys[key])do
        local step=id=='repeat-result' and result or by_id[id]
        assert(step,'reviewed repeat checkpoint missing: '..id)
        out.steps[#out.steps+1]=step
    end
    if key=='128:14' then
        out.requirements={}
        for _,req in ipairs(g.requirements or {})do
            local row=copy(req);row.required_until='repeat-result';out.requirements[#out.requirements+1]=row
        end
    end
    views[g]=out;return out
end
return M
