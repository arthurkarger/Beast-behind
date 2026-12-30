-- Decode once per client. Absolute clip times are from the server, including for spectators.
local frames=require(script.Parent:WaitForChild("DeckClips"))
local D={rigs={}}
D.attacks={Sunbrand="spear",Spade="dig",DepthGun="harpoon",CoralBlade="spear",Fang="spear",Spear="spear",IronSpear="spear",Harpoon="harpoon",Pick="pick",Axe="axe",Hammer="hammer",Cup="gather",Bandage="bandage",Revive="revive"}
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
function D.forget(p) actors[p],D.rigs[p]=nil,nil end
function D.setRig(p,r)
    if not p or not r then return end
    local prev=D.rigs[p]
    D.rigs[p]=r
    if r.action=="equip" and not r.rod and (not prev or r.t~=prev.t) then
        if r.tool or r.equipped then D.action(p,"equip",r.t)
        elseif prev and (prev.tool or prev.equipped) then D.action(p,"stow",r.t) end
    end
end
function D.receive(op,p,b,c,d,stamp)
    if not p then return end
    if op=="rig" then D.setRig(p,b)
    elseif op=="impact" and stamp then D.action(p,D.attacks[b],stamp)
    elseif op=="swing" then
        local a=actor(p)
        if a.action~=b or math.abs(a.start-c)>.24 then D.action(p,b,c,stamp) end
    elseif op=="perform" then D.action(p,b,c)
    elseif op=="pull" and D.rigs[p] then D.rigs[p].pull=b end
end
function D.action(p,key,t,aim)
    if not p or not frames[key] then return end
    local a=actor(p)
    if a.action=="death" then return end
    if a.action and a.start>t and key~="death" then return end
    a.action,a.start,a.aim=key,t,aim
end
function D.tool(p)
    local a=actors[p]
    if a then return a.pose[7],a.action end
end
local function base(a,hum,root,t,dt,deck)
    local ch=root.Parent
    local bunk=ch and ch:GetAttribute("Bunk")
    if bunk then return bunk,t,true end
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
-- Bind by connected parts, independent of where the engine parents each joint.
-- When an experience supplies an articulated avatar, keep its secondary joints
-- with the engine animator and route the six baked channels to their counterparts.
local channels={Torso=1,LowerTorso=1,Head=2,["Right Arm"]=3,RightUpperArm=3,
    ["Left Arm"]=4,LeftUpperArm=4,["Right Leg"]=5,RightUpperLeg=5,["Left Leg"]=6,LeftUpperLeg=6}
local sources={HumanoidRootPart=1,Torso=2,UpperTorso=2,LowerTorso=2}
function D.bind(ch)
    local links={count=0}
    for _,joint in ipairs(ch:GetDescendants()) do
        local m=joint:IsA("Motor6D")
        local a,b,from,to
        if m then
            a,b=joint.Part0,joint.Part1
            from,to=joint.C0,joint.C1
        elseif joint:IsA("AnimationConstraint") and joint.Attachment0 and joint.Attachment1 then
            a,b=joint.Attachment0.Parent,joint.Attachment1.Parent
            from,to=joint.Attachment0.CFrame,joint.Attachment1.CFrame
        end
        local i=b and channels[b.Name]
        if i and a and a.Parent==ch and b.Parent==ch and sources[a.Name]==(i==1 and 1 or 2) and not links[i] then
            links[i]={joint=joint,axis=from.Rotation,a=a,b=b,from=from,to=to,motor=m}
            links.count=links.count+1
        end
    end
    return links
