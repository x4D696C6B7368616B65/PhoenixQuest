-- Optional read-only snapshot. Never initializes, binds, applies, or saves progress.
local M={}
local function t(v)return type(v)=='table' and v or {}end
local function integer(v)return type(v)=='number' and v==v and v%1==0 and v>=0 and v<=4102444800 end
local function bit(v)return v==true and 'yes' or v==false and 'no' or '?'end
local function flag(s,kind,id)
 local raw=t(s[kind])[128];if type(raw)~='string' or #raw<math.floor(id/8)+1 then return nil end
 return math.floor(raw:byte(math.floor(id/8)+1)/2^(id%8))%2==1
end
local function list(a)return #a==0 and '-' or table.concat(a,',')end
local function evidence(c,key,step,rows,overrides,owner)
 if not step then return '-', '-' end
 local row=t(rows[step]);local status=row.status
 local rule=type(row.rule_id)=='string' and #row.rule_id<=128 and row.rule_id:match('^[%w_%-]+$') and row.rule_id or '?'
 local label=(status=='pending' or status=='dismissed' or status=='applied') and status..':'..rule or '-'
 local block={}
 if overrides[step]==true then block[#block+1]='manual Undo' end
 if require('blu_guide_migration').overridden(c,key,step)then block[#block+1]='legacy split' end
 -- Status is explicitly a stored row, not a new claim that its receipt is live.
 if label~='-' and (not owner or row.owner~=owner)then label=label..'(owner?)' end
 return label,list(block)
end
function M.lines(config,state,core,settings,now)
 local c,s=t(config),t(state);local q=t(c.step_detection)
 local observer=require('toau_unlock_detection');local guides=require('quest_steps').guides
 local ctx=observer.journal_context(core,settings)
 local owner=ctx and ctx.owner
 local identity=owner and s.owner==owner and s.bound_config==c and q.evidence_owner==owner and t(c.mog_rank).owner==owner
 local mode=({[0]='Off',[1]='Suggest',[2]='Auto'})[t(q.mode)[1]] or 'unset'
 local out={require('build_info').format()..' | Step detection: '..mode..' | owner: '..(identity and 'matched' or 'not ready')}
 for _,item in ipairs({{5,'BLU'},{6,'COR'}})do
  local id,label=item[1],item[2];local key='128:'..id;local guide=t(guides[key]);local progress=t(t(t(c.quest_steps).progress)[key]);local done=t(progress.done)
  local rows=t(t(q.observations)[key]);local overrides=t(t(q.manual_overrides)[key]);local pending,undo={},{};local first;local count=0
  for _,step in ipairs(guide.steps or {})do
   if done[step.id]==true then count=count+1 elseif not first then first=step.id end
   if overrides[step.id]==true then undo[#undo+1]=step.id end
   local row=t(rows[step.id])
   if row.status=='pending' and done[step.id]~=true then
    local suffix=''
    if row.owner~=q.evidence_owner then suffix='(owner?)'
    elseif not integer(row.seen_at) or not integer(now) or row.seen_at>now then suffix='(time?)'end
    pending[#pending+1]=step.id..suffix
   end
  end
  local function receipt(kind)
   local r=t(t(observer.receipts)[kind]);local value=t(t(observer.journal)[kind])[id]
   if r.owner==nil then return 'missing'end
   if not ctx or observer.config~=c or observer.owner~=owner or observer.zone~=ctx.zone or r.config~=c or r.owner~=owner or r.zone~=ctx.zone or not integer(r.seen_at) or not integer(now) or not integer(observer.last_time) or r.seen_at>observer.last_time or observer.last_time>now then return 'stale'end
   return bit(value)
  end
  out[#out+1]=label..' journal active='..bit(flag(s,'active',id))..' complete='..bit(flag(s,'completed',id))..' saved='..(t(s.saved)[128] and 'yes' or 'no')..' | session A/C='..receipt('active')..'/'..receipt('completed')
  local first_evidence,blocked=evidence(c,key,first,rows,overrides,q.evidence_owner)
  out[#out+1]=label..' '..count..'/'..#(guide.steps or {})..' checked | first unchecked='..(first or '-')..' | stored pending='..list(pending)..' | Undo='..list(undo)..' | first stored='..first_evidence..' | override='..blocked
 end
 out[#out+1]='Stored rows can require Apply; current NPC scenes are not retained.'
 return out
end
return M
