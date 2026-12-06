-- Read-only activity progress. UI choices live here, never in saved owner data.
local A=require('activity_ranks');local T=require('theme')
local M={states=setmetatable({},{__mode='k'})}
local function text(i,color,s)i.PushStyleColor(0,color);i.TextWrapped(s);i.PopStyleColor()end
local function number(n)
 local s=string.format(n%1==0 and '%.0f' or '%.1f',n)
 local whole,decimal=s:match('^(%d+)(.*)$');if not whole then return s end
 return whole:reverse():gsub('(%d%d%d)','%1,'):reverse():gsub('^,','')..decimal
end
local function amount(g,n)
 if g.display_divisor then return number(n/g.display_divisor) end
 return number(n)
end
-- Only the current counter is public; reward names stay in earned selectors.
local function unit(g)
 if g.key=='taxi' then return g.index==1 and 'First TeleTaxi ride' or 'qualifying passengers' end
 return (g.display_unit or g.unit):gsub('existing ',''):gsub('observed ',''):gsub('recorded ','')
end
function M.draw(i,ctx,key)
 local list=key=='taxi' and require('tele_taxi').goal_list(ctx.config) or A.goal_list(ctx.config,key)
 if #list==0 then return false end
 local current
 for _,g in ipairs(list)do if g.next then current=g;break end end
 current=current or list[#list]
 text(i,T.colors.muted,amount(current,current.current)..' / '..amount(current,current.target)..' '..unit(current))
 if type(i.ProgressBar)=='function'then i.ProgressBar(current.fraction,{-1,7},'')end
 return true
end
-- Browse tracking counters, never a catalog of future rewards.
function M.browser(i,ctx,scope)
 local c=ctx.config;local owner=c.mog_rank and c.mog_rank.owner
 local s=M.states[c];if not s or s.owner~=owner then s={owner=owner,selected={0}};M.states[c]=s end
 local keys=A.goal_keys(c);local order,names={},{}
 for _,key in ipairs(keys)do
  if not scope or scope=='crafting' and (key=='craft' or key:match('^synth_'))then
   order[#order+1]=key;local d=A.data[key] or require('craft_cosmetics').fixed[key];names[#names+1]=d.name
  end
 end
 if not scope then order[#order+1]='taxi';names[#names+1]='TeleTaxi' end
 if #order==0 then text(i,T.colors.muted,'No recorded activity progress yet.');return end
 s.selected[1]=0;for n,key in ipairs(order)do if key==s.key then s.selected[1]=n-1;break end end
 if i.SetNextItemWidth then i.SetNextItemWidth(-1)end
 i.Combo('##lifetime_activity:'..tostring(owner)..':'..tostring(scope),s.selected,table.concat(names,'\0')..'\0\0')
 s.key=order[s.selected[1]+1] or order[1]
 M.draw(i,ctx,s.key)
end
return M
