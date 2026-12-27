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
        along=1,across=0,lead=1,settle=0,turn=0,drive=0,forward=root.CFrame.LookVector,audio=Foley.new(root),breath=0,
        impact=0,look=Vector3.zero,bob=0,elapsed=0,landed=char:GetAttribute("Landed")}
end

local function apply(a,index,target,weight)
    local j=a.joints[index]
    j.value=j.value:Lerp(target,weight)
    j.motor.Transform=j.inverse*j.value*j.basis
end

-- R6 offsets at reach, support and release. The support pose follows
-- the time the torso passes the rail. None of these offsets move the root.
local function vault(a,elapsed,contact,duration,height,window,hunter,w)
    local before=elapsed<contact
    local t=clamp(before and elapsed/contact or (duration-elapsed)/math.max(0.01,duration-contact),0,1)
    local support=sin(t*math.pi*0.5)
    local reach=before and sin(t*math.pi) or 0
    local release=before and 0 or sin(t*math.pi)
    local clearance=clamp((height-1.7)/1.6,0,1)
    local twist=(window and 18 or 9)*(hunter and -0.65 or 1)
    local tilt=-(hunter and 10 or 14)-(window and 32 or 20)*support
    local bank=twist*support
    local lift=(window and 64 or 42)+clearance*21
    local right=(hunter and 26 or 34)*support+62*reach-22*release
    local left=(window and 15 or -20)*support+28*reach+37*release
    local lead=lift*support+31*reach+10*release
    local trail=-15*reach+(window and 40 or 22)*support+43*release
    apply(a,1,pose(tilt,bank*0.7,bank,0,-(0.2+0.25*clearance)*support,0),w)
    apply(a,2,pose(-tilt*0.74+a.look.Y*10,-bank*0.5+a.look.X*14,-bank*0.45),w)
    apply(a,3,pose(hunter and left or right,0,8+support*12),w)
    apply(a,4,pose(hunter and right or left,0,-8-support*10),w)
    apply(a,5,pose(hunter and trail or lead,0,8*support),w)
    apply(a,6,pose(hunter and lead or trail,0,-9*support),w)
end

-- One stride, sampled in eighths, starting at foot contact. The opposite
-- side follows half a cycle later. Angles are relative to vertical so an
-- arm can hang loose even when the chest is pitched well forward.
-- Columns: leg reach, opposite swing of same-side arm, arm flare, foot lift.
local walk={
    { 29,-29, 6,0}, {  8,-15, 5,0}, {-14,  7, 4,0}, {-28, 24, 6,0},
    {-34, 31, 8,0}, {-22, 17, 7,0.10}, {  5, -2, 6,0.17}, { 24,-23, 6,0.07},
}
local jog={
    { 31,-45,10,0}, {  5,-21, 7,0}, {-22, 18, 7,0}, {-48, 39,10,0.02},
    {-57, 45,13,0.10}, {-39, 26,11,0.21}, { 12,-11, 8,0.20}, { 36,-39,10,0.10},
}
local sprint={
    { 25,-63,15,0}, {  0, -8, 8,0}, {-43, 59,10,0}, {-86, 82,14,0.08},
    {-96, 66,17,0.16}, {-69, 16,12,0.25}, { 16,-46, 9,0.24}, { 44,-74,14,0.12},
}

local function smooth(t)
    t=clamp(t,0,1)
    return t*t*(3-2*t)
end

-- Periodic cubic interpolation keeps velocity continuous across the loop.
local function curve(a,b,c,d,t)
    return b+0.5*t*(c-a+t*(2*a-5*b+4*c-d+t*(3*(b-c)+d-a)))
end

local function sample(keys,phase)
    local i=math.floor(phase)
    local t=phase-i
    local a,b,c,d=keys[(i-1)%8+1],keys[i%8+1],keys[(i+1)%8+1],keys[(i+2)%8+1]
    return curve(a[1],b[1],c[1],d[1],t),curve(a[2],b[2],c[2],d[2],t),
        curve(a[3],b[3],c[3],d[3],t),curve(a[4],b[4],c[4],d[4],t)
end

