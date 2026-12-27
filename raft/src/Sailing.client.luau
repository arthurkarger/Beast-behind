-- 4 Weeks on a Raft | 0.1.2 | Only the decorative hull and local effects move.
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Motion = require(game:GetService("ReplicatedStorage"):WaitForChild("Motion"))
local hull = workspace:WaitForChild("Raft"):WaitForChild("Hull")
local rest = hull:WaitForChild("Waterline").CFrame
local sky = workspace:WaitForChild("BlueHour")
local zenith = sky:WaitForChild("Zenith").CFrame
local compact = UIS.TouchEnabled and not UIS.KeyboardEnabled
local rng = Random.new(284)
local cf, rot, rgb = CFrame.new, CFrame.Angles, Color3.fromRGB
local function between(a,b) return rng:NextNumber(a,b) end

-- Terrain is the only water surface. All the brush strokes share a single
-- invisible origin. Attachments are in local studs relative to sea level.
local origin = Instance.new("Part")
origin.Name = "LocalSea"
origin.Size = Vector3.new(0.2,0.2,0.2)
origin.CFrame = cf(0,0,0)
origin.Transparency = 1
origin.Anchored = true
origin.CanCollide, origin.CanTouch = false, false
origin.CanQuery, origin.CastShadow = false, false

-- Precompute soft ends. No particle textures or per-frame allocations of
-- instances / sequences. Each stroke lies flat regardless of camera pitch.
local fades = {}
for i=0,32 do
    local k = i/32
    fades[i] = NumberSequence.new({
        NumberSequenceKeypoint.new(0,1),
        NumberSequenceKeypoint.new(0.18,1-k),
        NumberSequenceKeypoint.new(0.58,1-0.88*k),
        NumberSequenceKeypoint.new(1,1),
    })
end
local flat = rot(-math.pi/2,0,0)
local function stroke(name, length, width, bend, color, offset, shift, height)
    local a,b = Instance.new("Attachment"), Instance.new("Attachment")
    a.Parent, b.Parent = origin, origin
    local beam = Instance.new("Beam")
    beam.Name = name
    beam.Attachment0, beam.Attachment1 = a,b
    beam.FaceCamera = false
    beam.Segments = 8
    beam.Width0, beam.Width1 = width, width*0.24
    beam.CurveSize0, beam.CurveSize1 = length*0.37, length*0.32
    beam.Color = ColorSequence.new(color)
    beam.LightInfluence = 0.12
    beam.TextureSpeed = 0
    beam.Transparency = fades[0]
    beam.Enabled = false
    beam.Parent = origin
    return {
        a=a, b=b, beam=beam, level=0,
        first=cf(shift-length/2,height,offset)*rot(0,bend,0)*flat,
        last=cf(shift+length/2,height,offset)*rot(0,-bend,0)*flat,
    }
end

local function draw(s,frame,alpha)
    local level = math.floor(alpha*32+0.5)
    if level ~= s.level then
        s.beam.Enabled = level>0
        s.beam.Transparency = fades[level]
        s.level = level
    end
    if level>0 then
        s.a.CFrame, s.b.CFrame = frame*s.first, frame*s.last
    end
end

local milk, aqua, pale = rgb(243,255,247), rgb(88,218,224), rgb(181,246,243)
local foam, glints = {}, {}
local n = compact and 12 or 16
for side=-1,1,2 do
    for i=1,n do
        local length = between(2.1,4.6)
        local curl = side*between(0.22,0.65)
        foam[#foam+1] = {
            phase=(i+between(-0.37,0.37))/n, side=side, lane=between(-0.38,0.74),
            wash=stroke("Wash",length*1.46,between(1.1,1.95),curl,aqua,0,0,0),
            lip=stroke("Foam",length,between(0.29,0.65),curl,milk,-side*0.12,-0.24,0.018),
            split=i%3~=0 and stroke("Spray",length*0.51,between(0.12,0.28),
                -curl*0.5,pale,-side*between(0.36,0.81),length*0.28,0.012),
        }
    end
end

local count = compact and 36 or 56
for i=1,count do
    local range = i%2==0 and 23 or 67
    local length = between(1.7,5.6)
    local bend = between(-0.38,0.38)
    glints[i] = {
        phase=(i-between(0.01,0.99))/count, lane=between(-range,range),
        speed=between(6.1,7.2), yaw=between(-0.37,0.37),
        crest=stroke("Ripple",length,between(0.14,0.4),bend,pale,0,0,0),
        echo=i%3==0 and stroke("Glint",length*0.37,0.15,-bend,milk,0.35,length*0.32,0),
    }
end
origin.Parent = workspace

local function ripples(t,visible)
    for _,f in ipairs(foam) do
        local x,y,z,yaw,k = Motion.wake(t,f.phase,f.side,f.lane)
        local frame = cf(x,y,z)*rot(0,yaw-math.pi/2,0)
        k = k*visible
        draw(f.wash,frame,k*0.50)
        draw(f.lip,frame,k*(0.73+0.13*math.sin(t*3+f.phase*19)))
        if f.split then draw(f.split,frame,k*0.70) end
    end
    for _,r in ipairs(glints) do
        local x,y,z,k = Motion.crest(t,r.phase,r.lane,r.speed)
        local frame = cf(x,y,z)*rot(0,r.yaw,0)
        draw(r.crest,frame,k*visible*0.54)
        if r.echo then draw(r.echo,frame,k*visible*0.66) end
    end
end

local lastSky,elapsed = nil,0
local tickLength = compact and 1/30 or 1/60
local function animate(dt)
    local camera = workspace.CurrentCamera
    if not camera then return end
    local eye = camera.CFrame.Position
    if not lastSky or (eye-lastSky).Magnitude>0.025 then
        sky:PivotTo(zenith+eye)
        lastSky=eye
    end
    elapsed = elapsed + dt
    if elapsed < tickLength-0.0001 then return end
    elapsed = math.max(0,elapsed-tickLength)%tickLength
    local t=workspace:GetServerTimeNow()-1767225600
    local rise,pitch,roll=Motion.heave(t)
    hull:PivotTo(rest*cf(0,rise,0)*rot(pitch,0,roll))
    ripples(t,math.clamp((eye.Y-0.1)*3,0,1))
end
animate(1)
RunService.RenderStepped:Connect(animate)
