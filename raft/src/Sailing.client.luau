-- 4 Weeks on a Raft | 0.1.1 | Local art only. Never write the player's
-- camera, the collision floor, the water volume or the character.
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Motion = require(game:GetService("ReplicatedStorage"):WaitForChild("Motion"))
local raft = workspace:WaitForChild("Raft")
local hull = raft:WaitForChild("Hull")
local rest = hull:WaitForChild("Waterline").CFrame
local sky = workspace:WaitForChild("BlueHour")
local zenith = sky:WaitForChild("Zenith").CFrame
local compact = UIS.TouchEnabled and not UIS.KeyboardEnabled
local rng = Random.new(284)
local cf, rot, v, rgb = CFrame.new, CFrame.Angles, Vector3.new, Color3.fromRGB
local function between(a,b) return rng:NextNumber(a,b) end
local fx = Instance.new("Folder")
fx.Name = "LocalSea"
fx.Parent = workspace

local function paint(parent, shape, name, size, color, frame)
    local part = Instance.new(shape)
    part.Name = name
    part.Anchored = true
    part.CanCollide, part.CanTouch = false, false
    part.CanQuery, part.CastShadow = false, false
    part.Material = Enum.Material.SmoothPlastic
    part.Color, part.Size, part.CFrame = color, size, frame
    part.Parent = parent
    return part
end

-- The thin colored skin covers Terrain's specular highlights. The original
-- Terrain remains swimmable. All facets are horizontal for a flat print look.
local deep = rgb(22,104,177)
local mid = rgb(9,146,192)
local bay = rgb(18,184,186)
paint(fx, "Part", "Horizon", v(1060,0.05,1060), deep, cf(0,0.037,0))
local function facet(row,a,b,c)
    local ab, ac, bc = b-a,c-a,c-b
    if ab.Magnitude > ac.Magnitude and ab.Magnitude > bc.Magnitude then
        a,c = c,a
    elseif ac.Magnitude > bc.Magnitude then
        a,b = b,a
    end
    ab, ac, bc = b-a,c-a,c-b
    local right = ac:Cross(ab).Unit
    local back = bc.Unit
    local up = back:Cross(right).Unit
    local h = math.abs(ab:Dot(up))
    local function wedge(edge, target, sign)
        return paint(row.model, "WedgePart", "Facet",
            v(0.05,h,math.abs(edge:Dot(back))),deep,
            CFrame.fromMatrix((a+target)*0.5,right*sign,up,back*sign))
    end
    row.faces[#row.faces+1] = {
        left=wedge(ab,b,1), right=wedge(ac,c,-1),
        center=(a+b+c)/3, contrast=between(-0.088,0.088),
    }
end

-- Eight sections with matching first/last edges. Only whole rows move.
local lanes = {-156,-65,-29,0,29,65,156}
local edges,rows = {},{}
for i=1,8 do
    edges[i] = {}
    for j,x in ipairs(lanes) do
        edges[i][j] = v(x+between(-8,8),0.08,between(-4.6,4.6))
    end
end
for i=1,8 do
    local row = {model=Instance.new("Model"),faces={}}
    row.model.Name = "Current"
    local near,far = edges[i],edges[i%8+1]
    local half = v(0,0,9)
    for j=1,#lanes-1 do
        local a,b,c,d = near[j]-half,near[j+1]-half,far[j+1]+half,far[j]+half
        if between(0,1) < 0.5 then
            facet(row,a,b,c)
            facet(row,a,c,d)
        else
            facet(row,a,b,d)
            facet(row,b,c,d)
        end
    end
    row.origin = row.model:GetPivot()
    rows[i] = row
    row.model.Parent = fx
end

local function current(t, recolor)
    for i,row in ipairs(rows) do
        local z = Motion.row(t,i)
        row.model:PivotTo(row.origin + v(0,0,z))
        if recolor then
            for _,f in ipairs(row.faces) do
                local k = Motion.tint(f.center.X,f.center.Z+z)
                k = math.clamp(k*(1+f.contrast),0,1)
                local tone = deep:Lerp(mid,math.min(k*1.72,1)):Lerp(bay,k*k)
                f.left.Color, f.right.Color = tone, tone
            end
        end
    end
end

-- Diffuse contact color just outside the shadow of the planks.
local function disk(name,x,y,z,diameter,tint,transparency)
    local p = paint(fx,"Part",name,v(0.035,diameter,diameter),tint,cf(x,y,z)*rot(0,0,math.pi/2))
    p.Shape = Enum.PartType.Cylinder
    p.Transparency = transparency
    return p
end
local ink = rgb(5,66,99)
local shade = paint(fx,"Part","Under hull",v(16.45,0.023,16.45),ink,cf(0,0.119,0))
shade.Transparency = 0.33
for side=-1,1,2 do
    for i=-1,1 do disk("Waterline",side*6.28,0.121,i*4.86,6.16,ink,0.65) end
