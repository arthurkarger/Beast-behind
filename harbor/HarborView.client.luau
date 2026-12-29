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
    line(4,48,"TOP 10   /   DIAS NO MAR","FFCB55","17354B")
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
    local function mix() s.Volume=P.LocalPlayer:GetAttribute("QuietHarbor") and 0 or vol end
    P.LocalPlayer:GetAttributeChangedSignal("QuietHarbor"):Connect(mix)
    mix()
    s:Play()
end
sound(9126010630,.18)
local music=rep:WaitForChild("HarborMusic").Value
if music>0 then sound(music,.22) end
if not game:IsLoaded() then game.Loaded:Wait() end
local craft,waves,flags,gulls={},{},{},{}
for _,v in ipairs(workspace:GetDescendants()) do
    if v.Name=="Pennant" or v.Name=="Signal" then flags[v]=v.CFrame end
end
for j=1,5 do
    local wings={}
    for _,side in ipairs({-1,1}) do
        local w=Instance.new("WedgePart")
        w.Anchored,w.CanCollide,w.CanQuery,w.CanTouch,w.CastShadow=true,false,false,false,false
        w.Size=Vector3.new(1.35,.17,.55)
        w.Color=hex("FFFCF2")
        w.Name="Gaivota"
        w.Parent=workspace
        wings[side]=w
    end
    gulls[j]=wings
end
for _,v in ipairs(workspace:GetChildren()) do
    if v.Name=="Skiff" or v.Name=="Tender" then craft[v]=v:GetPivot() end
end
for _,v in ipairs(workspace:WaitForChild("Sound"):GetChildren()) do
    if v.Name=="Whitecap" then table.insert(waves,v) end
end
while task.wait(.1) do
    local t=os.clock()
    if P.LocalPlayer:GetAttribute("StillSea") then continue end
    for v,origin in pairs(flags) do
        v.CFrame=origin*CFrame.Angles(.16*math.sin(t*3.9+origin.X),.07*math.cos(t*4+origin.X),0)
    end
    for i,bird in ipairs(gulls) do
        local u=t*.17+i*1.47
        local center=CFrame.new(43*math.cos(u),22+i*2+math.sin(u*4),36*math.sin(u)-12)*CFrame.Angles(0,-u,0)
        for side,w in pairs(bird) do
            w.CFrame=center*CFrame.Angles(0,0,side*(.16+.4*math.sin(t*5+i)))*CFrame.new(side*.65,0,0)
        end
    end
    for v,cf in pairs(craft) do
        v:PivotTo(cf*CFrame.new(0,.16*math.sin(t*1.7+cf.X),0)*CFrame.Angles(0,0,.03*math.cos(t+cf.Z)))
    end
    for j,f in ipairs(waves) do f.Transparency=.48+.4*math.sin(j+t*1.8) end
end
