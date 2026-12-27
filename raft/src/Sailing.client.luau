-- 4 Weeks on a Raft | 0.1.3 | Only the decorative hull and local effects move.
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
        s.beam.Transparency = (s.levels or fades)[level]
        s.level = level
    end
    if level>0 then
        s.a.CFrame, s.b.CFrame = frame*s.first, frame*s.last
    end
end

-- Waterline silhouettes avoid relying on transparent terrain on low quality
-- devices. They are visible only from above. Two tapered halves meet at
-- the shoulders and a hinged, forked tail moves separately.
local shadows,shadeLevels = {},{}
local ink = rgb(1,56,90)
for i=0,32 do shadeLevels[i]=NumberSequence.new(1-i/32) end
local function fish(scale,group,lag,offset)
    local function segment(length,center,back,front)
        local s = stroke("Fish shadow",length*scale,back*scale,0,ink,0,center*scale,0)
        s.beam.Width1=front*scale
        s.beam.Segments=2
        s.levels=shadeLevels
        return s
    end
    shadows[#shadows+1]={
        group=group,lag=lag,offset=offset,scale=scale,
        body=segment(1.26,-0.42,0.105,0.76),
        head=segment(0.91,0.655,0.76,0.065),
        left=segment(0.69,-0.3,0.18,0.12),
        right=segment(0.69,-0.3,0.18,0.12),
    }
end
fish(1.12,1,0,0)
fish(0.87,1,0.42,-2.1)
fish(0.93,1,0.69,1.74)
fish(0.76,1,1.04,-0.58)
fish(0.94,2,0,0)
fish(0.79,2,0.31,2.33)
fish(1.06,2,0.67,-1.5)

local function swim(t,visible)
    for _,f in ipairs(shadows) do
        local x,z,yaw,k = Motion.school(t,f.group,f.lag,f.offset)
        local beat = math.sin(t*8.4/f.scale+f.offset)
        local frame = cf(x,0.078,z)*rot(0,yaw+0.088*beat,0)
        local tail = frame*cf(-1.02*f.scale,0,0)*rot(0,0.38*beat,0)
        local alpha = k*visible*0.48
        draw(f.body,frame,alpha)
        draw(f.head,frame,alpha)
        draw(f.left,tail*rot(0,0.54,0),alpha)
        draw(f.right,tail*rot(0,-0.54,0),alpha)
    end
end

local milk, aqua, pale = rgb(243,255,247), rgb(88,218,224), rgb(181,246,243)
local foam, glints = {}, {}
local n = compact and 11 or 13
for side=-1,1,2 do
    for i=1,n do
        local length = between(0.96,2.32)
        local curl = side*between(0.48,0.94)
        foam[#foam+1] = {
            phase=(i+between(-0.37,0.37))/n, side=side, lane=between(-0.38,0.74),
            wash=stroke("Wash",length*1.39,between(1.06,1.58),curl,aqua,0,0,0),
            lip=stroke("Foam",length,between(0.4,0.78),curl,milk,-side*0.12,-0.24,0.018),
            split=i%3~=0 and stroke("Spray",length*0.56,between(0.16,0.31),
                -curl*0.5,pale,-side*between(0.36,0.81),length*0.28,0.012),
        }
    end
end

-- Alternating shallow light and deeper blue along broad, curved swells.
-- Keep the color washes faint and separate from the narrower white flickers.
local turquoise,blue = rgb(66,223,204),rgb(6,81,153)
local count = compact and 48 or 66
for i=1,count do
    local range = i%2==0 and 25 or 60
    local length = between(2.6,6.3)
    local bend = between(-0.63,0.63)
    glints[i] = {
        phase=(i-between(0.01,0.99))/count, lane=between(-range,range),
        speed=between(6.1,7.2), yaw=between(-0.37,0.37),
        swell=stroke("Swell",length*2.9,between(2.8,5.9),bend*0.67,
            i%4<2 and turquoise or blue,0.59,0,0),
        crest=stroke("Ripple",length,between(0.28,0.55),bend,pale,0,0,0.014),
        echo=i%3==0 and stroke("Glint",length*0.44,0.22,-bend,milk,0.51,length*0.32,0.019),
    }
end
origin.Parent = workspace

local function ripples(t,visible,eye,look)
    swim(t,visible)
    for _,f in ipairs(foam) do
        local x,y,z,yaw,k = Motion.wake(t,f.phase,f.side,f.lane)
        local frame = cf(x,y,z)*rot(0,yaw-math.pi/2,0)
        k = k*visible*(0.72+0.28*math.sin(t*3.7+f.phase*27))
        draw(f.wash,frame,k*0.56)
        draw(f.lip,frame,k*(0.84+0.13*math.sin(t*3+f.phase*19)))
        if f.split then draw(f.split,frame,k*0.70) end
    end
    for _,r in ipairs(glints) do
        local x,y,z,k,fade = Motion.crest(t,r.phase,r.lane,r.speed)
        -- Keep a margin larger than the half-span of the longest swell.
        -- Avoid moving attachments for patches wholly behind the camera.
        local depth = (x-eye.X)*look.X + (y-eye.Y)*look.Y + (z-eye.Z)*look.Z
        if depth < -14 or visible==0 then
            draw(r.swell,nil,0)
            draw(r.crest,nil,0)
            if r.echo then draw(r.echo,nil,0) end
        else
            local frame = cf(x,y,z)*rot(0,r.yaw,0)
            draw(r.swell,frame,(0.1*fade+0.09*k)*visible)
            draw(r.crest,frame,k*visible*0.64)
            if r.echo then draw(r.echo,frame,k*visible*0.66) end
        end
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
    ripples(t,math.clamp((eye.Y-0.1)*3,0,1),eye,camera.CFrame.LookVector)
end
animate(1)
RunService.RenderStepped:Connect(animate)
