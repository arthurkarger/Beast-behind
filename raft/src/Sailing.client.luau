-- DON'T SINK! | 0.9.0. Leave all open water to native Terrain.
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Motion = require(game:GetService("ReplicatedStorage"):WaitForChild("Motion"))
local sea = workspace.Terrain
local hull = workspace:WaitForChild("Raft"):WaitForChild("Hull")
local deck=hull.Parent:WaitForChild("Deck")
local rest = hull:WaitForChild("Waterline").CFrame
local center = rest.Position
local sky = workspace:WaitForChild("BlueHour")
local zenith = sky:WaitForChild("Zenith").CFrame
local cf,rot = CFrame.new,CFrame.Angles
local start = Motion.start(sea)

-- Put the painted sun in the direction of the light on the deck and sea.
local light = Lighting:GetSunDirection()
local skyRest = zenith*rot(0,math.atan2(-light.X,-light.Z),0)
local panel = sky:WaitForChild("Sky panel 4")
local sun = panel:WaitForChild("Paint"):WaitForChild("Sun")
local horizontal = math.sqrt(light.X^2+light.Z^2)
local elevation = math.abs(panel.Position.Z)*light.Y/math.max(0.01,horizontal)
local fraction = math.clamp(1-elevation/panel.Size.Y,0.065,0.935)
sun.Position = UDim2.fromScale(0.5-sun.Size.X.Scale/2,fraction-sun.Size.Y.Scale/2)

-- The existing invisible origin carries the open-water effects.
-- The water, sky, swimmers and solid deck need no extra surfaces.
local rgb,v = Color3.fromRGB,Vector3.new
local point,sequence = NumberSequenceKeypoint.new,NumberSequence.new
local rng = Random.new()
local function random(a,b) return rng:NextNumber(a,b) end
local specks = "rbxasset://textures/particles/fire_sparks_main.dds"
local origin = Instance.new("Part")
origin.Name = "SprayOrigin"
origin.Size = v(0.2,0.2,0.2)
origin.CFrame = rest
origin.Transparency = 1
origin.Anchored = true
origin.CanCollide,origin.CanTouch = false,false
origin.CanQuery,origin.CastShadow = false,false
local emitters = {}

local function anchor(name)
    local a = Instance.new("Attachment")
    a.Name = name
    a.Parent = origin
    return a
end

