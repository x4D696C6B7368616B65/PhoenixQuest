-- Board presentation only. Never writes match, selection, or history state.
local M={}
local function x(v) return type(v)=='number' and v or type(v)=='table' and (v.x or v[1]) end
local function measure(i,s)
 if type(i.CalcTextSize)=='function' then local ok,v=pcall(i.CalcTextSize,s);if ok and x(v) then return x(v) end end
 return #s*8 -- Conservative ASCII fallback for bindings without text measurement.
end
function M.fit(i,s,width)
 s=tostring(s or ''):gsub('[\r\n]',' '):gsub('##','# #')
 if measure(i,s)<=width then return s end
 local suffix='...';if measure(i,suffix)>width then suffix='' end
 while #s>0 and measure(i,s..suffix)>width do
  -- Remove a whole UTF-8 character, not a partial byte sequence.
  local n=#s;while n>1 and s:byte(n)>=128 and s:byte(n)<192 do n=n-1 end
  s=s:sub(1,n-1)
 end
 return s..suffix
end
function M.layout(i,available)
 local gap=4;local width=math.max(1,tonumber(available) or 1)
 gap=math.min(gap,width/10)
 local line=16
 if type(i.GetTextLineHeight)=='function' then local ok,v=pcall(i.GetTextLineHeight);if ok and type(v)=='number' then line=v end end
 -- Large fonts can use the available board width instead of being forced
 -- into 90px tiles. Keep the familiar compact width at the normal 16px font.
 local cap=math.max(90,math.floor(line*90/16))
 local size=math.max(1,math.min(cap,math.floor((width-gap*4)/5)))
 return size,math.max(52,line*2+16),gap
end
-- Names are presentation aliases, not card/copy identifiers. Keep both the
-- formation role and tier when the board is too small for the complete name.
local role_names={Guard='Gu',Mend='Me',Spell='Sp',Strike='St',Song='So',Beast='Be'}
local tier_names={Spark={'Spk','Sp'},Crest={'Crs','Cr'},Vanguard={'Vgd','Va'},Crown={'Crn','Cw'},Eclipse={'Ecl','Ec'},Legend={'Leg','Le'}}
local named={
 ['Ash Scout']={'Ash Scout','Ash'},['Stone Squire']={'Stone Squire','Stone','Ston'},
 ['Moon Courier']={'Moon Courier','Moon'},['Tide Courier']={'Tide Courier','Tide'},
 ['Ember Vanguard']={'Ember Vanguard','Ember Vgd','E Vgd','EVgd'},
 ['Lantern Keeper']={'Lantern Keeper','Lantern','Lant'},['Dusk Lancer']={'Dusk Lancer','Dusk'},
 ['Ember Whelp']={'Ember Whelp','Whelp','Whlp'},['Moonleaf Sprout']={'Moonleaf Sprout','Sprout','Sprt'},
 ['Tideglass Wisp']={'Tideglass Wisp','Wisp'},
}
local function clean(s)return tostring(s or 'Card'):gsub('[\r\n]',' '):gsub('##','# #')end
local function prefix(s,n)
 local out='';for ch in s:gmatch('[%z\1-\127\194-\244][\128-\191]*')do
  if n<=0 then break end;out=out..ch;n=n-1
 end;return out
