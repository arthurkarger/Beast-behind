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

    local air=sin(a.clock*(hunter and 2.05 or 2.6))
    local shift=sin(a.clock*1.32)
    local swing=(cos(a.phase)*0.94+cos(a.phase*3)*0.06)*moving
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
        roll=push*(2.5+run)+bank*12+shift*0.65
        y=air*0.025+bounce*(0.05+run*0.065)-impact*0.36
        armR=-swing*(25+26*run)+run*18+air*2+push*4
        armL=swing*(25+26*run)+run*18-shift*2-push*4
        legR=swing*(26+18*run)-pitch*0.68
        legL=-swing*(26+18*run)-pitch*0.68
        spread=4+run*5
    end
    if airborne then
        local climb=clamp(vel.Y/M.JumpPower,0,1)
        local falling=clamp(-vel.Y/45,0,1)
        local rise=clamp(1-elapsed/0.14,0,1)
        local tuck=1-clamp(math.abs(vel.Y)/42,0,1)
        local effort=hunter and 0.73 or 1
        pitch=-4-moving*6-run*5-rise*9+falling*4
        yaw=bank*8+moving*(hunter and -8 or 10)
        roll=bank*7
        y=0.08*tuck-0.08*rise
        spread=8+effort*(13*climb+31*falling+15*tuck)
        armR=effort*(28*climb+15*tuck-moving*(32+18*run))+7
        armL=effort*(28*climb+15*tuck+moving*(28+21*run))-6
        legR=effort*(16*climb+25*tuck+moving*(24+14*run)-12*falling)
        legL=effort*(10*tuck-9*climb-moving*(15+9*run))
    elseif low then
        pitch,yaw,roll,y=-42+1.5*air+2*bounce,8*swing,bank*5,-0.9+bounce*0.055
        armR,armL,spread=63-17*swing+air,55+17*swing,10
        legR,legL=6+16*swing,7-16*swing
    end
    local lift=math.max(0,push)*0.13*run
    a.bob=airborne and 0 or bounce*(0.55+0.45*run)
    apply(a,1,pose(pitch,yaw,roll,0.035*push,y,low and 0.15 or 0),alpha)
    apply(a,2,pose(-pitch*0.68+a.look.Y*19,-yaw*0.6+a.look.X*37,-roll*0.56),alpha)
    apply(a,3,pose(armR,0,spread+impact*13),alpha)
    apply(a,4,pose(armL,0,-spread-impact*13),alpha)
    apply(a,5,pose(legR,-yaw*0.6,-roll*0.45,0,lift,0),alpha)
    apply(a,6,pose(legL,-yaw*0.6,-roll*0.45,0,math.max(0,-push)*0.13*run,0),alpha)
end
return Poses
