-- Day-scoped ground enemies, shared hull and salvage. No client target or damage values.
return function(api,deck,workshop,rootOf,M,B,rng)
    local rules=api.sea
    local H={}
    local v=Vector3.new
    local hull,baseY,wet=100,deck.Position.Y,0
    local nextWave,nextStep=0,0
    local actors,day={},nil
    local function updateHull(value)
        hull=math.clamp(value,0,100)
        deck:SetAttribute("Integrity",hull)
    end
    updateHull(100)
    function H.bite(loss) updateHull(hull-loss) end
    function H.reset()
        wet,day=0,nil
        deck.CFrame=deck.CFrame+v(0,baseY-deck.Position.Y,0)
        deck:SetAttribute("Submersion",0)
        updateHull(100)
    end
    function H.patch(p,s,root,t)
        if hull>=100 or (deck.Position-root.Position).Magnitude>10 then return end
        local bag=B.spend(s.bag,{Wood=1})
        if not bag then return api.send(p,"note","Precisa de 1 madeira") end
        s.bag=bag
        api.pack(p,s)
        updateHull(hull+26)
        api.all("impact",p,"Hammer",hull,deck.Position)
    end
    local function wave(t)
        local targets,armor={},0
        for _,q in pairs(workshop.layout.byId) do
            if q.hp and q.h==0 then
                targets[#targets+1]=q
                if q.k=="Armored" then armor=armor+1 end
            end
        end
        local gap,loss=rules.storm(day.day,armor)
        nextWave=t+gap
        if #targets>0 then
            local tile=targets[rng:NextInteger(1,#targets)]
            workshop.damage(tile,loss*2)
        end
        updateHull(hull-loss)
        api.all("breaker",hull)
    end
    local function init(c,t)
        day,actors,nextWave=c,{},t+27
        if c.def.id=="storm" then
            for p in pairs(api.users) do
                api.send(p,"note","Tempestade • use o martelo no centro da jangada")
            end
        end
        api.all("runners",c.day,{})
        if not c.runnerSpawns or c.day<=1 then return end
        for i,point in ipairs(c.runnerSpawns) do
            local params=RaycastParams.new()
            params.FilterType=Enum.RaycastFilterType.Include
            params.FilterDescendantsInstances={c.land}
            local hp=2+math.min(4,math.floor(c.day/10))
            actors[i]={pos=point,home=point,dir=v(-1,0,0),hp=hp,mode="scuttle",start=t,ready=t+1,params=params}
        end
    end
    local function clear(root,point,character)
        local params=RaycastParams.new()
        params.FilterDescendantsInstances={character}
        params.IgnoreWater=true
        params.RespectCanCollide=true
        local start=root.Position+v(0,.6,0)
        return not workspace:Raycast(start,point-start,params)
    end
    api.visible=function(p,r,at) return clear(r,at,p.Character) end
    local function move(a,to,dt)
        local d=M.flat(to-a.pos)
        if d.Magnitude<.25 then return end
        a.dir=d.Unit
        local probe=a.pos+a.dir*math.min(d.Magnitude,dt*6.6)
        local floor=workspace:Raycast(probe+v(0,1.35,0),v(0,-3.2,0),a.params)
        if floor and floor.Position.Y>.16 and floor.Normal.Y>.72 and
            not workspace:Raycast(a.pos+v(0,.91,0),a.dir*1.7,a.params) then
            a.pos=floor.Position
        end
    end
    local function step(a,i,t,dt)
        if a.hp<=0 then return end
        local age=t-a.start
        if a.mode=="snap" then
            if not a.struck and age>=.4 then
                a.struck=true
                local p=a.prey
                local s=api.users[p]
                local root=s and not s.down and rootOf(p)
                local h=root and p.Character:FindFirstChildOfClass("Humanoid")
                if h and (root.Position-a.pos).Magnitude<5.7 and clear(root,a.pos+v(0,1,0),p.Character) then
                    h:TakeDamage(M.hit(B.total(s.bag,"Vest")>0 and 7 or 12))
                end
            end
            if age<.74 then return end
        elseif a.mode=="flinch" and age<.35 then return end
        if a.mode~="scuttle" then a.mode,a.start="scuttle",t end
        local best,who,goal=21
        for p,s in pairs(api.users) do
            local root=not s.down and rootOf(p)
            if root and root.Position.Y>1 then
                local dist=(root.Position-a.pos).Magnitude
                if dist<best and (root.Position-a.home).Magnitude<25 then
                    best,who,goal=dist,p,root.Position
                end
            end
        end
        if who and best<4.9 then
            if t>=a.ready then
                a.mode,a.start,a.ready,a.struck,a.prey="snap",t,t+2.25,false,who
                local d=M.flat(goal-a.pos)
                if d.Magnitude>.1 then a.dir=d.Unit end
            end
        else
            move(a,goal or a.home+v(math.cos(t*.55+i)*4,0,math.sin(t*.4+i)*3),dt)
        end
    end
    function H.attack(p,s,t,key,aim,shark)
        local spec=rules.weapons[key]
        local root=rootOf(p)
        if not spec or not root then return end
        s.manual=t+spec.cooldown
        local dir=root.CFrame.LookVector
        if typeof(aim)=="Vector3" and aim.Magnitude>.1 and aim.Magnitude<2 then dir=aim.Unit end
        if api.hunt and api.hunt(p,key,root,dir,t) then return end
        local best,target=spec.range
        for _,a in ipairs(actors) do
            local at=a.pos+v(0,1,0)
            local d=at-root.Position
            if a.hp>0 and d.Magnitude<best and (d.Magnitude<5 or d.Unit:Dot(dir)>(spec.range>20 and .86 or .28))
                and clear(root,at,p.Character) then best,target=d.Magnitude,a end
        end
        if not target then
            if not shark.repel(p,t,key,spec,dir) then
                api.all("impact",p,key,nil,spec.range>20 and root.Position+dir*spec.range or nil)
            end
            return
        end
        target.hp=math.max(0,target.hp-spec.damage)
        target.mode,target.start=target.hp==0 and "topple" or "flinch",t+(spec.range>20 and .23 or .16)
        target.ready=t+1.3
        api.all("impact",p,key,nil,target.pos+v(0,1,0))
        if target.hp==0 then
            if api.accounts then api.accounts.kill(p,false) end
            local loot={Scrap=2,Leaf=1}
            local bag=M.deposit(s.bag,loot)
            if bag then s.bag=bag api.pack(p,s) api.send(p,"gain",loot) end
        end
    end
    function H.step(c,t,dt)
        if not c then return end
        if day~=c then init(c,t) end
        if c.def.id=="storm" and t>=nextWave and hull>0 then wave(t) end
        local depth=rules.sink(hull)
        if math.abs(wet-depth)>.001 then
            wet=wet+math.clamp(depth-wet,-dt*.48,dt*.48)
            deck.CFrame=deck.CFrame+v(0,baseY-wet-deck.Position.Y,0)
            deck:SetAttribute("Submersion",wet)
        end
        if hull<=0 and wet>1.78 then
            for p,s in pairs(api.users) do
                local h=not s.down and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
                if h then h.Health=0 end
            end
            return
        end
        if t<nextStep or not next(actors) then return end
        local stepDt=math.clamp(t-nextStep+.1,0,.2)
        nextStep=t+.1
        local packet={}
        for i,a in pairs(actors) do
            if a.hp<=0 and t-a.start>1 then actors[i]=nil
            else
                step(a,i,t,stepDt)
                packet[#packet+1]={i,a.pos,a.dir,a.mode,a.start,a.hp}
            end
        end
        api.all("runners",c.day,packet)
    end
    return H
end