end

local parts, frames, foam, crests = {}, {}, {}, {}
local function moving(p)
    p.Transparency = 1
    parts[#parts+1] = p
    return #parts
end
local function block(name,x,y,z,c)
    return moving(paint(fx,"Part",name,v(x,y,z),c,cf(0,-2,0)))
end
local function bubble(diam,c)
    return moving(disk("Foam",0,-2,0,diam,c,1))
end

-- A blue wash and white scallops overlap near the logs, then break apart.
local white, mint = rgb(245,255,249),rgb(118,241,223)
local n = compact and 19 or 23
for side=-1,1,2 do
    for i=1,n do
        -- Cluster spray around off-axis knots. A few patches only have wash.
        local phase = (i+between(-0.43,0.43))/n
        local diam = between(2.05,3.4)
        foam[#foam+1] = {
            phase=phase,side=side,lane=between(-0.55,0.65),
            wash=bubble(diam,mint),
            cap=i%5~=0 and bubble(between(0.63,1.57),white) or nil,
            bead=i%3~=0 and bubble(between(0.18,0.56),white) or nil,
            offset=between(-0.93,0.36), bias=between(-0.96,0.96),
            curl=i%3==1 and bubble(between(0.48,0.92),white) or nil,
        }
    end
end

-- Short rolls of water with offset, broken highlights. Reuse every part.
local count = compact and 36 or 52
for i=1,count do
    local lane=between(-1,1)
    lane=lane*math.abs(lane)*91
    local span=between(2.0,7.1)
    local color = i%3==0 and rgb(32,149,195) or rgb(54,203,211)
    crests[i] = {
        base=block("Swell",span,0.127,between(0.48,1.33),color),
        top=block("Lip",span*between(0.34,0.71),0.069,between(0.19,0.46),
            i%3==0 and white or mint),
        tip=i%2==0 and block("Fleck",span*0.18,0.057,0.23,white) or nil,
        phase=(i-between(0.01,0.99))/count,lane=lane,speed=between(6.25,7.26),
        yaw=between(-0.32,0.32), span=span, flip=i%4<2 and -1 or 1,
    }
end

local function set(id,frame,alpha)
    frames[id] = frame
    local tr = 1-math.floor(24*alpha+0.5)/24
    if math.abs(parts[id].Transparency-tr)>0.012 then parts[id].Transparency=tr end
end
local upright = rot(0,0,math.pi/2)
local function ripples(t)
    for _,f in ipairs(foam) do
        local x,y,z,yaw,k = Motion.wake(t,f.phase,f.side,f.lane)
        local curl = math.sin(3.8*t+f.phase*27)
        local lip = x+f.side*(f.offset+0.22*curl)
        set(f.wash,cf(x,y,z)*upright,k*(0.47+0.13*curl))
        if f.cap then
            set(f.cap,cf(lip,y+0.052,z+f.bias)*upright,k*(0.84+0.14*curl))
        end
        if f.curl then
            set(f.curl,cf(lip+f.side*0.33,y+0.073,z+f.bias+0.54)*upright,k*0.91)
        end
        if f.bead then
            set(f.bead,cf(x+f.side*(1.42+f.bias*0.66),y+0.064,z+0.87+0.42*curl)*upright,k*0.87)
        end
    end
    for _,r in ipairs(crests) do
        local x,y,z,k = Motion.crest(t,r.phase,r.lane,r.speed)
        local frame = cf(x,y,z)*rot(0.112,r.yaw,0)
        set(r.base,frame,0.59*k)
        set(r.top,frame*cf(-r.span*0.09*r.flip,0.086,-0.24),k*0.83)
        if r.tip then
            set(r.tip,frame*cf(r.span*0.42*r.flip,0.088,0.1)*rot(0,0.17*r.flip,0),k*0.7)
        end
    end
    workspace:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged)
end
local lastSky,elapsed,paintTime = nil,0,1
local tickLength = compact and 1/30 or 1/60
local function animate(dt)
    elapsed = elapsed + dt
    paintTime = paintTime + dt
    if elapsed < tickLength-0.0001 then return end
    elapsed = math.max(0,elapsed-tickLength)%tickLength
    local camera=workspace.CurrentCamera
    if camera then
        local eye=camera.CFrame.Position
        if not lastSky or (eye-lastSky).Magnitude>0.09 then
            sky:PivotTo(zenith+eye)
            lastSky=eye
        end
    end
    local t=workspace:GetServerTimeNow()-1767225600
    local rise,pitch,roll=Motion.heave(t)
    hull:PivotTo(rest*cf(0,rise,0)*rot(pitch,0,roll))
    current(t,paintTime>0.17)
    if paintTime>0.17 then paintTime=0 end
    ripples(t)
end
animate(1)
RunService.RenderStepped:Connect(animate)