local function stridePose(phase,intensity)
    local first,second,blend=walk,jog,intensity*2
    if intensity>0.5 then
        first,second,blend=jog,sprint,blend-1
    end
    local leg,arm,spread,lift=sample(first,phase)
    local l,b,s,h=sample(second,phase)
    return leg+(l-leg)*blend,arm+(b-arm)*blend,spread+(s-spread)*blend,
        math.max(0,lift+(h-lift)*blend)
end

-- The three beats of a running jump follow vertical speed: split at
-- push-off, pass through at the apex, then reach with the other foot.
local function leap(a,vertical,moving,hunter,weight)
    local up=clamp(vertical/M.JumpPower,-1,1)
    local rise=smooth((up+0.14)/0.7)
    local reach=smooth((0.16-up)/0.76)
    local hang=1-math.abs(up)
    local effort=(hunter and 0.78 or 1)*moving
    local lead=a.lead
    local split=lead*effort*(56*rise-24*reach)
    local tuck=5+hang*19+reach*(15*effort-6)
    local swing=lead*effort*(69*rise-55*reach)
    local raise=12+18*hang+reach*15
    local flare=12+hang*29+reach*16
    local pitch=-6-6*hang-effort*(30*rise+4*reach)
    local yaw=lead*effort*(-16*rise+12*reach)
    local roll=lead*effort*(7*rise-9*reach)+a.turn*5
    local chest=pose(pitch,yaw,roll,0,hang*0.11,-0.24*rise*effort)
    local hips=chest.Rotation:Inverse()
    apply(a,1,chest,weight)
    apply(a,2,pose(-pitch*0.62+a.look.Y*15,-yaw*0.75+a.look.X*31,-roll*0.6),weight)
    apply(a,3,pose(raise-swing-pitch,0,flare+lead*reach*12),weight)
    apply(a,4,pose(raise+swing-pitch,0,-flare+lead*reach*12),weight)
    apply(a,5,hips*pose(tuck+split,0,5+hang*4),weight)
    apply(a,6,hips*pose(tuck-split,0,-5-hang*4),weight)
end

