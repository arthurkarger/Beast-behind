-- Only server-owned drift records can be claimed. Clients see timestamps
-- and phase changes, not an update stream for every moving part.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local M=require(Rep:WaitForChild("Scavenge"))
local deck=workspace:WaitForChild("Raft"):WaitForChild("Deck")
M.deck=deck
local center=M.flat(deck.Position)
local event=Instance.new("RemoteEvent")
event.Name="OceanPlay"
local function now() return workspace:GetServerTimeNow() end
local function send(p,...) event:FireClient(p,...) end
local function all(op,...)
    if op=="impact" then
        local p,key,left,point=...
        event:FireAllClients(op,p,key,left,point,now())
    else event:FireAllClients(op,...) end
end
local function integer(n,max)
    return type(n)=="number" and n>=1 and n<=max and n%1==0
end
local rng=Random.new()
local resources,claims,rewards,users={},{},{},{}
local nextID,total=0,0
local config=require(game:GetService("ServerScriptService"):WaitForChild("WatersConfig"))
local trading=false
local profile,rate,minimum,limit,group=nil,1,M.floor,M.limit,nil
local function reward(k) return config.reward(rng,k) end
local function random(a,b) return rng:NextNumber(a,b) end
local lastBarrel=-math.huge
local function clearPath(candidate,t,skip)
    -- Only computed at spawn. Slow objects cannot be overtaken at close range.
    for id,f in pairs(resources) do
        if id~=skip and not claims[id] then
            local endZ=math.max(M.drift(f,t).Z,candidate.z)
            local duration=math.max(0,(center.Z+62-endZ)/4.18)
            for dt=0,duration,.75 do
                local d=M.drift(f,t+dt)-M.drift(candidate,t+dt)
                if d:Dot(d)<36 then return false end
            end
        end
    end
    return true
end
local function path(t,z,skip,cluster)
    local balance=0
    for _,f in pairs(resources) do balance=balance+f.sign end
    for _=1,18 do
        local sign=random(0,1)<math.clamp(.5-.075*balance,.18,.82) and 1 or -1
        -- Some items skim the raft, most require aiming further out.
        local x=random(0,1)<.27 and random(12.2,15.9) or random(16,34)
        local spread=.19
        if trading or profile=="island" or profile=="volcano" or profile=="ghost" then sign=-1
        elseif profile=="storm" or profile=="fog" then
            spread=.32
            x=random(12,36)
        end
        if cluster and _<=10 then
            x=math.clamp(cluster.x+random(-11,11),12,34)
            sign=cluster.sign
        end
        local f={t=t,x=x,z=z,origin=center.Z,mid=center.X,sign=sign,
            speed=random(4.18,5.24),slope=random(-spread,spread),seed=random(0,6.283),
            swing=random(1.05,3.55),rate=random(.22,.48)}
        if clearPath(f,t,skip) then return f end
    end
end
local function spawnResource(t,z,cluster,special)
    if total>=limit then return end
    local f=path(t,z,nil,cluster)
    if not f then return end
    local roll=rng:NextInteger(1,100)
    local k=roll<=35 and "Wood" or roll<=59 and "Leaf" or roll<=82 and "Plastic" or "Scrap"
    if special then
        k=special
        lastBarrel=t
    elseif profile=="supply" and roll>82 and t-lastBarrel>=6.5 then
        k=roll>91 and "Crate" or "Barrel"
        lastBarrel=t
    elseif profile=="fog" and roll>90 and t-lastBarrel>=26 then
        k="Crate"
        lastBarrel=t
    elseif roll==94 and t-lastBarrel>=12 then
        k,lastBarrel="Bottle",t
    elseif roll>95 and t-lastBarrel>=M.barrelGap then
        k="Barrel"
        lastBarrel=t
    end
    nextID=nextID+1
    f.id,f.k,f.variant=nextID,k,rng:NextInteger(1,2)
    resources[f.id]=f
    rewards[f.id]=reward(k)
    total=total+1
    all("add",f)
    return f
