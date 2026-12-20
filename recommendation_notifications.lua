local RF=require('recipe_filter');local P=require('preferences');local D=require('detector')
local Q=require('quest_items');local Steps=require('quest_steps')
local Availability=require('phoenix_availability')
local Items=require('item_catalog')
local M={login_window=30}
M.crafts={'All crafts','Cooking','Woodworking','Smithing','Goldsmithing','Clothcraft','Leathercraft','Bonecraft','Alchemy','Fishing bait'}
local function finite(n)return type(n)=='number' and n==n and n>=0 and n<4102444800 end
local function value(t,fallback)return type(t)=='table' and t[1]~=nil and t[1] or fallback end
function M.ensure(c)
    if type(c.recommendations)~='table'then c.recommendations={}end
    local p=c.recommendations;local enabled=not (c.ui and c.ui.item_alerts and c.ui.item_alerts[1]==false)
    for _,k in ipairs({'quest','recipe'})do
        if type(p[k])~='table' or type(p[k][1])~='boolean'then p[k]={enabled}end
    end
    p.next_at=nil -- Retire legacy timed batches, including saved cooldowns.
    if type(p.seen)~='table'then p.seen={}end
    local seconds=type(p.seconds)=='table' and p.seconds[1]
    if not finite(seconds) or seconds%1~=0 or seconds<3 or seconds>60 then p.seconds={7}end
    return p
end
function M.reset()M.live=nil end
function M.bind(c,owner)
    local p=M.ensure(c)
    if type(owner)~='string' or owner==''then M.reset();return end
    if p.owner~=owner then p.owner=owner;p.seen={}end
    if M.live and (M.live.config~=c or M.live.owner~=owner)then M.reset()end
end
local function live(c)
    local p=M.ensure(c)
    if not M.live or M.live.config~=c or M.live.owner~=p.owner then M.live={config=c,owner=p.owner}end
    return M.live
end
function M.ready(ctx)
    local owner=M.ensure(ctx.config).owner
    return ctx.recommendation_ready==true and type(ctx.counts)=='table' and type(owner)=='string'
        and ctx.state and ctx.state.owner==owner
end
function M.eligible(ctx,row,automatic)
    if not row or not row.definition or not ctx.counts or Availability.later_gobbiebag(row.key) then return false end
    local c=ctx.config;local u=c.ui or {};local d=row.definition;local craft=d.kind=='craft'
    if d.kind=='event' or (d.kind and not craft)then return false end
    local p=M.ensure(c);if automatic and not p[craft and 'recipe' or 'quest'][1]then return false end
    local mode=value(u.use_filter,0)
    if craft and mode==1 or not craft and mode==2 then return false end
    if P.aggregate_silent(c,row.key,d.items) or not P.visible(c,row.key,d,ctx.counts)then return false end
    if craft then
        if not u.show_crafts or u.show_crafts[1]~=true then return false end
        local progress=Q.progress(d,ctx.counts)
        local selected=M.crafts[value(u.craft_filter,0)+1] or 'All crafts'
        if not RF.visible(d,c,selected,progress.ready,false) or not RF.material_visible(progress,value(u.material_filter,0))then return false end
        if value(u.skillups_only,false) and not select(3,RF.skillup(d,c))then return false end
    else
        if not ctx.state or Steps.hidden(c,ctx.state,row.key)then return false end
        if D.flag(ctx.state,'completed',d.port,d.id)==true and not d.repeatable then return false end
        local record=c.quest_steps and c.quest_steps.progress and c.quest_steps.progress[row.key]
        if record and record.manual_complete and not d.repeatable then return false end
    end
    return true
end
-- Zone-in is sent for normal zones and Mog Houses too. Arm it only after
-- starting at character select or receiving the server's explicit logout.
function M.bootstrap(core,settings)
    local ok,status=pcall(function()return core:GetMemoryManager():GetPlayer():GetLoginStatus()end)
    M.waiting=not settings.logged_in and ok and status==0
end
function M.incoming(e,parse_login,now)
    if e.id==0x00B then
        M.ticket=nil
        if e.size>=8 and e.data:byte(5)==1 then M.waiting=true end
    elseif e.id==0x00A and M.waiting then
        local receipt=parse_login(e)
        if receipt then
            M.waiting=false
            M.ticket={owner=tostring(receipt.id)..':'..receipt.name,at=now}
        end
    end
end
function M.safe_to_show(core,owner)
    local ok,safe=pcall(function()
        local mem=core:GetMemoryManager();local player=mem:GetPlayer()
        local party,entity=mem:GetParty(),mem:GetEntity()
        if player:GetIsZoning()~=0 or player:GetLoginStatus()~=2 then return false end
        local index,id=party:GetMemberTargetIndex(0),party:GetMemberServerId(0)
        if type(index)~='number' or index<1 or index>2047 or entity:GetServerId(index)~=id
            or tostring(id)..':'..party:GetMemberName(0)~=owner or entity:GetStatus(index)~=0 then return false end
        -- Check nearby party engagement at admission (including a healer
        -- who is not personally engaged). This is not a background poll.
        for slot=1,5 do
            local other=party:GetMemberTargetIndex(slot)
            if type(other)=='number' and other>=1 and other<=2047 then
                local server=party:GetMemberServerId(slot)
                if server and server~=0 and entity:GetServerId(other)==server and entity:GetStatus(other)==1 then return false end
            end
        end
        return true
    end)
    return ok and safe==true
