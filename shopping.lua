-- Shared, current-stock material checklist. No reservations, deliveries or game input.
-- Only explicitly tracked goal requirements and pinned recipe ingredients are used.
local I=require('inventory')
local Alt=require('alt_inventory')
local Q=require('quest_items')
local Availability=require('phoenix_availability')
local Steps=require('quest_steps')
local Journal=require('journal')
local RF=require('recipe_filter')
local CQ=require('conquest')
local Vendors=require('vendors')
local source_data=require('ingredient_sources')
local M={}
local function finite(n) return type(n)=='number' and n==n and n~=math.huge and n~=-math.huge end
local function integer(n,lo,hi) return finite(n) and n%1==0 and n>=lo and (not hi or n<=hi) end
local function batches(value)
    value=tonumber(value)
    if not finite(value) then return 1 end
    return math.max(1,math.min(999,math.floor(value)))
end
function M.ensure(c)
    if type(c.shopping)~='table' then c.shopping={} end
    local s=c.shopping
    for _,field in ipairs({'batches','excluded','repeat_runs','alternatives'}) do
        if type(s[field])~='table' then s[field]={} end
    end
    s.version=1
    if type(s.use_alts)~='table' then s.use_alts={false} end
    for key,value in pairs(s.batches) do s.batches[key]=batches(value) end
    return s
end
local function repeatable(key,def)
    local ref=Journal.data[key]
    return (def and def.repeatable==true) or (ref and ref.repeat_status=='Repeatable (conditions)') or false
end
function M.set_batches(c,key,value)
    if type(key)~='string' then return false end
    local s=M.ensure(c);local n=batches(value)
    if (s.batches[key] or 1)==n then return false end
    s.batches[key]=n;return true
end
function M.set_included(c,key,value)
    if type(key)~='string' or type(value)~='boolean' then return false end
    local s=M.ensure(c);local is_repeat=repeatable(key,Q.definitions[key])
    local previous=s.excluded[key]~=true and (not is_repeat or s.repeat_runs[key]==true)
    if previous==value then return false end
    s.excluded[key]=not value or nil
    if is_repeat then s.repeat_runs[key]=value or nil end
    return true
end
function M.choose_alternative(c,key,id)
    if type(key)~='string' then return false end
    if id~=nil then id=tonumber(id);if not integer(id,1,65535) then return false end end
    local s=M.ensure(c)
    if s.alternatives[key]==id then return false end
    s.alternatives[key]=id;return true
