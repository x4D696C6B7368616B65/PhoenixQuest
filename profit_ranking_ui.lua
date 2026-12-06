-- Compact, local-only estimates. UI selections are temporary; drawing never saves prices.
local M={}
local Ranking=require('profit_ranking')
local Fit=require('board_tile_ui').fit
local RF=require('recipe_filter')
local Help=require('ui_help')
local function x(v)return type(v)=='number' and v or type(v)=='table' and (v.x or v[1])end
local function width(i)return math.max(1,type(i.GetContentRegionAvail)=='function' and x(i.GetContentRegionAvail()) or 500)end
local function text(i,s)i.TextWrapped(s)end
local function money(v)return v==nil and 'Unknown' or string.format('%.2f gil',v)end
local function date(v)
 if type(v)~='number' or v~=v or v%1~=0 or v<0 or v>4102444800 then return 'date unknown' end
 local ok,result=pcall(os.date,'!%Y-%m-%d',v);return ok and result or 'date unknown'
end
local function signed(v)return string.format('%+.2f gil',v)end
local function field(i,label,id,value,choices)
 text(i,label);if type(i.SetNextItemWidth)=='function'then i.SetNextItemWidth(-1)end
 return i.Combo('##profit_rank_'..id,value,choices)
end
local function button(i,label,id)
 local w=width(i);local hit=i.Button(Fit(i,label,math.max(0,w-14))..'###profit_rank_'..id,{w,0});Help.tip(i,label);return hit
end
local function rgba(r,g,b)return r+g*256+b*65536+255*16777216 end
function M.bar(i,value,maximum,channel)
 if type(i.GetWindowDrawList)~='function' or type(i.GetCursorScreenPos)~='function' or type(i.Dummy)~='function' then return false end
 local px,py=i.GetCursorScreenPos();if type(px)=='table'then py=px.y or px[2];px=px.x or px[1]end
 local draw=i.GetWindowDrawList();local w=width(i)
 if not draw or type(draw.AddLine)~='function' or type(px)~='number' or type(py)~='number' or w<30 then return false end
 local zero=px+w/2;local finish=zero+(maximum>0 and value/maximum or 0)*(w/2-2)
 draw:AddLine({px,py+7},{px+w,py+7},rgba(55,58,67),2)
 draw:AddLine({zero,py+1},{zero,py+13},rgba(155,160,168),1)
 if value~=0 then draw:AddLine({zero,py+7},{finish,py+7},value<0 and rgba(214,92,88) or channel=='ah' and rgba(175,137,231) or rgba(222,186,95),7)end
 i.Dummy({w,15});return true
end
function M.reset()M.state=nil;Ranking.reset()end
local function detail(i,ctx,r)
 i.Separator();text(i,r.definition.name..' | '..r.availability.label)
 text(i,'Input estimate: '..money(r.cost)..' | '..tostring(r.output_units or '?')..' NQ output item(s) / synth')
 for _,mode in ipairs({'npc','ah'})do
  local c=r.channels[mode];text(i,(mode=='npc' and 'Craft → NPC' or 'Craft → AH (potential)')..': '..money(c.net)..' net / synth')
 end
 if r.raw_id then
  text(i,'Raw NPC alternative: '..r.raw_name..' x'..r.raw_quantity..' → '..money(r.raw_npc)..' cash return')
  for _,mode in ipairs({'npc','ah'})do
   local c=r.channels[mode]
   text(i,(mode=='npc' and 'NPC' or 'AH potential')..' extra over raw NPC: '..money(c.extra))
  end
 else text(i,'Choose a raw input in recipe Profit details to compare selling it to an NPC.')end
 if ctx.open_recipe and button(i,'Open recipe / edit prices','open_'..r.key)then ctx.open_recipe(r.key)end
 if i.CollapsingHeader('Basis / prices needed##profit_rank_details')then
  text(i,'Net uses ingredient estimates, not current inventory cost. Raw NPC comparison cancels the raw acquisition cost and includes all other inputs and output fees.')
  for _,row in ipairs(r.costs.rows)do
   local p=row.price;local origin=p and p.origin
   local label=origin=='own_ah_purchase' and 'You last paid (AH)' or origin=='npc_reference_base' and 'NPC reference' or origin=='saved_vendor_quote' and 'Saved NPC buy quote' or p and 'Entered buy price' or 'Unpriced'
   text(i,row.name..' x'..row.quantity..': '..money(row.cost)..' | '..label)
  end
  for _,mode in ipairs({'npc','ah'})do
   local c=r.channels[mode];text(i,(mode=='npc' and 'NPC' or 'AH')..' sale estimate: '..money(c.output and c.output.unit)..' each | fee/synth: '..money(c.fee))
   if c.output then text(i,'Entered '..date(c.output.seen))end
  end
  text(i,'Successful NQ synths only. No HQ, failures, travel, time or demand model. AH sales are not guaranteed. NPC resale values are entered separately from shop buy quotes.')
 end
