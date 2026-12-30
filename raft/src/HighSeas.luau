-- Day-scoped ground enemies, shared hull and salvage. No client target or damage values.
return function(api,deck,workshop,rootOf,M,B,rng)
    local rules=api.sea
    local H={}
    local v=Vector3.new
    local hull,baseY,wet=100,deck.Position.Y,0
    local nextWave,nextStep=0,0
    local actors,day={},nil
    local braced=false
    local pending={}
    local function updateHull(value)
        hull=math.clamp(value,0,100)
        deck:SetAttribute("Integrity",hull)
    end
    updateHull(100)
    function H.bite(loss) updateHull(hull-loss) end
    function H.reset()
        wet,day,braced=0,nil,false
        deck:SetAttribute("BreakerAt",nil)
        deck:SetAttribute("Braced",nil)
        table.clear(pending)
        deck.CFrame=deck.CFrame+v(0,baseY-deck.Position.Y,0)
        deck:SetAttribute("Submersion",0)
        updateHull(100)
    end
    function H.patch(p,s,root,t)
        local brace=day and day.def.id=="storm" and not braced and t>=nextWave-6 and t<nextWave
        if (hull>=100 and not brace) or (deck.Position-root.Position).Magnitude>10 then return end
        local bag=B.spend(s.bag,{Wood=1})
        if not bag then return api.send(p,"note","Precisa de 1 madeira") end
        s.bag=bag
        api.pack(p,s)
        if brace then
            braced=true
            deck:SetAttribute("Braced",true)
            api.send(p,"note","Casco preparado para a próxima onda")
        else updateHull(hull+26) end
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
        if braced then loss=math.ceil(loss*.3) end
        braced=false
        nextWave=t+gap
        deck:SetAttribute("Braced",nil)
        deck:SetAttribute("BreakerAt",nextWave)
        if #targets>0 then
            local tile=targets[rng:NextInteger(1,#targets)]
            workshop.damage(tile,loss*2)
        end
        updateHull(hull-loss)
        api.all("breaker",hull)
    end
    local function init(c,t)
        day,actors,nextWave=c,{},t+27
        braced=false
        deck:SetAttribute("Braced",nil)
        deck:SetAttribute("BreakerAt",c.def.id=="storm" and nextWave or nil)
        if c.def.id=="storm" then
            for p in pairs(api.users) do
                api.send(p,"note","Veja a onda • prepare o casco com o martelo")
            end
        end
        api.all("runners",c.day,{})
        if not c.runnerSpawns or c.day<=1 then return end
        for i,point in ipairs(c.runnerSpawns) do
            local params=RaycastParams.new()
            params.FilterType=Enum.RaycastFilterType.Include
            params.FilterDescendantsInstances={c.land}
            local hp=2+math.min(4,math.floor(c.day/10))
            if c.large then hp=hp+5 end
            params.RespectCanCollide=true
            actors[i]={elite=c.large,pos=point,home=point,dir=v(-1,0,0),hp=hp,mode="scuttle",start=t,ready=t+1,params=params}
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
    local function move(a,to,dt,pace,back)
        local d=M.flat(to-a.pos)
        if d.Magnitude<.25 then return end
        local heading=d.Unit
        if not back then a.dir=heading end
        local probe=a.pos+heading*math.min(d.Magnitude,dt*(pace or 6.6))
        local floor=workspace:Raycast(probe+v(0,1.35,0),v(0,-3.2,0),a.params)
        if floor and floor.Position.Y>.16 and floor.Normal.Y>.72 and
            not workspace:Raycast(a.pos+v(0,.91,0),heading*1.7,a.params) then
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
                local delta=root and root.Position-a.pos
                if h and delta.Magnitude<(a.elite and 7.5 or 5.7) and M.flat(delta):Dot(a.dir)>.4
                    and math.abs(delta.X*a.dir.Z-delta.Z*a.dir.X)<(a.elite and 3.3 or 2.25) and clear(root,a.pos+v(0,1,0),p.Character) then
                    h:TakeDamage(M.injury(s,a.elite and 21 or 12))
                end
            end
            if age<.74 then return end
        elseif a.mode=="flinch" and age<.35 then
            if age<.19 then move(a,a.pos+a.push*3,dt,a.force,true) end
            return
        end
        if a.mode~="scuttle" then a.mode,a.start="scuttle",t end
        local best,who,goal=a.elite and 34 or 21
        for p,s in pairs(api.users) do
            local root=not s.down and rootOf(p)
            if root and root.Position.Y>1 then
                local dist=(root.Position-a.pos).Magnitude
                if dist<best and (root.Position-a.home).Magnitude<(a.elite and 39 or 25) then
                    best,who,goal=dist,p,root.Position
                end
            end
        end
        if who and best<(a.elite and 6.5 or 4.9) then
            if t>=a.ready then
                a.mode,a.start,a.ready,a.struck,a.prey="snap",t,t+(a.elite and 1.87 or 2.25),false,who
                local d=M.flat(goal-a.pos)
                if d.Magnitude>.1 then a.dir=d.Unit end
            elseif best>2.7 then
                -- Shuffle sideways between snaps, never track during the snap.
                local tangent=v(a.dir.Z,0,-a.dir.X)*(i%2==0 and 2 or -2)
                move(a,a.pos+tangent,dt,3.2,true)
            end
        else
            move(a,goal or a.home+v(math.cos(t*.55+i)*4,0,math.sin(t*.4+i)*3),dt,a.elite and 9 or 6.6)
        end
    end
    function H.attack(p,s,t,key,aim,shark)
        local root=rootOf(p)
        if not rules.weapons[key] or not root or t<(s.manual or 0) or s.down or pending[p] then return end
        if typeof(aim)~="Vector3" or not (aim.Magnitude>.1 and aim.Magnitude<2) then return end
        local swing=rules.swing(s.chain,key,t,root.Position.Y<-.35)
        s.chain,s.manual=swing,swing.ready
        local marker=api.clips[swing.clip].hit/60
        pending[p]={root=root,rig=s.rig,day=day,actor=s,at=t+marker,shark=shark,dir=aim.Unit}
        api.all("swing",p,swing.clip,t,key,aim.Unit)
    end
    local function resolve(p,job,t)
        local s=api.users[p]
        if not s or s~=job.actor or job.day~=day or s.down or s.rig~=job.rig
            or not s.chain or job.root~=rootOf(p) or t>job.at+.32 then return end
        local swing,root=s.chain,job.root
        local key,dir=swing.key,job.dir
        local spec=rules.weapons[key]
        local slot=s.bag[s.selected]
        if not slot or slot.k~=key or s.rig.phase~="idle" then return end
        local best=math.huge
        local point,hit,kind
        local origin=root.Position
        local function offer(pos,radius,name,apply)
            local score,pt=rules.contact(origin,dir,pos,radius,swing)
            if score and score<best and clear(root,pt,p.Character) then
                best,point,hit,kind=score,pt,apply,name
            end
        end
        for _,a in pairs(actors) do
            if a.hp>0 then
                offer(a.pos+v(0,a.elite and 1.6 or 1,0),a.elite and 2.28 or 1.47,"Crab",function()
                    local loss=rules.damage(spec.damage,a.hp,swing.index)
                    a.hp-=loss
                    -- Heavy shells resist light stagger. The third strike
                    -- still interrupts a snap and opens a retreat window.
                    if not a.elite or swing.index==3 or a.hp==0 then
                        a.mode,a.start=a.hp==0 and "topple" or "flinch",t
                        local push=M.flat(a.pos-origin)
                        a.push=push.Magnitude>.01 and push.Unit or a.dir
                        a.force=swing.index==3 and 10 or 5.6
                        a.ready=t+1.3
                    end
                    if a.hp==0 then
                        if api.accounts then api.accounts.kill(p,false) end
                        local loot=a.elite and {Iron=1,Coral=2,Pearl=1} or {Scrap=2,Leaf=1}
                        local bag=M.deposit(s.bag,loot)
                        if bag then s.bag=bag api.pack(p,s) api.send(p,"gain",loot)
                        elseif a.elite then
                            s.prizes=s.prizes or {}
                            table.insert(s.prizes,loot)
                            s.retryPrize=0
                            api.send(p,"note","Libere espaço para o saque do caranguejo")
                        end
                    end
                    return loss
                end)
            end
        end
        if api.hunt then api.hunt(p,swing,origin,t,offer) end
        job.shark.offer(p,t,swing,origin,offer)
        local damage=hit and hit() or 0
        if not point and swing.ranged then
            local params=RaycastParams.new()
            params.FilterDescendantsInstances={p.Character}
            params.IgnoreWater,params.RespectCanCollide=true,true
            local block=workspace:Raycast(origin,dir*spec.range,params)
            point=block and block.Position or origin+dir*spec.range
        end
        if point then api.all("contact",p,key,point,damage,{kind or "Miss",swing.index,swing.wet}) end
    end
    function H.step(c,t,dt)
        if not c then return end
        if day~=c then init(c,t) end
        for p,job in pairs(pending) do
            if t>=job.at then
                pending[p]=nil
                resolve(p,job,t)
            end
        end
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
                packet[#packet+1]={i,a.pos,a.dir,a.mode,a.start,a.hp,a.elite}
            end
        end
        api.all("runners",c.day,packet)
    end
    return H
end
