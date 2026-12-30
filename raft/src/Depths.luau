-- Server owns the chart, its charges, ship locks and underwater encounters.
return function(A,api,deck,M,B,workshop,rootOf,rng,terror,rep,config)
    local D={}
    local v=Vector3.new
    local day,actors,stamp=nil,{},0
    local function kit() return require(rep:WaitForChild("Kit")) end
    local function note(p,line) api.send(p,"note",line) end
    function api.chart(p,s)
        if rng:NextInteger(1,10)>1 then return end
        local bag=M.deposit(s.bag,{Chart=1})
        if bag then s.bag=bag api.send(p,"gain",{Chart=1}) end
    end
    local function reward(p,s,loot,prepared)
        local bag=prepared or M.deposit(s.bag,loot)
        if not bag then note(p,"Abra espaço na mochila") return false end
        s.bag=bag
        api.pack(p,s)
        api.send(p,"gain",loot)
        return true
    end
    -- Roll once per surviving crew member on the boss death edge. Set and
    -- materials are separate batches so either can fit in a crowded pack.
    local function deliver(p,s)
        local queue=s.prizes
        if not queue then return end
        for i=#queue,1,-1 do
            local batch=queue[i]
            local bag=M.deposit(s.bag,batch)
            if bag then
                table.remove(queue,i)
                reward(p,s,batch,bag)
                if batch.ApexMail then note(p,"Megalodon • Conjunto lendário na mochila!") end
            end
        end
        if #queue==0 then s.prizes=nil end
    end
    function api.spoils(beast)
        for p,s in pairs(api.users) do
            if beast then
                if not s.down then
                    s.prizes=s.prizes or {}
                    for _,loot in ipairs({{Pearl=8},{Lens=3},{Ammo=8},{Iron=5}}) do
                        table.insert(s.prizes,loot)
                    end
                    deliver(p,s)
                    if s.prizes then s.retryPrize=0 end
                    note(p,s.prizes and "Sea Beast • Libere espaço para o saque" or "Sea Beast • Tesouro das profundezas!")
                end
                continue
            end
            if api.accounts and not s.down then api.accounts.kill(p,true) end
            s.prizes=s.prizes or {}
            table.insert(s.prizes,{Tooth=3,Hide=2,Meat=3})
            local rare=not s.down and rng:NextInteger(1,100)<=config.apexSetChance
            if rare then table.insert(s.prizes,{ApexHelm=1,ApexMail=1,ApexLegs=1}) end
            deliver(p,s)
            if s.prizes then
                s.retryPrize=0
                note(p,s.prizes[#s.prizes].ApexMail and "Drop lendário! Libere 3 espaços na mochila" or "Libere espaço para o saque do Megalodon")
            end
        end
    end
    function D.island(c,name,origin,site,map,coast,shape)
        local x,z=site[1],site[2]
        local h=assert(coast.ground(shape,map.shelf,x,z))
        local rank=A.rank(rng:NextInteger(map.large and 46 or 1,100))
        local mark=origin*v(x,h,z)
        local rows=map.profile or {}
        if not map.profile then
            for y=-80,80,4 do
                local lo,hi
                for j=-12,124,4 do
                    local surface=coast.height(shape,j,y)
                    if surface and surface>0 then lo=lo or j hi=j end
                end
                if lo then table.insert(rows,{y,lo,hi}) end
            end
        end
        c.chart={name=name,width=map.width,half=map.half,x=x,z=z,mark=mark,rows=rows,rank=rank,hits=0,
            site={map.landmark[2],map.landmark[3]},cave={map.grotto[2],map.grotto[3]}}
        c.buried=config.treasure(rng,rank)
        if rank>=3 then table.insert(c.runnerSpawns,mark) end
    end
    function D.dig(p,s,c,root,t)
        local m=c and c.chart
        s.manual=t+.88
        if not m then return note(p,"Procure um tesouro em outra ilha") end
        if B.total(s.bag,"Chart")<1 then return note(p,"Encontre um mapa em garrafas, baús ou na pesca") end
        local d=(root.Position-m.mark).Magnitude
        if d>6.7 then return note(p,d<14 and "A areia está mais solta por perto" or "Confira o X no mapa") end
        if m.hits==2 then
            local loot=c.buried
            local bag=M.deposit(B.spend(s.bag,{Chart=1}),loot)
            if not bag then return note(p,"Abra espaço na mochila") end
            -- Commit before any delayed FX. A simultaneous request sees no chart.
            c.chart,c.buried=nil,nil
            s.bag=bag
            api.pack(p,s)
            api.send(p,"gain",loot)
            api.all("treasure",m.mark,m.rank)
            api.all("chart",false)
        else
            m.hits=m.hits+1
            api.all("chart",m)
        end
        api.all("impact",p,"Spade",2-m.hits,m.mark)
    end
    function D.wreck(c,env,south)
        local cf=CFrame.new
        local base=cf(deck.Position.X+19,-15.86,deck.Position.Z+south.Z+13)*CFrame.Angles(0,rng:NextNumber(-.45,.45),0)
        c.wreck=base.Position
        deck:SetAttribute("WreckSite",c.wreck)
        c.own(function() deck:SetAttribute("WreckSite",nil) end)
        local ship=kit().prop(rng:NextInteger(1,2)==1 and "Brig" or "Cutter",nil)
        ship:PivotTo(base)
        for _,p in ipairs(ship:GetChildren()) do
            if p.Name=="Board" or p.Name=="Plank" or p.Name=="Mast" then p.CanCollide,p.CanQuery=true,true end
        end
        ship.Parent=c.folder
        local rank=config.chest(rng,"wreck")
        local chest=kit().coffer(rank)
        chest:PivotTo(base*cf(0,.59,-10))
        chest.Parent=c.folder
        local lid=chest:FindFirstChild("Coffer")
        local names={"Sol","Mar","Lua"}
        local order=({{1,2,3},{1,3,2},{2,1,3},{2,3,1},{3,1,2},{3,2,1}})[1+c.seed%6]
        local gems,count={},0
        local function tag(part,label)
            part:SetAttribute("Item","TideChest")
            part:SetAttribute("Label",label)
            part:AddTag("ShorePickup")
        end
        local function hint() return names[order[1]].." → "..names[order[2]].." → "..names[order[3]].."  •  "..count.."/3" end
        tag(lid,hint())
        local loot=config.treasure(rng,rank)
        c.targets[lid]=function(p)
            local root=rootOf(p)
            if not root or (root.Position-lid.Position).Magnitude>8.5 then return end
            if count<3 then return note(p,hint()) end
            if env.collect(p,lid.Position,"TideChest",loot) then c.targets[lid]=nil kit().openChest(chest) end
        end
        for i,offset in ipairs({v(4,3,9),v(-3,8,-9),v(-4,3,2)}) do
            local gem=Instance.new("Part")
            gem.Name="Pearl"
            gem.Size=v(1.4,1.4,1.4)
            gem.Shape=Enum.PartType.Ball
            gem.Color=Color3.fromHex(({"FFBC31","1DD6DE","C89DFF"})[i])
            gem.Material=Enum.Material.Neon
            gem.Anchored,gem.CanCollide=true,false
            gem.Position=base*offset
            gem.Parent=ship
            gems[i]=gem
            -- Each seal has a different number of vanes, readable without color.
            for j=1,i+2 do
                local ray=Instance.new("Part")
                local a=2*math.pi*j/(i+2)
                ray.Size=v(.21,.63,.25)
                ray.Anchored,ray.CanCollide,ray.CanTouch,ray.CanQuery=true,false,false,false
                ray.Material,ray.Color=Enum.Material.Neon,gem.Color
                ray.CFrame=cf(gem.Position)*CFrame.Angles(0,0,a)*cf(0,1.06,0)
                ray.Parent=ship
            end
            tag(gem,names[i])
            c.targets[gem]=function(p)
                local root=rootOf(p)
                if not root or (root.Position-gem.Position).Magnitude>8.5 or count>=3 then return end
                api.users[p].manual=env.now()+.42
                count=i==order[count+1] and count+1 or (i==order[1] and 1 or 0)
                for k,part in ipairs(gems) do
                    part.Transparency=table.find(order,k)<=count and .65 or 0
                    if count==3 then part:RemoveTag("ShorePickup") c.targets[part]=nil end
                end
                local line=count==3 and "Baú destrancado na popa" or hint()
                lid:SetAttribute("Label",line)
                note(p,line)
                api.perform(p,"gather")
            end
        end
    end
    local function add(kind,at,hp,t)
        table.insert(actors,{kind=kind,pos=at,home=at,dir=v(1,0,0),hp=hp,ready=t+2,mode="swim",since=t})
    end
    local function start(c,t)
        day,actors,stamp=c,{},t
        api.all("chart",c.chart or false)
        if c.def.id=="apex" or c.day<3 then return end
        local centers=require(rep:WaitForChild("Reef")).anchors(B,workshop.layout)
        local at=A.origin(deck)
        if c.wreck or c.day%3==0 then add("Moray",c.wreck and c.wreck+v(4,3,0) or at+centers[1]+v(-6,1,0),64,t) end
        if c.wreck or c.day%3==1 then add("Volt",at+centers[3]+v(6,1,0),49,t) end
        if c.day>=6 and (c.wreck or c.day%3==2) then add("Hammerhead",at+v(-31,-4,-18),105,t) end
    end
    function D.finish()
        if not day then return end
        day,actors=nil,{}
        api.all("shoal",{})
        api.all("chart",false)
    end
    function D.sync(p)
        api.send(p,"chart",day and day.chart or false)
        api.send(p,"shoal",actors)
    end
    api.hunt=function(p,swing,origin,t,offer)
        terror.offer(swing,t,offer)
        for _,a in ipairs(actors) do
            if a.hp<=0 then continue end
            local function damage()
                local loss=api.sea.damage(A.power[swing.key],a.hp,swing.index)
                a.hp-=loss
                a.mode,a.since,a.ready=a.hp==0 and "sink" or "recoil",t,t+1.7
                local delta=a.pos-origin
                if a.hp>0 and delta.Magnitude>.01 then
                    local to=a.pos+delta.Unit*(swing.index==3 and 2.3 or 1.25)
                    if to.Y<-.4 and api.visible(p,{Position=a.pos},to) then a.pos=to end
                end
                api.all("shoal",actors)
                if a.hp==0 then
                    if api.accounts then api.accounts.kill(p,false) end
                    reward(p,api.users[p],{Scrap=2,IronOre=1})
                end
                return loss
            end
            local length=a.kind=="Hammerhead" and 2.45 or 1.24
            local radius=a.kind=="Hammerhead" and 1.88 or 1.27
            for j=-1,1 do offer(a.pos+a.dir*(length*j),radius,a.kind,damage) end
        end
    end
    local function swim(a,t,dt)
        local volt,ambush=a.kind=="Volt",a.kind=="Moray"
        local age=t-a.since
        if a.mode=="sink" then a.pos=a.pos-v(0,dt*1.65,0) return age<2 end
        if a.mode=="recoil" and age<.4 then return true end
        if a.mode=="snap" then
            if age>=.66 and not a.struck then
                a.struck=true
                if volt then api.all("pulse",a.pos) end
                for p,s in pairs(api.users) do
                    local r=not s.down and rootOf(p)
                    if r and r.Position.Y<.75 and (r.Position-a.pos).Magnitude<(volt and 10 or ambush and 5 or 7) and (volt or (r.Position-a.pos):Dot(a.dir)>.15)
                        and api.visible(p,r,a.pos) then
                        local hum=p.Character:FindFirstChildOfClass("Humanoid")
                        if hum then hum:TakeDamage(M.injury(s,volt and 14 or ambush and 19 or 24)) end
                    end
                end
            end
            if age<1.2 then return true end
        end
        if a.mode~="swim" then a.mode,a.since="swim",t end
        local target,best=nil,ambush and 12 or volt and 17 or 30
        for p,s in pairs(api.users) do
            local r=not s.down and rootOf(p)
            if r and r.Position.Y<.7 then
                local d=(r.Position-a.pos).Magnitude
                if d<best and (r.Position-a.home).Magnitude<(ambush and 14 or 46) then target,best=r.Position,d end
            end
        end
        local goal=a.home+A.rad(t*.48)*(ambush and .8 or volt and 5 or 15)
        local speed=ambush and 6 or volt and 4 or 9
        if target and t>a.ready then
            goal=target
            speed=ambush and 19 or volt and 5 or 14
            if best<(volt and 8 or ambush and 3.7 or 5.3) then
                if best>.01 and not volt then a.dir=(target-a.pos).Unit end
                a.mode,a.since,a.ready,a.struck="snap",t,t+(volt and 7 or 4),false
            end
        end
        local delta=goal-a.pos
        if delta.Magnitude>.2 then
            a.dir=delta.Unit
            a.pos=a.pos+a.dir*math.min(delta.Magnitude,speed*dt)
        end
        return true
    end
    function D.step(c,t)
        if not c then return end
        if day~=c then start(c,t) end
        if t-stamp<.13 then return end
        local dt=math.min(.3,t-stamp)
        stamp=t
        for p,s in pairs(api.users) do
            if s.prizes and t>s.retryPrize then
                s.retryPrize=t+2
                deliver(p,s)
            end
        end
        if #actors==0 then return end
        for i=#actors,1,-1 do if not swim(actors[i],t,dt) then table.remove(actors,i) end end
        api.all("shoal",actors)
    end
    return D
end
