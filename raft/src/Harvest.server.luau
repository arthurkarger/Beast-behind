-- Only server-owned drift records can be claimed. Clients see timestamps
-- and phase changes, not an update stream for every moving part.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local M=require(Rep:WaitForChild("Scavenge"))
local deck=workspace:WaitForChild("Raft"):WaitForChild("Deck")
local center=M.flat(deck.Position)
local event=Instance.new("RemoteEvent")
event.Name="OceanPlay"
local function now() return workspace:GetServerTimeNow() end
local function send(p,...) event:FireClient(p,...) end
local function all(...) event:FireAllClients(...) end
local function integer(n,max)
    return type(n)=="number" and n>=1 and n<=max and n%1==0
end
local rng=Random.new()
local resources,claims,rewards,users={},{},{},{}
local nextID,total=0,0
local config=require(game:GetService("ServerScriptService"):WaitForChild("WatersConfig"))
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
        if profile=="island" then sign=-1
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
    local slot=s.bag[s.selected]
    s.rig={phase="idle",t=t,equipped=slot and slot.k=="Hook" or false,action=action}
    publish(p,s)
end
local function abort(p,s,t)
    for _,id in ipairs(s.rig.cargo or {}) do
        if claims[id]==p then release(id,t,true) end
    end
    idle(p,s,t)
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
local api={pack=pack,send=send,all=all,users=users}
require(server:WaitForChild("BuildPhysics"))(B,deck,Players,rootOf,api)
local workshop=require(server:WaitForChild("Workshop"))(B,M,api)
M.rules,M.layout=B,workshop.layout
local function attachPlayer(p)
    if users[p] then return end
    local t=now()
    local s={bag=M.bag(),selected=1,credits=18,last=t,deadline=0,manual=0,sync=0}
    users[p]=s
    idle(p,s,t,"equip")
    p.CharacterRemoving:Connect(function()
        if users[p] then s.chest=nil abort(p,s,now()) end
    end)
end
Players.PlayerAdded:Connect(attachPlayer)
Players.PlayerRemoving:Connect(function(p)
    if users[p] then workshop.leave(p,users[p]) abort(p,users[p],now()) end
    users[p]=nil
end)
for _,p in ipairs(Players:GetPlayers()) do attachPlayer(p) end

local function reel(p,s,t)
    local point=M.float(s.rig,t)
    s.rig={phase="reel",t=t,sample=t,point=point,cargo={},equipped=true}
    publish(p,s)
end
local voyage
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
        workshop.sync(p)
        for _,f in pairs(resources) do send(p,"add",f) end
        for other,u in pairs(users) do send(p,"rig",other,u.rig) end
        return
    end
    if not voyage or not voyage.active(t) then return end
    local root=rootOf(p)
    if not root then return end
    local pos=root.Position
    local r=s.rig
    if op=="cancel" then
        if r.phase~="idle" then abort(p,s,t) end
        return
    end
    if r.phase=="idle" then
        if op=="select" and integer(a,M.hotbar) then
            s.selected=a
            idle(p,s,t,"equip")
            pack(p,s)
        elseif op=="move" and integer(a,M.slots) and integer(b,M.slots) then
            M.move(s.bag,a,b)
            idle(p,s,t,"equip")
            pack(p,s)
        elseif op=="take" and integer(a,nextID) and t>=s.manual then
            local f=resources[a]
            if not f or claims[a] or (pos-M.drift(f,t)).Magnitude>M.reach then return end
            s.manual=t+0.3
            award(p,s,a)
        elseif op=="place" or op=="salvage" or op=="craft" or op=="transfer" or op=="use" or op=="closeChest" then
            workshop.request(p,s,api.position(p),t,op,a,b,c,d,e)
        elseif op=="charge" and r.equipped and t>=s.deadline then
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
    local r=s.rig
    if r.phase=="idle" then return end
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
        local amount=math.min(d,math.min(dt,age)*M.reelSpeed)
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
    profile=c and c.def.id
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
voyage=require(server:WaitForChild("DayServer"))(server,Rep,Players,{
    deck=deck,rules=B,layout=workshop.layout,
    clearLanding=function(land,origin,height)
        -- A swimmer can reach the projected beach before the ship stops.
        -- Only lift roots overlapping the new shore, leaving the deck alone.
        local ray=RaycastParams.new()
        ray.FilterType=Enum.RaycastFilterType.Include
        ray.FilterDescendantsInstances={land}
        ray.RespectCanCollide=true
        for p in pairs(users) do
            local root=rootOf(p)
            if root then
                local pos=root.Position
                local x,z=pos.X-origin.X,pos.Z-origin.Z
                if x>=-2 and x<=79 and math.abs(z)<=53 then
                    local at=height(x,z)
                    local hit=workspace:Raycast(Vector3.new(pos.X,48,pos.Z),Vector3.new(0,-54,0),ray)
                    local y=hit and hit.Position.Y or at
                    if y and pos.Y<y+2.8 then
                        root.CFrame=root.CFrame+Vector3.new(0,y+3.4-pos.Y,0)
                        root.AssemblyLinearVelocity=Vector3.zero
                    end
                end
            end
        end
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
        all("earned",p,k,loot,1)
        return true
    end,
    now=now,settle=settle,startDrift=startDrift,stopDrift=function() drift=false end,
    clearDrift=function() for id in pairs(resources) do remove(id) end end,
    inspect=function() return {structures=workshop.layout.count,looseResources=total,
        permanent=deck.Parent:GetDescendants(),temporary=resources} end,
})
event.Parent=Rep
local last,netTick=t0,t0
Run.Heartbeat:Connect(function()
    local t=now()
    if t-last<1/30-0.001 then return end
    voyage.step(t)
    if not drift or not voyage.active(t) then last=t return end
    for p,s in pairs(users) do stepPlayer(p,s,t,t-last) end
    local sample=t>=netTick and next(workshop.layout.nets)
    if sample then netTick=t+.1 end
    for id,f in pairs(resources) do
        if not claims[id] then
            local point=M.drift(f,t)-center
            if point.Z>62 or (sample and workshop.capture(f,rewards[id],point)) then remove(id) end
        end
    end
    if total<minimum or (total<limit and t>=nextSpawn) then
        local sibling=group
        local f=spawnResource(t,center.Z-random(56,68),sibling)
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
