-- 4 Weeks on a Raft | 0.1.8
-- One shared water volume. Client swim drift is bounded by the server rescue below.
local Players = game:GetService("Players")
local sea = workspace.Terrain
local Motion = require(game:GetService("ReplicatedStorage"):WaitForChild("Motion"))
local scene = workspace:WaitForChild("Raft")
local deck = scene:WaitForChild("Deck")
local preview = workspace:FindFirstChild("StudioSea")

-- The client starts the wave clock when it starts animating the scene.
sea.WaterColor = Color3.fromRGB(7, 105, 173)
sea.WaterTransparency = 0.39
sea.WaterReflectance = 0.065
sea.WaterWaveSize = Motion.size
sea.WaterWaveSpeed = 0
-- Both faces of the volume line up with the 4-stud voxel grid.
-- The sand surface and the Blender banks meet at -16. Keep the water and
-- sand in separate voxel layers, even while the deck sails to an island.
sea:SetMaterialColor(Enum.Material.Sand,Color3.fromHex("C7B889"))
sea:FillBlock(CFrame.new(0, -20, 0), Vector3.new(1280, 8, 1280), Enum.Material.Sand)
sea:FillBlock(CFrame.new(0, -8, 0), Vector3.new(1280, 16, 1280), Enum.Material.Water)
if preview then preview:Destroy() end

-- Bring swimmers back before they reach the
-- edge of this small test area or dive through the bottom of the water.
while task.wait(0.5) do
    for _, player in ipairs(Players:GetPlayers()) do
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local hum = character and character:FindFirstChildOfClass("Humanoid")
        if root and not root.Anchored and hum and hum.Health > 0 then
            local delta = root.Position - deck.Position
            local radius=math.max(56,deck:GetAttribute("IslandReach") or 0,(deck:GetAttribute("ReachFromCenter") or 0)+24)
            if root.Position.Y < -19 or delta.X ^ 2 + delta.Z ^ 2 > radius ^ 2 then
                root.AssemblyLinearVelocity = Vector3.zero
                root.AssemblyAngularVelocity = Vector3.zero
                character:PivotTo(deck.CFrame * CFrame.new(0, 5, 0))
            end
        end
    end
end
