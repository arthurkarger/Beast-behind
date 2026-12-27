-- The R6 shoulders/hips use mirrored joint frames. Compose offsets in the
-- parent part's axes before expressing them in each Motor6D's own frame.
local M=require(game.ReplicatedStorage.Movement.Motion)
local Foley=require(script.Parent:WaitForChild("Foley"))
local Rig=require(script.Parent:WaitForChild("Rig"))
local folder=script.Parent:WaitForChild("Clips")
local clips={}
for _,name in ipairs({"Survivor","Hunter","Air","Console"}) do
    for id,clip in pairs(require(folder:WaitForChild(name))) do clips[id]=clip end
end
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
        row={},other={},lastPose={},lead=1,turn=0,drive=0,forward=root.CFrame.LookVector,audio=Foley.new(root),breath=0,
        impact=0,look=Vector3.zero,bob=0,elapsed=0,landed=char:GetAttribute("Landed")}
end

local function apply(a,index,target,weight)
    local j=a.joints[index]
    j.value=j.value:Lerp(target,weight)
    j.motor.Transform=j.inverse*j.value*j.basis
end

local function paint(a,id,t,dt,mirror,blendId,blendT,blend)
    local clip=clips[id]
    local row=a.row
    Rig.sample(clip,t,row)
    if id=="Land" and a.lead<0 then Rig.mirror(row) end
    if blendId then
        Rig.sample(clips[blendId],blendT,a.other)
        Rig.blend(row,a.other,blend)
    end
    if mirror then Rig.mirror(row) end
    if a.id~=id then
        if a.id then
            for i=2,17 do a.lastPose[i]=a.visible[i] end
            a.transition=0
            a.fromLow=a.lowMix
        end
        a.id=id
    end
    if a.transition then
        local duration=clip.air and 0.065 or clip.priority>=8 and 0.135 or 0.11
        a.transition=math.min(1,a.transition+dt/duration)
        local w=a.transition
        Rig.blend(row,a.lastPose,1-w*w*(3-2*w))
        if w>=1 then a.transition=nil end
    end
    a.lowMix=clip.low or (a.transition and a.fromLow)
    a.visible=a.visible or {}
    for i=2,17 do a.visible[i]=row[i] end
    if clip.priority<=4 then
        row[4]+=a.turn*(clip.low and 1.6 or 6)
        row[2]-=a.drive*(clip.low and 0.6 or 3)
    end
    local body=pose(row[2],row[3],row[4],row[17],row[5],row[6])
    apply(a,1,body,1)
    local look=clip.priority>=8 and 0.1 or 1
    apply(a,2,pose(row[7]-row[2]+a.look.Y*13*look,row[8]+a.look.X*29*look,-row[4]*0.62),1)
    apply(a,3,pose(row[9]-row[2],0,row[11]),1)
    apply(a,4,pose(row[10]-row[2],0,-row[12]),1)
    local inv=body:Inverse()
    for i=5,6 do
        local motor=a.joints[i].motor
        local x,y,z,angle=Rig.leg(row,i==5 and 1 or -1,clip.air,a.lowMix)
        local offset=CFrame.new(-motor.C0.Position)*inv*CFrame.new(x,y,z)*rot(angle,0,0)*CFrame.new(motor.C1.Position)
        apply(a,i,offset,1)
    end
end