end
local function remove(id)
    if not resources[id] then return end
    resources[id],claims[id],rewards[id]=nil,nil,nil
    total=total-1
    all("gone",id)
end
local function release(id,t,restore)
    local f=resources[id]
    if not f then return end
    claims[id]=nil
    if restore and M.drift(f,t).Z-center.Z<55 then
        all("add",f)
        return
    end
    -- Keep the same ID, variant and rolled contents when a haul cannot fit.
    local fresh=path(t,center.Z+random(-14,2),id) or path(t,center.Z-62,id)
    if fresh then
        for k,value in pairs(fresh) do f[k]=value end
    else
        f.t,f.z=t,center.Z-66
    end
    all("add",f)
end
local function rootOf(p)
    local ch=p.Character
    local hum=ch and ch:FindFirstChildOfClass("Humanoid")
    if hum and hum.Health>0 and not hum.Sit and hum.RootPart and not hum.RootPart.Anchored then
        return hum.RootPart
    end
end
local function publish(p,s) all("rig",p,s.rig) end
local function pack(p,s) send(p,"bag",s.bag,s.selected) end
local function idle(p,s,t,action)
    s.chain=nil
    local slot=s.bag[s.selected]
    s.rig={phase="idle",t=t,equipped=slot and (slot.k=="Hook" or slot.k=="Rod") or false,
        rod=slot and slot.k=="Rod" or false,tool=slot and M.tools[slot.k] and slot.k or nil,action=action}
    publish(p,s)
end
local function abort(p,s,t)
    for _,id in ipairs(s.rig.cargo or {}) do
        if claims[id]==p then release(id,t,true) end
    end
    idle(p,s,t,s.rig.rod and "cancel" or nil)
end
local function award(p,s,id)
    local f=resources[id]
    if not f or (claims[id] and claims[id]~=p) then return false end
    local loot=rewards[id]
    local new=M.deposit(s.bag,loot)
    if not new then
        send(p,"note","Mochila cheia")
        return false
    end
    s.bag=new
    remove(id)
    pack(p,s)
    all("earned",p,f.k,loot,f.variant)
    return true
