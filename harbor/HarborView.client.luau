-- Ambient art and scores never participate in boarding.
local P=game:GetService("Players")
local rep=game:GetService("ReplicatedStorage")
local px=UDim2.fromOffset
local hex=Color3.fromHex
task.spawn(function()
    local top=rep:WaitForChild("Top")
    local board=Instance.new("SurfaceGui")
    board.Adornee=workspace:WaitForChild("Board")
    board.Name="GlobalRecords"
    board.CanvasSize=px(520,440)
    board.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
    board.Face=Enum.NormalId.Front
    board.ResetOnSpawn=false
    board.Parent=P.LocalPlayer:WaitForChild("PlayerGui")
    local function line(y,h,text,fg,bg)
        local f=Instance.new("TextLabel")
        f.Size=px(500,h)
        f.Position=px(10,y)
        f.Text=text
        f.TextColor3=hex(fg)
        f.Font=Enum.Font.FredokaOne
        f.TextSize=h*.6
        f.BackgroundColor3=hex(bg)
        f.BorderSizePixel=0
        f.Parent=board
        return f
    end
    line(4,48,"TOP 10   /   DAYS AT SEA","FFCB55","17354B")
    local lines={}
    for i=1,10 do
        lines[i]=line(55+38*(i-1),35,"—",i<=3 and "FFCB55" or "FFF9E9",i%2==0 and "17354B" or "28536D")
    end
    top.OnClientEvent:Connect(function(rows)
        for i,f in ipairs(lines) do
            local row=rows[i]
            local old=f:FindFirstChildOfClass("ImageLabel")
            if old then old:Destroy() end
            f.Text=row and (i..".   "..row[2].."     •     "..row[3]) or "—"
            if row then
                local im=Instance.new("ImageLabel")
                im.Image="rbxthumb://type=AvatarHeadShot&id="..row[1].."&w=150&h=150"
                im.Size=px(35,35)
                im.Position=px(9,0)
                im.BackgroundTransparency=1
                im.Parent=f
            end
        end
    end)
    top:FireServer()
end)
local function sound(id,vol)
    local s=Instance.new("Sound")
    s.SoundId="rbxassetid://"..id
    s.Volume=vol
    s.Looped=true
    s.Parent=game:GetService("SoundService")
    s:Play()
end
sound(9126010630,.18)
local music=rep:WaitForChild("HarborMusic").Value
if music>0 then sound(music,.22) end
if not game:IsLoaded() then game.Loaded:Wait() end
local craft,waves={},{}
for _,v in ipairs(workspace:GetChildren()) do
    if v.Name=="Skiff" or v.Name=="Tender" then craft[v]=v:GetPivot() end
end
for _,v in ipairs(workspace:WaitForChild("Sound"):GetChildren()) do
    if v.Name=="Whitecap" then table.insert(waves,v) end
end
while task.wait(.1) do
    local t=os.clock()
    for v,cf in pairs(craft) do
        v:PivotTo(cf*CFrame.new(0,.16*math.sin(t*1.7+cf.X),0)*CFrame.Angles(0,0,.03*math.cos(t+cf.Z)))
    end
    for j,f in ipairs(waves) do f.Transparency=.48+.4*math.sin(j+t*1.8) end
end
