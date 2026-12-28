local player=game:GetService("Players").LocalPlayer
local rep=game:GetService("ReplicatedStorage")
local teleport=game:GetService("TeleportService")
local incoming
pcall(function() incoming=teleport:GetArrivingTeleportGui() end)
if incoming then incoming.Parent=player:WaitForChild("PlayerGui") end
local gui=require(rep:WaitForChild("Crossing"))()
gui.Enabled=true
if incoming then incoming:Destroy() end
game:GetService("ReplicatedFirst"):RemoveDefaultLoadingScreen()
local label=gui:FindFirstChild("Stage",true)
local arrived=false
local function returning()
    local back=player:GetAttribute("Returning")==true
    gui.Enabled=back or not arrived
    if back then label.Text="Returning to the harbor..." end
end
player:GetAttributeChangedSignal("Returning"):Connect(returning)
local function ready()
    if player:GetAttribute("Returning") then return false end
    if not player:GetAttribute("Admitted") then label.Text="Checking your crew..." return false end
    if not game:IsLoaded() or not rep:GetAttribute("Voyage") then label.Text="DON'T SINK!  •  Preparing your raft..." return false end
    label.Text="DON'T SINK!  •  Ready to sail"
    return player:GetAttribute("HudReady") and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
end
local start=os.clock()
local retry
returning()
while not ready() do
    if os.clock()-start>=35 and not retry then
        retry=Instance.new("TextButton")
        retry.Text="Travel interrupted • Return to Lobby"
        retry.Size=UDim2.fromOffset(275,40)
        retry.Position=UDim2.new(.5,-137,1,-48)
        retry.BackgroundColor3=Color3.fromHex("39E4D4")
        retry.TextSize=15
        retry.Parent=gui
        retry.Activated:Connect(function()
            pcall(function() teleport:Teleport(8505391483,player) end)
        end)
    end
    task.wait(.15)
end
if retry then retry:Destroy() end
arrived=true
returning()
