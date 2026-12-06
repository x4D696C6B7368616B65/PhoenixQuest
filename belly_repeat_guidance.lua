-- Display guidance only. Never replace a checklist row or infer completion.
local D=require('detector')
local M={key='112:26',checklist='Original first-time checklist'}
local port,id=112,26
local action='Trade one supported fish to Zaldon in Selbina. Leave room for a prize and finish the scene.'
local rules='Fishing must be enabled. No reacceptance, Fishing 30 check or wait. Check the result; a prize is not guaranteed.'
local direct={title='Repeat fish examination',action=action,rules=rules}
local conditional='After first completion: '..action
local unconfirmed={title=direct.title,action=conditional,rules=rules}
local saved={title=direct.title..' (saved journal)',action=conditional,rules=rules}
function M.view(c,state,key)
    if key~=M.key then return end
    local q=c.quest_steps
    local p=type(q)=='table' and q.progress
    local r=type(p)=='table' and p[key]
    if type(r)~='table' or r.repeat_run~=true then return end
    local owner=type(c.mog_rank)=='table' and c.mog_rank.owner
    if type(owner)=='string' and owner~='' and state and state.owner==owner
        and state.bound_config==c and D.flag(state,'completed',port,id)==true then
        if state.saved and state.saved[port]==true then return saved end
        if state.seen and (state.seen[D.logs[port].completed] or 0)>0 then return direct end
    end
    return unconfirmed
end
return M
