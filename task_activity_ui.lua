-- One local rank panel below the current Tasks body. Explicit external rank
-- navigation still uses life_journal_ui.open_activity.
local M={}
local config,owner,view,active
local function identity(c)return type(c.mog_rank)=='table' and c.mog_rank.owner or nil end
function M.clear()active=nil end
function M.sync(ctx,ui)
    local next_view=ui.tab=='Tasks' and ui.task_view or nil
    local next_owner=identity(ctx.config)
    if config~=ctx.config or owner~=next_owner or view~=next_view then active=nil end
    config=ctx.config;owner=next_owner;view=next_view
end
function M.open(ctx,key)
    if config~=ctx.config or owner~=identity(ctx.config) or not view then return false end
    if not require('activity_ranks').data[key] then return false end
    active=key
    return true
end
function M.draw(i,ctx,ui)
    M.sync(ctx,ui)
    if not active then return end
    local key=active
    i.PushID('task_activity:'..view..':'..key)
    i.Spacing();i.Separator();i.Spacing()
    i.TextWrapped(require('activity_ranks').data[key].name..' | Titles and colors')
    if i.SmallButton('Close rank details##task_activity_close')then
        active=nil
    else
        require('activity_ranks_ui').draw(i,ctx,key)
    end
    i.PopID()
end
return M
