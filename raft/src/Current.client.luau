-- Current in the reference frame of the stationary raft. The owner of
-- each character runs this alongside the standard Roblox swim controller.
local player = game:GetService("Players").LocalPlayer
local RunService = game:GetService("RunService")
local deck = workspace:WaitForChild("Raft"):WaitForChild("Deck")
local Motion=require(game:GetService("ReplicatedStorage"):WaitForChild("Motion"))
require(game:GetService("ReplicatedStorage"):WaitForChild("Coast")).bind(deck,RunService)
local flowSpeed = 4.6 -- roughly the speed of the passing planks, in studs/s
local empty={}
local anchor,drive
local elapsed = 0

local function detach()
    if drive then
        drive:Destroy()
        anchor:Destroy()
        drive,anchor = nil,nil
    end
    elapsed = 0
end

local function attach(root)
    anchor = Instance.new("Attachment")
    anchor.Name = "SwimOrigin"
    anchor.Parent = root
    drive = Instance.new("LinearVelocity")
    drive.Name = "OceanCurrent"
    drive.Enabled = false
    drive.Attachment0 = anchor
    drive.RelativeTo = Enum.ActuatorRelativeTo.World
    drive.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
    drive.ForceLimitsEnabled = true
    drive.ForceLimitMode = Enum.ForceLimitMode.Magnitude
    drive.Parent = root
end

local function smooth(x)
    x = math.clamp(x,0,1)
    return x*x*(3-2*x)
end

-- Split around the bow so an idle surface swimmer isn't pinned against
-- the front edge. Off the sides the flow runs straight aft (+Z).
local function direction(x,z)
    local split = smooth((-z-3)/4)*smooth((z+17)/6)*smooth((11-math.abs(x))/2)
    local angle = (x<0 and -1 or 1)*split*math.pi/2
    return Vector3.new(math.sin(angle),0,math.cos(angle))
end

local function update(dt)
    local character = player.Character
    local hum = character and character:FindFirstChildOfClass("Humanoid")
    local root = hum and hum.RootPart
    if drive and (drive.Parent~=root or not root or anchor.Parent~=root) then detach() end
    if Motion.coast or deck:GetAttribute("Course") or not root or root.Anchored or hum.Health<=0 or hum.Sit
        or hum:GetState()~=Enum.HumanoidStateType.Swimming or root.Position.Y>1 then
        if drive then drive.Enabled=false end
        elapsed = 0
        return
    end
    if not drive then attach(root) end
    elapsed = elapsed+dt
    local offset = root.Position-deck.Position
    local axis = direction(offset.X,offset.Z)
    -- Only control the component along the current. Movement across it,
    -- vertical swim, buoyancy and jumping stay with the Humanoid.
    local eye=deck:GetAttribute("Vortex")
    local strength=0
    if eye then
        local inward=Vector3.new(eye.X-root.Position.X,0,eye.Z-root.Position.Z)
        local d=inward.Magnitude
        strength=smooth((22-d)/15)
        if strength>0 and d>.1 then
            local n=inward.Unit
            axis=n*.8+Vector3.new(-n.Z,0,n.X)*.6
        end
    end
    local stroke = hum.MoveDirection:Dot(axis)
    local swimming = 0.875*hum.WalkSpeed*(1-.21*(Motion.storm or 0))
    local drift = flowSpeed*(1+.42*(Motion.storm or 0))*(Motion.throttle or 1)*smooth(elapsed/0.38)
    -- The deeper channels are sheltered from surface drift.
    drift=drift*(1-.82*smooth((-root.Position.Y-3)/7))
    -- The ledges shelter swimmers while they line up a second pick strike.
    for _,c in ipairs(Motion.reefs or empty) do
        local d=(c.X-offset.X)^2+(c.Z-offset.Z)^2
        if d<100 then drift=drift*(.22+.78*smooth((math.sqrt(d)-4)/6)) break end
    end
    -- Soften the current for the last few strokes towards any edge.
    local gap = math.max(math.abs(offset.X)-deck.Size.X/2,math.abs(offset.Z)-deck.Size.Z/2)
    local radial = Vector3.new(offset.X,0,offset.Z)
    local inward = -hum.MoveDirection:Dot(radial)/math.max(radial.Magnitude,1)
    drift = drift*(1-0.5*math.max(0,inward)*(1-smooth(gap/6)))
    drift=drift*(1-strength)+strength*(4.2+6.2*(Motion.surge or .85))
    drive.LineDirection = axis
    drive.LineVelocity = swimming*stroke+drift
    drive.MaxForce = root.AssemblyMass*320
    drive.Enabled = true
end
player.CharacterRemoving:Connect(detach)
RunService.PreSimulation:Connect(update)
