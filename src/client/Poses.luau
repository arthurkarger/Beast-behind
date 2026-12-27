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
        jumpKeys={},along=1,across=0,lead=1,settle=0,turn=0,drive=0,forward=root.CFrame.LookVector,audio=Foley.new(root),breath=0,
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

-- Non-looping keys in eighths of a ballistic jump. Each pair follows
-- the takeoff side, mirrored to match the stride in progress.
-- Pitch, twist, bank, dip, lead/trail legs, same/opposite arms, arm flare.
local standingJump={
    {-17, -3,  0,-0.16,  6, -9,-32,-21, 7},
    { -8, -6,  2,-0.04, 13,-18,-13, 23,10},
    {  2, -8,  4, 0.03, 29,-19, 30, 66,14},
    { -5,-10,  5, 0.04, 44, -8, 48, 81,19},
    {-15, -7,  3, 0.01, 47, 12, 39, 65,27},
    {-17, -2, -1, 0.00, 36, 18, 24, 38,34},
    {-11,  4, -3, 0.00, 23,  6, 14,  8,31},
    { -6,  5, -2,-0.01, 14, -5,  2,-16,22},
    {-12,  2,  0,-0.06,  8,-10,-15,-22,13},
}
local runningJump={
    {-36,-12,  4,-0.13, 23,-52,-48, 41,10},
    {-32,-17,  8,-0.07, 43,-68,-64, 75,12},
    {-25,-20, 10,-0.03, 57,-61,-57, 89,14},
    {-21,-15,  7, 0.00, 53,-36,-33, 77,19},
    {-18, -6,  2, 0.01, 31, -2,  1, 46,28},
    {-13,  7, -5, 0.00,  3, 32, 43,  7,34},
    { -9, 16, -9,-0.01,-21, 45, 72,-30,26},
    {-14, 14, -6,-0.04,-34, 33, 63,-45,17},
    {-27,  8, -3,-0.10,-38, 14, 32,-32,11},
}
local function channel(keys,i,t,k)
    return curve(keys[math.max(1,i-1)][k],keys[i][k],keys[i+1][k],keys[math.min(9,i+2)][k],t)
end

local function leap(a,vertical,dt,hunter)
    local lead=a.lead
    local pitch,yaw,roll,dip,front,rear,arm,opposite,flare
    local tuck,follow=0,0
    if a.launched then
        -- The impulse can arrive a frame after the button press. Prevent
        -- either that delay or a late velocity sample rewinding the pose.
        local clock=a.airTime*workspace.Gravity/(2*M.JumpPower)
        local flight=0.5-0.5*vertical/M.JumpPower
        a.jumpPhase=clamp(math.min(clock+0.045,flight),a.jumpPhase,1)
        local frame=a.jumpPhase*8
        local i=math.min(7,math.floor(frame))
        local t=frame-i
        local blend=a.jumpBlend
        local keys=a.jumpKeys
        for k=1,9 do
            local still=channel(standingJump,i+1,t,k)
            keys[k]=still+(channel(runningJump,i+1,t,k)-still)*blend
        end
        pitch,yaw,roll,dip=keys[1],keys[2],keys[3],keys[4]
        front,rear,arm,opposite,flare=keys[5],keys[6],keys[7],keys[8],keys[9]
        tuck=smooth(frame/2.7)*(1-smooth((frame-3)/2.5))
        follow=smooth((frame-2.6)/2.6)*(1-smooth((frame-5.3)/2.5))
    else
        -- Stepping off a ledge has no wind-up or leg exchange.
        local open=smooth(a.airTime/0.16)
        pitch,yaw,roll,dip=-10,-6,4*open,0
        front,rear,arm,opposite,flare=19,-22,-15,26,8+20*open
    end
    local fall=smooth((-vertical-M.JumpPower)/30)
    local scale=hunter and 0.82 or 1
    yaw=yaw*lead*scale
    roll=roll*lead*scale+3*a.turn
    pitch=pitch+12*fall
    flare=flare+26*fall
    local weight=M.alpha(43,dt)
    local chest=pose(pitch,yaw,roll,0.055*lead*(tuck-follow),dip,0.53*sin(rad(pitch)))
    local hips=chest.Rotation:Inverse()
    apply(a,1,chest,weight)
    apply(a,2,pose(-pitch*0.66+a.look.Y*16-4*follow,-yaw*0.68+a.look.X*32,-roll*0.56),M.alpha(32,dt))
    local right=lead>0
    apply(a,3,pose((right and arm or opposite)*scale-pitch,0,flare+lead*6*follow),weight)
    apply(a,4,pose((right and opposite or arm)*scale-pitch,0,-flare+lead*6*follow),weight)
    apply(a,5,hips*pose(right and front or rear,0,4,0,0.14*(right and tuck or follow),0),weight)
    apply(a,6,hips*pose(right and rear or front,0,-4,0,0.14*(right and follow or tuck),0),weight)
end

-- Keep the bottom of the leg above the floor while changing posture.
local function fitLeg(a,index,blended,back,inverse)
    local motor=a.joints[index].motor
    local c0,c1=motor.C0.Position,motor.C1.Position
    local bottom=math.abs(blended.UpVector.Y)
        +0.5*(math.abs(blended.RightVector.Y)+math.abs(blended.LookVector.Y))
    local aligned=CFrame.new(0,math.max(0,bottom-3-blended.Position.Y),0)*blended
    -- A raised foot and the interpolation itself can otherwise expose a
    -- corner at mid-stride. Bound the final pose as well as the target.
    local relative=inverse*aligned
    local edge=relative.Position.Z+relative.UpVector.Z
        +0.5*(math.abs(relative.RightVector.Z)+math.abs(relative.LookVector.Z))
    if edge>0.435 then
        aligned=CFrame.new(0,0,-(edge-0.435)/math.max(0.35,back.Z))*aligned
        relative=inverse*aligned
    end
    apply(a,index,CFrame.new(-c0)*relative*CFrame.new(c1),1)