function Poses.step(a,dt,localLook,predicted)
    local root,char=a.root,a.char
    if not root.Parent or a.hum.Health<=0 then return end
    local hunter=char:GetAttribute("Mode")=="Hunter"
    local p=hunter and M.Hunter or M.Normal
    local state=predicted or char:GetAttribute("State")
    local low=char:GetAttribute("Low")
    local airborne=state=="Jumping" or state=="Falling" or state=="Vaulting"
    local stampLaunch=predicted and a.localLaunch or char:GetAttribute("Takeoff")
    local elapsed=stampLaunch and workspace:GetServerTimeNow()-stampLaunch or 10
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
    local stamp=char:GetAttribute("Landed")
    if stamp~=a.landed then
        a.landed=stamp
        a.impact=char:GetAttribute("Impact") or 0
        a.audio("land",(hunter and 0.65 or 0.46)*a.impact,hunter and 0.77 or 1)
    end
    a.impact*=math.exp(-dt*8)
    if stampLaunch and stampLaunch~=a.played and elapsed<0.36 then
        a.played=stampLaunch
        a.audio(hunter and "scrape" or "jump",hunter and 0.45 or (0.2+run*0.2),hunter and 0.78 or 1.06)
    end
    if airborne and not a.flying then
        a.lead=cos(a.phase+0.55)>=0 and 1 or -1
        a.launched=state~="Falling" or elapsed<0.1 or vel.Y>3
        a.flightStart=a.clock
        a.launchSpeed=math.max(a.speed,actual)/p.run
        a.progress=0
        a.land=nil
    elseif not airborne and a.flying then
        a.land=a.clock
        if a.launchSpeed>0.65 then a.lead=-a.lead end
    end
    a.flying=airborne
    local stride=low and 4.6 or (hunter and 7.1 or 6.3)
    stride+=(p.stride-stride)*run
    local prev=a.phase
    if not airborne and actual>0.45 then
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

    local bounce=-cos(2*a.phase)*moving
    a.bob=airborne and 0 or bounce*(0.55+0.45*run)
    local now=workspace:GetServerTimeNow()
    local typing=char:GetAttribute("Typing")
    local fault=char:GetAttribute("Startle")
    local done=char:GetAttribute("SignedOff")
    if typing and not hunter and not airborne and actual<1.5 then
        if fault and fault>=typing and now-fault<clips.Error.duration then
            paint(a,"Error",(now-fault)/clips.Error.duration,dt)
        else
            paint(a,"Type",(now-typing)/clips.Type.duration,dt)
        end
        return
    end
    if airborne then
        local age=a.clock-a.flightStart
        local rail=predicted and a.localRail
        local duration=rail and rail.duration or char:GetAttribute("Flight") or .42
        if state=="Vaulting" and elapsed<duration then
            local contact=rail and rail.contact or char:GetAttribute("Contact") or duration*.5
            local progress=elapsed<contact and .5*elapsed/contact or .5+.5*(elapsed-contact)/math.max(.01,duration-contact)
            paint(a,"Vault",progress,dt,hunter)
        elseif a.launched and vel.Y>=-M.JumpPower-3 then
            local progress=math.min(.5-.5*vel.Y/M.JumpPower,age*workspace.Gravity/(2*M.JumpPower)+.07)
            a.progress=clamp(progress,a.progress,1)
            paint(a,"Jump",a.progress,dt,a.lead<0,"Leap",a.progress,clamp((a.launchSpeed-.26)/.72,0,1))
        else
            paint(a,"Fall",math.abs(vel.Y)/90,dt,a.lead<0)
        end
        return
    end
    if done and now-done<clips.Success.duration and actual<.35 and not hunter and not low then
        paint(a,"Success",(now-done)/clips.Success.duration,dt)
        return
    end
    local phase=a.phase/(2*math.pi)
    local walk=hunter and "Stalk" or "Walk"
    local sprint=hunter and "Pursuit" or "Run"
    local idle=hunter and "Watch" or "Idle"
    if low then
        paint(a,"Low",a.clock/clips.Low.duration,dt,false,"Sneak",phase,moving)
    elseif a.land and a.clock-a.land<clips.Land.duration then
        local t=(a.clock-a.land)/clips.Land.duration
        local nextId=moving<0.2 and idle or run>0.45 and sprint or walk
        paint(a,"Land",t,dt,false,nextId,phase,t*t)
    elseif moving<0.98 then
        paint(a,idle,a.clock/clips[idle].duration,dt,false,walk,phase,moving)
    else
        paint(a,walk,phase,dt,false,sprint,phase,run)
    end
end
return Poses
