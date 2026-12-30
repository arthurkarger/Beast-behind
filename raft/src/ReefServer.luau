-- One set of deposits per crew. No server-rendered props or client-supplied rewards.
return function(R,M,B,api,deck,rootOf,rng,config)
    local centers,states,regen,serial=nil,{},{},0
    local lastDay,count,nextScan=nil,nil,0
    local S={}
    local cache,bloom
    local function state(id,hits)
        serial=serial+1
        states[id]={hits,serial,cache and cache.id==id and cache.rank or nil}
    end
    local function refill(id)
        local _,k=R.node(centers,id)
        state(id,k=="Sunken" and (cache and cache.id==id and 1 or 0) or R.ore[k] and 2 or 1)
        regen[id]=nil
    end
    function S.sync(p)
        if centers then api.send(p,"reef",centers,states) end
    end
    function api.atReef(at)
        if centers then
            for _,c in ipairs(centers) do
                if (at.X-c.X)^2+(at.Z-c.Z)^2<=7^2 then return true end
            end
        end
        return false
    end
    function api.reefDepth(pos)
        local floor=-14.25
        for i,c in ipairs(centers or {}) do
            local shelf=R.grotto(c,i)
            if math.abs(pos.X-shelf.X)<7 and math.abs(pos.Z-shelf.Z)<6 then floor=math.max(floor,shelf.Y+5.2) end
            local gap=math.max(math.abs(pos.X-c.X)-4.7,math.abs(pos.Z-c.Z)-4)
            if gap<16 then floor=math.max(floor,c.Y+1.62-math.max(0,gap-4)*.56) end
            -- Lead the shark over the outlying bridge and the broken mast.
            if i==1 and math.abs(pos.Z-c.Z)<12 and math.abs(pos.X-c.X+17)<8 then
                floor=math.max(floor,c.Y-.51)
            elseif i==3 and math.abs(pos.X-c.X+2)<7 and math.abs(pos.Z-c.Z-15)<5 then
                floor=math.max(floor,-6.55)
            end
        end
        return floor
    end
    function S.harvest(p,s,t,id,version)
        if not centers or type(id)~="number" or id%1~=0 or id<1 or id>R.count or t<s.manual or s.down then return end
        local node=states[id]
        if node[1]<1 or version~=node[2] then return end
        local root=rootOf(p)
        local at,k=R.node(centers,id)
        local target=M.flat(deck.Position)+at
        if not root or root.Position.Y>.4 or root.Position.Y<target.Y-1.5 or (root.Position-target).Magnitude>R.range then return end
        local slot=s.bag[s.selected]
        if R.ore[k] and (not slot or slot.k~="Pick") then return api.send(p,"note","Equipe a picareta") end
        local left=node[1]-1
        if left==0 then
            local loot
            if k=="Pearl" then loot={Pearl=bloom and 2 or 1}
            elseif k=="Sunken" then
                loot=cache.loot
            else loot={[k]=R.yields[k]} end
            local bag=M.deposit(s.bag,loot)
            if not bag then return api.send(p,"note","Mochila cheia") end
            s.bag=bag
            regen[id]=k~="Sunken" and t+R.delay or nil
            api.pack(p,s)
            api.send(p,"gain",loot)
            if api.progress then api.progress(p,s,"dive") end
        end
        s.manual=t+(R.ore[k] and M.balance.toolDelay or .32)
        state(id,left)
        if R.ore[k] then api.all("impact",p,"Pick",left,target) elseif api.perform then api.perform(p,k=="Sunken" and "chest" or "gather") end
        api.all("deposit",id,states[id])
    end
    function S.step(day,t)
        if not day or t<nextScan then return end
        nextScan=t+.1
        bloom=day.def and day.def.id=="bloom"
        if day.day~=lastDay or count~=M.layout.count then
            local fresh=day.day~=lastDay
            lastDay,count=day.day,M.layout.count
            local new=R.anchors(B,M.layout)
            local moved=fresh
            for i,c in ipairs(new) do
                if fresh or (centers[i]-c).Magnitude>.1 then
                    moved=true
                    if not fresh then
                        for id=1,R.count do if R.bank(id)==i then state(id,states[id][1]) end end
                    end
                end
            end
            centers=new
            if fresh then
                regen={}
                local rank=config.chest(rng,"reef")
                cache=rank and {id=rng:NextInteger(13,15),rank=rank,loot=config.treasure(rng,rank)}
                for id=1,R.count do refill(id) end
            end
            if moved then
                if api.reefBeds then api.reefBeds(centers) end
                api.all("reef",centers,states)
            end
        end
        for id,at in pairs(regen) do
            if t>=at then refill(id) api.all("deposit",id,states[id]) end
        end
        if day.day<=1 then return end
        local center=M.flat(deck.Position)
        for p,s in pairs(api.users) do
            local root=not s.down and t>=(s.stungUntil or 0) and rootOf(p)
            if root and root.Position.Y<=.4 then
                local pos=root.Position-center
                for i,c in ipairs(centers) do
                    for j=0,((day.def and day.def.id=="bloom") and 1 or 0) do
                        local d=pos-R.jelly(c,i+j*4,t)
                        if d.X*d.X+d.Z*d.Z<1.93^2 and d.Y>=-2.24 and d.Y<=1.38 then
                            local hum=p.Character:FindFirstChildOfClass("Humanoid")
                            if hum and hum.Health>0 and hum:GetState()==Enum.HumanoidStateType.Swimming then
                                s.stungUntil=t+4
                                local damage=M.injury(s,8,day.day)
                                hum:TakeDamage(damage)
                                api.send(p,"note","Água-viva  •  −"..math.floor(damage+.5).." de vida")
                            end
                            break
                        end
                    end
                    if s.stungUntil and s.stungUntil>t then break end
                end
            end
        end
    end
    return S
end
