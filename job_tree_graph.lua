-- Static geometry for the Job Tree canvas. Guide links are category/level
-- structure only. Rank links and set links are the only gameplay relations.
local Tree=require('job_tree')
local M={}
local cached={}
local function graph(w,h)
    return {w=w,h=h,nodes={},by_id={},labels={},edges={},bands={}}
end
local function node(g,id,row,x,y,w,h,tag)
    local n={id=id,row=row,x=x,y=y,w=w,h=h,tag=tag}
    g.nodes[#g.nodes+1]=n;g.by_id[id]=n
    return n
end
local function round_path(xy)
    if #xy<=4 then return xy end
    local path={xy[1],xy[2]}
    for i=3,#xy-2,2 do
        local ax,ay,bx,by,cx,cy=xy[i-2],xy[i-1],xy[i],xy[i+1],xy[i+2],xy[i+3]
        local la,lb=math.sqrt((bx-ax)^2+(by-ay)^2),math.sqrt((cx-bx)^2+(cy-by)^2)
        if la>1 and lb>1 then
            local r=math.min(14,la*.44,lb*.44)
            local u,v=bx+(ax-bx)*r/la,by+(ay-by)*r/la
            local x,y=bx+(cx-bx)*r/lb,by+(cy-by)*r/lb
            for n=0,3 do
                local t=n/3;local s=1-t
                path[#path+1]=s*s*u+2*s*t*bx+t*t*x
                path[#path+1]=s*s*v+2*s*t*by+t*t*y
            end
        end
    end
    path[#path+1]=xy[#xy-1];path[#path+1]=xy[#xy]
    return path
end
local function edge(g,kind,a,b,xy,lane)
    if kind~='guide' then xy=round_path(xy) end
    local xmin,xmax,ymin,ymax=math.huge,-math.huge,math.huge,-math.huge
    for n=1,#xy,2 do
        xmin=math.min(xmin,xy[n]);xmax=math.max(xmax,xy[n])
        ymin=math.min(ymin,xy[n+1]);ymax=math.max(ymax,xy[n+1])
    end
    g.edges[#g.edges+1]={kind=kind,a=a,b=b,xy=xy,lane=lane,x=xmin,y=ymin,w=xmax-xmin,h=ymax-ymin}
end
local function text(g,name,x,y,lane,kind)
    g.labels[#g.labels+1]={name=name,x=x,y=y,lane=lane,kind=kind}
end
local step,cardH=166,154
M.card_height=cardH
function M.overview(job)
    if cached[job]then return cached[job]end
    if not Tree.is_job(job) then return nil end
    local g=graph(1010,0)
    local previous={}
    local y=64
    local special={NIN='NINJUTSU',BLU='BLUE MAGIC',BRD='SONGS',SMN='SUMMONS & PACTS',COR='PHANTOM ROLLS',PUP='AUTOMATON'}
    local middle=false
    for band=1,5 do if #Tree.rows(job,band,1)>0 then middle=true;break end end
    text(g,'ABILITIES',middle and 97 or 262,27,2,'eyebrow')
    if middle then text(g,special[job] or 'SPELLS',job=='SMN' and 401 or 416,27,1,'eyebrow') end
    text(g,'TRAITS',829,27,3,'eyebrow')
    for band=1,5 do
        local a,s,t=Tree.rows(job,band,2),Tree.rows(job,band,1),Tree.rows(job,band,3)
        local rows=math.max(middle and #a or math.ceil(#a/2),math.ceil(#s/3),#t,1)
        local bottom=y+70+step*rows
        g.bands[band]={y=y,bottom=bottom,label=string.format('%02d - %02d',1+(band-1)*15,band*15),lo=1+(band-1)*15,hi=band*15}
        local function outside(data,lane,x,w,rail)
            if #data==0 then return end
            local base=y+52
            local last=base+(#data-1)*step+27
            edge(g,'guide',nil,nil,{rail,y+31,rail,last},lane)
            for index,r in ipairs(data)do
                local yy=base+(index-1)*step
                local n=node(g,r.key,r,x,yy,w,cardH)
                n.cx,n.cy,n.rad=x+w/2,yy+27,22
                edge(g,'guide',nil,n.id,{rail,n.cy,n.cx-n.rad,n.cy},lane)
                local family,tier=r.key:match('^trait:(%d+):(%d+)$')
                if family then
                    local prior=previous[family]
                    if prior and tonumber(tier)>1 then
                        local branch=963+(tonumber(family)%10)*4
                        edge(g,'rank',prior.id,n.id,{prior.cx+prior.rad,prior.cy,branch,prior.cy,
                            branch,n.cy,n.cx+n.rad,n.cy},3)
                    end
                    previous[family]=n
                end
            end
        end
        if middle then
            outside(a,2,72,157,57)
        elseif #a>0 then
            local rail=57
            edge(g,'guide',nil,nil,{rail,y+31,rail,y+52+math.floor((#a-1)/2)*step+4},2)
            for index,r in ipairs(a)do
                local top=y+52+math.floor((index-1)/2)*step
                local x=72+((index-1)%2)*285
                local n=node(g,r.key,r,x,top,268,cardH)
                n.cx,n.cy,n.rad=x+134,top+27,22
                edge(g,'guide',nil,n.id,{rail,top+4,n.cx,top+4,n.cx,n.cy-n.rad},2)
            end
        end
        outside(t,3,middle and 775 or 722,middle and 181 or 224,middle and 756 or 707)
        if #s>0 then
            local rail=241
            local last=y+52+math.floor((#s-1)/3)*step+5
            edge(g,'guide',nil,nil,{rail,y+31,rail,last},1)
            for index,r in ipairs(s)do
                local col=(index-1)%3
                local top=y+52+math.floor((index-1)/3)*step
                local x=251+col*164
                local yy=top+(col==1 and 6 or 0)
                local n=node(g,r.key,r,x,yy,160,cardH)
                n.cx,n.cy,n.rad=x+80,yy+27,21
                edge(g,'guide',nil,n.id,{rail,top+5,n.cx,top+5,n.cx,n.cy-n.rad},1)
            end
        end
        y=bottom
    end
    g.h=y+20;cached[job]=g
    return g
end

local builds,by_id,by_spell={},{},{}
for _,group in ipairs(require('blue_traits').traits)do
    if #group.combos>0 then
        builds[#builds+1]=group;by_id[group.category]=#builds
        for _,r in ipairs(group.spells)do
            -- Only show a route for spells in a complete, minimal combo.
            for vi,v in ipairs(group.combos)do
                local found=false
                for _,vspell in ipairs(v.spells)do
                    if r.id==vspell.id then found=true;break end
                end
                if found then by_spell[r.id]={group=#builds,example=vi};break end
            end
        end
    end
end
M.groups=builds
function M.trait_route(category)
    local index=by_id[category]
    return index and {group=index,example=1}
end
function M.spell_route(id)return by_spell[id]end
function M.start_build()
    for idx,group in ipairs(builds)do if group.name=='Auto Regen' then return idx end end
    return 1
end
local buildcache={}
local BuildData=require('blue_traits_data')
function M.build(group_index,example)
    local group=builds[group_index]
    local combo=group and group.combos[example]
    if not combo then return nil end
    local key=group_index..':'..example
    if buildcache[key]then return buildcache[key]end
    local h=math.max(350,80+#combo.spells*step)
    local g=graph(778,h)
    g.group=group;g.combo=combo;g.weight=0
    text(g,'1   SPELLS TO SET',45,24,1,'eyebrow')
    text(g,'2   COMBINATION',326,24,2,'eyebrow')
    text(g,'3   TRAIT RESULT',576,24,3,'eyebrow')
    local cy=math.max(133,(h-70)/2)
    local gate=node(g,'set',nil,299,cy-30,190,cardH+14,'gate')
    gate.cx,gate.cy,gate.rad=394,cy,30
    local result=node(g,'result',nil,556,cy-33,190,cardH+14,'trait')
    result.cx,result.cy,result.rad=651,cy,33
    for index,r in ipairs(combo.spells)do
        local n=node(g,r.id,Tree.by_key.BLU[r.id],25,74+(index-1)*step,192,cardH,'ingredient')
        n.cx,n.cy,n.rad=121,n.y+27,23
        n.cost=BuildData.spells[r.spell_id].cost;n.weight=BuildData.spells[r.spell_id].weight;g.weight=g.weight+n.weight
        local bus=221+math.min(index-1,8)*9
        local dest=cy+((index-1)-(#combo.spells-1)/2)*5
        edge(g,'set',n.id,gate.id,{n.cx+n.rad,n.cy,bus,n.cy,bus,dest,gate.cx-gate.rad+2,dest},1)
    end
    edge(g,'set',gate.id,result.id,{gate.cx+gate.rad,cy,result.cx-result.rad,cy},3)
    -- Selected variants only; cap retained layouts for large option sets.
    if M.cached_builds and M.cached_builds>=24 then buildcache={};M.cached_builds=0 end
    buildcache[key]=g;M.cached_builds=(M.cached_builds or 0)+1
    return g
end
function M.intersects(x,y,w,h,left,top,right,bottom,margin)
    margin=margin or 0
    return x+w>=left-margin and x<=right+margin and y+h>=top-margin and y<=bottom+margin
end
return M
