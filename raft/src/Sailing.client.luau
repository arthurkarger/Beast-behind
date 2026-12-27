-- 4 Weeks on a Raft | 0.1.4. Leave all open water to native Terrain.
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

-- World-space foam: small packets peel off the pontoons as a crest
-- rises against them. No attached streaks, no animated surface geometry.
local rng = Random.new()
local origin = Instance.new("Part")
origin.Name = "SprayOrigin"
origin.Size = Vector3.new(0.2,0.2,0.2)
origin.CFrame = rest
origin.Transparency = 1
origin.Anchored = true
origin.CanCollide,origin.CanTouch = false,false
origin.CanQuery,origin.CastShadow = false,false

local function spray(attachment,flecks)
    local e = Instance.new("ParticleEmitter")
    e.Name = flecks and "Droplets" or "Foam"
    e.Enabled = false
    e.Rate = 0
    e.LockedToPart = false
    e.VelocityInheritance = 0
    e.Texture = flecks and "rbxasset://textures/particles/fire_sparks_main.dds"
        or "rbxasset://textures/particles/smoke_main.dds"
    e.Color = ColorSequence.new(Color3.fromRGB(247,255,249),Color3.fromRGB(120,225,235))
    e.LightInfluence = 0.16
    e.LightEmission = 0
    e.Lifetime = flecks and NumberRange.new(0.22,0.4) or NumberRange.new(0.39,0.78)
    e.Speed = NumberRange.new(3.6,5.9)
    e.Drag = 0.34
    e.SpreadAngle = flecks and Vector2.new(22,38) or Vector2.new(6,22)
    e.Acceleration = Vector3.new(0,flecks and -10 or -1.7,0)
    e.Rotation = NumberRange.new(-14,14)
    e.RotSpeed = NumberRange.new(-21,21)
    e.Squash = NumberSequence.new(flecks and -0.08 or -0.52)
    e.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0,0.42),
        NumberSequenceKeypoint.new(0.25,flecks and 0.88 or 1.12,0.19),
        NumberSequenceKeypoint.new(1,flecks and 0.58 or 1.54),
    })
    e.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0,1),
        NumberSequenceKeypoint.new(0.13,flecks and 0.07 or 0.26),
        NumberSequenceKeypoint.new(0.5,0.55),
        NumberSequenceKeypoint.new(1,1),
    })
    e.Parent = attachment
    return e
end

local contacts = {}
for side=-1,1,2 do
    for _,z in ipairs({-6.35,-1.2,5.75}) do
        local anchor = Instance.new("Attachment")
        anchor.Name = "Water contact"
        anchor.Parent = origin
        contacts[#contacts+1] = {
            x=side*8.68,z=z,side=side,nextBurst=0,anchor=anchor,
            foam=spray(anchor,false),drops=spray(anchor,true),
        }
    end
end
origin.Parent = workspace

local submerged = false
local function contactFoam(t,eye,h,pitch,roll)
    local under = eye.Y < Motion.surface(t,eye.X,eye.Z)+0.05
    if under and not submerged then
        for _,point in ipairs(contacts) do
            point.foam:Clear()
            point.drops:Clear()
        end
    end
    submerged = under
    if under then return end
    for _,point in ipairs(contacts) do
        if t>=point.nextBurst then
            local x,z = point.x,point.z+rng:NextNumber(-0.76,0.76)
            local y = Motion.surface(t,center.X+x,center.Z+z)
            local rise = (y-Motion.surface(t-0.12,center.X+x,center.Z+z))/0.12
            local pressure = y-(h+roll*x-pitch*z) + 0.38*rise
            if pressure>0.035 or (point.z<0 and pressure>-0.075) then
                local yaw = point.side*rng:NextNumber(0.14,0.48)
                point.anchor.CFrame = cf(x,y+0.055,z)*rot(0,yaw,0)*rot(1.47,0,0)
                point.foam:Emit(pressure>0.18 and 3 or 2)
                if rise>0.16 then point.drops:Emit(2) end
                point.nextBurst = t+rng:NextNumber(0.19,0.51)
            else
                point.nextBurst = t+rng:NextNumber(0.09,0.19)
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
    contactFoam(t,eye,h,pitch,roll)
end
animate()
RunService.RenderStepped:Connect(animate)
