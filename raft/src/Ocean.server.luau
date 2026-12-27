-- 4 Weeks on a Raft | 0.1.5
-- One shared water volume. All movement is cosmetic, local to each viewer.
local Players = game:GetService("Players")
local sea = workspace.Terrain
local Motion = require(game:GetService("ReplicatedStorage"):WaitForChild("Motion"))
local scene = workspace:WaitForChild("Raft")
local deck = scene:WaitForChild("Deck")
local preview = workspace:FindFirstChild("StudioSea")

-- Refraction and the seabed supply the lighter patches. Leave the entire
-- surface and its wave settings to Terrain and the existing motion module.
local M = Enum.Material
local rgb = Color3.fromRGB
sea.WaterColor = rgb(6,120,148)
sea.WaterTransparency = 0.68
sea.WaterReflectance = 0.19
sea.WaterWaveSize = Motion.size
sea.WaterWaveSpeed = 0
sea:SetMaterialColor(M.Sand, rgb(249,235,198))
sea:SetMaterialColor(M.Sandstone, rgb(213,210,168))
sea:SetMaterialColor(M.Limestone, rgb(166,194,163))
sea:SetMaterialColor(M.Ground, rgb(71,113,89))
sea:SetMaterialColor(M.Rock, rgb(49,100,104))
sea:SetMaterialColor(M.Basalt, rgb(27,62,88))

-- A flooded bank cut by a winding channel. Coordinates follow the
-- slope of the bank, not the player's distance from the raft.
local sin, cos, exp = math.sin, math.cos, math.exp
local function smooth(t)
    t = math.clamp(t,0,1)
    return t*t*(3-2*t)
end
local function bottom(x,z)
    local u = 0.8*x-0.6*z
    local v = 0.6*x+0.8*z
    local bend = 7*sin(0.066*u) + 2.8*sin(0.144*u+0.5)
    local cross = v - bend + 1.6*sin(x*0.24-z*0.12)
    local s = u + 6*sin(v*0.092) + 3*cos(0.137*z)
    local grain = 0.5*sin(0.31*s+0.15*v) + 0.33*cos(0.47*x-0.19*z) + 0.17*sin(0.59*z)
    local meadow = sin(s*0.135+v*0.055) * cos(cross*0.16) + 0.58*grain

    local bar = exp(-((cross+8)/15)^2 - ((s+8)/64)^2)
    local spit = exp(-((cross-29)/12)^2 - ((s-26)/46)^2)
    local cut = exp(-((cross-11+4*cos(s*0.087))/9)^2 - ((s+26)/45)^2)
    local ribs = 0.64*sin(cross*0.51+s*0.09) + 0.39*grain
    local depth = 15.6 - 7.3*bar - 6.7*spit + 6.5*cut + ribs
    depth = depth + 1.65*sin(0.097*s + cross*0.061)
    local drop = smooth(((s/105)^2+(cross/79)^2 - 0.31)/0.87)
    depth = math.clamp(depth*(1-drop) + 32*drop, 7.5, 32)

    local material
    if depth>27+grain then
        material = M.Basalt
    elseif depth>19.5+grain*1.5 then
        material = M.Rock
    elseif meadow>0.68 and depth>9.6 then
        material = M.Ground
    elseif depth>15.7+grain or meadow>0.45 then
        material = M.Limestone
    elseif depth>12.5+grain or meadow>0.2 then
        material = M.Sandstone
    else
        material = M.Sand
    end
    return depth,material
end

-- One grid-aligned write at startup. Preserve the top four studs of pure
-- water. The outside ring matches the deep floor exactly, without a ledge.
local function buildBank()
    local solid,amount,water = {},{},{}
    for i=1,72 do
        solid[i],amount[i],water[i] = {},{},{}
        for j=1,8 do
            solid[i][j],amount[i][j],water[i][j] = {},{},{}
        end
        for k=1,72 do
            local depth,material = bottom(4*i-146,4*k-146)
            for j=1,8 do
                local low = -36+4*(j-1)
                local fraction = math.clamp((-depth-low)/4,0,1)
                solid[i][j][k] = fraction>0 and material or M.Air
                amount[i][j][k] = fraction
                water[i][j][k] = fraction<1 and 1 or 0
            end
        end
    end
    local region = Region3.new(Vector3.new(-144,-36,-144),Vector3.new(144,-4,144))
    sea:WriteVoxelChannels(region,4,{
        SolidMaterial=solid, SolidOccupancy=amount, LiquidOccupancy=water,
    })
end

sea:FillBlock(CFrame.new(0,-36,0),Vector3.new(1280,8,1280),M.Basalt)
sea:FillBlock(CFrame.new(0,-16,0),Vector3.new(1280,32,1280),M.Water)
buildBank()
if preview then preview:Destroy() end

-- Free swimming near the raft. Bring swimmers back before they reach the
-- edge of this small test area or exceed the dive limit in a channel.
while task.wait(0.5) do
    for _, player in ipairs(Players:GetPlayers()) do
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local hum = character and character:FindFirstChildOfClass("Humanoid")
        if root and hum and hum.Health > 0 then
            local delta = root.Position - deck.Position
            if delta.Y < -16 or delta.X ^ 2 + delta.Z ^ 2 > 56 ^ 2 then
                root.AssemblyLinearVelocity = Vector3.zero
                root.AssemblyAngularVelocity = Vector3.zero
                character:PivotTo(deck.CFrame * CFrame.new(0, 5, 0))
            end
        end
    end
end
