-- Small, non-interactive silhouettes for the horizon and the water below.
-- Reuse the same anchored parts for all passes. Nothing is replicated.
local RunService = game:GetService("RunService")
local Motion = require(game:GetService("ReplicatedStorage"):WaitForChild("Motion"))
local cf,rot,v,rgb = CFrame.new,CFrame.Angles,Vector3.new,Color3.fromRGB
local sin = math.sin
local deck = workspace:WaitForChild("Raft"):WaitForChild("Deck")
local center=deck.Position
local start = Motion.start(workspace.Terrain)
local art = Instance.new("Folder")
art.Name = "SeaLife"
local parts,frames = {},{}

local function piece(name, size, tint)
    local p = Instance.new("Part")
    p.Name = name
    p.Size = size
    p.Anchored = true
    p.CanCollide, p.CanTouch = false,false
    p.CanQuery, p.CastShadow = false,false
    p.Color, p.Material = tint,Enum.Material.SmoothPlastic
    p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
    p.Parent = art
    parts[#parts+1] = p
    return #parts
end

local ivory, silver, ink = rgb(255,249,225),rgb(176,196,212),rgb(54,69,89)
local function fade(first,last,alpha)
    local tr = math.floor((1-math.clamp(alpha,0,1))*48+0.5)/48
    for id=first,last do
        if parts[id].Transparency~=tr then parts[id].Transparency=tr end
    end
end

local birds = {}
for i=1,3 do
    local bird = {
        first=#parts+1,
        body=piece("Gull",v(0.43,0.39,1.19),ivory),
        head=piece("Head",v(0.39,0.4,0.44),ivory),
        bill=piece("Bill",v(0.22,0.15,0.35),rgb(252,166,51)),
        tail=piece("Tail",v(0.62,0.12,0.58),silver),
        wings={},
    }
    for side=-1,1,2 do
        bird.wings[side]={
            arm=piece("Wing",v(1.04,0.16,0.59),ivory),
            wrist=piece("Feathers",v(0.84,0.13,0.43),silver),
            tip=piece("Wingtips",v(0.45,0.12,0.32),ink),
        }
    end
    bird.last=#parts
    birds[i]=bird
end

local function fly(t,i,b,eye)
    local x,y,z,yaw,pitch,bank,lift,tip,alpha = Motion.gull(t,i)
    local base = cf(center.X+x,y,center.Z+z)*rot(0,yaw,0)*rot(pitch,0,bank)
    -- Avoid slicing distant wings through the painted sky when swimming.
    fade(b.first,b.last,alpha*math.clamp((146-(base.Position-eye).Magnitude)/22,0,1))
    frames[b.body] = base
    frames[b.head] = base*cf(0,0.16,-0.56)
    frames[b.bill] = base*cf(0,0.11,-0.9)
    frames[b.tail] = base*cf(0,0.05,0.73)*rot(-0.14,0,0)
    for side=-1,1,2 do
        local wing = b.wings[side]
        local root = base*cf(side*0.14,0.06,-0.09)*rot(0,0,side*lift)
        local elbow = root*cf(side*0.99,0,0)*rot(0,-side*0.29,side*tip)
        frames[wing.arm] = root*cf(side*0.51,0,0)
        frames[wing.wrist] = elbow*cf(side*0.4,0,0)
        frames[wing.tip] = elbow*cf(side*1,0,0.05)*rot(0,-side*0.2,0)
    end
end

-- The school lives below the native surface. Its depth and the viewing
-- angle determine how much of each silhouette is visible through the water.
local school = {}
for i,scale in ipairs({1.05,0.84,0.93,0.70}) do
    local function fishPart(name,x,y,z,tint)
        return piece(name,v(x,y,z)*scale,tint)
    end
    local back,fin = rgb(17,68,85),rgb(21,88,103)
    local f = {
        scale=scale,
        body=fishPart("Fish",1.68,0.51,0.65,back),
        tail=fishPart("Tail base",0.66,0.23,0.32,back),
    }
    local oval=Instance.new("SpecialMesh")
    oval.MeshType=Enum.MeshType.Sphere
    oval.Parent=parts[f.body]
    for side=-1,1,2 do
        f[side]={
            blade=fishPart("Fin",0.5,0.08,0.19,fin),
            fork=fishPart("Fork",0.57,0.12,0.22,back),
        }
    end
    f.last=#parts
    school[i]=f
end

local function swim(t,clock,i,f)
    local dx,dz,yaw,depth,alpha = Motion.school(clock,i)
    local x,z = center.X+dx,center.Z+dz
    local y = Motion.surface(t,x,z)-depth
    local scale=f.scale
    local beat = sin(clock*7.4/scale+i)
    local base = cf(x,y,z)*rot(0,yaw+0.065*beat,0)
    local tail = base*cf(-0.58*scale,0,0)*rot(0,0.37*beat,0)
    fade(f.body,f.last,alpha)
    frames[f.body]=base
    frames[f.tail]=tail*cf(-0.29*scale,0,0)
    for side=-1,1,2 do
        frames[f[side].blade]=base*cf(0.08*scale,0,side*0.37*scale)*rot(0,side*0.65,0)
        frames[f[side].fork]=tail*cf(-0.56*scale,0,0)*rot(0,side*0.55,0)*cf(-0.22*scale,0,0)
    end
end

local elapsed = 0
local function update(dt)
    elapsed=elapsed+dt
    if elapsed<1/30-0.0001 then return end
    elapsed=math.max(0,elapsed-1/30)%(1/30)
    local t = time()-start
    local clock = workspace:GetServerTimeNow()-1767225600
    local camera = workspace.CurrentCamera
    center=deck.Position
    local eye = camera and camera.CFrame.Position or center
    for i,b in ipairs(birds) do fly(t,i,b,eye) end
    for i,f in ipairs(school) do swim(t,clock,i,f) end
    workspace:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged)
end
art.Parent = workspace
update(1)
RunService.RenderStepped:Connect(update)
