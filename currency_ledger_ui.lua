-- Read-only presentation. All durable observations belong to currency_ledger.
local L=require('currency_ledger')
local T=require('theme')
local M={views=setmetatable({},{__mode='k'})}
local names={};for _,f in ipairs(L.fields)do names[#names+1]=f.name..' '..f.unit end
local choices=table.concat(names,'\0')..'\0\0'
local function text(i,color,s)i.PushStyleColor(0,color);i.TextWrapped(s);i.PopStyleColor()end
local function number(n)local s=string.format('%.0f',n);return s:reverse():gsub('(%d%d%d)','%1,'):reverse():gsub('^,',''):gsub('^-,','-')end
local function date(n)return os.date('%Y-%m-%d %H:%M',n)end
local function age(n)
 if not n then return 'age unknown'end
 if n<60 then return number(n)..'s ago'end
 if n<3600 then return number(math.floor(n/60))..'m ago'end
 if n<86400 then return number(math.floor(n/3600))..'h ago'end
 return number(math.floor(n/86400))..'d ago'
end
local function valid_delta(r,n)
 return type(r)=='table'and type(r.delta)=='table'and type(r.delta[n])=='number'and r.delta[n]==r.delta[n]
  and r.delta[n]%1==0 and math.abs(r.delta[n])<=2147483647 and type(r.at)=='number'and r.at%1==0 and r.at>=0 and r.at<=4102444800
  and type(r.from_at)=='number'and r.from_at%1==0 and r.from_at>=0 and r.from_at<=r.at and r.kind=='net_change'
end
function M.draw(i,ctx)
 local c=ctx.config;local owner=ctx.state and ctx.state.owner;local s=M.views[c]
 if not s or s.owner~=owner then s={owner=owner,selected={0}};M.views[c]=s end
 local v=L.view(c,owner,os.time())
 text(i,T.colors.accent,'CP & GP balances')
 text(i,T.colors.muted,v.status)
 if i.SetNextItemWidth then i.SetNextItemWidth(-1)end
 i.Combo('##currency_balance',s.selected,choices)
 local n=type(s.selected[1])=='number'and s.selected[1]%1==0 and s.selected[1]>=0 and s.selected[1]<12 and s.selected[1]+1 or 1
 local f=L.fields[n]
 if v.current then
  text(i,T.colors.text,f.name..': '..number(v.current[n])..' '..f.unit..' last observed')
  text(i,T.colors.muted,'Observed '..date(v.observed_at)..' | '..age(v.age)..' | Local time')
  text(i,T.colors.muted,'Source: '..v.source)
  text(i,T.colors.text,'Starting balance: '..number(v.baseline[n])..' '..f.unit..' | First observed '..date(v.first_at))
  local net=v.current[n]-v.baseline[n]
  text(i,T.colors.text,'Net since first observation: '..(net>0 and '+'or '')..number(net)..' '..f.unit)
  if not v.fresh then text(i,T.colors.amber,'Saved reading. Refresh the normal game currency menu to observe a balance in this session.')end
 elseif v.status=='Saved record unavailable'then
  text(i,T.colors.amber,'The saved currency record could not be read. It was left unchanged to protect your starting balance; restore a known-good settings backup or request help.')
 else
  text(i,T.colors.muted,'No verified starting balance. Open the normal game currency menu; the first valid response becomes your starting point.')
 end
 text(i,T.colors.muted,'Changes are net differences between observed balances. Activity between checks can be missed; these are not earned or spent totals.')
 do
  text(i,T.colors.accent,'Recent net changes')
  local count=0
  for _,r in ipairs(v.history)do
   if count<5 and valid_delta(r,n)and r.delta[n]~=0 then
    count=count+1;text(i,T.colors.text,(r.delta[n]>0 and '+'or '')..number(r.delta[n])..' '..f.unit..' net')
    text(i,T.colors.muted,date(r.from_at)..' to '..date(r.at)..' | Local time')
   end
  end
  if count==0 then text(i,T.colors.muted,'No observed net changes for this currency.')end
  text(i,T.colors.muted,'Up to 5 shown for this currency. Latest '..L.history_limit..' changed response snapshots retained across currencies; older changes may have rolled off.')
 end
 text(i,T.colors.muted,"Guild daily requests and remaining allowances still need their separate NPC reading. This view sends no requests and awards no XP.")
end
return M
