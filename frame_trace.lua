-- Opt-in transient CPU-time aggregates. No packet bytes, names or chat retained.
-- Disabled calls pass straight through; errors and multiple return values survive.
local M={}
local unpack=unpack or table.unpack
local function pack(...)return {n=select('#',...),...}end
local run=nil
local function enabled()
    if not run or not run.running then return false end
    local now=os.time()
    if now<run.started or now-run.started>=120 or run.samples>=20000 then
        run.running=false;return false
    end
    return true
end
function M.start()
    run={running=true,started=os.time(),samples=0,rows={},keys=0,stack={}}
end
function M.stop()if run then run.running=false end end
function M.active()return enabled()end
function M.tag(kind,id)
    local stack=run and run.stack
    local frame=stack and stack[#stack]
    if not frame or frame.kind~=kind then return end
    if type(id)=='number' and id==id and id%1==0 and id>=0 and id<=511 then
        frame.label=kind..string.format(' 0x%03X',id)
    else frame.label=kind..' rejected/unknown' end
end
function M.wrap(kind,fn)
    assert(type(kind)=='string' and type(fn)=='function')
    return function(...)
        if not enabled()then return fn(...)end
        local captured=run
        local stack=captured.stack
        local frame={kind=kind,label=kind,start=os.clock(),child=0}
        stack[#stack+1]=frame
        local results=pack(pcall(fn,...))
        local elapsed=math.max(0,os.clock()-frame.start)
        stack[#stack]=nil
        local parent=stack[#stack];if parent then parent.child=parent.child+elapsed end
        if captured==run then
            captured.samples=captured.samples+1
            local label=frame.label
            if not captured.rows[label] and captured.keys>=64 then label='other' end
            local row=captured.rows[label]
            if not row then row={n=0,total=0,self=0,max=0};captured.rows[label]=row;captured.keys=captured.keys+1 end
            row.n=row.n+1;row.total=row.total+elapsed
            row.self=row.self+math.max(0,elapsed-frame.child)
            row.max=math.max(row.max,elapsed)
        end
        if not results[1]then error(results[2],0)end
        return unpack(results,2,results.n)
    end
end
function M.call(kind,fn,...)
    if not enabled()then return fn(...)end
    return M.wrap(kind,fn)(...)
end
function M.report(page)
    enabled()
    if not run then return {'No frame timing recorded. Use /pq frametrace start, zone once, then /pq frametrace report.'}end
    local rows={}
    for label,row in pairs(run.rows)do rows[#rows+1]={label=label,row=row}end
    table.sort(rows,function(a,b)if a.row.max~=b.row.max then return a.row.max>b.row.max end;return a.label<b.label end)
    local pages=math.max(1,math.ceil(#rows/10))
    page=type(page)=='number' and page==page and math.floor(page) or 1
    page=math.max(1,math.min(pages,page))
    local out={'Page '..page..'/'..pages..'. Frame timing '..(run.running and '(recording)' or '(stopped)')..': CPU milliseconds; inclusive times overlap. Not wall time or FPS.'}
    for i=(page-1)*10+1,math.min(page*10,#rows)do
        local v=rows[i];local r=v.row
        out[#out+1]=string.format('%s: max %.2f ms | avg %.2f | total %.1f | self %.1f | n %d',v.label,r.max*1000,r.total/r.n*1000,r.total*1000,r.self*1000,r.n)
    end
    if #rows==0 then out[#out+1]='No measured callbacks yet.'end
    return out
end
return M
