-- Server-owned meters and fishing. Only numbers for the owner's HUD and
-- visible equipment state go over the wire. No client time, luck or loot.
return function(M,B,api,rng,rootOf,deck,idle,publish)
    local S={}
    local cfg=M.balance
    local function note(p,msg) api.send(p,"note",msg) end
    local function meters(p,s)
        local a,b=math.ceil(s.food),math.ceil(s.water)
        if s.shownFood~=a or s.shownWater~=b then
            api.send(p,"vitals",a,b)
            s.shownFood,s.shownWater=a,b
        end
    end
    function S.reset(s,respawn)
        s.food,s.water=respawn and 70 or 100,respawn and 70 or 100
        s.shownFood,s.shownWater=nil,nil
        s.meal,s.elapsed,s.starve,s.exposure=0,0,0,0
    end
    function S.sync(p,s)
        s.shownFood=nil
        meters(p,s)
    end
    local function tick(p,s,dt,weather)
        local hum=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health<=0 or not hum.RootPart or hum.RootPart.Anchored then return end
        local root=hum.RootPart
        local swimming=root.Position.Y<1
        local storm=weather=="storm" and swimming
        local cost=dt*(swimming and cfg.swimCost or 1)*(storm and cfg.stormCost or 1)
        s.exposure=storm and s.exposure+dt or 0
        if s.exposure>=cfg.stormGrace then
            hum:TakeDamage(dt*cfg.stormDamage*(s.danger or 1))
        end
        s.food=math.max(0,s.food-cost/cfg.foodSeconds)
        s.water=math.max(0,s.water-cost/cfg.waterSeconds)
        s.starve=(s.food==0 or s.water==0) and s.starve+dt or 0
        if storm and s.exposure>=2 and s.exposure-dt<2 then
            note(p,"Mar agitado! Volte à jangada")
        end
        if s.starve>0 then
            local rate=(s.food==0 and cfg.hungerDamage or 0)+(s.water==0 and cfg.thirstDamage or 0)
            hum:TakeDamage(dt*rate*(1+math.min(1,s.starve/cfg.rampSeconds)))
        elseif not storm and s.food>=cfg.fed and s.water>=cfg.fed and hum.Health>0 and hum.Health<hum.MaxHealth then
            hum.Health=math.min(hum.MaxHealth,hum.Health+dt*cfg.heal)
        end
        meters(p,s)
    end
    function S.consume(p,s,t,i,key)
        if t<s.meal or type(i)~="number" or i%1~=0 or i<1 or i>M.slots then return end
        local item=s.bag[i]
        local recipe=item and M.items[item.k]
        if not recipe or item.k~=key or not recipe.food then return end
        if (recipe.food==0 or s.food>=100) and (recipe.water==0 or s.water>=100) then
            return note(p,"Você já está satisfeito")
        end
        s.meal=t+.55
        item.n=item.n-1
        if item.n==0 then s.bag[i]=key=="FreshCup" and {k="Cup",n=1} or false end
        s.food=math.clamp(s.food+recipe.food,0,100)
        s.water=math.clamp(s.water+recipe.water,0,100)
        api.pack(p,s)
        meters(p,s)
        note(p,recipe.name.."  •  "..recipe.desc)
    end
    local function stop(p,s,t,why)
        s.deadline=t+.65
        idle(p,s,t,"finish")
        if why then note(p,why) end
    end
    local function atSea(to)
        local ray=workspace:Raycast(to+Vector3.new(0,45,0),Vector3.new(0,-54,0))
        return ray and ray.Material==Enum.Material.Water
    end
    function S.cast(p,s,t,dir)
        local slot=s.bag[s.selected]
        if not slot or slot.k~="Rod" or s.rig.phase~="idle" or t<s.deadline or typeof(dir)~="Vector3" then return end
        local root=rootOf(p)
        local aim=M.flat(dir)
        if not root or not (aim.Magnitude>.001 and aim.Magnitude<10000) then return end
        local center=M.flat(deck.Position)
        if not M.onDeck(root.Position,center) then return note(p,"Pesque da jangada") end
        local to=M.target(root.Position,aim.Unit,.48,center)
        if not atSea(to) then return note(p,"Mire em água livre") end
        s.rig={phase="fishing",rod=true,equipped=true,t=t,from=root.Position+Vector3.new(0,2,0),
            to=to,duration=.59,height=4,baseZ=center.Z}
        s.biteAt=t+rng:NextNumber(3.4,7.5)
        publish(p,s)
    end
    function S.point(r)
        return r.to+Vector3.new(0,0,deck.Position.Z-r.baseZ)
    end
    function S.strike(p,s,t,weather)
        local r=s.rig
        if r.phase=="fishing" then return stop(p,s,t,"Puxou cedo demais") end
        if r.phase~="bite" then return end
        local root=rootOf(p)
        if not root or not M.onDeck(root.Position,M.flat(deck.Position)) or
            (M.flat(root.Position)-S.point(r)).Magnitude>41 or not atSea(S.point(r)) then
            return stop(p,s,t,"A linha soltou")
        end
        if t<r.hit or t>r.hit+M.window+.16 then return stop(p,s,t,"O peixe escapou") end
        local roll=rng:NextInteger(1,100)+(weather=="storm" and 12 or weather=="fog" and 6 or 0)
        local k
        for _,entry in ipairs(cfg.fish) do
            if math.min(roll,100)<=entry[1] then k=entry[2] break end
        end
        local bag=M.deposit(s.bag,{[k]=1})
        if not bag then return stop(p,s,t,"Mochila cheia") end
        s.bag=bag
        api.pack(p,s)
        api.all("earned",p,k,{[k]=1},1)
        note(p,M.items[k].name.."  •  "..M.items[k].rarity)
        stop(p,s,t)
    end
    function S.step(p,s,t,dt,weather)
        s.elapsed=s.elapsed+dt
        if s.elapsed>=.5 then
            tick(p,s,math.min(s.elapsed,3),weather)
            s.elapsed=0
        end
        local r=s.rig
        if not r.rod or r.phase=="idle" then return end
        local root=rootOf(p)
        if not root or not M.onDeck(root.Position,M.flat(deck.Position)) or
            (M.flat(root.Position)-S.point(r)).Magnitude>41 then
            stop(p,s,t)
        elseif r.phase=="fishing" and t>=s.biteAt then
            r.phase="bite"
            r.cue,r.hit=t,t+rng:NextNumber(.52,1.28)
            publish(p,s)
            api.send(p,"bite",r.cue,r.hit)
        elseif r.phase=="bite" and t>r.hit+M.window+.16 then stop(p,s,t,"O peixe escapou") end
    end
    return S
end
