-- 4 Weeks on a Raft | 0.1.6. Leave all open water to native Terrain.
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Motion = require(game:GetService("ReplicatedStorage"):WaitForChild("Motion"))
local sea = workspace.Terrain
local hull = workspace:WaitForChild("Raft"):WaitForChild("Hull")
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

-- Everything below is local VFX on the existing invisible spray origin.
-- The water, sky, swimmers and solid deck need no extra surfaces.
local rgb,v = Color3.fromRGB,Vector3.new
local point,sequence = NumberSequenceKeypoint.new,NumberSequence.new
local rng = Random.new()
local function random(a,b) return rng:NextNumber(a,b) end
local mist = "rbxasset://textures/particles/smoke_main.dds"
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
-- Only the spray leaves the moving point of contact and follows gravity.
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

-- Asymmetric, overlapping color washes. The blue between them is
-- native water. Vary both the tint and the envelope in each area.
local colors = {
    {rgb(15,218,208),rgb(14,193,220)}, -- turquoise
    {rgb(10,70,163),rgb(10,89,190)},  -- deeper blue
    {rgb(52,236,215),rgb(22,209,213)}, -- sunlit aqua
}
local washes = {}
local function wash(x,z,width,tone,alpha)
    local a = anchor("Water tint")
    local life = random(5.3,7.4)
    local palette = colors[tone]
    local e = emitter(a,"Current",mist,palette[1],palette[2],life)
    e.Size = sequence({point(0,width*0.83),point(0.62,width),point(1,width*1.08)})
    e.Transparency = sequence({
        point(0,1),point(0.23,1-alpha*0.53),point(0.5,1-alpha),
        point(0.73,1-alpha*0.51),point(1,1),
    })
    e.RotSpeed = NumberRange.new(-3,3)
    washes[#washes+1]={x=x,z=z,a=a,e=e,interval=life/2,
        nextTime=random(0,0.74),phase=random(0,6.28)}
end
wash(-28,-18,39,1,0.54)
wash(-10,-13,32,3,0.54)
wash( 12,-21,38,2,0.48)
wash( 26,-12,34,2,0.41)
wash(-22,  3,30,2,0.41)
wash( 13, -2,29,1,0.56)
wash( 25,  9,37,1,0.48)
wash(-10, 17,40,1,0.52)
wash(  7, 14,29,3,0.49)
wash(-41, 26,42,2,0.49)
wash( 14, 39,44,2,0.51)
wash(-34,-53,47,2,0.42)
wash(  6,-49,39,1,0.40)
wash( 46,-29,46,1,0.39)
wash( 50, 17,48,2,0.44)
wash(-55, -3,48,1,0.38)

-- Brief, broken highlights on crests. No bands sliding across the sea.
local flash = anchor("Crest")
local shine = emitter(flash,"Sun flecks",specks,rgb(243,255,252),rgb(117,239,255),0.63)
shine.LockedToPart = false
shine.Rotation = NumberRange.new(-18,18)
shine.Squash = sequence(-0.56)
shine.Size = sequence({point(0,1.2),point(0.38,2.3,0.54),point(1,1.35)})
shine.Transparency = sequence({point(0,1),point(0.26,0.25),point(0.55,0.42),point(1,1)})
local nextShine,nextWash = 0,0
local function surfaceEffects(t)
    if t>=nextWash then
        nextWash=t+1/15
        for _,w in ipairs(washes) do
            local x = w.x+3.5*math.sin(0.34*t+w.phase)
            local z = w.z+4.6*math.sin(0.25*t-w.phase)
            w.a.Position=v(x,0.085,z)
            if t>=w.nextTime then
                w.e:Emit(1)
                w.nextTime=t+w.interval
            end
        end
    end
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

-- Each little patch of froth is released into the current and fades on
-- the next wave. Reuse a fixed pool, including on touch devices.
local patches = {}
for i=1,18 do
    local a = anchor("Wash")
    local foam = emitter(a,"Foam",mist,rgb(255,255,248),rgb(61,225,228),0.89)
    foam.Size = sequence({point(0,0.55),point(0.22,1.46,0.29),point(1,2.3,0.4)})
    foam.Transparency = sequence({point(0,0.56),point(0.14,0.12),point(0.55,0.45),point(1,1)})
    foam.Squash = sequence(-0.16)
    local lace = emitter(a,"Whitewater",specks,rgb(255,255,248),rgb(174,249,249),0.72)
    lace.Size = sequence({point(0,0.88),point(0.26,1.98,0.31),point(1,2.53)})
    lace.Transparency = sequence({point(0,0.19),point(0.35,0.04),point(1,1)})
    lace.RotSpeed = NumberRange.new(-37,37)
    patches[i]={a=a,foam=foam,lace=lace}
