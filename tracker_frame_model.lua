-- The draw stays at game FPS; objective discovery is display-only work.
-- Never reuse a row across a character, zone, snapshot, or UI save.
local Tracker=require('tracker')
local Garden=require('garden_journal')
local Trace=require('frame_trace')
local M={interval=0.50} -- Advisory rows only; real receipts and manual-save invalidation stay immediate.

function M.invalidate() M.cached=nil end

function M.get(ctx,now,clock)
    local c,s,live=ctx.config,ctx.state,ctx.garden_context
    local owner=live and live.owner
    local zone=live and live.zone
    local ready=ctx.recommendation_ready~=false and type(owner)=='string' and owner~=''
        and zone~=nil and s.owner==owner and s.bound_config==c
    local valid_clock=type(clock)=='number' and clock==clock and clock>=0 and clock<math.huge
    local old=M.cached
    if old and valid_clock and ready and old.config==c and old.state==s and old.counts==ctx.counts
        and old.owner==owner and old.zone==zone and old.job==live.main_job and old.level==live.main_level
        and old.journal==s.received and old.wall==now and clock>=old.at and clock-old.at<M.interval then
        return old.rows,old.garden
    end
    local rows=Trace.call('tracker_model',Tracker.rows,c,s,ctx.counts,now,ctx)
    local garden=Garden.journal_state(c,live,now)
    M.cached=nil
    if ready and valid_clock then
        M.cached={config=c,state=s,counts=ctx.counts,owner=owner,zone=zone,job=live.main_job,
            level=live.main_level,journal=s.received,wall=now,at=clock,rows=rows,garden=garden}
    end
    return rows,garden
end
return M
