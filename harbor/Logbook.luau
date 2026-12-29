-- Pure, retry-safe UpdateAsync transforms. A voyage submits cumulative counters.
local L={}
L.marks={5,10,20,30,50,100}
L.titles={"Marujo","Navegante","Timoneiro","Capitão","Lobo do mar","Lenda do oceano","Caça-presas"}
L.passes={VIP=2134673218,Backpack=2134876804,Raft=2134533327}
function L.profile(old)
    local d=old or {}
    for _,k in ipairs({"days","runs","best","kills","bosses","credits","donations"}) do d[k]=d[k] or 0 end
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
    d.best=math.max(d.best,snap.days,snap.best or 0)
    return d
end
function L.grant(old,id,kind)
    local d=L.profile(old)
    if not d.receipts[id] then
        if kind=="Revive" then d.credits+=1
        elseif kind=="Donation" then d.donations+=1
        else return nil end
        d.receipts[id]=true
    end
    return d
end
function L.available(d,i)
    return i==7 and d.bosses>0 or L.marks[i]~=nil and d.best>=L.marks[i]
end
-- Only an unambiguous match in this universe's Developer Product catalog qualifies.
function L.products(rows)
    local out,counts={},{}
    for _,row in ipairs(rows) do
        local name=string.lower(row.Name or ""):match("^%s*(.-)%s*$")
        local k=({revive="Revive",donation="Donation"})[name]
        local id=tonumber(row.DeveloperProductId or row.ProductId)
        if k and id and id>0 and id~=2134545270 and id~=2134483461 then
            counts[k]=(counts[k] or 0)+1
            out[k]=id
        end
    end
    for k,n in pairs(counts) do if n~=1 then out[k]=nil end end
    if out.Revive==out.Donation then return {} end
    return out
end
return L