end
function M.draw(i,ctx,data)
 local owner=tostring(type(ctx.config.mog_rank)=='table' and ctx.config.mog_rank.owner or '')..'|'..tostring(type(ctx.state)=='table' and ctx.state.owner or '')..'|'..tostring(ctx.recommendation_ready)
 if not M.state or M.state.config~=ctx.config or M.state.owner~=owner then
  M.state={config=ctx.config,owner=owner,channel={0},metric={0},craft={0},availability={0},page=1,unknown_page=1}
 end
 local s=M.state;local crafts={'All crafts'};for _,v in ipairs(RF.crafts)do crafts[#crafts+1]=v end
 text(i,'Best known opportunities')
 local changed=field(i,'Sell output via','channel',s.channel,'NPC resale\0AH potential\0\0')
 changed=field(i,'Rank by','metric',s.metric,'Net / successful synth\0Extra vs raw NPC\0\0') or changed
 changed=field(i,'Craft','craft',s.craft,table.concat(crafts,'\0')..'\0\0') or changed
 changed=field(i,'Availability','availability',s.availability,'Eligible recipes\0Ready in inventory\0Owned (move if needed)\0All (includes unavailable)\0\0') or changed
 if changed then s.page=1;s.unknown_page=1;s.selected=nil end
 s.channel[1]=s.channel[1]==1 and 1 or 0;s.metric[1]=s.metric[1]==1 and 1 or 0
 s.craft[1]=math.max(0,math.min(#crafts-1,s.craft[1]));s.availability[1]=math.max(0,math.min(3,s.availability[1]))
 local channel=s.channel[1]==1 and 'ah' or 'npc';local metric=s.metric[1]==1 and 'extra' or 'net'
 local result=Ranking.rows(ctx,{channel=channel,metric=metric,craft=crafts[s.craft[1]+1],availability=s.availability[1]},data)
 if result.blocked then text(i,result.blocked);return end
 if ctx.state==nil and ctx.recommendation_ready==nil then text(i,'Offline estimates; current character readiness is unverified.')end
 text(i,metric=='net' and 'Estimated ingredient-basis net per successful NQ synth.' or 'Added gil over selling the same raw quantity to an NPC. Not total profit.')
 text(i,channel=='ah' and 'Manual AH sale estimates; unknown fees stay unranked. No AH lookup.' or 'Manual NPC resale estimates; shop buy prices are never resale values.')
 text(i,#result.ranked..' ranked | '..#result.unpriced..' need prices | '..result.excluded..' excluded by availability')
 local count=15;local pages=math.max(1,math.ceil(#result.ranked/count));s.page=math.min(s.page,pages)
 local maximum=result.max_abs
 if #result.ranked==0 then text(i,'No complete estimates for this view. Open Needs prices below, or check availability and craft levels.')end
 for n=(s.page-1)*count+1,math.min(#result.ranked,s.page*count)do
  local entry=result.ranked[n];local r=entry.row
  if not s.selected then s.selected=r.key end
  if button(i,tostring(n)..'. '..r.definition.name,'row_'..r.key)then s.selected=r.key end
  text(i,signed(entry.value)..(entry.value<0 and ' | Estimated loss' or '')..' | '..r.availability.label)
  M.bar(i,entry.value,maximum,channel)
 end
 if pages>1 then
  text(i,'Page '..s.page..' / '..pages)
  if button(i,'Previous','previous')then s.page=math.max(1,s.page-1)end
  if button(i,'Next','next')then s.page=math.min(pages,s.page+1)end
 end
 if #result.unpriced>0 and i.CollapsingHeader('Needs prices ('..#result.unpriced..')##profit_rank_unknown')then
  local np=math.max(1,math.ceil(#result.unpriced/10));s.unknown_page=math.min(s.unknown_page,np)
  for n=(s.unknown_page-1)*10+1,math.min(#result.unpriced,s.unknown_page*10)do
   local entry=result.unpriced[n]
   if button(i,entry.row.definition.name,'unknown_'..entry.row.key)then s.selected=entry.row.key end
   text(i,entry.missing[1] or 'Incomplete estimate');if #entry.missing>1 then Help.tip(i,table.concat(entry.missing,'\n'))end
  end
  if np>1 then
   text(i,'Unpriced page '..s.unknown_page..' / '..np)
   if button(i,'Previous unpriced','unknown_previous')then s.unknown_page=math.max(1,s.unknown_page-1)end
   if button(i,'Next unpriced','unknown_next')then s.unknown_page=math.min(np,s.unknown_page+1)end
  end
 end
 local selected=result.by_key[s.selected]
 if selected then detail(i,ctx,selected)end
end
return M
