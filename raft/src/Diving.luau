return function(B,M,api)
    local depleted,clean={},0
    local D={}
    function D.sync(p)
        for key,t in pairs(depleted) do api.send(p,"depleted",key,t) end
    end
    function D.tick(t)
        if t<clean then return end
        clean=t+5
        for key,stamp in pairs(depleted) do if t>=stamp then depleted[key]=nil end end
    end
    function D.take(p,s,t,pos,i,j)
        if t<s.manual or pos.Y> -6 or type(i)~="number" or type(j)~="number" or i%1~=0 or j%1~=0 then return end
        if math.abs(pos.X/8-i-.5)>1.5 or math.abs(pos.Z/8-j-.5)>1.5 then return end
        local a=B.sample(i,j)
        if not a or not B.loot[a.kind] or (depleted[a.key] or 0)>t then return end
        local hit=B.ground(a)
        if not hit or (pos-hit).Magnitude>6.7 or pos.Y<hit.Y-1 then return end
        local slot=s.bag[s.selected]
        if a.kind~="Pearl" and (not slot or slot.k~="Pick") then return api.send(p,"note","Equipe a picareta") end
        local loot={[a.kind]=B.loot[a.kind]}
        local bag=M.deposit(s.bag,loot)
        if not bag then return api.send(p,"note","Mochila cheia") end
        s.bag,s.manual=bag,t+.68
        depleted[a.key]=t+95
        api.all("depleted",a.key,t+95)
        api.pack(p,s)
        api.send(p,"gain",loot)
        if a.kind=="Pearl" then api.perform(p,"gather") else api.all("impact",p,"Pick",0,hit) end
        api.progress(p,s,"dive")
    end
    return D
end
