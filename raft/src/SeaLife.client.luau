-- Small, non-interactive silhouettes for the horizon and drifting wood.
-- Reuse the same anchored parts for all passes. Nothing is replicated.
local RunService = game:GetService("RunService")
local Motion = require(game:GetService("ReplicatedStorage"):WaitForChild("Motion"))
local cf,rot,v,rgb = CFrame.new,CFrame.Angles,Vector3.new,Color3.fromRGB
local sin = math.sin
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
local birds = {}
local function gull(phase,radius,altitude,seed)
    local bird = {
        phase=phase,radius=radius,altitude=altitude,seed=seed,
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
    birds[#birds+1]=bird
end

-- A loose trio, a lower pair and a lone bird rather than a uniform ring.
gull(0,53,16,0)
gull(-0.14,58,17.7,0.95)
gull(-0.30,51,14.4,2.5)
gull(2.01,47,10.8,3.8)
gull(2.24,54,12.7,5.3)
gull(4.14,60,18.5,1.4)

local function fly(t,b)
    local x,y,z,yaw,bank,lift,tip = Motion.gull(t,b.phase,b.radius,b.altitude,b.seed)
    local base = cf(x,y,z)*rot(0,yaw,0)*rot(0.065*sin(0.48*t+b.seed+1.57),0,bank)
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

local pine, faded, wet = rgb(184,103,55),rgb(227,163,88),rgb(101,59,42)
local debris = {}
local function scrap(kind)
    local chunk = {}
    local function wood(name,size,color,offset,studs)
        local id = piece(name,size,color)
        if studs then
            parts[id].Material = Enum.Material.Plastic
            parts[id].TopSurface = Enum.SurfaceType.Studs
        end
        chunk[#chunk+1]={id=id,offset=offset}
    end
    if kind=="panel" then
        -- A corner torn off a shipping crate.
        for j=-1,1 do
            wood("Slat",v(2.63-0.28*j,0.33,0.75),j==0 and pine or faded,
                cf(-0.14*j,0,0.8*j),true)
        end
        wood("Cross brace",v(3.12,0.17,0.35),wet,cf(0,0.22,0)*rot(0,0.63,0))
    elseif kind=="fork" then
        wood("Driftwood",v(3.3,0.42,0.5),wet,cf(0,0,0))
        wood("Branch",v(1.55,0.31,0.32),pine,cf(0.5,0.09,-0.66)*rot(0,0.81,0))
        wood("Split end",v(0.39,0.34,0.39),faded,cf(-1.75,0,0))
    else
        local length = kind=="short" and 2.48 or 3.92
        local paint = kind=="short" and rgb(213,76,40) or rgb(248,221,164)
        wood("Board",v(length,0.34,0.96),pine,cf(0,0,0),true)
        wood("Broken end",v(0.45,0.31,0.38),faded,cf(length/2+0.16,0,-0.26))
        wood("Old paint",v(0.36,0.36,0.99),paint,cf(0.54-length/2,0,0))
    end
    debris[#debris+1]=chunk
end
for _,kind in ipairs({"panel","short","fork","long","short","panel","long","fork","short"}) do
    scrap(kind)
end

local function drift(t,i,chunk)
    local x,y,z,yaw,alpha = Motion.flotsam(t,i,#debris)
    local base = cf(x,y,z)*rot(0,yaw,0)*rot(0.1*sin(t*2+i),0,0.065*sin(t*2.5-i))
    local tr = math.floor((1-alpha)*32+0.5)/32
    for _,p in ipairs(chunk) do
        frames[p.id]=base*p.offset
        if parts[p.id].Transparency~=tr then parts[p.id].Transparency=tr end
    end
end

local elapsed = 0
local function update(dt)
    elapsed = elapsed+dt
    if elapsed<1/30-0.0001 then return end
    elapsed = math.max(0,elapsed-1/30)%(1/30)
    local t = workspace:GetServerTimeNow()-1767225600
    for _,b in ipairs(birds) do fly(t,b) end
    for i,chunk in ipairs(debris) do drift(t,i,chunk) end
    workspace:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged)
end
art.Parent = workspace
update(1)
RunService.RenderStepped:Connect(update)
