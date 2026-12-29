-- Optional Creator Store effects, independent from the movement scripts.
-- No asset load blocks gameplay. Set enabled to false for a silent scene.
local enabled = true
if not enabled then return end
local service = game:GetService("SoundService")
local function effect(name, id, volume, looped, speed)
    local sound = Instance.new("Sound")
    sound.Name = name
    sound.SoundId = "rbxassetid://" .. id
    sound.Volume = volume
    sound.Looped = looped
    sound.PlaybackSpeed = speed
    sound.Parent = service
    if looped then sound:Play() end
    return sound
end

local sea = effect("Water and breeze", "9126010630", 0.18, true, 0.88)
local boards = effect("Timbers", "9120835880", 0.048, false, 0.93)
local rep=game:GetService("ReplicatedStorage")
local wind=effect("Trade wind","9126010630",0,true,1.17)
local tween=game:GetService("TweenService")
local localPlayer=game:GetService("Players").LocalPlayer
local function mix()
    local quiet=localPlayer:GetAttribute("BossCamera")
    local dark=rep:GetAttribute("OceanNight") or 0
    local fade=TweenInfo.new(.45)
    tween:Create(sea,fade,{Volume=quiet and .009 or .18-.093*dark,PlaybackSpeed=.88-.12*dark}):Play()
    tween:Create(wind,fade,{Volume=quiet and 0 or .042-.021*dark,PlaybackSpeed=1.19-.17*dark}):Play()
end
localPlayer:GetAttributeChangedSignal("BossCamera"):Connect(mix)
rep:GetAttributeChangedSignal("OceanNight"):Connect(mix)
mix()
local random = Random.new()
while task.wait(random:NextNumber(21, 38)) do
    if boards.IsLoaded then
        boards.PlaybackSpeed = random:NextNumber(0.80, 0.97)
        boards:Play()
    end

end
