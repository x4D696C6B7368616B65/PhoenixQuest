-- Manual-price economics, never transaction automation or realized accounting.
-- Current price scenarios and recorded purchase-lot estimates stay separate.
local M={edits={},config=nil}
local function integer(n,lo,hi) return type(n)=='number' and n==n and n%1==0 and n>=lo and n<=hi end
local function stamp(now) return integer(now,0,9999999999) and now or os.time() end
local kinds={buy=true,npc_sell=true,ah_sell=true}
local function table_or_empty(t) return type(t)=='table' and t or {} end
function M.ensure(c)
    if type(c.profit)~='table' then c.profit={} end;local p=c.profit
    p.prices=table_or_empty(p.prices);for kind in pairs(kinds) do p.prices[kind]=table_or_empty(p.prices[kind]) end
    p.lots=table_or_empty(p.lots);p.lot_history=table_or_empty(p.lot_history);p.recipes=table_or_empty(p.recipes)
    if not integer(p.next_lot,1,2147483647) then p.next_lot=1 end
    for _,lots in pairs(p.lots) do for _,lot in ipairs(table_or_empty(lots)) do
        if type(lot)=='table' and integer(lot.id,1,2147483646) then p.next_lot=math.max(p.next_lot,lot.id+1) end
    end end
    return p
end
function M.price(c,kind,id)
    local p=M.ensure(c);if not kinds[kind] then return nil end
    local r=p.prices[kind][tostring(id)]
    if type(r)~='table' or not integer(r.total,0,999999999) or not integer(r.units,1,9999999) then return nil end
    return {unit=r.total/r.units,total=r.total,units=r.units,seen=r.seen,origin=type(r.origin)=='string' and r.origin or 'manual_price',label=type(r.label)=='string' and r.label or nil}
end
function M.set_price(c,kind,id,total,units,now,origin,label)
    if not kinds[kind] or not integer(id,1,65535) or not integer(total,0,999999999) or not integer(units,1,9999999) then return false end
    local p=M.ensure(c);local old=p.prices[kind][tostring(id)]
    origin=origin or 'manual_price'
    if type(old)=='table' and old.total==total and old.units==units and old.origin==origin and old.label==label then return false end
    p.prices[kind][tostring(id)]={total=total,units=units,seen=stamp(now),origin=origin,label=label};require('recipe_costs').touch(c);return true
end
function M.clear_price(c,kind,id)
    if not kinds[kind] then return false end
    local prices=M.ensure(c).prices[kind];local key=tostring(id)
    if not prices[key] then return false end;prices[key]=nil;require('recipe_costs').touch(c);return true