end
local function variants(d)
 local name=clean(d and d.name)
 if named[name]then return named[name],true end
 local role,tier=name:match('^(%a+) (%a+)$');local r,t=role_names[role],tier_names[tier]
 if r and t then return {name,role..' '..t[1],r..' '..tier,r..' '..t[1],r..t[2]},true end
 local words={};for word in name:gmatch('[^%s%-_]+')do words[#words+1]=word end
 local first,last=words[1] or 'Card',words[#words] or 'Card'
 local initials='';for n=1,#words-1 do initials=initials..prefix(words[n],1)end
 local consonants=last:gsub('([AEIOUaeiou])','')
 -- Fallbacks retain the distinctive final word, instead of every dynamic
 -- card becoming the same truncated prefix. A bounded suffix resolves any
 -- remaining catalog collisions; it never exposes a copy UID.
 return {name,last,prefix(first,1)..' '..last,prefix(last,4),prefix(consonants,4),
  prefix(initials,1)..prefix(last,3),prefix(initials,2)..prefix(last,2)},false
end
function M.aliases(definitions)
 local rows={}
 for key,d in pairs(definitions or {})do if type(d)=='table' then
  local candidates,known=variants(d);rows[#rows+1]={definition=d,key=tostring(key),candidates=candidates,known=known,name=clean(d.name)}
 end end
 table.sort(rows,function(a,b)
  if a.known~=b.known then return a.known end
  if a.name~=b.name then return a.name<b.name end;return a.key<b.key
 end)
 local out,used={},{}
 for _,row in ipairs(rows)do
  local list={};local seen={}
  for _,candidate in ipairs(row.candidates)do local key=candidate:lower()
   if candidate~='' and not used[key] and not seen[key]then list[#list+1]=candidate;seen[key]=true end
  end
  -- Even identical public names get stable, name-based short labels. Sorting
  -- the catalog makes them independent of board order and replay viewpoint.
  local compact=false;for _,candidate in ipairs(list)do if #candidate<=4 then compact=true end end
  if not compact then
   local stem=clean(row.name):match('([^%s%-_]+)$') or 'Card';local n=1;local candidate
   repeat
    local suffix=tostring(n);candidate=prefix(stem,math.max(1,4-#suffix))..suffix;n=n+1
   until not used[candidate:lower()]
   list[#list+1]=candidate
  end
  for _,candidate in ipairs(list)do used[candidate:lower()]=true end
  out[row.definition]=list
 end
 return out
end
function M.name(i,definition,size,aliases)
 local candidates=aliases and aliases[definition]
 if not candidates then candidates=variants(definition)end
 local inner=math.max(0,size-16)
 for _,candidate in ipairs(candidates)do if candidate~='' and measure(i,candidate)<=inner then return candidate end end
 -- No ellipsis or partial identity when a tile is impossibly narrow. The
 -- complete identity remains in its hover, and the power has its own line.
 return ''
end
function M.label(i,cell,definition,size,aliases)
 local inner=math.max(0,size-16)
 if cell.card then
  local number=tostring(cell.power or 0);local power='P '..number
  if measure(i,power)>inner then power=number end
  if measure(i,power)>inner then power='' end -- Never turn 10 into a partial 1.
  return M.name(i,definition,size,aliases)..'\n'..power
 end
 if cell.owner==0 then return '' end
 local count=math.max(0,math.min(3,cell.pawns or 0))
 local pips=string.rep('*',count)
 return measure(i,pips)<=inner and pips or ''
end
-- Draw rank pips with the same AddLine API already used by card formations.
function M.pips(i,cell,size,height,color)
 if cell.card or cell.owner==0 or type(i.GetWindowDrawList)~='function' or type(i.GetCursorScreenPos)~='function' then return nil end
 local ok,d,p,q=pcall(function() local d=i.GetWindowDrawList();local p,q=i.GetCursorScreenPos();return d,p,q end)
 local px,py=x(p),type(p)=='table' and (p.y or p[2]) or q
 if not ok or not d or type(d.AddLine)~='function' or not px or not py or size<16 then return nil end
 local count=math.max(0,math.min(3,cell.pawns or 0));local spacing=math.min(10,(size-8)/math.max(1,count))
 local rgba=math.floor(color[1]*255)+math.floor(color[2]*255)*256+math.floor(color[3]*255)*65536+255*16777216
 return function() for n=1,count do local cx=px+size/2+(n-(count+1)/2)*spacing
  d:AddLine({cx-2,py+height/2},{cx+2,py+height/2},rgba,4)
 end end
end
return M