end

local nozzle = anchor("Hull spray")
local drops = emitter(nozzle,"Droplets",specks,rgb(255,255,246),rgb(177,248,254),0.43)
drops.LockedToPart = false
drops.Orientation = Enum.ParticleOrientation.FacingCameraWorldUp
drops.Lifetime = NumberRange.new(0.26,0.48)
drops.Speed = NumberRange.new(3.9,6.7)
drops.Drag = 0.35
drops.SpreadAngle = Vector2.new(26,42)
drops.Acceleration = v(0,-18,1.6)
drops.Size = sequence({point(0,0.58),point(0.24,1.14,0.3),point(1,0.54)})
drops.Transparency = sequence({point(0,0.07),point(0.46,0.18),point(1,1)})
origin.Parent = workspace

local contacts = {}
for side=-1,1,2 do
    for _,z in ipairs({-6.45,-1.7,5.9}) do
        contacts[#contacts+1]={side=side,z=z,nextBurst=random(0,0.23)}
    end
end

local function release(t,x,y,z,side,strong)
    for _,p in ipairs(patches) do
        if not p.born then
            p.born,p.x,p.z = t,x,z
            p.outward = side*random(0.85,2.35)
            p.speed = random(4.4,6.5)
            p.a.Position = v(x,y+0.075,z)
            p.foam:Emit(strong and 2 or 1)
            p.lace:Emit(strong and 3 or 2)
            break
        end
    end
    if strong then
        nozzle.CFrame = cf(x,y+0.12,z)*rot(0,side*random(0.38,0.8),0)*rot(0.91,0,0)
        drops:Emit(3)
    end
end

local submerged = false
local function updateEffects(t,eye,h,pitch,roll)
    local clearance = eye.Y-Motion.surface(t,eye.X,eye.Z)
    if clearance < (submerged and 0.34 or 0.15) then
        if not submerged then
            for _,e in ipairs(emitters) do e:Clear() end
            for _,p in ipairs(patches) do p.born=nil end
        end
        submerged=true
        return
    end
    if submerged then
        for _,w in ipairs(washes) do w.nextTime=t+random(0,0.65) end
    end
    submerged=false
    surfaceEffects(t)
    for _,p in ipairs(patches) do
        if p.born then
            local age=t-p.born
            if age>=0.9 then
                p.born=nil
            else
                local x=p.x+p.outward*age*(1-0.32*age)
                local z=p.z+p.speed*age
                local y=Motion.surface(t,center.X+x,center.Z+z)
                p.a.Position=v(x,y+0.075,z)
            end
        end
    end
    for _,c in ipairs(contacts) do
        if t>=c.nextBurst then
            local x,z=c.side*random(8.58,8.94),c.z+random(-0.7,0.7)
            local y=Motion.surface(t,center.X+x,center.Z+z)
            local rise=(y-Motion.surface(t-0.12,center.X+x,center.Z+z))/0.12
            local pressure=y-(h+roll*x-pitch*z)+0.38*rise
            if pressure>0.025 or (c.z<0 and pressure>-0.09) then
                release(t,x,y,z,c.side,pressure>0.18 and rise>0.13)
                c.nextBurst=t+random(0.18,0.42)
            else
                c.nextBurst=t+random(0.08,0.17)
            end
        end
    end
end

local lastEye
local function animate()
    local camera = workspace.CurrentCamera
    if not camera then return end
    local eye = camera.CFrame.Position
    if not lastEye or (eye-lastEye).Magnitude>0.025 then
        sky:PivotTo(skyRest+eye)
        lastEye = eye
    end
    local t = time()-start
    local h,pitch,roll = Motion.heave(t,center.X,center.Z)
    hull:PivotTo(rest*cf(0,h,0)*rot(pitch,0,roll))
    updateEffects(t,eye,h,pitch,roll)
end
animate()
RunService.RenderStepped:Connect(animate)