end
function M.vendor_quotes(c,id)
    local out={};local prefix=tostring(id)..'|'
    for key,value in pairs(table_or_empty(c.vendor_quotes)) do
        if type(key)=='string' and type(value)=='table' and key:sub(1,#prefix)==prefix and integer(value.price,0,999999999) then
            out[#out+1]={key=key,label=key:sub(#prefix+1):gsub('|',' / '),price=value.price,seen=value.seen}
        end
    end
    table.sort(out,function(a,b)return a.key<b.key end);return out
end
function M.use_vendor_quote(c,id,key)
    for _,quote in ipairs(M.vendor_quotes(c,id)) do if quote.key==key then
        return M.set_price(c,'buy',id,quote.price,1,quote.seen,'saved_vendor_quote',quote.label)
    end end
    return false
end
local function clone_lots(lots)
    local out={};for _,lot in ipairs(table_or_empty(lots)) do if type(lot)=='table' then local row={};for k,v in pairs(lot) do row[k]=v end;out[#out+1]=row end end;return out
end
local function snapshot_lots(p,key)
    p.lot_history[key]=table_or_empty(p.lot_history[key]);local history=p.lot_history[key]
    history[#history+1]=clone_lots(p.lots[key]);while #history>20 do table.remove(history,1) end
end
function M.record_purchase(c,id,quantity,total,now)
    if not integer(id,1,65535) or not integer(quantity,1,9999999) or not integer(total,0,999999999) then return false end
    local p=M.ensure(c);local key=tostring(id);snapshot_lots(p,key)
    p.lots[key]=table_or_empty(p.lots[key])
    p.lots[key][#p.lots[key]+1]={id=p.next_lot,quantity=quantity,total=total,remaining=quantity,seen=stamp(now),origin='manual_purchase'}
    p.next_lot=p.next_lot+1;return true
end
function M.set_remaining(c,id,lot_id,remaining)
    local p=M.ensure(c);local key=tostring(id)
    for _,lot in ipairs(table_or_empty(p.lots[key])) do if type(lot)=='table' and lot.id==lot_id and integer(lot.quantity,1,9999999) then
        if not integer(remaining,0,lot.quantity) or lot.remaining==remaining then return false end
        snapshot_lots(p,key);lot.remaining=remaining;return true
    end end;return false
end
function M.undo_lots(c,id)
    local p=M.ensure(c);local key=tostring(id);local h=p.lot_history[key]
    if type(h)~='table' or #h==0 then return false end;p.lots[key]=clone_lots(table.remove(h));return true
end
function M.lot_basis(c,id,needed)
    local p=M.ensure(c);local qty,cost=0,0
    for _,lot in ipairs(table_or_empty(p.lots[tostring(id)])) do
        if type(lot)=='table' and integer(lot.quantity,1,9999999) and integer(lot.remaining,0,lot.quantity) and integer(lot.total,0,999999999) then
            qty=qty+lot.remaining;cost=cost+lot.total/lot.quantity*lot.remaining
        end
    end
    local unit=qty>0 and cost/qty or nil
    return {units=qty,unit=unit,covered=unit~=nil and qty>=needed,cost=unit and qty>=needed and unit*needed or nil,needed=needed}
end
local function ingredients(def)
    local rows,by_id={},{};local valid=type(def)=='table' and type(def.items)=='table'
    for key,quantity in pairs(valid and def.items or {}) do
        local id=tonumber(key)
        if not integer(id,1,65535) or not integer(quantity,1,99999) then valid=false
        elseif by_id[id] and by_id[id].quantity~=quantity then valid=false
        elseif not by_id[id] then local row={id=id,quantity=quantity};by_id[id]=row;rows[#rows+1]=row end
    end
    table.sort(rows,function(a,b)return a.id<b.id end)
    return rows,valid and #rows>0,by_id
end
local function ids(def)
    local out={};for _,row in ipairs(ingredients(def)) do out[#out+1]=row.id end;return out
end
function M.options(c,key,def)
    local p=M.ensure(c);local candidates={};local crystal=tonumber(type(def)=='table' and def.crystal)
    for _,id in ipairs(ids(def)) do if id~=crystal then candidates[#candidates+1]=id end end
    local default_raw=#candidates==1 and candidates[1] or 0
    if type(p.recipes[key])~='table' then p.recipes[key]={} end
    local o=p.recipes[key]
    local specs={batches={1,1,999},sale_mode={0,0,1},raw_item={default_raw,0,65535},ah_fee={-1,-1,999999999},raw_ah_fee={-1,-1,999999999},ah_fee_synths={1,1,999},raw_fee_synths={1,1,999}}
    for field,spec in pairs(specs) do
        if type(o[field])~='table' or not integer(o[field][1],spec[2],spec[3]) then o[field]={spec[1]} end
    end
    if type(o.caught)~='table' or type(o.caught[1])~='boolean' then o.caught={false} end
    return o
end
local function net(revenue,fee,cost)
    if revenue==nil or fee==nil or cost==nil then return nil end;return revenue-fee-cost
end
function M.calculate(c,def,key)
    local o=M.options(c,key,def)
    local batches=integer(o.batches[1],1,999) and o.batches[1] or 1
    local mode=o.sale_mode[1]==1 and 'ah_sell' or 'npc_sell'
    local output=M.price(c,mode,def.result_id)
    local yield=integer(def.yield_count,1,99999) and def.yield_count or nil
    local amount=yield and yield*batches or nil
    local revenue=output and amount and output.unit*amount or nil
    local fee=mode=='npc_sell' and 0 or integer(o.ah_fee[1],0,999999999) and integer(o.ah_fee_synths[1],1,999) and o.ah_fee[1]/o.ah_fee_synths[1]*batches or nil
    local raw_fee=mode=='npc_sell' and 0 or integer(o.raw_ah_fee[1],0,999999999) and integer(o.raw_fee_synths[1],1,999) and o.raw_ah_fee[1]/o.raw_fee_synths[1]*batches or nil
    local out={batches=batches,mode=mode,output_units=amount,revenue=revenue,fees=fee,rows={},unknown={},warnings={},raw_id=nil,
        entered_cost=0,restock_cost=0,lot_cost=0,other_entered_cost=0,other_lot_cost=0}
    local required,valid,by_id=ingredients(def)
    if not valid then out.entered_cost=nil;out.restock_cost=nil;out.lot_cost=nil;out.warnings={'Invalid or missing recipe ingredients.'};return out end
    local raw=o.raw_item[1]
    if not by_id[raw] or raw==tonumber(def.crystal) then raw=nil end
    out.raw_id=raw
    for _,ingredient in ipairs(required) do
        local id,per=ingredient.id,ingredient.quantity
        if not integer(per,1,99999) then out.warnings[#out.warnings+1]='Invalid ingredient quantity.';return out end
        local quantity=per*batches;local price=M.price(c,'buy',id);local lots=M.lot_basis(c,id,quantity)
        local caught=id==raw and o.caught[1]==true
        local entered=caught and 0 or price and price.unit*quantity or nil
        local restock=price and price.unit*quantity or nil
        local lot_cost=caught and 0 or lots.cost
        out.rows[#out.rows+1]={id=id,name=(def.names and def.names[id]) or ('Item #'..id),quantity=quantity,price=price,lots=lots,caught=caught,entered_cost=entered,lot_cost=lot_cost}
        if out.entered_cost~=nil then if entered==nil then out.entered_cost=nil else out.entered_cost=out.entered_cost+entered end end
        if out.restock_cost~=nil then if restock==nil then out.restock_cost=nil else out.restock_cost=out.restock_cost+restock end end
        if out.lot_cost~=nil then if lot_cost==nil then out.lot_cost=nil else out.lot_cost=out.lot_cost+lot_cost end end
        if id~=raw then
            if out.other_entered_cost~=nil then if entered==nil then out.other_entered_cost=nil else out.other_entered_cost=out.other_entered_cost+entered end end
            if out.other_lot_cost~=nil then if lot_cost==nil then out.other_lot_cost=nil else out.other_lot_cost=out.other_lot_cost+lot_cost end end
        end
        if entered==nil then out.unknown[#out.unknown+1]='Buy price: '..out.rows[#out.rows].name end
    end
    out.entered_net=net(revenue,fee,out.entered_cost);out.lot_net=net(revenue,fee,out.lot_cost);out.restock_net=net(revenue,fee,out.restock_cost)
    if raw then
        local raw_price=M.price(c,mode,raw);local raw_qty=by_id[raw].quantity*batches
        out.raw_units=raw_qty;out.raw_proceeds=raw_price and raw_fee and raw_price.unit*raw_qty-raw_fee or nil
        -- Raw acquisition cost is common to either choice and cancels here.
        -- Do not subtract it again when comparing crafting to selling the fish.
        if out.raw_proceeds~=nil then
            out.vs_raw_entered=net(revenue,fee,out.other_entered_cost)
            if out.vs_raw_entered~=nil then out.vs_raw_entered=out.vs_raw_entered-out.raw_proceeds end
            out.vs_raw_lots=net(revenue,fee,out.other_lot_cost)
            if out.vs_raw_lots~=nil then out.vs_raw_lots=out.vs_raw_lots-out.raw_proceeds end
        end
    end
    return out
end
function M.reset() M.edits={};M.views={};M.config=nil;M.owner=nil end
function M.draw(imgui,ctx,def,key,open)
    return require('profit_ui').draw(imgui,ctx,def,key,open,M)
end
return M