local function ground(a,dt,vel,p,hunter,moving)
    local localVelocity=a.root.CFrame:VectorToObjectSpace(vel)
    local speed=math.sqrt(localVelocity.X^2+localVelocity.Z^2)
    if speed>0.45 then
        local response=M.alpha(21,dt)
        a.along+=(-localVelocity.Z/speed-a.along)*response
        a.across+=(localVelocity.X/speed-a.across)*response
    elseif moving<0.1 then
        a.along,a.across=1,0
    end
    local forward,side=a.along,a.across
    local drive=a.drive
    local bank=a.turn*moving
    local breath=sin(a.clock*(hunter and 2.05 or 2.6))
    local shift=sin(a.clock*1.32)
    local amount=moving*clamp(a.speed/p.walk,0,1)^0.58
    local intensity=smooth((a.speed-p.walk)/(p.run-p.walk))
    -- Shorten backward and lateral reaches. Keep the hunter more square.
    local strength=intensity*(0.38+0.62*math.max(0,forward))*(hunter and 0.76 or 1)
    local phase=a.phase*4/math.pi
    local rLeg,rArm,rOut,rLift=stridePose(phase,strength)
    local lLeg,lArm,lOut,lLift=stridePose(phase+4,strength)
    local beat=sin(a.phase*2)
    -- Fold into the landing on the reaching foot. The stride clock keeps
    -- advancing beneath the pose, including during a change of direction.
    local settle=a.settle
    local recover=1-settle
    local twist=(rArm-lArm)*amount*0.105*recover
    local sway=sin(a.phase)*amount
    local idle=1-amount
    local lean=7+19*strength+8*strength^2-(1+8*strength)*beat
    local pitch=-(hunter and 6 or 2)*idle+breath*idle*0.85
        -lean*amount*forward-5*drive*forward-settle*(hunter and 13 or 19)
    pitch=clamp(pitch,-46,14)
    local yaw=twist*forward+bank*8-side*amount*10+shift*idle*1.8-(hunter and 5 or 0)
    local roll=bank*(hunter and 6 or 10)-side*amount*9+2.6*sway+0.8*shift*idle
    local drop=(1-cos(rad(pitch)))*0.85
    local y=breath*idle*0.026-drop-amount*(0.055+strength*0.097)*beat-0.25*settle
    local chest=pose(pitch,yaw,roll,0.05*sway,y,0.66*sin(rad(pitch)))
    local counter=chest.Rotation:Inverse()
    local weight=M.alpha(21+amount*(10+strength*14),dt)
    apply(a,1,chest,weight)
    apply(a,2,pose(-pitch*(0.8-0.25*strength)+a.look.Y*19,
        -yaw*0.72+a.look.X*37,-roll*0.59),weight)

    local armScale=amount*forward*(hunter and 0.83 or 1)*recover
    local loose=(hunter and 9 or 5)+breath*1.3
    local arms=idle*(hunter and -9 or 1.7)*shift
    local brace=9*settle+4*drive
    local out=loose*idle+settle*13+math.abs(side)*amount*9
    local right=rArm*armScale+arms+brace-(hunter and 11 or 0)
    local left=lArm*armScale-arms+brace+(hunter and 8 or 0)
    apply(a,3,pose(right-pitch,0,out+rOut*amount),weight)
    apply(a,4,pose(left-pitch,0,-out-lOut*amount),weight)

    -- Counter-rotate the hips so the chest can dip without dragging the
    -- planted leg behind the body. Sweep across the stance when strafing.
    local stride=amount*forward
    local lateral=amount*side*0.76
    local step=a.lead*34*settle
    local rightReach=rLeg*recover-24*settle-step
    local leftReach=lLeg*recover-24*settle+step
    local knee=2*idle*shift
    apply(a,5,CFrame.new(0,rLift*amount*recover,0)*counter*
        pose(rightReach*stride+knee,3*idle,2+rightReach*lateral),weight)
    apply(a,6,CFrame.new(0,lLift*amount*recover,0)*counter*
        pose(leftReach*stride-knee,-3*idle,-2+leftReach*lateral),weight)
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
    local alpha=M.alpha(airborne and 31 or 23,dt)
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
        -- Arrange for the reaching foot to match the frozen ground phase.
        a.lead=cos(a.phase)>=0 and -1 or 1
        a.settle=0
    elseif a.flying and not airborne then
        a.settle=clamp(-a.lastVertical/M.JumpPower,0.25,1)
    else
        a.settle*=math.exp(-dt*12)
    end
    a.flying=airborne
    a.lastVertical=vel.Y
    if state=="Vaulting" then
        local rail=predicted and a.localRail
        local duration=rail and rail.duration or char:GetAttribute("Flight") or 0.42
        if elapsed<duration then
            local contact=rail and rail.contact or char:GetAttribute("Contact") or duration*0.5
            local h=rail and rail.height or char:GetAttribute("RailHeight") or 2.6
            local kind=rail and rail.kind or char:GetAttribute("Rail")
            vault(a,elapsed,contact,duration,h,kind=="Window",hunter,alpha)
            a.bob=0
            return
        end
    end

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
    if airborne then
        leap(a,vel.Y,moving,hunter,alpha)
    elseif low then
        local air=sin(a.clock*2.6)
        local swing=(cos(a.phase)*0.94+cos(a.phase*3)*0.06)*moving
        local push=sin(a.phase)*moving
        local pitch,yaw,roll=-42+1.5*air+2*bounce,8*swing,a.turn*moving*5
        apply(a,1,pose(pitch,yaw,roll,0.035*push,-0.9+bounce*0.055,0.15),alpha)
        apply(a,2,pose(-pitch*0.68+a.look.Y*19,-yaw*0.6+a.look.X*37,-roll*0.56),alpha)
        apply(a,3,pose(63-17*swing+air,0,10+a.impact*13),alpha)
        apply(a,4,pose(55+17*swing,0,-10-a.impact*13),alpha)
        apply(a,5,pose(6+16*swing,-yaw*0.6,-roll*0.45,0,math.max(0,push)*0.13*run,0),alpha)
        apply(a,6,pose(7-16*swing,-yaw*0.6,-roll*0.45,0,math.max(0,-push)*0.13*run,0),alpha)
    else
        ground(a,dt,vel,p,hunter,moving)
    end
end
return Poses