end
local function best(ctx,automatic)
    local best_row,best_at,count=nil,nil,0
    local seen=M.ensure(ctx.config).seen
    for _,row in ipairs(ctx.item_matches or {})do
        if M.eligible(ctx,row,automatic)then
            count=count+1
            local at=finite(seen[row.key]) and seen[row.key] or 0
            if not best_row or at<best_at or (at==best_at and
                (row.progress.ready and not best_row.progress.ready or row.progress.ready==best_row.progress.ready and
                    (row.definition.name<best_row.definition.name or row.definition.name==best_row.definition.name and row.key<best_row.key)))then
                best_row,best_at=row,at
            end
        end
    end
    return best_row,count
end
local function remember(p,row,now)
    p.seen[row.key]=now
    local seen={};for key,at in pairs(p.seen)do if type(key)=='string' and finite(at)then seen[#seen+1]={key=key,at=at}end end
    table.sort(seen,function(a,b)return a.at==b.at and a.key<b.key or a.at>b.at end)
    p.seen={};for n=1,math.min(128,#seen)do p.seen[seen[n].key]=seen[n].at end
end
function M.hide(c)local s=live(c);s.current=nil end
function M.cancel_login()M.ticket=nil end
function M.open(c)
    M.ticket=nil -- Explicitly opening suggestions takes the place of the login popup.
    live(c).current={manual=true}
end
function M.mute(c,r,key)
    P.set(c,'uses',key,'mute')
    if not r.manual then M.hide(c)end
end
function M.active()
    return M.ticket~=nil or (M.live and M.live.current~=nil) or false
end
function M.current(ctx,now,clock,blocked)
    if not M.active()then return end
    local s=live(ctx.config);local p=M.ensure(ctx.config)
    local r=s.current
    local ready=M.ready(ctx)
    if r then
        if r.manual then
            if blocked then return end
            -- Refresh against the current inventory when it changes, not every frame.
            if ready and (not r.ready or r.matches~=ctx.item_matches or r.counts~=ctx.counts
                or r.row and not M.eligible(ctx,r.row,false))then
                r.row,r.total=best(ctx,false);r.matches=ctx.item_matches;r.counts=ctx.counts
            elseif not ready then r.row=nil;r.total=0 end
            r.ready=ready
            return r,false
        end
        if not ready or blocked or not ctx.recommendation_safe or not ctx.recommendation_safe()
            or not M.eligible(ctx,r.row,true)then s.current=nil;return end
        return r,false
    end
    local ticket=M.ticket
    if not ticket then return end
    if not finite(now) or now<ticket.at or now-ticket.at>=M.login_window then M.ticket=nil;return end
    if not ready or p.owner~=ticket.owner then return end
    if not ctx.recommendation_safe or not ctx.recommendation_safe()then M.ticket=nil;return end
    if blocked then return end
    M.ticket=nil -- Empty, dismissed or timed out: never reschedule this login.
    if not p.quest[1] and not p.recipe[1]then return end
    local row,total=best(ctx,true)
    if not row then return end
    s.current={row=row,total=total,remaining=p.seconds[1],last=clock,ready=true}
    remember(p,row,now)
    return s.current,true
end
function M.tick(c,clock,hovered)
    local r=live(c).current
    if not r or r.manual or not finite(clock)then return end
    local elapsed=math.max(0,clock-(r.last or clock))
    if not hovered and not r.hovered then r.remaining=r.remaining-elapsed end
    r.last=clock;r.hovered=hovered
    if r.remaining<=0 then M.hide(c)end
end
function M.describe(ctx,row)
    local d=row.definition;local owned={}
    for item in pairs(d.items)do
        local id=tonumber(item);local n=ctx.counts and ctx.counts[id] or 0
        if id~=d.crystal and n>0 then
            local item=Items.get(id);local name=item and item.name or d.names[id] or ('Item #'..id)
            owned[#owned+1]={id=id,text=name..' x'..n}
        end
    end
    table.sort(owned,function(a,b)return a.id<b.id end)
    local names={};for n=1,math.min(2,#owned)do names[#names+1]=owned[n].text end
    local have='Have: '..table.concat(names,', ')..(#owned>2 and (' + '..(#owned-2)..' more') or '')
    local progress=Q.progress(d,ctx.counts)
    if d.kind=='craft'then
        local status=progress.main_ready and 'Materials ready in Inventory' or progress.ready and 'Materials owned; move to Inventory' or (#progress.missing..' ingredient type(s) still needed')
        local ability=RF.ability(d)
        if ability~=true then status=status..(ability==false and ' | Required key item missing' or ' | Key item unconfirmed')end
        local skill=RF.effective(ctx.config,d.craft)
        local badge,detail,skillup=RF.skillup(d,ctx.config)
        local label=skillup and 'RECIPE | SKILL-UP' or badge=='CAPPED' and 'RECIPE | ITEM USE' or badge=='SKILL ?' and 'RECIPE | SKILL UNKNOWN' or 'RECIPE | OUT OF RANGE'
        local levels=d.craft..(skill and (' '..skill..' /') or '')..' cap '..d.cap
        if skillup and skill and skill>=d.cap then levels=levels..' | '..detail end
        return have,levels..' | '..status,label
    end
    local note=d.note or 'Review the quest for turn-in details.'
    local sentence=note:match('^(.-%.)%s');if sentence then note=sentence end
    if #note>128 then note=note:sub(1,125):gsub('%s+%S*$','')..'...'end
    if D.flag(ctx.state,'completed',d.port,d.id)==nil and not d.repeatable then note='Journal unconfirmed. '..note end
    return have,note,'QUEST'
end
return M