-- A tiny upward velocity orients flat particles parallel to the water.
local function emitter(a,name,texture,first,last,life)
    local e = Instance.new("ParticleEmitter")
    e.Name,e.Texture = name,texture
    e.Enabled,e.Rate = false,0
    e.LockedToPart = true
    e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
    e.EmissionDirection = Enum.NormalId.Top
    e.Speed = NumberRange.new(0.016)
    e.SpreadAngle = Vector2.new(0,0)
    e.Rotation = NumberRange.new(-180,180)
    e.Lifetime = NumberRange.new(life)
    e.Color = ColorSequence.new(first,last)
    e.LightInfluence,e.LightEmission = 0.06,0
    e.Parent = a
    emitters[#emitters+1]=e
    return e
end

-- Soft, elongated currents. Neighbouring strokes overlap at different
-- angles and phases so their contours never form individual round spots.
local currents={}
local tones={
    {rgb(6,225,208),rgb(10,194,216)},
    {rgb(4,49,139),rgb(8,74,172)},
    {rgb(65,240,216),rgb(14,210,213)}
}
local function current(x,z,width,angle,tone,opacity)
    local a=anchor("Water tint")
    local life=6.4+#currents%4*.43
    local e=emitter(a,"Current","rbxasset://textures/particles/smoke_main.dds",
        tones[tone][1],tones[tone][2],life)
    e.Rotation=NumberRange.new(angle-3,angle+3)
    e.Squash=sequence(-.68)
    e.Size=sequence(width)
    e.Transparency=sequence({point(0,1),point(.24,1-opacity*.45),
        point(.5,1-opacity),point(.76,1-opacity*.55),point(1,1)})
    currents[#currents+1]={a=a,e=e,x=x,z=z,phase=#currents*2.4,
        nextTime=(#currents%5)*.16,interval=life*.5}
end
current(-37,-31,35,19,1,.37)
current(-16,-20,31,31,3,.35)
current(-33,-11,28,9,1,.28)
current(17,-33,36,-15,2,.38)
current(36,-19,34,-27,2,.32)
current(-27,6,36,-21,2,.43)
current(-46,18,31,-8,2,.28)
current(14,-4,29,24,1,.41)
current(33,7,34,11,3,.33)
current(48,17,36,26,1,.28)
current(-15,22,38,14,1,.4)
current(1,16,28,27,3,.28)
current(-35,35,32,33,1,.32)
current(15,39,40,-9,2,.39)
current(0,-54,41,8,1,.31)
local nextTint=0
local function tint(t)
    if t<nextTint then return end
    nextTint=t+.067
    for _,c in ipairs(currents) do
        c.a.Position=v(c.x+2.5*math.sin(.14*t+c.phase),.038,
            c.z+3.6*math.sin(.22*t+c.phase))
        if t>=c.nextTime then
            c.e:Emit(1)
            c.nextTime=t+c.interval
        end
    end
end

-- Brief, broken highlights on crests. No bands sliding across the sea.
local flash = anchor("Crest")
local shine = emitter(flash,"Sun flecks",specks,rgb(243,255,252),rgb(117,239,255),0.63)
shine.LockedToPart = false
shine.Rotation = NumberRange.new(-18,18)
shine.Squash = sequence(-0.56)
shine.Size = sequence({point(0,1.2),point(0.38,2.3,0.54),point(1,1.35)})
shine.Transparency = sequence({point(0,1),point(0.26,0.25),point(0.55,0.42),point(1,1)})
local nextShine = 0
local function surfaceEffects(t)
    if t<nextShine then return end
    nextShine=t+random(0.07,0.16)
    for _=1,6 do
        local x,z = random(-43,43),random(-47,47)
        local y = Motion.surface(t,center.X+x,center.Z+z)
        if y>0.14 and (math.abs(x)>10 or math.abs(z)>10) then
            flash.Position=v(x,y+0.042,z)
            shine:Emit(1)
            break
        end
    end
end

-- The splash has no surface sprite. Each burst fans out from one point
-- just outside a barrel, then leaves the moving hull completely.
origin.Parent = workspace
local spray = Instance.new("Folder")
spray.Name = "HullSplash"
local sprayRng = Random.new()
local function jitter(a,b) return sprayRng:NextNumber(a,b) end
local white,ice,aqua = rgb(255,255,255),rgb(194,251,255),rgb(105,226,255)
-- Three reusable fans per side. Even the longest drop with its launch
-- delay finishes before the same fan is needed again (3 * 0.24 s).
local fans = {}
for i=1,6 do
    local fan = {}
    for j=1,5 do
        local p = Instance.new("Part")
        p.Name = "SplashDrop"
        p.Size = v(1,1,1)
        p.Anchored = true
        p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow = false,false,false,false
        p.Transparency = 1
        p.Color = j==2 and aqua or (j==4 and ice or white)
        p.Material = j==3 and Enum.Material.Neon or Enum.Material.SmoothPlastic
        local mesh = Instance.new("SpecialMesh")
        mesh.MeshType = Enum.MeshType.Sphere
        mesh.Parent = p
        p.Parent = spray
        fan[j] = {part=p,mesh=mesh}
    end
    fans[i]=fan
end
spray.Parent = workspace
local tide=require(game:GetService("ReplicatedStorage"):WaitForChild("TideView"))(Motion,spray)

local function launch(d,t,x,z,dx,dz,height,width)
    d.start,d.x,d.z,d.dx,d.dz = t,x,z,dx,dz
    d.height,d.width = height,width
    d.life = math.min(0.62,math.sqrt(height/5))
    -- Sample the water at takeoff and landing only. A free arc between
    -- the two keeps drops in the air even if the wave falls away.
    d.y = Motion.surface(t,x,z)+0.085
    d.dy = Motion.surface(t+d.life,x+dx,z+dz)-d.y
end

local function drawDrop(d,t)
    if not d.start or t<d.start then return end
    local u = (t-d.start)/d.life
    if u>=1 then
        d.part.Transparency=1
        d.start=nil
        return
    end
    local y = d.y+d.dy*u+4*d.height*u*(1-u)
    local pos = v(d.x+d.dx*u,y,d.z+d.dz*u)
    local tangent = v(d.dx,d.dy+4*d.height*(1-2*u),d.dz)
    -- Long on takeoff, round at the crest, then shrink into the water.
    local stretch = 1+0.94*(1-2*u)^2
    local w = d.width*(0.55+0.45*math.min(1,u*7))*(1-math.max(0,(u-0.56)/0.44)^2)
    d.mesh.Scale = v(w,w,w*stretch)
    d.part.CFrame = CFrame.lookAt(pos,pos+tangent)
    if d.part.Transparency~=0 then d.part.Transparency=0 end
end

local sides = {
    {sign=-1,first=1,slot=0,nextTime=0},
    {sign=1,first=4,slot=0,nextTime=0.14},
}
local function burst(s,t)
    local side = s.sign
    local fan = fans[s.first+s.slot]
    s.slot = (s.slot+1)%3
    local x = center.X+side*jitter(8.83,9.01)
    local z = center.Z+jitter(-6.4,5.7)
    local rise = (Motion.surface(t,x,z)-Motion.surface(t-0.12,x,z))/0.12
    local strength = math.clamp(jitter(0.14,0.75)+rise*0.72,0,1)
    local h = (0.94+0.92*strength)*(1+.32*(Motion.storm or 0))
    local w = jitter(0.32,0.39)+0.07*strength
    local out = side*jitter(1.03,1.72)
    local aft = jitter(2.15,3.08)
    -- One big white stroke, a lower blue one and smaller broken tips.
    launch(fan[1],t,x,z,out,aft,h,w)
    launch(fan[2],t+0.028,x,z,out*1.43,aft*0.51,h*0.58,w*0.79)
    launch(fan[3],t+0.055,x,z,out*0.42,aft*0.87,h*0.48,w*0.46)
    launch(fan[4],t+0.016,x,z,out*1.75,aft*0.82,h*0.86,w*0.48)
    if strength>0.52 then
        launch(fan[5],t+0.074,x,z,out*0.83,aft*0.28,h*0.39,w*0.38)
    end
    s.nextTime=t+(jitter(0.31,0.51)-0.07*strength)/(math.max(.08,Motion.throttle or 1)*(1+.34*(Motion.storm or 0)))
end

local submerged = false
local function updateEffects(t,eye)
    local clearance = eye.Y-Motion.surface(t,eye.X,eye.Z)
    if clearance < (submerged and 0.34 or 0.15) then
        if not submerged then
            for _,e in ipairs(emitters) do e:Clear() end
            for _,fan in ipairs(fans) do
                for _,d in ipairs(fan) do
                    d.part.Transparency=1
                    d.start=nil
                end
            end
        end
        submerged=true
        return
    end
    if submerged then
        for _,c in ipairs(currents) do c.nextTime=t end
        sides[1].nextTime,sides[2].nextTime=t,t+0.14
    end
    submerged=false
    tint(t)
    surfaceEffects(t)
    for _,s in ipairs(sides) do if (Motion.throttle or 1)>.06 and t>=s.nextTime then burst(s,t) end end
    for _,fan in ipairs(fans) do
        for _,d in ipairs(fan) do drawDrop(d,t) end
    end
end

local lastEye,lastYaw
local panorama=1
local function animate()
    local camera = workspace.CurrentCamera
    if not camera then return end
    local eye = camera.CFrame.Position
    local desired=Motion.travelRange and math.max(1,math.ceil(Motion.travelRange/140)) or 1
    if Motion.coast then desired=math.max(2,desired) end
    if desired~=panorama then
        sky:ScaleTo(desired)
        panorama=desired
        lastYaw=nil
    end
    if Motion.skyYaw and Motion.skyYaw~=lastYaw then
        lastYaw=Motion.skyYaw
        skyRest=zenith*rot(0,lastYaw,0)+v(0,zenith.Position.Y*(panorama-1),0)
        lastEye=nil
    end
    if not lastEye or (eye-lastEye).Magnitude>0.025 then
        sky:PivotTo(skyRest+eye)
        lastEye = eye
    end
    local t = time()-start
    local pos=deck.Position
    if center.Z~=pos.Z or center.X~=pos.X then
        rest=cf(pos.X,0,pos.Z)
        center=rest.Position
        origin.CFrame=rest
    end
    local h,pitch,roll = Motion.heave(t,center.X,center.Z)
    hull:PivotTo(rest*cf(0,h-(deck:GetAttribute("Submersion") or 0),0)*rot(pitch,0,roll))
    updateEffects(t,eye)
    tide(t,eye,center)
end
animate()
RunService.RenderStepped:Connect(animate)
