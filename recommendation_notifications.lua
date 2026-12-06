local RF=require('recipe_filter');local P=require('preferences');local D=require('detector')
local Q=require('quest_items');local Steps=require('quest_steps')
local Items=require('item_catalog')
local M={cooldown=3600,limit=2}
M.crafts={'All crafts','Cooking','Woodworking','Smithing','Goldsmithing','Clothcraft','Leathercraft','Bonecraft','Alchemy','Fishing bait'}
local function finite(n)return type(n)=='number' and n==n and n>=0 and n<4102444800 end
local function value(t,fallback)return type(t)=='table' and t[1]~=nil and t[1] or fallback end
function M.ensure(c)
    if type(c.recommendations)~='table'then c.recommendations={}end
    local p=c.recommendations;local enabled=not (c.ui and c.ui.item_alerts and c.ui.item_alerts[1]==false)
    for _,k in ipairs({'quest','recipe'})do
        if type(p[k])~='table' or type(p[k][1])~='boolean'then p[k]={enabled}end
    end
    if not finite(p.next_at)then p.next_at=0 end
    if type(p.seen)~='table'then p.seen={}end
    local seconds=type(p.seconds)=='table' and p.seconds[1]
    if not finite(seconds) or seconds%1~=0 or seconds<3 or seconds>60 then p.seconds={7}end
    return p
end
function M.reset()M.live=nil end
function M.bind(c,owner)
    local p=M.ensure(c)
    if type(owner)~='string' or owner==''then M.reset();return end
    if p.owner~=owner then p.owner=owner;p.next_at=0;p.seen={}end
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
function M.eligible(ctx,row)
    if not row or not row.definition or not ctx.counts then return false end
    local c=ctx.config;local u=c.ui or {};local d=row.definition;local craft=d.kind=='craft'
    if d.kind=='event' or (d.kind and not craft)then return false end
    local p=M.ensure(c);if not p[craft and 'recipe' or 'quest'][1]then return false end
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
function M.offer(ctx,now)
    local s=live(ctx.config);s.pending=nil
    if not M.ready(ctx)then s.current=nil;return end
    local p=M.ensure(ctx.config)
    if s.current or not finite(now) or now<p.next_at or (not p.quest[1] and not p.recipe[1])then return end
    local rows={}
    for _,row in ipairs(ctx.item_matches or {})do if M.eligible(ctx,row)then rows[#rows+1]=row end end
    table.sort(rows,function(a,b)
        local aa,bb=p.seen[a.key],p.seen[b.key];aa=finite(aa) and aa or 0;bb=finite(bb) and bb or 0
        if aa~=bb then return aa<bb end
        if a.progress.ready~=b.progress.ready then return a.progress.ready end
        if a.definition.name~=b.definition.name then return a.definition.name<b.definition.name end
        return a.key<b.key
    end)
    local chosen,keys={},{}
    local function add(row)if row and not keys[row.key] and #chosen<M.limit then chosen[#chosen+1]=row;keys[row.key]=true end end
    for _,kind in ipairs({'quest','recipe'})do
        for _,row in ipairs(rows)do if (row.definition.kind=='craft' and 'recipe' or 'quest')==kind then add(row);break end end
    end
    for _,row in ipairs(rows)do add(row)end
    if #chosen>0 then s.pending={rows=chosen,total=#rows}end
end
function M.hide(c)local s=live(c);s.current=nil;s.pending=nil end
function M.dismiss(c,key)
    local s=live(c);local r=s.current;if not r then return false end
    for n,row in ipairs(r.rows)do
        if row.key==key then
            table.remove(r.rows,n)
            if #r.rows==0 then s.current=nil end
            return true
        end
    end
    return false
end
function M.current(ctx,now,clock,blocked)
    local s=live(ctx.config);local p=M.ensure(ctx.config)
    if not M.ready(ctx)then M.hide(ctx.config);return end
    if s.current then
        for n=#s.current.rows,1,-1 do if not M.eligible(ctx,s.current.rows[n])then table.remove(s.current.rows,n)end end
        if #s.current.rows==0 then s.current=nil end
    end
    if blocked then if s.current then s.current.last=clock;s.current.hovered=false end;return end
    if not s.current and s.pending and finite(now) and now>=p.next_at then
        local rows={};for _,row in ipairs(s.pending.rows)do if M.eligible(ctx,row)then rows[#rows+1]=row end end
        if #rows==0 then s.pending=nil;return end
        s.current={rows=rows,total=s.pending.total,remaining=p.seconds[1],last=clock};s.pending=nil
        p.next_at=now+M.cooldown
        for _,row in ipairs(rows)do p.seen[row.key]=now end
        local seen={};for key,at in pairs(p.seen)do if type(key)=='string' and finite(at)then seen[#seen+1]={key=key,at=at}end end
        table.sort(seen,function(a,b)return a.at==b.at and a.key<b.key or a.at>b.at end)
        p.seen={};for n=1,math.min(128,#seen)do p.seen[seen[n].key]=seen[n].at end
        return s.current,true
    end
    return s.current,false
end
function M.tick(c,clock,hovered)
    local s=live(c);local r=s.current;if not r or not finite(clock)then return end
    local elapsed=math.max(0,clock-(r.last or clock))
    if not hovered and not r.hovered then r.remaining=r.remaining-elapsed end
    r.last=clock;r.hovered=hovered
    if r.remaining<=0 then s.current=nil end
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
