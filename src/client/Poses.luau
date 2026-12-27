-- The R6 shoulders/hips use mirrored joint frames. Compose offsets in the
-- parent part's axes before expressing them in each Motor6D's own frame.
local M=require(game.ReplicatedStorage.Movement.Motion)
local Foley=require(script.Parent:WaitForChild("Foley"))
local Poses={}
local rot=CFrame.Angles
local sin,cos,rad,clamp=math.sin,math.cos,math.rad,math.clamp
local names={"RootJoint","Neck","Right Shoulder","Left Shoulder","Right Hip","Left Hip"}
local function pose(x,y,z,dx,dy,dz)
    return CFrame.new(dx or 0,dy or 0,dz or 0)*rot(rad(x),rad(y),rad(z))
end

function Poses.bind(char)
    local torso=char:FindFirstChild("Torso")
    local root=char:FindFirstChild("HumanoidRootPart")
    local hum=char:FindFirstChildOfClass("Humanoid")
    if not torso or not root or not hum then return end
    local joints={}
    for i,name in names do
        local motor=(i==1 and root or torso):FindFirstChild(name)
        if not motor or not motor:IsA("Motor6D") then return end
        local basis=motor.C0.Rotation
        joints[i]={motor=motor,basis=basis,inverse=basis:Inverse(),value=CFrame.identity}
    end
    local animate=char:FindFirstChild("Animate")
    if animate and animate:IsA("LocalScript") then animate.Enabled=false end
    local animator=hum:FindFirstChildOfClass("Animator")
    if animator then
        for _,track in animator:GetPlayingAnimationTracks() do track:Stop(0) end
    end
    return {root=root,char=char,hum=hum,joints=joints,phase=0,clock=0,speed=0,run=0,
        turn=0,drive=0,forward=root.CFrame.LookVector,audio=Foley.new(root),breath=0,
        impact=0,look=Vector3.zero,bob=0,elapsed=0,landed=char:GetAttribute("Landed")}
end

local function apply(a,index,target,weight)
    local j=a.joints[index]
    j.value=j.value:Lerp(target,weight)
    j.motor.Transform=j.inverse*j.value*j.basis
end

-- Hand-keyed torso and limb offsets, interpolated between contact,
-- support, leg clearance and release. Slots are pitch/roll in degrees.
local slow={
    {0,0,0,0,0,0,0},{0.2,-24,4,65,57,34,-12},
    {0.43,-38,14,25,20,88,27},{0.67,-18,18,-18,16,78,65},
    {0.86,-13,5,-24,30,16,40},{1,0,0,0,0,0,0}
}
local quick={
    {0,-14,0,-22,42,20,-15},{0.2,-36,-8,53,86,61,-30},
    {0.44,-50,-19,45,18,98,-2},{0.68,-35,-23,8,-54,83,49},
    {0.86,-23,-7,-39,35,25,5},{1,-13,0,25,-25,-15,25}
}
local heavy={
    {0,-6,0,0,0,0,0},{0.23,-29,-5,74,65,16,-15},
    {0.42,-35,-9,25,36,39,73},{0.66,-24,-13,30,-22,70,61},
    {0.88,-19,-5,12,-14,40,11},{1,-6,0,0,0,0,0}
}

local function vault(a,t,keys,w)
    local j=2
    while j<#keys and keys[j][1]<t do j+=1 end
    local first,last=keys[j-1],keys[j]
    local u=clamp((t-first[1])/(last[1]-first[1]),0,1)
    u=u*u*(3-2*u)
    local function sample(i) return first[i]+(last[i]-first[i])*u end
    local tilt,bank=sample(2),sample(3)
    local arc=sin(t*math.pi)
    apply(a,1,pose(tilt,bank*0.65,bank,0,-0.42*arc,0),w)
    apply(a,2,pose(-tilt*0.65,-bank*0.5,-bank*0.35),w)
    apply(a,3,pose(sample(4),0,12*arc),w)
    apply(a,4,pose(sample(5),0,-14*arc),w)
    apply(a,5,pose(sample(6),0,9*arc),w)
    apply(a,6,pose(sample(7),0,-8*arc),w)
end

