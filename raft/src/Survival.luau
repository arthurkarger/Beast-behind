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
        s.air,s.airLast,s.airMax=nil,nil,nil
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
        if not hum or hum.Health<=0 or not hum.RootPart or (hum.RootPart.Anchored and not p.Character:GetAttribute("Bunk")) then return end
        local root=hum.RootPart
        local swimming=root.Position.Y<1
        if s.finHum and (s.finHum~=hum or not swimming or B.total(s.bag,"Fins")==0) then
            if s.finHum.WalkSpeed==s.finSpeed+6 then s.finHum.WalkSpeed=s.finSpeed end
            s.finHum=nil
        end
        if swimming and not s.finHum and B.total(s.bag,"Fins")>0 then
            s.finHum,s.finSpeed=hum,hum.WalkSpeed
            hum.WalkSpeed=hum.WalkSpeed+6
        end
        if api.sea then
            local submerged=root.Position.Y< -1.72
            local capacity,damage
            s.air,capacity,damage=api.sea.air(s.air,dt,submerged,B.total(s.bag,"Tank")>0)
            if damage>0 then hum:TakeDamage(damage) end
            local air=math.ceil(s.air)
            if air~=s.airLast or capacity~=s.airMax then
                s.airLast,s.airMax=air,capacity
                api.send(p,"air",air,capacity)
                if p.Character.SetAttribute then p.Character:SetAttribute("ShortBreath",air<=capacity*.24 and submerged or nil) end
            end
        end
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
        elseif (not s.air or s.air>0) and not storm and s.food>=cfg.fed and s.water>=cfg.fed and hum.Health>0 and hum.Health<hum.MaxHealth then
            hum.Health=math.min(hum.MaxHealth,hum.Health+dt*cfg.heal)
        end
        meters(p,s)
    end
    function S.consume(p,s,t,i,key)
        if t<s.meal or type(i)~="number" or i%1~=0 or i<1 or i>#s.bag then return end
        local item=s.bag[i]
        local recipe=item and M.items[item.k]
        if not recipe or item.k~=key or not recipe.food then return end
        if (recipe.food==0 or s.food>=100) and (recipe.water==0 or s.water>=100) then
            return note(p,"Você já está satisfeito")
        end
        if api.perform then api.perform(p,recipe.food==0 and "drink" or "eat",key) end
        s.meal=t+.55
        item.n=item.n-1
        if item.n==0 then s.bag[i]=key=="FreshCup" and {k="Cup",n=1} or false end
        s.food=math.clamp(s.food+recipe.food,0,100)
        s.water=math.clamp(s.water+recipe.water,0,100)
        api.pack(p,s)
        meters(p,s)
        note(p,recipe.name.."  •  "..recipe.desc)
    end
    local start,duration,peak,dryUntil
    function S.weather(t,weather)
        if weather=="storm" then
            if start then api.setRain("") end
            start,dryUntil=nil,nil
        elseif start then
            if t>=start+duration then
                start,dryUntil=nil,t+rng:NextNumber(120,230)
                api.setRain("")
            end
        else
            dryUntil=dryUntil or t+rng:NextNumber(65,110)
            if t>=dryUntil then
                start,duration,peak=t,rng:NextInteger(45,120),rng:NextNumber(.62,1)
                api.setRain(string.format("%.4f|%d|%.4f",start,duration,peak))
            end
        end
        api.rain=M.rainLevel(t,start,duration,peak)
    end
    local function stop(p,s,t,why,action)
        s.deadline=t+.45
        idle(p,s,t,action or "cancel")
        if why then note(p,why) end
    end
    local function exposed(root)
        return root and root.Position.Y>1 and (api.rain or 0)>.03
            and api.clearSky(root.Position+Vector3.new(0,1,0))
    end
    function S.fill(p,s,t)
        local slot=s.bag[s.selected]
        if not slot or slot.k~="Cup" or s.rig.phase~="idle" then return end
        if not exposed(rootOf(p)) then return note(p,"Procure chuva a céu aberto") end
        s.rig={phase="fill",t=t,tool="Cup"}
        s.checkAt=t
        publish(p,s)
    end
    local function atSea(to)
        local ray=workspace:Raycast(to+Vector3.new(0,45,0),Vector3.new(0,-54,0))
        return ray and ray.Material==Enum.Material.Water
    end
    local function aboard(root) return root and M.onDeck(root.Position,M.flat(deck.Position)) end
    function S.windup(p,s,t)
        local slot=s.bag[s.selected]
        if not slot or slot.k~="Rod" or s.rig.phase~="idle" then return end
        if t<s.deadline or not aboard(rootOf(p)) then return idle(p,s,t) end
        s.rig={phase="windup",rod=true,equipped=true,t=t}
        publish(p,s)
    end
    function S.cast(p,s,t,dir)
        if s.rig.phase~="windup" then return end
        local root=rootOf(p)
        if not aboard(root) or typeof(dir)~="Vector3" then return stop(p,s,t) end
        local aim=M.flat(dir)
        if not (aim.Magnitude>.001 and aim.Magnitude<10000) then return stop(p,s,t) end
        local center=M.flat(deck.Position)
        local power=M.power(t-s.rig.t)
        local to=M.target(root.Position,aim.Unit,power*M.chargeTime,center)
        if not atSea(to) then return stop(p,s,t,"Mire em água livre") end
        s.rig={phase="fishing",rod=true,equipped=true,t=t,from=root.Position+Vector3.new(0,2,0),
            to=to,duration=.6+.31*power,height=3+3*power,baseZ=center.Z,perfect=power>=.94}
        s.biteAt=t+s.rig.duration+rng:NextNumber(2.25,5.8)*(1-.36*(api.rain or 0))
        if api.atReef and api.atReef(to-center) then
            s.rig.reef=true
            s.biteAt=t+s.rig.duration+(s.biteAt-t-s.rig.duration)*.75
        end
        s.checkAt=t+.35
        publish(p,s)
    end
    function S.point(r)
        return r.to+Vector3.new(0,0,deck.Position.Z-r.baseZ)
    end
    local function validLine(root,r)
        return aboard(root) and (M.flat(root.Position)-S.point(r)).Magnitude<=43 and atSea(S.point(r))
    end
    function S.strike(p,s,t,weather)
        local r=s.rig
        if r.phase=="fishing" then return stop(p,s,t,"Puxou cedo demais","escape") end
        if r.phase~="bite" then return end
        if not validLine(rootOf(p),r) then return stop(p,s,t,"A linha soltou","escape") end
        if t<r.hit or t>r.hit+M.window+.16 then return stop(p,s,t,"O peixe escapou","escape") end
        r.phase,r.start,r.pull="fight",t+.35,true
        r.key=M.drawFish(rng,weather,api.rain or 0,r.perfect)
        if r.reef and M.species[r.key].tier==1 and rng:NextNumber(0,1)<.55 then
            r.key=rng:NextNumber(0,1)<.65 and "Clown" or "Puffer"
        end
        local f=M.species[r.key]
        r.kg=math.floor(100*rng:NextNumber(f.min,f.max)+.5)/100
        r.seed=rng:NextNumber(0,6.28)
        r.cursor,r.progress=.5,.29
        s.broadcastAt,s.integrated,s.changedAt=r.start,r.start,r.start
        publish(p,s)
    end
    function S.pull(p,s,held,t)
        local r=s.rig
        if r.phase=="fight" and type(held)=="boolean" and held~=r.pull then
            r.pull,s.changedAt=held,t
            api.all("pull",p,held)
        end
    end
    local function fight(p,s,r,t,root)
        if t<r.start then return end
        local age=t-r.start
        local dt=math.clamp(t-s.integrated,0,.12)
        s.integrated=t
        local zone=M.zone(r.key)
        r.cursor=M.steer(r.cursor,r.pull,dt,zone)
        r.stalled=t-s.changedAt>=1.65
        local aligned=not r.stalled and math.abs(M.fishPos(r.key,age,r.seed)-r.cursor)<=zone
        local tier=M.species[r.key].tier
        r.progress=r.progress+dt*(aligned and (.29-.023*tier) or (-.095-.012*tier))
        if age>25 or r.progress<=0 then return stop(p,s,t,"O peixe escapou","escape") end
        if r.progress>=1 then
            if not validLine(root,r) then return stop(p,s,t,"A linha soltou","escape") end
            local bag=M.deposit(s.bag,{[r.key]=1})
            if not bag then return stop(p,s,t,"Mochila cheia","escape") end
            s.bag=bag
            if api.chart then api.chart(p,s) end
            if api.progress then api.progress(p,s,"fish") end
            r.phase,r.landed="land",t
            api.pack(p,s)
            publish(p,s)
        elseif t>=s.broadcastAt then
            s.broadcastAt=t+.1
            api.send(p,"tug",r.start,r.cursor,r.progress,r.stalled)
        end
    end
    function S.step(p,s,t,dt,weather)
        s.elapsed=s.elapsed+dt
        if s.elapsed>=.5 then
            tick(p,s,math.min(s.elapsed,3),weather)
            s.elapsed=0
        end
        local r=s.rig
        if r.phase=="idle" then return end
        local root=rootOf(p)
        if r.phase=="fill" then
            if t<s.checkAt and t<r.t+M.fillTime then return end
            s.checkAt=t+.16
            local item=s.bag[s.selected]
            if not item or item.k~="Cup" or not exposed(root) then
                return stop(p,s,t,"Coleta interrompida")
            elseif t-r.t>=M.fillTime then
                item.k="FreshCup"
                api.pack(p,s)
                idle(p,s,t)
                note(p,"Água da chuva  •  +42 água")
            end
            return
        end
        if not r.rod then return end
        if r.phase=="land" then
            if t-r.landed>=2.8 then idle(p,s,t,"finish") end
        elseif not aboard(root) then stop(p,s,t)
        elseif r.phase=="windup" then
            if t-r.t>9 then stop(p,s,t) end
        elseif t>=s.checkAt and not validLine(root,r) then stop(p,s,t,"A linha soltou","escape")
        else
            if t>=s.checkAt then s.checkAt=t+.35 end
            if r.phase=="fishing" and t>=s.biteAt then
                r.phase,r.hit="bite",t
                publish(p,s)
                api.send(p,"bite",t,t)
            elseif r.phase=="bite" and t>r.hit+M.window+.16 then stop(p,s,t,"O peixe escapou","escape")
            elseif r.phase=="fight" then fight(p,s,r,t,root) end
        end
    end
    return S
end
