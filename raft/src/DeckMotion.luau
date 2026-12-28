-- Decode once per client. Absolute clip times are from the server, including for spectators.
local frames=require(script.Parent:WaitForChild("DeckClips"))
local D={}
local bank={}
local names={"RootJoint","Neck","Right Shoulder","Left Shoulder","Right Hip","Left Hip"}
local state=Enum.HumanoidStateType
local cf=CFrame.new
local actors={}
local function decode(key)
    if bank[key] then return bank[key] end
    local rows=frames[key]
    local clip={duration=rows[#rows][1]/60}
    for i,row in ipairs(rows) do
        local a={time=row[1]/60}
        for j=1,7 do
            local k=j*4+1
            local s=j==1 and .0001 or 0
            a[j]=cf(s*row[2],s*row[3],s*row[4],row[k]*.0001,row[k+1]*.0001,row[k+2]*.0001,row[k+3]*.0001)
        end
        clip[i]=a
    end
    bank[key]=clip
    return clip
end
function D.hit(key) return frames[key].hit/60 end
local function pair(key,age,loop)
    local c=decode(key)
    age=loop and age%c.duration or math.clamp(age,0,c.duration)
    local lo,hi=1,#c
    while hi-lo>1 do
        local m=math.floor((lo+hi)*.5)
        if c[m].time<age then lo=m else hi=m end
    end
    return c[lo],c[hi],(age-c[lo].time)/(c[hi].time-c[lo].time)
end
function D.sample(out,key,age,loop)
    local a,b,u=pair(key,age,loop)
    for j=1,7 do out[j]=a[j]:Lerp(b[j],u) end
end
local function actor(p)
    local a=actors[p]
    if not a or a.ch~=p.Character then
        a={ch=p.Character,gait=0,base={},overlay={},pose={}}
        actors[p]=a
    end
    return a
end
function D.forget(p) actors[p]=nil end
function D.action(p,key,t)
    if not p or not frames[key] then return end
    local a=actor(p)
    if a.action=="death" then return end
    if a.action and a.start>t and key~="death" then return end
    a.action,a.start=key,t
end
function D.tool(p)
    local a=actors[p]
    if a then return a.pose[7],a.action end
end
local function base(a,hum,root,t,dt,deck)
    local current=hum:GetState()
    local velocity=root.AssemblyLinearVelocity
    if current==state.Swimming then
        a.air,a.fall,a.land=nil,nil,nil
        return "swim",t,true
    end
    if current==state.Jumping or current==state.Freefall then
        a.air=a.air or t
        if velocity.Y>1 then return "jump",t-a.air end
        a.fall=a.fall or t
        return "fall",t-a.fall
    elseif a.air then
        if t-a.air>.16 and not root.Anchored then a.land=t end
        a.air,a.fall=nil,nil
    end
    if a.land and t-a.land<.32 then return "land",t-a.land end
    if root.Anchored then return "idle",t,true end
    local relative=root.Position-deck.Position
    if math.abs(relative.X)<(deck:GetAttribute("ReachFromCenter") or 0)+11 then
        velocity=velocity-deck.AssemblyLinearVelocity
    end
    local speed=math.sqrt(velocity.X^2+velocity.Z^2)
    if speed<.75 then return "idle",t,true end
    local fast=speed>11
    a.gait=a.gait+dt*math.clamp(speed/(fast and 16 or 8),.58,1.45)
    return fast and "run" or "walk",a.gait,true
end
function D.pose(p,r,torso,hum,applied,t,dt,deck,angler)
    local root=hum.RootPart or (p.Character and p.Character:FindFirstChild("HumanoidRootPart"))
    if not root or hum.Sit then return end
    local a=actor(p)
    if hum.Health<=0 and a.action~="death" then D.action(p,"death",t) end
    local key,age,loop=base(a,hum,root,t,dt,deck)
    D.sample(a.base,key,age,loop)
    local action=a.action
    local u=action and t-a.start or 0
    if action and action~="death" and u>decode(action).duration then a.action,action=nil,nil end
    local rod=(r.rod or r.phase=="fill") and key~="swim" and not action
    local overlay,elapsed,cycle=action,u,false
    if not overlay and not rod then
        elapsed=t-r.t
        if r.phase=="charge" then overlay="charge"
        elseif r.phase=="fly" then overlay="throw"
        elseif r.phase=="reel" then overlay,cycle="pull",true
        elseif r.phase=="float" then overlay,elapsed="throw",1
        elseif (r.tool or r.equipped) and key~="swim" then overlay,cycle="hold",true end
    end
    if overlay then D.sample(a.overlay,overlay,elapsed,cycle) end
    local moving=key=="walk" or key=="run" or key=="swim"
    local blend=1-math.exp(-dt*(action and 42 or 21))
    for j=1,7 do
        local value=a.base[j]
        if overlay then
            local weight=1
            if overlay=="hold" and (key=="fall" or key=="jump" or key=="land") then
                weight=j==7 and 1 or 0
            elseif overlay=="hold" then
                weight=(j==3 or j==7) and 1 or j==4 and .14 or 0
            elseif overlay~="death" and moving then
                if j==5 or j==6 then weight=0 elseif j==1 then weight=.52 end
            end
            value=value:Lerp(a.overlay[j],weight)
        end
        a.pose[j]=a.pose[j] and a.pose[j]:Lerp(value,blend) or value
        if j<=6 then
            local motor=(j==1 and root or torso):FindFirstChild(names[j])
            if motor and motor:IsA("Motor6D") then
                applied[motor]=motor.Transform
                local axis=motor.C0.Rotation
                motor.Transform=axis:Inverse()*a.pose[j]*axis
            end
        end
    end
    if rod then angler.pose(p,r,torso,hum,applied,t,dt) end
end
return D
