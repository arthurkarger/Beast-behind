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

-- Keep the leading foot from the last stride. Drive, tuck and extension
-- overlap. Walking off a ledge skips the launch and arm drive entirely.
local function leap(a,vertical,p,hunter,weight)
    local up=clamp(vertical/M.JumpPower,-1,1)
    local progress=0.5-0.5*up
    if a.launched then
        -- On the first simulation tick the jump impulse may still be pending.
        progress=math.min(progress,a.airTime*workspace.Gravity/(2*M.JumpPower)+0.06)
    else
        progress=math.max(progress,0.55)
    end
    local drive=a.launched and smooth(progress/0.23)*(1-smooth((progress-0.26)/0.39)) or 0
    local tuck=a.launched and smooth((progress-0.08)/0.39)*(1-smooth((progress-0.48)/0.40)) or 0
    local follow=a.launched and smooth((progress-0.24)/0.33)*(1-smooth((progress-0.57)/0.34)) or 0
    local down=smooth((progress-0.50)/0.48)
    local fall=smooth((-vertical-M.JumpPower)/36)
    local travel=clamp(a.speed/p.run,0,1)
    local effort=travel*(hunter and 0.8 or 1)
    local lead=a.lead
    local push=a.launched and 1-smooth(progress/0.24) or 0
    local pitch=-4-3*tuck-4*down-effort*(8+10*push+5*drive)
    local yaw=-lead*(2+effort*(6+5*drive-4*down))
    local roll=lead*(2*tuck-3*down)*travel+3*a.turn
    local chest=pose(pitch,yaw,roll,0.04*lead*tuck,-0.07*push+0.035*tuck,-0.14*travel)
    local hips=chest.Rotation:Inverse()
    apply(a,1,chest,weight)
    apply(a,2,pose(-pitch*0.68+a.look.Y*16-3*follow,-yaw*0.72+a.look.X*32,-roll*0.65),weight)

    -- A standing jump has a shared upswing. At speed the opposite arm
    -- drives forward, then both hands ease out to balance the landing.
    local raise=(1-travel)*(36*drive+16*follow-9*push)+8*tuck-6*down
    local swing=lead*(4+effort*(18+27*drive+7*tuck-9*down))
    local flare=7+7*drive+12*follow+13*down+14*fall
    apply(a,3,pose(raise-swing-pitch,0,flare+lead*3),weight)
    apply(a,4,pose(raise+swing-pitch,0,-flare+lead*3),weight)
    local front=5+13*tuck+5*down+travel*(13+17*drive+6*tuck-12*down)
    local rear=-4+12*follow-travel*(18+17*push+9*drive-7*down)
    local frontLift=0.13*tuck+0.06*drive
    local rearLift=0.14*follow
    apply(a,5,hips*pose(lead>0 and front or rear,0,3,0,lead>0 and frontLift or rearLift,0),weight)
    apply(a,6,hips*pose(lead<0 and front or rear,0,-3,0,lead<0 and frontLift or rearLift,0),weight)
end

-- R6 has no knees. Place each rigid leg in root space, then convert it
-- back through the animated torso to the hip. The top of the leg tucks
-- into the pelvis rather than forcing the bottom through the floor.
local function lowLeg(a,index,side,phase,amount,previous,torsoInverse,weight)
    local t=(phase/(2*math.pi))%1
    local swing=clamp(2*t-1,0,1)
    local reach=t<0.5 and 1-4*t or 2*smooth(swing)-1
    local lift=sin(math.pi*swing)^2*0.18*amount
    local extension=side*0.36*(1-amount)+1.15*reach*amount
    local angle=math.asin(extension*0.5)
    -- Support on the lowest corner of a 1 x 2 x 1 leg at any pitch.
    local halfHeight=cos(angle)+0.5*math.abs(sin(angle))
    local leg=CFrame.new(side*0.55,halfHeight+lift-3,0.18-extension*0.5)*rot(angle,0,0)
    local hip=a.joints[index]
    local c0,c1=hip.motor.C0.Position,hip.motor.C1.Position
    -- Interpolate in root space, so lowering the chest cannot push a
    -- planted foot down during the first few frames of the transition.
    local start=previous*CFrame.new(c0)*hip.value*CFrame.new(-c1)
    local blended=start:Lerp(leg,weight)
    local bottom=math.abs(blended.UpVector.Y)
        +0.5*(math.abs(blended.RightVector.Y)+math.abs(blended.LookVector.Y))
    local correction=math.max(0,bottom-3-blended.Position.Y)
    local aligned=CFrame.new(0,correction,0)*blended
    local joint=CFrame.new(-c0)*torsoInverse*aligned*CFrame.new(c1)
    apply(a,index,joint,1)