end

-- The waist is the pivot of the crouch. R6 has no knees, so the trailing
-- foot sweeps back and the other foot stays under the shoulders. Do not
-- lower the shoulders independently through an upright pair of legs.
local lowReach={1.04,0.21,-0.63,-1.18,-1.54,-1.28,-0.38,0.64}
local function lowLeg(a,index,side,phase,amount,previous,chest,inverse,weight)
    local cycle=(phase/(2*math.pi))%1
    local pass=clamp(2*cycle-1,0,1)
    local i=math.floor(cycle*8)
    local reach=curve(lowReach[(i-1)%8+1],lowReach[i+1],lowReach[(i+1)%8+1],
        lowReach[(i+2)%8+1],cycle*8-i)
    local lift=sin(math.pi*pass)^2*0.12*amount
    local idle=side==1 and 0.46 or -1.06
    local extension=idle+(reach-idle)*amount
    local angle=math.asin(extension/2)
    local c,s=cos(angle),sin(angle)
    local topY=2*c+0.5*math.abs(s)+lift-3
    local hip=a.joints[index]
    local c0,c1=hip.motor.C0.Position,hip.motor.C1.Position

    -- Constrain the upper edge of each trouser leg to the back plane of
    -- the animated torso, including its thickness during axial rotation.
    local back=-chest.LookVector
    local waist=chest.Position-chest.UpVector
    local x=side*0.51+waist.X*0.55
    local halfDepth=0.5*(math.abs(back.X)+math.abs(back.Z*c-back.Y*s))
    local inset=0.42-halfDepth-back.X*(x-waist.X)-back.Y*(topY-waist.Y)
    local z=waist.Z+clamp(inset/math.max(0.35,back.Z),-0.54,0)
    local leg=CFrame.new(x,topY-c,z-s)*rot(angle,0,0)
    local start=previous*CFrame.new(c0)*hip.value*CFrame.new(-c1)
    local blended=start:Lerp(leg,weight)
    fitLeg(a,index,blended,back,inverse)
end

local function crouch(a,dt,actual)
    a.rising=0.15
    local amount=smooth(a.speed/4)
    local breath=sin(a.clock*2.25)
    local sway=sin(a.phase)*amount
    local swing=cos(a.phase)*amount
    local beat=cos(2*a.phase)*amount
    local pitch=-57-1.7*amount-1.0*beat+0.45*breath-0.75*a.drive
    local yaw=-3*swing+2*(1-amount)+2*a.turn
    local roll=1.4*sway+2*a.turn*amount
    local waist=1.57+0.016*beat+0.009*breath-0.06*a.settle
    local chest=CFrame.new(0.055*sway,waist-3,0.42)*rot(rad(pitch),rad(yaw),rad(roll))*CFrame.new(0,1,0)
    local previous=a.joints[1].value
    local weight=M.alpha(23,dt)
    apply(a,1,chest,weight)
    apply(a,2,pose(-pitch*0.85+11*a.look.Y,-yaw*0.75+28*a.look.X,-roll*0.75),weight)
    local swingArm=23*swing+6*sway+23*(1-amount)
    apply(a,3,pose(1-swingArm-pitch+breath,0,8+3*swing),weight)
    apply(a,4,pose(1+swingArm-pitch-breath,0,-8+3*swing),weight)
    local body=a.joints[1].value
    local inverse=body:Inverse()
    local feet=M.alpha(45,dt)
    local phase=a.phase+math.min(0.22,actual*0.022)
    lowLeg(a,5,1,phase,amount,previous,body,inverse,feet)
    lowLeg(a,6,-1,phase+math.pi,amount,previous,body,inverse,feet)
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
        a.rising=nil
        if not a.flying then
            a.lead=cos(a.phase+0.55)>=0 and 1 or -1
            a.launched=state=="Jumping" or state=="Vaulting" or vel.Y>3 or elapsed<0.1
            a.airTime=elapsed<0.3 and math.max(0,elapsed) or 0
            a.jumpPhase=0
            a.jumpBlend=smooth(math.max(actual,a.speed)/p.run)
            a.exchange=a.launched and state~="Vaulting" and a.jumpBlend>=0.5
            a.fallSpeed=0
            a.landing=nil
        else
            a.airTime+=dt
        end
        a.fallSpeed=math.max(a.fallSpeed,-vel.Y)
        a.settle=0
    else
        if a.flying then
            if a.exchange and a.jumpPhase>0.58 then a.lead=-a.lead end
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
        leap(a,vel.Y,dt,hunter)
    elseif low then
        crouch(a,dt,actual)
    else
        ground(a,dt,vel,p,hunter,moving)
        if a.rising then
            local body=a.joints[1].value
            local inverse=body:Inverse()
            for index=5,6 do
                local hip=a.joints[index]
                local leg=body*CFrame.new(hip.motor.C0.Position)*hip.value*CFrame.new(-hip.motor.C1.Position)
                fitLeg(a,index,leg,-body.LookVector,inverse)
            end
            a.rising-=dt
            if a.rising<=0 then a.rising=nil end
        end
    end
end
return Poses
