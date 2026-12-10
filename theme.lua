-- Window-scoped presentation. Never write Ashita's shared style or game state.
-- Numeric fallbacks match Ashita v4's addons/libs/imgui.lua (checked 2026-10-18).
local M={}
local Classic=require('classic_window')
M.names={'Midnight','Ember','Forest','Use Ashita theme'}
M.menu=table.concat(M.names,'\0')..'\0\0'
local function rgba(r,g,b,a) return {r,g,b,a or 1} end
local palettes={
    {name='Midnight',bg=rgba(.055,.070,.095),surface=rgba(.085,.105,.140),frame=rgba(.115,.140,.185),
        border=rgba(.21,.25,.32),accent=rgba(.49,.73,1),hover=rgba(.15,.25,.37),active=rgba(.18,.34,.51)},
    {name='Ember',bg=rgba(.085,.065,.065),surface=rgba(.130,.095,.095),frame=rgba(.185,.130,.125),
        border=rgba(.31,.23,.22),accent=rgba(1,.64,.48),hover=rgba(.34,.18,.14),active=rgba(.46,.24,.18)},
    {name='Forest',bg=rgba(.045,.080,.075),surface=rgba(.070,.120,.110),frame=rgba(.105,.170,.150),
        border=rgba(.18,.28,.25),accent=rgba(.43,.86,.70),hover=rgba(.12,.29,.24),active=rgba(.16,.38,.30)},
}
for _,p in ipairs(palettes) do
    p.text=rgba(.91,.93,.96);p.muted=rgba(.66,.71,.77)
    p.green=rgba(.48,.88,.66);p.amber=rgba(1,.79,.40)
    p.optional=rgba(.76,.65,.95)
    p.helper=rgba(.83,.66,1);p.honor=rgba(1,.84,.46)
end
-- Tables are mutated in place so all panels hold the same current semantic colors.
M.colors={accent={},muted={},green={},amber={},optional={},text={},helper={},honor={}}
-- Item ownership is distinct from having the required quantity in Inventory.
function M.material_color(in_inventory,owned,fallback)
    return in_inventory and M.colors.green or owned and M.colors.amber or fallback or M.colors.muted
end
function M.ensure(c)
    c.ui=c.ui or {}
    local v=c.ui.theme
    if type(v)~='table' or type(v[1])~='number' or v[1]%1~=0 or v[1]<0 or v[1]>=#M.names then c.ui.theme={0} end
end
function M.select(c)
    M.ensure(c)
    local index=c.ui.theme[1]
    local p=palettes[index+1] or palettes[1]
    for name,out in pairs(M.colors) do for i=1,4 do out[i]=p[name][i] end end
    return p,index==3