end

local function crouch(a,dt,actual)
    local amount=smooth(a.speed/3.5)
    local breath=sin(a.clock*2.25)
    local hipShift=sin(a.phase)*amount
    local swing=cos(a.phase)*amount
    local step=cos(2*a.phase)*amount
    local pitch=-33-4*amount-1.6*step+0.85*breath-2*a.drive
    local yaw=-5*swing+4*(1-amount)+a.turn*4
    local roll=-2.1*hipShift+4*a.turn*amount
    local y=-1.19-0.04*amount-0.033*step+0.018*breath-0.10*a.settle
    local chest=pose(pitch,yaw,roll,0.075*hipShift,y,-0.20)
    local previous=a.joints[1].value
    local weight=M.alpha(24,dt)
    apply(a,1,chest,weight)
    apply(a,2,pose(-pitch*0.86+15*a.look.Y,-yaw*0.78+31*a.look.X,-roll*0.67),weight)
    -- Keep one hand ahead of the other even when waiting under a beam.
    local arms=13*swing+3*hipShift+6*(1-amount)
    apply(a,3,pose(7-arms-pitch+breath,0,9+2*swing),weight)
    apply(a,4,pose(7+arms-pitch-breath,0,-9+2*swing),weight)
    local inverse=a.joints[1].value:Inverse()
    local feet=M.alpha(42,dt)
    local phase=a.phase+math.min(0.22,actual*0.022)
    lowLeg(a,5,1,phase,amount,previous,inverse,feet)
    lowLeg(a,6,-1,phase+math.pi,amount,previous,inverse,feet)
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
    local plant=a.landing and 1-smooth(a.landing/0.105) or 0
    local recover=1-math.max(settle,plant)
    local twist=(rArm-lArm)*amount*0.105*recover
    local sway=sin(a.phase)*amount
    local idle=1-amount
    local lean=7+19*strength+8*strength^2-(1+8*strength)*beat
    local pitch=-(hunter and 6 or 2)*idle+breath*idle*0.85
        -lean*amount*forward-5*drive*forward-settle*(hunter and 8 or 11)
    pitch=clamp(pitch,-46,14)
    local yaw=twist*forward+bank*8-side*amount*10+shift*idle*1.8-(hunter and 5 or 0)
    local roll=bank*(hunter and 6 or 10)-side*amount*9+2.6*sway+0.8*shift*idle
    local drop=(1-cos(rad(pitch)))*0.85
    local y=breath*idle*0.026-drop-amount*(0.055+strength*0.097)*beat-0.13*settle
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
    local step=-a.lead*20*(1-recover)
    local rightReach=rLeg*recover-10*(1-recover)-step
    local leftReach=lLeg*recover-10*(1-recover)+step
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
    if airborne then
        if not a.flying then
            a.lead=cos(a.phase+0.55)>=0 and 1 or -1
            a.launched=state=="Jumping" or state=="Vaulting" or vel.Y>3 or elapsed<0.1
            a.airTime=elapsed<0.3 and math.max(0,elapsed) or 0
            a.fallSpeed=0
            a.landing=nil
        else
            a.airTime+=dt
        end
        a.fallSpeed=math.max(a.fallSpeed,-vel.Y)
        a.settle=0
    else
        if a.flying then
            a.landing=0
            a.force=clamp((a.fallSpeed-5)/46,0,1)
        end
        if a.landing then
            a.landing+=dt
            a.settle=a.force*smooth(a.landing/0.045)*(1-smooth((a.landing-0.045)/0.135))
            if a.landing>=0.18 then a.landing=nil end
        end
    end
    a.flying=airborne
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
        leap(a,vel.Y,p,hunter,alpha)
    elseif low then
        crouch(a,dt,actual)
    else
        ground(a,dt,vel,p,hunter,moving)
    end
end
return Poses
