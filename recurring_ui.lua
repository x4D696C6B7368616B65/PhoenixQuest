local R=require('recurring')
local Data=require('recurring_data')
local M={config=nil,edits={}}
local Help=require('ui_help')
local Fit=require('board_tile_ui').fit
local function width(v)
 if type(v)=='number' then return v end
 local ok,n=pcall(function()return v.x or v[1]end);return ok and n or 0
end
local function available(i) return type(i.GetContentRegionAvail)=='function' and width(i.GetContentRegionAvail()) or 600 end
local function field(i,label)
 i.TextWrapped(label);if type(i.SetNextItemWidth)=='function' then i.SetNextItemWidth(math.max(1,available(i))) end
end
local function button(i,label)
 local name=label:match('^(.-)##') or label
 local padding=14;if type(i.GetStyle)=='function' then padding=width(i.GetStyle().FramePadding) end
 local shown=Fit(i,name,math.max(1,available(i)-padding*2))
 local clicked=i.Button(shown..'###'..label)
 if shown~=name then Help.tip(i,name) end
 return clicked
end
function M.close() M.settings=nil;M.confirm_clear=nil end
local labels={};for _,g in ipairs(R.groups) do labels[#labels+1]=g.name end
local function text(imgui,s) imgui.TextWrapped(s) end
local function save(ctx,change) if change then ctx.save() end end
function M.countdown(s)
    s=math.max(0,s);return string.format('%dd %02dh %02dm',math.floor(s/86400),math.floor(s/3600)%24,math.floor(s/60)%60)
end
function M.draw(imgui,ctx)
    if M.config~=ctx.config then M.config=ctx.config;M.edits={};M.close() end
    local p=R.ensure(ctx.config);local now=os.time()
    field(imgui,'ENM route')
    if imgui.Combo('##enm_route',p.selected,table.concat(labels,'\0')..'\0\0') then M.close();ctx.save() end
    text(imgui,'Manual ENM record')
    Help.tip(imgui,'Ten entry-item groups use elapsed cooldowns, separate from weekly checklist resets. Confirm entry, result and reward separately. Losing a key item does not prove that you fought or won. Live cooldown, mission eligibility, entry and reward events are not detected. Ask the pickup NPC or an ENM timer NPC for the actual wait.')
    local g=R.groups[p.selected[1]+1];local r=R.record(ctx.config,g.id);local s=R.status(ctx.config,g.id,now)
    local tracked={r.tracked==true};if imgui.Checkbox('Track##enm_'..g.id,tracked) then save(ctx,R.track(ctx.config,g.id,tracked[1])) end
    text(imgui,g.npc..' | '..g.area)
    text(imgui,g.key_name..' | '..(s.held==nil and 'Ownership unknown' or (s.held and 'Held' or 'Not held')..' ('..s.held_origin..')'))
    text(imgui,s.label..(s.remaining and (' | '..(s.remaining>0 and M.countdown(s.remaining) or 'Recorded wait elapsed')) or ' | No timer recorded'))
    if s.due then text(imgui,'Recorded next check: '..os.date('!%Y-%m-%d %H:%M UTC',s.due)..' | '..(s.clock_origin or 'unknown')) end
    text(imgui,'Battles: '..g.battles)
    for i,step in ipairs(g.steps) do text(imgui,i..'. '..step) end
    if g.note then text(imgui,g.note) end
    if button(imgui,'Entry item picked up now##enm_'..g.id) then save(ctx,R.mark(ctx.config,g.id,'pickup',now)) end
    if button(imgui,'Entered battlefield now##enm_'..g.id) then save(ctx,R.mark(ctx.config,g.id,'entry',now)) end
    if button(imgui,'Reward collected now##enm_'..g.id) then save(ctx,R.mark(ctx.config,g.id,'reward',now)) end
    if r.reward_at then text(imgui,'Reward collection recorded manually: '..os.date('!%Y-%m-%d %H:%M UTC',r.reward_at)) end
    if #r.history>0 and button(imgui,'Undo ENM change##enm_'..g.id) then save(ctx,R.undo(ctx.config,g.id));M.edits[g.id]=nil end
    if button(imgui,'Timer settings##enm_'..g.id) then M.settings=not M.settings;M.confirm_clear=nil end
    if M.settings then
        text(imgui,Data.review)
        local e=M.edits[g.id]
        if not e then e={hours={r.hours},basis={r.basis=='entry' and 0 or 1},ago={0},remaining={0}};M.edits[g.id]=e end
        field(imgui,'Cooldown hours');imgui.InputInt('##enm_hours_'..g.id,e.hours)
        field(imgui,'Start cooldown at');imgui.Combo('##enm_basis_'..g.id,e.basis,'Battlefield entry (era reference)\0Key-item pickup (public Phoenix code)\0\0')
        if button(imgui,'Save future timer settings##enm_'..g.id) then
            if e.hours[1]>=1 and e.hours[1]<=720 then save(ctx,R.configure(ctx.config,g.id,e.hours[1],e.basis[1]==0 and 'entry' or 'pickup'));e.error=nil else e.error='Enter 1 to 720 hours.' end
        end
        text(imgui,'Changing settings preserves existing deadlines. Use a correction below to replace one.')
        field(imgui,'Hours since pickup / entry');imgui.InputInt('##enm_ago_'..g.id,e.ago)
        if button(imgui,'Record earlier pickup##enm_'..g.id) then
            if e.ago[1]>=0 and e.ago[1]<=720 then save(ctx,R.mark(ctx.config,g.id,'pickup',now-e.ago[1]*3600));e.error=nil else e.error='Use 0 to 720 elapsed hours.' end
        end
        if button(imgui,'Record earlier entry##enm_'..g.id) then
            if e.ago[1]>=0 and e.ago[1]<=720 then save(ctx,R.mark(ctx.config,g.id,'entry',now-e.ago[1]*3600));e.error=nil else e.error='Use 0 to 720 elapsed hours.' end
        end
        field(imgui,'NPC hours remaining');imgui.InputInt('##enm_remaining_'..g.id,e.remaining)
        if button(imgui,'Use NPC-reported remaining time##enm_'..g.id) then
            if R.report_remaining(ctx.config,g.id,e.remaining[1],now) then ctx.save();e.error=nil else e.error='Use 0 to 720 remaining hours.' end
        end
        if button(imgui,'Entry item no longer held (manual)##enm_'..g.id) then save(ctx,R.mark(ctx.config,g.id,'missing',now)) end
        if M.confirm_clear==g.id then
            text(imgui,'Clear '..g.name..' pickup, entry, reward and timer notes? This does not reset the game cooldown. Undo remains available.')
            if button(imgui,'Confirm clear##enm_'..g.id) then save(ctx,R.mark(ctx.config,g.id,'clear',now));M.confirm_clear=nil end
            if button(imgui,'Cancel clear##enm_'..g.id) then M.confirm_clear=nil end
        elseif button(imgui,'Clear this ENM record##enm_'..g.id) then M.confirm_clear=g.id end
        if e.error then text(imgui,e.error) end
    end
end
return M