end
M.select({})
local function enum(name,fallback) return type(_G[name])=='number' and _G[name] or fallback end
function M.push(imgui,c,journal,skin)
    local p,inherit=M.select(c)
    local scope={colors=0,vars=0}
    local function color(name,id,value)
        imgui.PushStyleColor(enum('ImGuiCol_'..name,id),value);scope.colors=scope.colors+1
    end
    local function var(name,id,value)
        imgui.PushStyleVar(enum('ImGuiStyleVar_'..name,id),value);scope.vars=scope.vars+1
    end
    local compact=c.ui.compact and c.ui.compact[1]
    var('ItemSpacing',14,compact and {6,4} or {8,7})
    var('WindowRounding',3,skin and 5 or 14)
    var('PopupRounding',9,8)
    local Rank=require('mog_rank');local rank=Rank.ensure(c)
    local highlighted=rank.effects[1] and rank.border[1]
    local view=highlighted and Rank.view(c)
    local edge=view and view.color
    local pulse=journal and edge and require('progress_celebration').effect(c,edge,nil,view.multiplier)
    if pulse then edge=pulse.color end
    var('WindowBorderSize',4,highlighted and 1.2 or 1)
    local function rank_edge()
        if not edge then return end
        color('Border',5,{edge[1],edge[2],edge[3],.85})
        color('BorderShadow',6,{edge[1],edge[2],edge[3],rank.glow[1] and .16 or 0})
    end
    if inherit and not skin then rank_edge();return scope end
    var('WindowPadding',2,{12,10})
    var('FramePadding',11,compact and {7,4} or {9,6});var('FrameRounding',12,6)
    var('ChildRounding',7,8);var('ScrollbarSize',18,11);var('GrabRounding',22,4)
    for _,row in ipairs({
        {'Text',0,p.text},{'TextDisabled',1,p.muted},{'WindowBg',2,p.bg},{'ChildBg',3,p.surface},
        {'PopupBg',4,p.surface},{'Border',5,p.border},{'BorderShadow',6,rgba(0,0,0,0)},
        {'FrameBg',7,p.frame},{'FrameBgHovered',8,p.hover},{'FrameBgActive',9,p.active},
        {'TitleBg',10,p.surface},{'TitleBgActive',11,p.surface},{'TitleBgCollapsed',12,p.bg},
        {'ScrollbarBg',14,p.bg},{'ScrollbarGrab',15,p.border},{'ScrollbarGrabHovered',16,p.hover},
        {'ScrollbarGrabActive',17,p.accent},{'CheckMark',18,p.accent},{'SliderGrab',19,p.accent},
        {'SliderGrabActive',20,p.accent},{'Button',21,p.frame},{'ButtonHovered',22,p.hover},
        {'ButtonActive',23,p.active},{'Header',24,p.frame},{'HeaderHovered',25,p.hover},
        {'HeaderActive',26,p.active},{'Separator',27,p.border},{'SeparatorHovered',28,p.accent},
        {'SeparatorActive',29,p.accent},{'PlotHistogram',45,p.accent},
    }) do color(row[1],row[2],row[3]) end
    if skin then Classic.style(color,var,skin) else rank_edge() end
    return scope
end
function M.pop(imgui,scope)
    if scope.colors>0 then imgui.PopStyleColor(scope.colors) end
    if scope.vars>0 then imgui.PopStyleVar(scope.vars) end
end
function M.button(imgui,c,label,selected,size)
    local p,inherit=M.select(c)
    local colors,vars=0,0
    local function var(name,id,value)
        if type(imgui.PushStyleVar)=='function' and type(imgui.PopStyleVar)=='function'then
            imgui.PushStyleVar(enum('ImGuiStyleVar_'..name,id),value);vars=vars+1
        end
    end
    local Rank=require('mog_rank');local rank=Rank.ensure(c)
    if rank.effects[1] then
        local edge=Rank.view(c).color
        if rank.border[1] then
            var('FrameBorderSize',13,1)
            imgui.PushStyleColor(enum('ImGuiCol_Border',5),{edge[1],edge[2],edge[3],selected and .85 or .28});colors=colors+1
        end
        var('FrameRounding',12,6)
        for _,row in ipairs({{'ButtonHovered',22,.24},{'ButtonActive',23,.38}})do
            imgui.PushStyleColor(enum('ImGuiCol_'..row[1],row[2]),{edge[1],edge[2],edge[3],row[3]});colors=colors+1
        end
        if selected then
            imgui.PushStyleColor(enum('ImGuiCol_Button',21),{edge[1],edge[2],edge[3],.24});colors=colors+1
            imgui.PushStyleColor(enum('ImGuiCol_Text',0),M.colors.text);colors=colors+1
        end
    elseif selected then
        imgui.PushStyleColor(enum('ImGuiCol_Button',21),inherit and {.22,.32,.44,1} or p.active)
        imgui.PushStyleColor(enum('ImGuiCol_Text',0),M.colors.text)
        colors=colors+2
    end
    local clicked
    if size then clicked=imgui.Button(label,size) else clicked=imgui.Button(label) end
    if colors>0 then imgui.PopStyleColor(colors)end
    if vars>0 then imgui.PopStyleVar(vars)end
    return clicked
end
function M.available_width(imgui,fallback)
    if type(imgui.GetContentRegionAvail)=='function' then
        local ok,value=pcall(imgui.GetContentRegionAvail)
        if ok then
            local width=type(value)=='number' and value or type(value)=='table' and (value[1] or value.x)
            if type(width)=='number' and width>0 and width<10000 then return width end
        end
    end
    return math.max(280,(fallback or 440)-40)
end
return M