function Poses.step(a,dt,localLook,predicted)
    local root,char=a.root,a.char
    if not root.Parent or a.hum.Health<=0 then return end
    local hunter=char:GetAttribute("Mode")=="Hunter"
    local p=hunter and M.Hunter or M.Normal
    local action=char:GetAttribute("Action")
    local state=predicted or char:GetAttribute("State")
    local low=char:GetAttribute("Low")
    local falling=state=="Falling"
    local vel=root.AssemblyLinearVelocity
    local actual=math.min(Vector3.new(vel.X,0,vel.Z).Magnitude,p.run)
    local last=a.speed
    a.speed+=(actual-last)*M.alpha(15,dt)
    local forward=root.CFrame.LookVector
    local turn=clamp(a.forward:Cross(forward).Y/math.max(dt,0.001)*0.15,-1,1)
    a.forward=forward
    a.turn+=(turn-a.turn)*M.alpha(9,dt)
    a.drive+=(clamp((a.speed-last)/math.max(dt,0.001)/43,-1,1)-a.drive)*M.alpha(11,dt)
    a.look=a.look:Lerp(localLook or char:GetAttribute("Look") or Vector3.zero,M.alpha(9,dt))
    a.clock+=dt
    local moving=clamp(a.speed/3,0,1)
    local blend=clamp((a.speed-p.walk+0.5)/(p.run-p.walk),0,1)
    a.run+=(blend-a.run)*M.alpha(10,dt)
    local run=a.run
    local alpha=M.alpha(action and 25 or 17,dt)
    local stamp=char:GetAttribute("Landed")
    if stamp~=a.landed then
        a.landed=stamp
        a.impact=char:GetAttribute("Impact") or 0
        a.audio("land",(hunter and 0.65 or 0.46)*a.impact,hunter and 0.77 or 1)
    end
    a.impact*=math.exp(-dt*8)
    if action~=a.lastAction then
        if action=="Sliding" then a.audio("slide",0.34,1.35,0.72)
        elseif action=="Vaulting" then
            a.audio(hunter and "scrape" or "vault",hunter and 0.55 or (char:GetAttribute("Fast") and 0.44 or 0.2),hunter and 0.72 or 1.1)
        elseif a.lastAction=="Vaulting" then a.audio("land",hunter and 0.48 or 0.26,hunter and 0.74 or 1.04) end
        a.lastAction=action
    end
    if action=="Vaulting" then
        local t=clamp((workspace:GetServerTimeNow()-(char:GetAttribute("Started") or 0))/(char:GetAttribute("Duration") or 1),0,1)
        vault(a,t,hunter and heavy or (char:GetAttribute("Fast") and quick or slow),alpha)
        a.bob=0
        return
    end

    local stride=low and 3.8 or (hunter and 6.7 or 5.6)
    stride+=(p.stride-stride)*run
    local prev=a.phase
    if not falling and not action and actual>0.45 then
        a.phase+=2*math.pi*dt*actual/stride
        if math.floor(a.phase/math.pi)>math.floor(prev/math.pi) then
            a.audio("step",low and 0.08 or ((hunter and 0.42 or 0.24)+run*0.15),
                (hunter and 0.76 or 1)+run*0.13+0.025*cos(a.phase),0.145)
        end
    end
    a.breath-=dt
    if run>0.7 and not hunter and a.breath<=0 then
        a.audio("breath",0.22,1)
        a.breath=1.3
    end

    local air=sin(a.clock*(hunter and 2.05 or 2.6))
    local shift=sin(a.clock*1.32)
    local swing=cos(a.phase)*moving
    local bounce=-cos(2*a.phase)*moving
    local push=sin(a.phase)*moving
    local bank=a.turn*moving
    local lean=a.drive
    local impact=a.impact
    local pitch,yaw,roll,y,armR,armL,legR,legL,spread
    if hunter then
        pitch=-5-7*run-4*lean+0.8*air-15*impact
        yaw=-5+swing*(6+5*run)+bank*7
        roll=-1+push*2.2+bank*6
        y=0.025*air+0.07*bounce-0.24*impact
        armR=-13-swing*(16+14*run)+air*2
        armL=10+swing*(22+14*run)+shift*2
        legR=swing*(29+14*run)-pitch*0.65
        legL=-swing*(29+14*run)-pitch*0.65
        spread=9+2*air
    else
        pitch=-1.6-3*moving-13*run-7*lean+air*0.9-21*impact
        yaw=swing*(5+9*run)+bank*11+shift*1.4
        roll=push*(2.5+run)+bank*11
        y=air*0.025+bounce*(0.05+run*0.065)-impact*0.36
        armR=-swing*(25+23*run)+run*18+air*2
        armL=swing*(25+23*run)+run*18-shift*2
        legR=swing*(26+18*run)-pitch*0.68
        legL=-swing*(26+18*run)-pitch*0.68
        spread=4+run*5
    end
    if falling then
        pitch=hunter and -9 or -14
        armR,armL,spread=hunter and -12 or 19,hunter and 14 or -25,hunter and 22 or 47
        legR,legL=hunter and 15 or 32,hunter and -6 or -12
        y=0
    elseif action=="Sliding" then
        pitch,yaw,roll,y=37,-16,-13,-1.53
        armR,armL,spread=-57,-74,24
        legR,legL=37,49
    elseif low then
        pitch,yaw,roll,y=-44+2*air,7*swing,bank*4,-0.97+bounce*0.04
        armR,armL,spread=68-12*swing,57+12*swing,12
        legR,legL=5+11*swing,7-11*swing
    end
    local lift=math.max(0,push)*0.13*run
    a.bob=bounce*(0.55+0.45*run)
    apply(a,1,pose(pitch,yaw,roll,0.035*push,y,low and 0.15 or 0),alpha)
    apply(a,2,pose(-pitch*0.68+a.look.Y*19,-yaw*0.6+a.look.X*37,-roll*0.56),alpha)
    apply(a,3,pose(armR,0,spread+impact*13),alpha)
    apply(a,4,pose(armL,0,-spread-impact*13),alpha)
    apply(a,5,pose(legR,-yaw*0.6,-roll*0.45,0,lift,0),alpha)
    apply(a,6,pose(legL,-yaw*0.6,-roll*0.45,0,math.max(0,-push)*0.13*run,0),alpha)
end
return Poses