end
function D.pose(p,r,torso,hum,applied,t,dt,deck,angler,links)
    local root=hum.RootPart or (p.Character and p.Character:FindFirstChild("HumanoidRootPart"))
    if not root or hum.Sit then return end
    local a=actor(p)
    if hum.Health<=0 and a.action~="death" then D.action(p,"death",t) end
    local key,age,loop=base(a,hum,root,t,dt,deck)
    D.sample(a.base,key,age,loop)
    local action=a.action
    local u=action and t-a.start or 0
    if action and action~="death" and u>decode(action).duration then a.action,action=nil,nil end
    local resting=key=="perch" or key=="lie"
    local rod=not resting and (r.rod or r.phase=="fill") and key~="swim" and not action
    local overlay,elapsed,cycle=action,u,false
    if not overlay and key=="swim" and root.Parent and root.Parent:GetAttribute("ShortBreath") then
        overlay,elapsed,cycle="gasp",t,true
    end
    if not overlay and not rod and not resting then
        elapsed=t-r.t
        if r.phase=="charge" then overlay="charge"
        elseif r.phase=="fly" then overlay="throw"
        elseif r.phase=="reel" then overlay,cycle="pull",true
        elseif r.phase=="float" then overlay,elapsed="throw",1
        elseif (r.tool or r.equipped) and key~="swim" then overlay,cycle="hold",true end
    end
    local fishing,walk
    if rod and angler then fishing,walk=angler.pose(p,r,hum,t,dt) end
    if overlay then D.sample(a.overlay,overlay,elapsed,cycle) end
    local moving=key=="walk" or key=="run" or key=="swim"
    -- Rotate the animated torso and hand prop into the selected attack line.
    -- Never steer the root part, movement controller or character collisions.
    local torsoTurn,gripTurn
    if action and a.aim then
        local dir=root.CFrame:VectorToObjectSpace(a.aim)
        local yaw=math.atan2(-dir.X,-dir.Z)
        local pitch=math.asin(math.clamp(dir.Y,-1,1))
        local amount=math.clamp(math.min(u/.09,(decode(action).duration-u)/.15),0,1)
        local bodyYaw=math.clamp(yaw,-1.34,1.34)
        torsoTurn=CFrame.Angles(0,bodyYaw*amount,0)*CFrame.Angles(pitch*.39*amount,0,0)
        gripTurn=CFrame.Angles(0,yaw*amount,0)*CFrame.Angles(pitch*amount,0,0)
    end
    local blend=1-math.exp(-dt*(action and 42 or 21))
    for j=1,7 do
        local value=a.base[j]
        if overlay then
            local weight=1
            if overlay=="gasp" then
                weight=j==2 and 1 or j==1 and .25 or 0
            elseif overlay=="hold" and (key=="fall" or key=="jump" or key=="land") then
                weight=j==7 and 1 or 0
            elseif overlay=="hold" then
                weight=(j==3 or j==7) and 1 or j==4 and .14 or 0
            elseif overlay~="death" and moving then
                if j==5 or j==6 then weight=0 elseif j==1 then weight=.52 end
            end
            value=value:Lerp(a.overlay[j],weight)
        end
        if torsoTurn then
            if j==1 then value=torsoTurn*value
            elseif j==7 then value=gripTurn*value
            elseif j==5 or j==6 then value=torsoTurn:Inverse()*value end
        end
        a.pose[j]=a.pose[j] and a.pose[j]:Lerp(value,blend) or value
        if j<=6 then
            local link=links and links[j]
            local motor=link and link.joint
            if not links then motor=(j==1 and root or torso):FindFirstChild(names[j]) end
            if motor then
                local axis=link and link.axis or motor.C0.Rotation
                local target=a.pose[j]
                if fishing then
                    local q=j==1 and fishing.turn*fishing[j] or fishing[j]
                    if j>=5 then q=fishing.turn:Inverse()*q end
                    target=target:Lerp(q,j>=5 and 1-walk or 1)
                end
                local desired=axis:Inverse()*target*axis
                applied[motor]=motor.Transform
                motor.Transform=desired
                if link then link.wanted=desired end
            end
        end
    end
    return action or (rod and r.phase) or (overlay~="hold" and overlay) or key
end
return D
