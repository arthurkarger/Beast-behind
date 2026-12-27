-- Temporary private publishing smoke test. Not final gameplay.
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local map = Instance.new("Folder")
map.Name = "PublishTest_001"
map.Parent = Workspace

local function part(name, size, position, color)
    local p = Instance.new("Part")
    p.Name = name
    p.Anchored = true
    p.Size = size
    p.Position = position
    p.Color = color
    p.Material = Enum.Material.Concrete
    p.Parent = map
    return p
end

local wallColor = Color3.fromRGB(74, 80, 89)
part("West", Vector3.new(1, 16, 70), Vector3.new(-36, 8, 0), wallColor)
part("East", Vector3.new(1, 16, 70), Vector3.new(36, 8, 0), wallColor)
part("North", Vector3.new(72, 16, 1), Vector3.new(0, 8, -35), wallColor)
part("South", Vector3.new(72, 16, 1), Vector3.new(0, 8, 35), wallColor)

local board = part("Confirmation", Vector3.new(30, 12, 1), Vector3.new(0, 8, -15), Color3.fromRGB(24, 68, 48))
board.Material = Enum.Material.SmoothPlastic
local surface = Instance.new("SurfaceGui")
surface.Face = Enum.NormalId.Back
surface.CanvasSize = Vector2.new(900, 360)
surface.LightInfluence = 0
surface.Parent = board
local title = Instance.new("TextLabel")
title.Size = UDim2.fromScale(1, 1)
title.BackgroundTransparency = 1
title.Text = "BEAST BEHIND\nPUBLISH TEST 0.0.1"
title.Font = Enum.Font.GothamBold
title.TextScaled = true
title.TextColor3 = Color3.fromRGB(210, 255, 225)
title.Parent = surface

Lighting.ClockTime = 14
Lighting.Brightness = 2
Lighting.Ambient = Color3.fromRGB(100, 100, 100)
Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
print("BEAST BEHIND: publishing smoke test 0.0.1 loaded")
