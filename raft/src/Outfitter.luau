-- All requests arrive after the live-player, rate, day, and idle checks.
return function(M,B,api)
    local O={}
    local currentDay=1
    local function note(p,line) api.send(p,"note",line) end
    local function show(p,s)
        api.send(p,"orders",currentDay,s.orders,s.localCoins or 0)
    end
    function O.attach(p,s)
        s.orders,s.gear={},{}
        p:SetAttribute("Outfit","||")
    end
    local function gear(p,s)
        local g=s.gear
        api.send(p,"gear",{g[1] or false,g[2] or false,g[3] or false})
    end
    function O.sync(p,s)
        gear(p,s)
        show(p,s)
    end
    function O.dawn(day)
        currentDay=day
        for p,s in pairs(api.users) do
            s.orders={}
            s.visit,s.bought=nil,nil
            show(p,s)
        end
    end
    function api.progress(p,s,key)
        local q=M.orders[key]
        if not q or s.down or not s.orders or api.users[p]~=s then return end
        local n=s.orders[key] or 0
        if n>=q.goal then return end
        s.orders[key]=n+1
        if n+1==q.goal then
            if api.accounts then api.accounts.bounty(p,q.coins)
            else s.localCoins=(s.localCoins or 0)+q.coins end
            note(p,q.title.."  •  +"..q.coins.." moedas")
        end
        show(p,s)
    end
    -- A single atomic swap. A full pack can exchange one piece for another.
    function O.wear(p,s,key,remove)
        local def=type(key)=="string" and M.items[key]
        if not def or not def.slot or type(remove)~="boolean" then return end
        local old=s.gear[def.slot]
        local bag=s.bag
        if remove then
            if old~=key then return end
        else
            if old==key then return end
            bag=B.spend(bag,{[key]=1})
            if not bag then return note(p,"Essa peça não está na mochila") end
        end
        if old then
            bag=M.deposit(bag,{[old]=1})
            if not bag then return note(p,"Abra espaço na mochila") end
        end
        s.bag=bag
        s.gear[def.slot]=if remove then nil else key
        local g=s.gear
        p:SetAttribute("Outfit",table.concat({g[1] or "",g[2] or "",g[3] or ""},"|"))
        api.pack(p,s)
        gear(p,s)
        api.perform(p,"equip",key)
        return true
    end
    function O.visit(p,s,c,root)
        local shop=c and c.shop
        if not shop or not shop.point.Parent or (shop.point.Position-root.Position).Magnitude>8.5 then return end
        if s.visit~=shop then s.visit,s.bought=shop,table.create(#M.trades,false) end
        api.send(p,"market",c.day,shop.point,s.bought)
        return true
    end
    function O.trade(p,s,c,root,day,index)
        if not c or day~=c.day or not c.shop or s.visit~=c.shop or not c.shop.point.Parent
            or (root.Position-c.shop.point.Position).Magnitude>8.5 then return end
        local offer=type(index)=="number" and M.trades[index]
        if not offer or s.bought[index] then return end
        local rest=B.spend(s.bag,M.price(day,index))
        if not rest then return note(p,"Faltam materiais para a troca") end
        local bag=M.deposit(rest,offer.loot)
        if not bag then return note(p,"Abra espaço na mochila") end
        s.bag,s.bought[index]=bag,true
        api.pack(p,s)
        api.send(p,"gain",offer.loot)
        O.visit(p,s,c,root)
        note(p,"Troca feita  •  "..offer.name)
        return true
    end
    return O
end