end
local B=require(Rep:WaitForChild("BuildRules"))
local server=game:GetService("ServerScriptService")
local accounts=server:FindFirstChild("Accounts") and require(server.Accounts)
local api={accounts=accounts,pack=pack,send=send,all=all,users=users}
function api.perform(p,key,prop) all("perform",p,key,now(),prop) end
function api.setRain(value) Rep:SetAttribute("Shower",value) end
function api.clearSky(origin)
    local exclude={}
    for p in pairs(users) do
        if p.Character then exclude[#exclude+1]=p.Character end
    end
    local params=RaycastParams.new()
    params.RespectCanCollide=true
    params.FilterDescendantsInstances=exclude
    return not workspace:Raycast(origin,Vector3.new(0,180,0),params)
end
function api.avatar(p)
    local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
    return h and h.Health>0 and h.RootPart or nil
end
require(server:WaitForChild("BuildPhysics"))(B,deck,Players,rootOf,api)
local outfitter=require(server:WaitForChild("Outfitter"))(M,B,api)
local workshop=require(server:WaitForChild("Workshop"))(B,M,api)
M.rules,M.layout=B,workshop.layout
local berths=require(server:WaitForChild("Berths"))(B,workshop.layout,api,deck)
local life=require(server:WaitForChild("Survival"))(M,B,api,Random.new(),rootOf,deck,idle,publish)
Players.CharacterAutoLoads=false
local crew=require(server:WaitForChild("Expedition"))(Players,api,M,B,deck,life,abort,idle,now)
local shark=require(server:WaitForChild("ReefShark"))(M,B,workshop,api,deck,rootOf,Random.new(),require(server:WaitForChild("SharkRoute")))
local diving=require(server:WaitForChild("Diving"))(require(Rep:WaitForChild("Bathymetry")),M,api)
local reef=require(server:WaitForChild("ReefServer"))(require(Rep:WaitForChild("Reef")),M,B,api,deck,rootOf,rng,config)
api.sea=require(Rep:WaitForChild("Seamanship"))
api.clips=require(Rep:WaitForChild("DeckClips"))
local sea=require(server:WaitForChild("HighSeas"))(api,deck,workshop,rootOf,M,B,rng)
local A=require(Rep:WaitForChild("Abyss"))
local terror=require(server:WaitForChild("Leviathan"))(A,api,deck,M,B,sea,workshop,rootOf,rng)
local depths=require(server:WaitForChild("Depths"))(A,api,deck,M,B,workshop,rootOf,rng,terror,Rep,config)
-- Join order resolves competing cosmetics for the shared hull.
local artists={}
local function refreshFinish()
    local style
    for _,artist in ipairs(artists) do
        if users[artist] and artist:GetAttribute("PassRaft") and artist:GetAttribute("Admitted") then
            style=artist:GetAttribute("Trim") or 1
            break
        end
    end
    deck.Parent.Hull:SetAttribute("CrewFinish",style)
end
local function attachPlayer(p)
    if users[p] then return end
    local t=now()
    local s={bag=M.bag(),selected=1,credits=18,last=t,deadline=0,manual=0,sync=0}
    users[p]=s
    outfitter.attach(p,s)
    life.reset(s,false)
    idle(p,s,t,"equip")
    crew.attach(p,s)
    if accounts then
        table.insert(artists,p)
        p:GetAttributeChangedSignal("PassRaft"):Connect(refreshFinish)
        p:GetAttributeChangedSignal("Trim"):Connect(refreshFinish)
        refreshFinish()
        accounts.start(p,s,function()
            if users[p]~=s then return end
            for i=#s.bag+1,M.maxSlots do s.bag[i]=false end
            pack(p,s)
        end,function()
            return users[p]==s and s.down and not crew.over and not s.loading
                and (deck:GetAttribute("Integrity") or 100)>0 and (not crew.deadline or now()<crew.deadline)
                and not p:GetAttribute("Returning") and not terror.protected()
        end,function() return crew.recover(p,s,true) end)
    end
    p.CharacterRemoving:Connect(function()
        if users[p] then s.chest=nil abort(p,s,now()) end
    end)
end
Players.PlayerAdded:Connect(attachPlayer)
Players.PlayerRemoving:Connect(function(p)
    local idx=table.find(artists,p)
    if idx then table.remove(artists,idx) refreshFinish() end
    berths.leave(p)
    if users[p] then workshop.leave(p,users[p]) abort(p,users[p],now()) end
    if users[p] then crew.leave(p,users[p]) end
end)
for _,p in ipairs(Players:GetPlayers()) do attachPlayer(p) end

local function reel(p,s,t)
    local point=M.float(s.rig,t)
    s.rig={phase="reel",t=t,sample=t,point=point,cargo={},equipped=true}
    publish(p,s)
end
local voyage,world
local function request(p,op,a,b,c,d,e)
    local s=users[p]
    if not s then return end
    local t=now()
    s.credits=math.min(18,s.credits+(t-s.last)*10)
    s.last=t
    if s.credits<1 or type(op)~="string" then return end
    s.credits=s.credits-1
    if op=="sync" then
        if t<s.sync then return end
        s.sync=t+2
        pack(p,s)
        life.sync(p,s)
        crew.score(p,s)
        workshop.sync(p)
        outfitter.sync(p,s)
        reef.sync(p)
        diving.sync(p)
        terror.sync(p)
        depths.sync(p)
        for _,f in pairs(resources) do send(p,"add",f) end
        for other,u in pairs(users) do send(p,"rig",other,u.rig) end
        return
    end
    if op=="stand" then berths.leave(p) return end
    if crew.over then
        if op=="restart" and voyage then
            shark.clear()
            sea.reset()
            workshop.reset()
            voyage.restart(t)
            crew.restart(t)
        end
        return
    end
    if s.down or terror.protected() or not voyage or not voyage.active(t) then return end
    if op=="skipDay" then voyage.skip(p,a,t) return end
    local root=rootOf(p)
    if not root then return end
    local pos=root.Position
    local r=s.rig
    if op=="windup" then return life.windup(p,s,t)
    elseif op=="castRod" then return life.cast(p,s,t,a)
    elseif op=="fish" then return life.strike(p,s,t,profile)
    elseif op=="tension" then return life.pull(p,s,a,t)
    elseif op=="rainCup" then return life.fill(p,s,t) end
    if op=="cancel" then
        if r.phase~="idle" then abort(p,s,t) end
        return
    end
    if r.phase=="idle" then
        if op=="rest" then return berths.enter(p,root,a) end
        if op=="wear" or op=="trade" then
            local before=s.bag[s.selected]
            if op=="wear" then outfitter.wear(p,s,a,b)
            else outfitter.trade(p,s,world.events.current,root,a,b) end
            local after=s.bag[s.selected]
            if (before and before.k)~=(after and after.k) then idle(p,s,t) end
        elseif op=="revive" then
            crew.help(p,s,a,root,t)
        elseif op=="tool" and t>=s.manual then
            local slot=s.bag[s.selected]
            local key=slot and slot.k
            if not M.tools[key] then return end
            local day=world.events.current
            if key=="Spade" then depths.dig(p,s,day,root,t) return end
            if key=="Axe" or key=="Pick" then
                local node=day and day.nodes and typeof(a)=="Instance" and day.nodes[a]
                if node then node(p) end
                return
            end
            if api.sea.weapons[key] then return sea.attack(p,s,t,key,a,shark) end
            s.manual=t+M.balance.toolDelay
            if key=="Hammer" and a==0 then
                sea.patch(p,s,root,t)
            elseif key=="Hammer" then
                workshop.repair(p,s,api.position(p),a)
            elseif key=="Cup" then
                if pos.Y>6 or pos.Y< -3 then return send(p,"note","Aproxime-se do mar") end
                local water=false
                for j=0,3 do
                    local x,z=B.dir(j)
                    local pt=pos+Vector3.new(x*5,0,z*5)
                    local hit=workspace:Raycast(Vector3.new(pt.X,5,pt.Z),Vector3.new(0,-7,0))
                    if hit and hit.Material==Enum.Material.Water then water=true break end
                end
                if not water then return send(p,"note","Encha o copo na borda") end
                s.bag[s.selected]={k="SaltCup",n=1}
                pack(p,s)
                idle(p,s,t)
                all("impact",p,key)
            elseif key=="Bandage" then
                local h=p.Character:FindFirstChildOfClass("Humanoid")
                if h.Health>=h.MaxHealth then return send(p,"note","Vida cheia") end
                slot.n=slot.n-1
                if slot.n==0 then s.bag[s.selected]=false end
                h.Health=math.min(h.MaxHealth,h.Health+M.balance.bandage)
                pack(p,s)
                idle(p,s,t)
                all("impact",p,key)
            end
        elseif op=="seabed" then diving.take(p,s,t,pos,a,b)
        elseif op=="dig" then reef.harvest(p,s,t,a,b)
        elseif op=="shore" then
            local day=world.events.current
            local take=day and day.targets and typeof(a)=="Instance" and day.targets[a]
            if take and t>=s.manual then take(p) end
        elseif op=="eat" then life.consume(p,s,t,a,b) if b=="FreshCup" then idle(p,s,t) end
        elseif op=="select" and integer(a,M.hotbar) then
            s.selected=a
            idle(p,s,t,"equip")
            pack(p,s)
        elseif op=="move" and integer(a,#s.bag) and integer(b,#s.bag) then
            M.move(s.bag,a,b)
            idle(p,s,t,"equip")
            pack(p,s)
        elseif op=="take" and integer(a,nextID) and t>=s.manual then
            local f=resources[a]
            if not f or claims[a] or (pos-M.drift(f,t)).Magnitude>M.reach then return end
            s.manual=t+0.3
            if award(p,s,a) then api.perform(p,"gather") end
        elseif op=="use" and type(a)=="number" and workshop.layout.byId[a] and workshop.layout.byId[a].k=="Launcher" then
            terror.fire(p,s,workshop.layout.byId[a],root,t)
        elseif op=="place" or op=="salvage" or op=="craft" or op=="transfer" or op=="use" or op=="closeChest" then
            local before=s.bag[s.selected]
            local k=before and before.k
            workshop.request(p,s,api.position(p),t,op,a,b,c,d,e)
            local after=s.bag[s.selected]
            if k~=(after and after.k) then idle(p,s,t) end
        elseif op=="charge" and not r.tool and not r.rod and r.equipped and t>=s.deadline then
            if not M.onDeck(pos,center) then send(p,"note","Lance da jangada") return end
            s.rig={phase="charge",t=t,equipped=true}
            publish(p,s)
        end
    elseif op=="cast" and r.phase=="charge" then
        if not M.onDeck(pos,center) then abort(p,s,t) return end
        if typeof(a)~="Vector3" then return end
        local dir=M.flat(a)
        if not (dir.Magnitude>0.001 and dir.Magnitude<10000) then return end
        local to=M.target(pos,dir.Unit,t-r.t,center)
        local distance=(to-M.flat(pos)).Magnitude
        s.deadline=t+0.51
        s.rig={phase="fly",from=pos+Vector3.new(0,1,0),to=to,t=t,
            duration=0.35+distance/73,height=2.8+distance*0.116,equipped=true}
        publish(p,s)
    elseif op=="reel" then
        if r.phase=="float" then reel(p,s,t)
        elseif r.phase=="fly" then r.queued=true end
    end
end
event.OnServerEvent:Connect(request)

local function stepPlayer(p,s,t,dt)
    life.step(p,s,t,dt,profile)
    local r=s.rig
    if r.rod or r.phase=="fill" or r.phase=="idle" then return end
    local root=rootOf(p)
    if not root or not M.onDeck(root.Position,center) then abort(p,s,t) return end
    local dest=M.flat(root.Position)
    local age=t-r.t
    if r.phase=="charge" and age>9 then
        abort(p,s,t)
    elseif r.phase=="fly" and age>=r.duration then
        local offset=r.to-center
        local drift=2.8
        if math.abs(offset.X)<10 and offset.Z<0 then drift=math.min(drift,-offset.Z-10) end
        s.rig={phase="float",to=r.to,drift=drift,t=t,equipped=true}
        publish(p,s)
        if r.queued then reel(p,s,t) end
    elseif r.phase=="float" then
        if age>12 or (M.float(r,t)-dest).Magnitude>M.range+3 then reel(p,s,t) end
    elseif r.phase=="reel" then
        local prev=r.point
        local delta=dest-prev
        local d=delta.Magnitude
        local amount=math.min(d,math.min(dt,age)*M.reelSpeed*(B.total(s.bag,"Reel")>0 and 1.3 or 1))
        r.point=d>0 and prev+delta*(amount/d) or dest
        -- Sweep the full segment, even after a slow server frame.
        local hits={}
        local carried=#r.cargo
        for id,f in pairs(resources) do
            if not claims[id] then
                local point=M.drift(f,t)
                if M.closeToSegment(point,prev,r.point)<=M.radius then
                    hits[#hits+1]={id=id,dist=(point-prev).Magnitude}
                end
            end
        end
        table.sort(hits,function(x,y) return x.dist<y.dist end)
        for _,hit in ipairs(hits) do
            local id=hit.id
            local first=resources[r.cargo[1]]
            if M.fits(r.cargo,resources[id].k,first and (first.k=="Barrel" or first.k=="Crate")) then
                claims[id]=p
                table.insert(r.cargo,id)
            end
        end
        if d-amount<0.4 then
            for _,id in ipairs(r.cargo) do
                if claims[id]==p and not award(p,s,id) then release(id,t) end
            end
            idle(p,s,t,"finish")
        elseif #r.cargo>carried or t-(s.lastPoint or 0)>0.12 then
            r.sample=t
            s.lastPoint=t
            publish(p,s)
        end
    end
end

local t0=now()
local drift,nextSpawn=false,t0
local function startDrift(c)
    local t=now()
    center=M.flat(deck.Position)
    profile=c and c.def.id
    trading=c and c.shop~=nil
    rate=c and c.density or 1
    minimum=math.floor(M.floor*rate+.5)
    limit=math.ceil(M.limit*rate)
    drift,group,lastBarrel=true,nil,-math.huge
    local count=math.max(2,math.floor(9*rate+.5))
    for i=0,count-1 do
        local special
        if profile=="supply" then
            if i==2 then special="Crate" elseif i==count-4 then special="Barrel" end
        end
        local f=spawnResource(t,center.Z-55+i*104/(count-1)+random(-5,5),group,special)
        group=profile=="supply" and i%3==0 and f or nil
    end
    group=nil
    nextSpawn=t+random(1.2,3.1)/rate
end
local function settle()
    for p,s in pairs(users) do
        s.chest=nil
        for _,id in ipairs(s.rig.cargo or {}) do
            if claims[id]==p then award(p,s,id) end
        end
        if s.rig.phase~="idle" then idle(p,s,now(),"finish") end
    end
end
world={
    deck=deck,rules=B,layout=workshop.layout,balance=M.balance,tier=M.tier,
    terror=terror,depths=depths,
    dawn=outfitter.dawn,
    visit=function(p,c)
        local s=users[p]
        local root=s and rootOf(p)
        if root and c==world.events.current then return outfitter.visit(p,s,c,root) end
    end,
    hint=function(p,at,line)
        local root=rootOf(p)
        if root and (root.Position-at).Magnitude<=8.5 then send(p,"note",line) end
    end,
    notice=function(line) for p in pairs(users) do send(p,"note",line) end end,
    heat=function(streams,crater,t)
        for p,s in pairs(users) do
            local root=not s.down and rootOf(p)
            if root and t>=(s.hazardAt or 0) then
                local pos=root.Position
                local close=(pos-crater).Magnitude<12.5
                if not close and pos.Y>3 and (pos-crater).Magnitude<135 then
                    for _,r in ipairs(streams) do
                        local a,d=r[1],r[2]-r[1]
                        local closest=a+d*math.clamp((pos-a):Dot(d)/d:Dot(d),0,1)
                        local delta=pos-closest
                        if math.abs(delta.Y)<4.1 and delta.X^2+delta.Z^2<(r[3]+.7)^2 then close=true break end
                    end
                end
                if close then
                    s.hazardAt=t+1.4
                    local h=p.Character:FindFirstChildOfClass("Humanoid")
                    if h then h:TakeDamage(M.injury(s,10)) end
                end
            end
        end
    end,
    hazard=function(at,radius,loss,t)
        for p,s in pairs(users) do
            local root=not s.down and rootOf(p)
            if root and t>=(s.hazardAt or 0) and (root.Position-at).Magnitude<=radius then
                s.hazardAt=t+1.4
                local h=p.Character:FindFirstChildOfClass("Humanoid")
                if h then h:TakeDamage(M.injury(s,loss)) end
            end
        end
    end,
    complete=function() terror.finish() depths.finish() crew.complete() shark.clear() end,
    work=function(p,point,tool,hits,loot)
        local s=users[p]
        local root=rootOf(p)
        local slot=s and s.bag[s.selected]
        if not root or not slot or slot.k~=tool or s.down or s.rig.phase~="idle" or now()<s.manual
            or (root.Position-point.Position).Magnitude>M.balance.harvestRange then return false end
        local bag=hits==1 and M.deposit(s.bag,loot)
        if hits==1 and not bag then send(p,"note","Mochila cheia") return false end
        s.manual=now()+M.balance.toolDelay
        if bag then s.bag=bag pack(p,s) send(p,"gain",loot) api.progress(p,s,"dive") end
        all("impact",p,tool,hits-1,point.Position)
        return true
    end,
    collect=function(p,at,k,loot)
        local s=users[p]
        local t=now()
        if not s or not voyage or not voyage.active(t) or t<s.manual or s.rig.phase~="idle" then return false end
        local root=rootOf(p)
        if not root or (root.Position-at).Magnitude>8.5 then return false end
        s.manual=t+.28
        local bag=M.deposit(s.bag,loot)
        if not bag then send(p,"note","Mochila cheia") return false end
        s.bag=bag
        pack(p,s)
        api.progress(p,s,"dive")
        api.perform(p,k=="TideChest" and "chest" or "gather")
        all("earned",p,k,loot,1)
        return true
    end,
    now=now,settle=settle,startDrift=startDrift,stopDrift=function() drift=false end,
    clearDrift=function() for id in pairs(resources) do remove(id) end end,
    inspect=function() return {structures=workshop.layout.count,looseResources=total,
        permanent=deck.Parent:GetDescendants(),temporary=resources} end,
}
voyage=require(server:WaitForChild("DayServer"))(server,Rep,Players,world)
event.Parent=Rep
local last,netTick=t0,t0
Run.Heartbeat:Connect(function()
    local t=now()
    if t-last<1/30-0.001 then return end
    berths.step(crew.over or crew.deadline or not voyage.active(t) or terror.protected())
    if crew.over then terror.finish() depths.finish() shark.clear() last=t return end
    if crew.deadline then last=t return end
    voyage.step(t)
    crew.follow()
    center=M.flat(deck.Position)
    if not drift or not voyage.active(t) then last=t return end
    local day=world.events and world.events.current
    M.currentDay=day and day.day or M.currentDay
    terror.step(t)
    if terror.protected() then last=t return end
    depths.step(day,t)
    life.weather(t,profile)
    workshop.rain(t,api.rain)
    reef.step(day,t)
    diving.tick(t)
    if day and day.def.id=="apex" then shark.clear() else shark.step(day,t) end
    sea.step(day,t,math.min(.25,t-last))
    for p,s in pairs(users) do
        if not s.down then
            s.danger=day and day.intensity
            stepPlayer(p,s,t,t-last)
        end
    end
    local sample=t>=netTick and next(workshop.layout.nets)
    if sample then netTick=t+.1 end
    for id,f in pairs(resources) do
        if not claims[id] then
            local point=M.drift(f,t)-center
            if point.Z>62 or (sample and workshop.capture(f,rewards[id],point)) then remove(id) end
        end
    end
    -- Cluster two short supply fronts without raising the global float budget.
    if profile=="supply" and day and day.started and t-day.started>=60+(day.convoy or 0)*112 and (day.convoy or 0)<2 then
        day.convoy=(day.convoy or 0)+1
        day.cargo=3
        world.notice("Comboio à esquerda • prepare o gancho")
    end
    if total<minimum or (total<limit and t>=nextSpawn) then
        local sibling=group
        local cargo=day and day.cargo or 0
        local f=spawnResource(t,center.Z-random(56,68),sibling,cargo>0 and (cargo==2 and "Barrel" or "Crate") or nil)
        if f and cargo>0 then day.cargo=cargo-1 end
        group=nil
        -- An occasional short gap gives pairs without fixed rows or lanes.
        local gap=random(0,1)<.14 and random(.7,1.48) or random(M.interval-.9,M.interval+1.5)
        if not sibling and f and (profile=="supply" or profile=="fog") and
            (f.k=="Crate" or random(0,1)<(profile=="supply" and .37 or .18)) then
            group=f
            gap=random(.65,1.45)
        elseif sibling then gap=random(3.5,5.9)
        elseif profile=="storm" then gap=gap*random(.55,1.55) end
        nextSpawn=t+gap/rate
    end
    last=t
end)
