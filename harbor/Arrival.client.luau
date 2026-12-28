local player=game.Players.LocalPlayer
local rep=game:GetService("ReplicatedStorage")
local incoming=game:GetService("TeleportService"):GetArrivingTeleportGui()
if incoming then incoming.Parent=player:WaitForChild("PlayerGui") end
local gui=require(rep:WaitForChild("Crossing"))()
gui.Enabled=true
if incoming then incoming:Destroy() end
game:GetService("ReplicatedFirst"):RemoveDefaultLoadingScreen()
local function returning() gui.Enabled=player:GetAttribute("Returning")==true end
player:GetAttributeChangedSignal("Returning"):Connect(returning)
local function ready()
    return game:IsLoaded() and rep:GetAttribute("Voyage") and player:GetAttribute("HudReady")
        and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
end
local start=os.clock()
while not ready() and os.clock()-start<35 do task.wait(.15) end
if not ready() and not player:GetAttribute("Returning") then
    local retry=Instance.new("TextButton")
    retry.Text="Travel interrupted • Return to Lobby"
    retry.Size=UDim2.fromOffset(275,40)
    retry.Position=UDim2.new(.5,-137,1,-48)
    retry.BackgroundColor3=Color3.fromHex("39E4D4")
    retry.TextSize=15
    retry.Parent=gui
    retry.Activated:Connect(function()
        pcall(function() game:GetService("TeleportService"):Teleport(8505391483,player) end)
    end)
    repeat task.wait(.3) until ready()
    retry:Destroy()
end
returning()
