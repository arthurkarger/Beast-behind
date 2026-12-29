-- Pure, retry-safe UpdateAsync transforms. A voyage submits cumulative counters.
local L={}
L.marks={5,10,20,30,50,100}
L.titles={"Marujo","Navegante","Timoneiro","Capitão","Lobo do mar","Lenda do oceano","Caça-presas"}
L.passes={VIP=2134673218,Backpack=2134876804,Raft=2134533327,Supporter=2134545270}
L.reviveId=3755197216
-- Use the names verified in the universe, independent of the catalog order.
local names={vip="VIP",biggerbackpack="Backpack",customraft="Raft",donation="Supporter",supporter="Supporter",
    revive="Revive",reviver="Revive"}
function L.matches(k,id,info)
    if type(info)~="table" or type(info.Name)~="string" then return false end
    local key=string.lower(info.Name):gsub("[^%w]","")
    return (L.passes[k] or (k=="Revive" and L.reviveId))==id and names[key]==k
end
function L.offer(k,id,info)
    return L.matches(k,id,info) and info.IsForSale==true and type(info.PriceInRobux)=="number" and info.PriceInRobux>0
end
function L.profile(old)
    local d=old or {}
    for _,k in ipairs({"days","runs","best","kills","bosses","credits","donations","coins"}) do d[k]=d[k] or 0 end
    d.sessions=d.sessions or {}
    d.receipts=d.receipts or {}
    return d
end
function L.commit(old,snap)
    local d=L.profile(old)
    local previous
    for _,r in ipairs(d.sessions) do if r.id==snap.id then previous=r break end end
    if not previous then
        previous={id=snap.id}
        table.insert(d.sessions,previous)
        if #d.sessions>32 then table.remove(d.sessions,1) end
        d.runs+=1
    end
    for _,k in ipairs({"days","kills","bosses"}) do
        local delta=math.max(0,snap[k]-(previous[k] or 0))
        d[k]+=delta
        previous[k]=(previous[k] or 0)+delta
    end
    -- Cumulative deltas also protect the VIP bonus on retry and out-of-order saves.
    local earned=snap.coins or 0
    d.coins+=math.max(0,earned-(previous.coins or 0))
    previous.coins=math.max(previous.coins or 0,earned)
    d.best=math.max(d.best,snap.days,snap.best or 0)
    return d
end
function L.grant(old,id,kind,nonce)
    local d=L.profile(old)
    if not d.receipts[id] then
        if kind=="Revive" then d.credits+=1
        elseif kind=="Donation" then d.donations+=1
        else return nil end
        d.receipts[id]=nonce or true
    end
    return d
end
function L.available(d,i)
    return i==7 and d.bosses>0 or L.marks[i]~=nil and d.best>=L.marks[i]
end
-- A game pass can never stand in for a repeatable developer product.
function L.products(rows)
    for _,row in ipairs(rows) do
        local id=tonumber(row.DeveloperProductId or row.ProductId)
        if L.matches("Revive",id,row) then return {Revive=id} end
    end
    return {}
end
return L