end
local function sorted_keys(values)
    local out={};for key,value in pairs(type(values)=='table' and values or {}) do
        if value and type(key)=='string' then out[#out+1]=key end
    end
    table.sort(out);return out
end
-- status() initializes its own defaults. Keep those outside the caller's settings.
local function status_view(c)
    local view={quest_steps={}}
    for key,value in pairs(type(c.quest_steps)=='table' and c.quest_steps or {}) do view.quest_steps[key]=value end
    return view
end
local function warning(plan,kind,pin,message)
    plan.warnings[#plan.warnings+1]={kind=kind,key=pin and pin.key,label=pin and pin.label,message=message}
end
local function requirement_rows(req,names)
    local rows,seen={},{};local invalid=false
    if type(req)~='table' then return rows,true end
    for key,n in pairs(req) do
        local id=tonumber(key)
        if not integer(id,1,65535) or not integer(n,1,99999) then invalid=true
        elseif seen[id] then invalid=true;seen[id].need=math.max(seen[id].need,n)
        else
            local row={id=id,need=n,name=names and (names[id] or names[tostring(id)])}
            seen[id]=row;rows[#rows+1]=row
        end
    end
    table.sort(rows,function(a,b)return a.id<b.id end)
    return rows,invalid
end
local function count(values,id)
    if type(values)~='table' then return nil end
    local n=values[id]
    if n==nil then n=values[tostring(id)] end
    if n==nil then return 0 end
    return integer(n,0) and n or nil
end
local function add_pin(plan,s,pin,requirements,invalid,by_item)
    plan.pins[#plan.pins+1]=pin
    pin.requirements=requirements
    if pin.kind=='quest' and Availability.later_gobbiebag(pin.key) then
        pin.included=false;pin.reason='Later era: Wings of the Goddess';plan.excluded_count=plan.excluded_count+1;return
    end
    if pin.mode=='any' then
        local selected=tonumber(s.alternatives[pin.key])
        for _,req in ipairs(requirements) do if req.id==selected then pin.alternative=selected end end
    end
    pin.included=s.excluded[pin.key]~=true and (not pin.repeatable or s.repeat_runs[pin.key]==true)
    if pin.completed and not pin.repeatable then
        pin.included=false;pin.reason='Completed quest';plan.completed_count=plan.completed_count+1;return
    end
    if not pin.included then
        pin.reason=pin.repeatable and s.repeat_runs[pin.key]~=true and 'Choose to include one repeat run' or 'Excluded from shopping'
        plan.excluded_count=plan.excluded_count+1;return
    end
    plan.included_count=plan.included_count+1
    if invalid then warning(plan,'invalid_requirements',pin,'Some tracked requirements are invalid; check their item IDs and quantities.') end
    if #requirements==0 then
        warning(plan,'unknown_requirements',pin,'Item requirements are not mapped or tracked. This goal is not assumed material-ready.')
        return
    end
    local selected
    if pin.mode=='any' then
        selected=tonumber(s.alternatives[pin.key])
        local found=false
        for _,req in ipairs(requirements) do if req.id==selected then found=true end end
        if not found then
            warning(plan,'choose_alternative',pin,'Choose one item alternative. Alternatives have not been added together.')
            pin.unresolved=true;return
        end
        pin.alternative=selected
    elseif pin.mode~='all' then
        warning(plan,'unknown_mode',pin,'Requirement mode is unknown; no quantities have been assumed.')
        return
    end
    plan.resolved_count=plan.resolved_count+1
    for _,req in ipairs(requirements) do
        if not selected or selected==req.id then
            local row=by_item[req.id]
            if not row then
                row={id=req.id,name=req.name,need=0,sources={},references=source_data[req.id] or {}}
                by_item[req.id]=row;plan.rows[#plan.rows+1]=row
            elseif not row.name and req.name then row.name=req.name end
            local need=req.need*pin.batches
            row.need=row.need+need
            row.sources[#row.sources+1]={key=pin.key,label=pin.label,kind=pin.kind,quantity=need,per_batch=req.need,batches=pin.batches}
        end
    end
end
function M.plan(c,state,counts)
    local s=M.ensure(c)
    local plan={rows={},pins={},warnings={},included_count=0,excluded_count=0,completed_count=0,resolved_count=0,
        main_ready=false,all_owned=false,ready=false,inventory_known=type(counts)=='table',missing_types=0,move_types=0}
    local by_item={};local view=status_view(c)
    for _,key in ipairs(sorted_keys(c.goals)) do
        local goal=c.goals[key];local def=Q.definitions[key]
        local valid_goal=type(goal)=='table'
        local st=Steps.status(view,state,key)
        local pin={key=key,kind='quest',label=(valid_goal and goal.label) or (def and def.name) or key,
            repeatable=repeatable(key,def),completed=st.completed,batches=1,
            mode=(valid_goal and goal.requirement_mode) or 'all',guide_mapped=st.guide~=nil}
        -- Broad quest_reference relationships and guide prerequisites never silently
        -- become consumable demands. The user's tracked requirements are authoritative.
        local req,invalid=requirement_rows(valid_goal and goal.requirements or nil,def and def.names)
        add_pin(plan,s,pin,req,invalid,by_item)
    end
    for _,key in ipairs(sorted_keys(c.recipe_pins)) do
        local def=Q.definitions[key]
        local valid=def and def.kind=='craft'
        local pin={key=key,kind='recipe',label=valid and def.name or key,batches=batches(s.batches[key]),
            mode=valid and (def.mode or 'all') or 'all',ability=valid and RF.ability(def)}
        local req,invalid=requirement_rows(valid and def.items or nil,valid and def.names or nil)
        add_pin(plan,s,pin,req,invalid,by_item)
    end
    local main=I.main(counts)
    local unavailable=counts and type(counts._unavailable)=='table' and #counts._unavailable>0
    plan.owned_complete=plan.inventory_known and not unavailable
    local all_owned,main_ready=true,true
    for _,row in ipairs(plan.rows) do
        row.main_have=count(main,row.id);row.have=count(counts,row.id)
        row.inventory=row.main_have;row.owned=row.have
        row.main_ready=row.main_have~=nil and row.main_have>=row.need
        row.all_owned=row.have~=nil and row.have>=row.need
        row.owned_complete=plan.owned_complete and row.have~=nil
        row.main_missing=row.main_have and math.max(0,row.need-row.main_have) or nil
        row.missing=row.have and ((row.owned_complete or row.all_owned) and math.max(0,row.need-row.have) or nil) or nil
        row.missing_max=row.have and math.max(0,row.need-row.have) or nil
        row.move=row.main_have and row.have and math.max(0,math.min(row.need,row.have)-row.main_have) or nil
        row.locations=I.location(counts,row.id)
        local stock=Alt.stock(counts,row.id);row.alt_have=stock.total;row.alt_usable=stock.usable
        row.after_alts=s.use_alts[1] and row.missing and math.max(0,row.missing-stock.usable) or nil
        if not row.main_ready then main_ready=false end
        if not row.all_owned then all_owned=false end
        if row.missing and row.missing>0 then plan.missing_types=plan.missing_types+1 end
        if row.move and row.move>0 then plan.move_types=plan.move_types+1 end
        if row.main_have==nil or row.have==nil then plan.inventory_known=false end
    end
    if #plan.rows>0 and not plan.inventory_known then
        warning(plan,'inventory_unknown',nil,'Inventory counts are unavailable. Missing amounts and material readiness are unknown.')
    elseif #plan.rows>0 and unavailable then
        warning(plan,'bags_unavailable',nil,'Some bags were unavailable: '..table.concat(counts._unavailable,', ')..'. All-owned counts are observed minimums.')
    end
    table.sort(plan.rows,function(a,b)
        local an,bn=(a.name or ''):lower(),(b.name or ''):lower()
        if an~=bn then return an<bn end
        return a.id<b.id
    end)
    -- These are materials-only verdicts for the entire shared plan. Unresolved pins
    -- and empty plans never receive a green readiness verdict.
    plan.warning_count=#plan.warnings
    plan.has_requirements=#plan.rows>0
    plan.known_materials_owned=plan.has_requirements and all_owned
    plan.known_materials_in_inventory=plan.has_requirements and main_ready
    plan.all_owned=plan.known_materials_owned and plan.warning_count==0
    plan.main_ready=plan.known_materials_in_inventory and plan.warning_count==0
    plan.ready=plan.main_ready
    return plan
end
local function display(n) return n~=nil and tostring(n) or '?' end
local function save(ctx,changed) if changed then ctx.save() end end
local function item_name(ctx,row)
    if row.name then return row.name end
    if ctx.item_name then return ctx.item_name(row.id) or ('Item #'..row.id) end
    return 'Item #'..row.id
end
-- Selection and scroll state are transient; browsing never edits saved goals.
M.views=setmetatable({},{__mode='k'})
local Theme=require('theme')
local Help=require('ui_help')
local Fit=require('board_tile_ui').fit
local function width(i)
    local v=i.GetContentRegionAvail();return math.max(1,type(v)=='number' and v or v.x or v[1])
end
local function text(i,color,s) i.PushStyleColor(0,color);i.TextWrapped(s);i.PopStyleColor() end
local function line(i,color,s,help)
    i.PushStyleColor(0,color);i.TextUnformatted(Fit(i,s,width(i)));i.PopStyleColor();Help.tip(i,help or s)
end
local function button(i,label,id)
    local w=width(i);local style=i.GetStyle and i.GetStyle();local p=style and style.FramePadding
    local pad=type(p)=='number' and p or p and (p.x or p[1]) or 14
    local shown=Fit(i,label,math.max(1,w-pad*2))
    local pressed=i.Button(shown..'###'..id,{w,0});if shown~=label then Help.tip(i,label) end;return pressed
end
local function checkbox(i,label,id,value,help)
    local changed=i.Checkbox('##'..id,value);i.SameLine();i.TextWrapped(label);if help then Help.tip(i,help) end;return changed
end
local function warning_for(plan,key)
    local found={};for _,w in ipairs(plan.warnings) do if w.key==key then found[#found+1]=w end end;return found
end
local function pin_status(plan,pin)
    if pin.completed and not pin.repeatable then return 'Completed quest | skipped' end
    if not pin.included then return pin.reason end
    if #warning_for(plan,pin.key)>0 then return 'Needs review | included' end
    return pin.kind=='recipe' and ('Included | '..pin.batches..' batches') or 'Included quest'
end
local function material_status(row)
    if row.main_ready then return 'In Inventory' end
    if row.all_owned then return 'Move '..display(row.move)..' to Inventory' end
    return row.missing~=nil and ('Missing '..row.missing) or 'Missing unknown'
end
local function select_row(i,id,label,metadata,selected,color)
    if color then i.PushStyleColor(0,color) end
    local clicked=i.Selectable(Fit(i,label,width(i))..'###'..id,selected)
    if color then i.PopStyleColor() end
    Help.tip(i,label);line(i,Theme.colors.muted,metadata);return clicked
end
local function list_begin(i,id,n)
    local lineheight=i.GetTextLineHeightWithSpacing and i.GetTextLineHeightWithSpacing() or 22
    return i.BeginChild(id,{0,math.min(math.max(1,n),4)*lineheight*2+8},0,0)
end
local function pin_detail(i,ctx,plan,pin)
    local C=Theme.colors
    text(i,C.accent,pin.label)
    if pin.completed and not pin.repeatable then text(i,C.muted,'Completed quest: excluded automatically.');return end
    local included={pin.included}
    if checkbox(i,pin.repeatable and 'Include one repeat run' or 'Include in shopping','shopping_include_'..pin.kind..'_'..pin.key,included) then
        save(ctx,M.set_included(ctx.config,pin.key,included[1]))
    end
    if pin.kind=='recipe' then
        i.TextWrapped('Planned batches (1-999)');i.SetNextItemWidth(width(i));local value={pin.batches}
        if i.InputInt('##shopping_batches_'..pin.key,value) then save(ctx,M.set_batches(ctx.config,pin.key,value[1])) end
    end
    if pin.mode=='any' then
        local choices={'Choose one alternative'};local value={0}
        for index,req in ipairs(pin.requirements) do
            choices[#choices+1]=item_name(ctx,req)..' x'..req.need
            if pin.alternative==req.id then value[1]=index end
        end
        i.TextWrapped('Item alternative');i.SetNextItemWidth(width(i))
        if i.Combo('##shopping_alternative_'..pin.key,value,table.concat(choices,'\0')..'\0\0') then
            local chosen=pin.requirements[value[1]];save(ctx,M.choose_alternative(ctx.config,pin.key,chosen and chosen.id or nil))
        end
        text(i,C.muted,'ANY: choose one alternative; quantities are never added together.')
    end
    -- The selected goal retains explicit uncertainty even while excluded.
    if #pin.requirements==0 then text(i,C.amber,'Needs review: item requirements are not mapped or tracked. Material readiness is unknown.')
    else
        for _,w in ipairs(warning_for(plan,pin.key)) do text(i,C.amber,'Needs review: '..w.message) end
        for _,req in ipairs(pin.requirements) do
            text(i,C.text,item_name(ctx,req)..' x'..req.need..(pin.kind=='recipe' and ' per batch' or ''))
        end
    end
    if pin.repeatable then text(i,C.muted,'One selected run only. Confirm NPC eligibility and exclude it after that run; completion flags do not count repeat deliveries.') end
end
local function material_detail(i,ctx,row)
    local C=Theme.colors
    text(i,C.accent,item_name(ctx,row))
    text(i,C.text,'Need '..row.need..' | Inventory '..display(row.main_have)..' | All owned '..(not row.owned_complete and row.have~=nil and '>=' or '')..display(row.have)..' | Missing '..display(row.missing))
    if row.move and row.move>0 then text(i,C.amber,'Move to Inventory: '..row.move..' of the needed quantity.') end
    if not row.owned_complete then text(i,C.amber,row.have~=nil and 'Some bags are unavailable. All-owned count is an observed minimum; missing may be unknown.' or 'Inventory counts are unavailable. Missing amounts and readiness are unknown.') end
    if row.alt_have>0 then
        require('alt_inventory_ui').item(i,ctx,row.id)
        if row.after_alts~=nil then text(i,C.muted,'Buy after alt transfer: '..row.after_alts..' (estimate)') end
    end
    text(i,C.text,'Combined demand')
    for _,source in ipairs(row.sources) do
        local batch=source.kind=='recipe' and (' ('..source.batches..' batches x '..source.per_batch..')') or ''
        text(i,C.muted,source.label..': '..source.quantity..batch)
    end
    if row.locations~='' then text(i,C.muted,'Observed bags: '..row.locations) end
    if #row.references==0 then text(i,C.muted,'No BUY / FARM / FISH source mapped for this item.')
    else
        text(i,C.text,'BUY / FARM / FISH')
        Help.tip(i,'Reference sources only. Phoenix availability, ownership, rank, hours and stock may differ. Yields and vendor stock are not guaranteed.')
        for _,source in ipairs(row.references) do
            text(i,C.text,(source.kind or 'SOURCE')..' | '..(source.name or 'Unknown')..' | '..Vendors.location(source))
            local gates={};local nation=source.nation and CQ.nations[source.nation+1] or 'vendor nation'
            if source.region then gates[#gates+1]='Requires '..(CQ.regions[source.region] or ('region '..source.region))..' controlled by '..nation end
            if source.rank and source.rank<3 then gates[#gates+1]=nation..' Conquest rank '..source.rank..' or better' end
            if source.citizen then gates[#gates+1]=nation..' citizenship required' end
            if source.uncertain then gates[#gates+1]=source.uncertain end
            if source.stock_note then gates[#gates+1]=source.stock_note end
            if source.reference then gates[#gates+1]=source.reference end
            if #gates>0 then text(i,C.amber,table.concat(gates,' | ')) end
        end
    end
end
function M.draw(imgui,ctx)
    Theme.select(ctx.config);local C=Theme.colors
    local plan=M.plan(ctx.config,ctx.state,ctx.counts)
    local owner=ctx.config.mog_rank and ctx.config.mog_rank.owner
    local v=M.views[ctx.config];if not v or v.owner~=owner then v={owner=owner};M.views[ctx.config]=v end
    local missing,known=0,plan.has_requirements and plan.warning_count==0
    for _,row in ipairs(plan.rows) do if row.missing==nil then known=false else missing=missing+row.missing end end
    local summary=string.format('%d included | Missing %s | %d warning%s',plan.included_count,known and missing or '?',plan.warning_count,plan.warning_count==1 and '' or 's')
    line(imgui,plan.warning_count>0 and C.amber or C.text,summary,summary..'\n'..plan.excluded_count..' excluded / repeat choice | '..plan.completed_count..' completed quests skipped.\nMissing is the combined quantity after this character\'s all-owned stock. Unknown or unmapped requirements never count as ready. Current stock is counted once, not delivered-items progress. Hidden pins stay included until explicitly excluded; guide-only prerequisites are not imported.')
    if button(imgui,v.goals and 'Back to shopping list' or 'Included goals / batches','shopping_controls') then v.goals=not v.goals end
    if checkbox(imgui,'Alt stock','shopping_alt_stock',M.ensure(ctx.config).use_alts,'Use selected alt stock for purchase estimates. Choose alts in Settings > Alt inventory / FindAll. EX, stale and unknown-age stock never reduce purchases. Transfer stock before crafting or trading; it never changes material readiness.') then ctx.save() end
    if v.goals then
        local selected
        for _,pin in ipairs(plan.pins) do if pin.key==v.pin and pin.kind==v.pin_kind then selected=pin end end
        if not selected then selected=plan.pins[1];v.pin=selected and selected.key;v.pin_kind=selected and selected.kind end
        if list_begin(imgui,'##shopping_goal_list',#plan.pins) then
            for _,pin in ipairs(plan.pins) do
                if select_row(imgui,'shopping_goal_'..pin.kind..'_'..pin.key,pin.label,pin_status(plan,pin),selected==pin) then selected=pin;v.pin=pin.key;v.pin_kind=pin.kind end
            end
            if #plan.pins==0 then text(imgui,C.muted,'Pin a quest or recipe to include it here.') end
        end;imgui.EndChild()
        if selected then imgui.Separator();pin_detail(imgui,ctx,plan,selected) end
        -- Settings callbacks update the model immediately; selectors themselves are read-only.
        return M.plan(ctx.config,ctx.state,ctx.counts)
    end
    local entries={}
    for index,w in ipairs(plan.warnings) do entries[#entries+1]={id='review_'..(w.key or 'plan')..'_'..w.kind,warning=w} end
    for _,row in ipairs(plan.rows) do entries[#entries+1]={id='item_'..row.id,row=row} end
    local selected
    for _,entry in ipairs(entries) do if entry.id==v.selected then selected=entry end end
    if not selected then selected=entries[1];v.selected=selected and selected.id end
    if list_begin(imgui,'##shopping_material_list',#entries) then
        for _,entry in ipairs(entries) do
            local w,row=entry.warning,entry.row
            local label=w and (w.label or 'Inventory') or item_name(ctx,row)
            local metadata=w and 'Needs review' or ('Need '..row.need..' | '..material_status(row))
            if select_row(imgui,'shopping_'..entry.id,label,metadata,selected==entry,w and C.amber or nil) then selected=entry;v.selected=entry.id end
        end
        if #entries==0 then text(imgui,C.muted,'No included material requirements. Choose a goal or recipe above.') end
    end;imgui.EndChild()
    if selected then
        imgui.Separator()
        if selected.warning then
            local w=selected.warning;text(imgui,C.accent,w.label or 'Inventory');text(imgui,C.amber,'Needs review: '..w.message)
            if w.key and button(imgui,'Review included goal','shopping_review_goal') then
                v.goals=true;v.pin=w.key;for _,pin in ipairs(plan.pins) do if pin.key==w.key then v.pin_kind=pin.kind;break end end
            end
        else material_detail(imgui,ctx,selected.row) end
    end
    return plan
end
return M
