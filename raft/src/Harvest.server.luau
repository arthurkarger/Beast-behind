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
local kinds={"Wood","Leaf","Plastic","Scrap"}
local function reward(k)
    if k~="Barrel" then return {[k]=1} end
    local result={}
    for _=1,rng:NextInteger(3,6) do
        local key=kinds[rng:NextInteger(1,#kinds)]
        result[key]=(result[key] or 0)+1
    end
    return result
end
local function spawnResource(t,z,lead,offset)
    if total>=M.limit then return end
    local lane=lead and (lead.x<center.X and -1 or 1) or (nextID%2==0 and -1 or 1)
    local speed=lead and lead.speed or rng:NextNumber(4.32,5.12)
    local x
    for i=1,(lead and 1 or 10) do
        local distance=i==1 and rng:NextNumber(11.25,14) or rng:NextNumber(11.25,29)
        local test=lead and lead.x+offset*lane or center.X+distance*lane
        local ok=true
        for id,f in pairs(resources) do
            if not claims[id] and math.abs(f.x-test)<4.6 then
                local gap=M.drift(f,t).Z-z
                if math.abs(gap)<4 or (gap>0 and gap+(f.speed-speed)*26<4) then ok=false break end
            end
        end
        if ok then x=test break end
    end
    if not x then return end
    nextID=nextID+1
    local roll=rng:NextInteger(1,100)
    local k=roll<=32 and "Wood" or roll<=54 and "Leaf" or roll<=76 and "Plastic" or roll<=91 and "Scrap" or "Barrel"
    if nextID==7 then k="Barrel" end
    if lead and k=="Barrel" then k="Wood" end
    local f={id=nextID,k=k,variant=rng:NextInteger(1,2),t=t,x=x,z=z,speed=speed,seed=rng:NextNumber(0,6.28)}
    resources[f.id]=f
    rewards[f.id]=reward(k)
    total=total+1
    all("add",f)
    return f
end
local function wave(t,z)
    local f=spawnResource(t,z)
    if f and f.k~="Barrel" and math.abs(f.x-center.X)<15 and total<=M.limit-2
        and (f.id==10 or rng:NextNumber(0,1)<0.12) then
        -- Occasional rows: a single well-aimed sweep can reach all three.
        spawnResource(t,z+1.15,f,5.8)
        spawnResource(t,z+2.3,f,11.6)
    end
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
    local sign=f.x<center.X and -1 or 1
    local point
    for lane=0,15 do
        point=center+Vector3.new(sign*(12+5*(lane%4)),0,math.floor(lane/4)*6-9)
        local clear=true
        for other,item in pairs(resources) do
            if other~=id and not claims[other] and (M.drift(item,t)-point).Magnitude<4.25 then clear=false break end
        end
        if clear then break end
    end
    f.t,f.z,f.x=t,point.Z,point.X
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
local function attachPlayer(p)
    if users[p] then return end
    local t=now()
    local s={bag=M.bag(),selected=1,credits=18,last=t,deadline=0,manual=0,sync=0}
    users[p]=s
    idle(p,s,t,"equip")
    p.CharacterRemoving:Connect(function()
        if users[p] then abort(p,s,now()) end
    end)
end
Players.PlayerAdded:Connect(attachPlayer)
Players.PlayerRemoving:Connect(function(p)
    if users[p] then abort(p,users[p],now()) end
    users[p]=nil
end)
for _,p in ipairs(Players:GetPlayers()) do attachPlayer(p) end

local function reel(p,s,t)
    local point=M.float(s.rig,t)
    s.rig={phase="reel",t=t,sample=t,point=point,cargo={},equipped=true}
    publish(p,s)
end
local function request(p,op,a,b)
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
        for _,f in pairs(resources) do send(p,"add",f) end
        for other,u in pairs(users) do send(p,"rig",other,u.rig) end
        return
    end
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
event.Parent=Rep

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
            if M.fits(r.cargo,resources[id].k,first and first.k=="Barrel") then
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
for index=0,14 do wave(t0,center.Z+52-index*7.55) end
local nextSpawn=t0+M.interval
local last=t0
Run.Heartbeat:Connect(function()
    local t=now()
    if t-last<1/30-0.001 then return end
    for p,s in pairs(users) do stepPlayer(p,s,t,t-last) end
    for id,f in pairs(resources) do
        if not claims[id] and M.drift(f,t).Z-center.Z>62 then remove(id) end
    end
    if t>=nextSpawn then
        wave(t,center.Z-61)
        nextSpawn=t+M.interval
    end
    last=t
end)
