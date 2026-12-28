local P=game:GetService("Players")
local me=P.LocalPlayer
local rep=game:GetService("ReplicatedStorage")
local remote=rep:WaitForChild("Port")
local load=require(rep:WaitForChild("Crossing"))()
local screen=Instance.new("ScreenGui")
screen.ResetOnSpawn=false
screen.Name="Harbor"
screen.Parent=me:WaitForChild("PlayerGui")
local hex=Color3.fromHex
local ink,white,mint,gold,blue,red="13253B","FFF9E9","39E4D4","FFCA40","274665","FF816C"
local px=UDim2.fromOffset
local function cell(par,x,y,w,h,str,c,t,size,click)
    local f=Instance.new(click and "TextButton" or "TextLabel")
    f.Position=px(x,y)
    f.Size=px(w,h)
    f.Text=str
    f.TextSize=size or 16
    f.Font=Enum.Font.FredokaOne
    f.BackgroundColor3=hex(c)
    f.TextColor3=hex(t)
    f.BorderSizePixel=0
    Instance.new("UICorner",f).CornerRadius=UDim.new(0,12)
    if click then f.Activated:Connect(click) end
    f.Parent=par
    return f
end
local function outline(f)
    local s=Instance.new("UIStroke")
    s.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    s.Color=hex("08192A")
    s.Thickness=3
    s.Parent=f
end
local function avatar(par,id,x,y,size)
    local im=Instance.new("ImageLabel")
    im.Image="rbxthumb://type=AvatarHeadShot&id="..id.."&w=150&h=150"
    im.Size=px(size,size)
    im.Position=px(x,y)
    im.BackgroundTransparency=1
    im.Parent=par
end
local function surface(obj,w,h)
    local f=Instance.new("SurfaceGui")
    f.CanvasSize=px(w,h)
    f.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
    f.Face=Enum.NormalId.Front
    f.Adornee=obj
    f.Parent=screen
    return f
end
local board=surface(workspace:WaitForChild("Board"),520,440)
cell(board,8,5,504,48,"TOP 10   /   DAYS AT SEA",ink,gold,32)
local lines={}
for i=1,10 do
    lines[i]=cell(board,12,55+38*(i-1),496,35,"—",i%2==0 and ink or blue,white,22)
end
rep.Top.OnClientEvent:Connect(function(rows)
    for i,f in ipairs(lines) do
        local row=rows[i]
        local old=f:FindFirstChildOfClass("ImageLabel")
        if old then old:Destroy() end
        f.Text=row and (i..".   "..row[2].."     •     "..row[3]) or "—"
        if row then avatar(f,row[1],9,0,35) end
    end
end)
local labels={}
for i=1,5 do
    local pier=workspace:WaitForChild("Pier"..i)
    cell(surface(pier:WaitForChild("Sign"),360,96),0,0,360,96,"PIER  0"..i,ink,gold,51)
    local b=Instance.new("BillboardGui")
    b.Adornee=pier.Sign
    b.Size=UDim2.fromScale(10,2.45)
    b.StudsOffsetWorldSpace=Vector3.new(0,3,0)
    b.MaxDistance=77
    b.AlwaysOnTop=true
    b.Parent=screen
    local f=cell(b,0,0,1,1,"Available",ink,mint)
    f.Size=UDim2.fromScale(1,1)
    f.TextScaled=true
    Instance.new("UITextSizeConstraint",f).MaxTextSize=18
    labels[i]=f
end
local toast=cell(screen,0,0,290,38,"",ink,gold)
toast.Position=UDim2.new(.5,-145,0,12)
toast.Visible=false
local count,private,auto=5,false,true
local rooms,panel,scale,timer,current
local function fit()
    if scale then scale.Scale=math.min(1.08,(screen.AbsoluteSize.X-18)/350,(screen.AbsoluteSize.Y-18)/278) end
end
screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
local function draw(i,r)
    local config=r.state=="Configuring"
    local lead=r.ids[1]==me.UserId
    panel=cell(screen,0,0,350,278,"",ink,white)
    panel.AnchorPoint=Vector2.new(.5,.5)
    panel.Position=UDim2.fromScale(.5,.53)
    outline(panel)
    scale=Instance.new("UIScale",panel)
    fit()
    game:GetService("TweenService"):Create(panel,TweenInfo.new(.14),{Position=UDim2.fromScale(.5,.5)}):Play()
    local function button(x,y,w,h,s,active,cb)
        return cell(panel,x,y,w,h,s,active and mint or blue,active and ink or white,16,cb)
    end
    cell(panel,16,10,318,44,config and "Create a Party" or ("Pier 0"..i.."   •   "..#r.ids.."/"..r.cap.." Players"),ink,white,25)
    local options={}
    local function refresh()
        local choices={count,private and 7 or 6,auto and 8 or 9}
        for j,f in ipairs(options) do
            local active=table.find(choices,j)
            f.BackgroundColor3=hex(active and (j<=5 and gold or mint) or blue)
            f.TextColor3=hex(active and ink or white)
        end
    end
    for j=1,5 do
        local x=16+(j-1)*65
        if config then
            options[j]=button(x,64,58,48,tostring(j),false,function() count=j refresh() end)
        else
            local f=cell(panel,x,64,58,48,r.ids[j] and "" or "+",j==1 and gold or blue,white,20)
            if r.ids[j] then avatar(f,r.ids[j],5,0,48) elseif j>r.cap then f.Visible=false end
        end
    end
    if config then
        for j,s in ipairs({"Public","Friends Only","Auto 20s","Manual"}) do
            options[5+j]=button(j%2==1 and 16 or 179,j<=2 and 123 or 166,155,36,s,false,function()
                if j<=2 then private=j==2 else auto=j==3 end
                refresh()
            end)
        end
        refresh()
        button(144,216,190,46,"Create",true,function() remote:FireServer("create",count,private,auto) end)
    else
        local leader=P:GetPlayerByUserId(r.ids[1])
        cell(panel,16,123,318,36,"Leader   •   "..(leader and leader.DisplayName or r.ids[1]),ink,gold)
        timer=cell(panel,16,166,318,36,"Waiting for leader",blue,white)
        if lead then button(144,216,190,46,"Start",true,function() remote:FireServer("start") end) end
    end
    cell(panel,16,216,(config or lead) and 120 or 318,46,config and "Cancel" or "Leave",red,ink,17,function() remote:FireServer("leave") end)
end
local function tickUI()
    for i,r in ipairs(rooms or {}) do
        local left=r.ends and math.max(0,math.ceil(r.ends-workspace:GetServerTimeNow()))
        local text=r.state
        if left or text=="Waiting" then
            text=#r.ids.."/"..r.cap.." Players"..(r.private and " • Friends" or "")..(left and " • "..left.."s" or "")
        end
        labels[i].Text=text
        labels[i].TextColor3=hex(r.state=="Available" and mint or gold)
        if current==i and timer and left then timer.Text="Departing in "..left.."s" end
    end
end
remote.OnClientEvent:Connect(function(op,data)
    if op=="error" then
        toast.Visible=true
        toast.Text=data
        task.delay(4,function() toast.Visible=false end)
        return
    end
    rooms=data
    local index
    for i,r in ipairs(data) do if table.find(r.ids,me.UserId) then index=i end end
    local signature=index and (index..data[index].state..table.concat(data[index].ids,",")) or ""
    if screen:GetAttribute("View")~=signature then
        screen:SetAttribute("View",signature)
        if panel then panel:Destroy() end
        panel,scale,timer,current=nil,nil,nil,index
        load.Enabled=index~=nil and data[index].state=="Teleporting"
        if index and not load.Enabled then draw(index,data[index]) end
    end
    tickUI()
end)
remote:FireServer("sync")
local function sound(id,vol)
    local s=Instance.new("Sound",game.SoundService)
    s.SoundId="rbxassetid://"..id
    s.Volume=vol
    s.Looped=true
    s:Play()
end
sound(9126010630,.18)
local music=rep:WaitForChild("HarborMusic").Value
if music>0 then sound(music,.22) end
local craft,waves={},{}
for _,v in ipairs(workspace:GetChildren()) do if v.Name=="Skiff" then craft[v]=v:GetPivot() end end
for j=1,72 do
    local a=j*2.4
    local d=35+j%11*4
    local f=Instance.new("Part")
    f.Size=Vector3.new(1+j%5,.08,.32)
    f.Anchored=true
    f.CanCollide=false
    f.CanQuery=false
    f.Color=hex("B1F9EF")
    f.Material=Enum.Material.SmoothPlastic
    f.Position=Vector3.new(math.cos(a)*d,.04,math.sin(a)*d)
    f.Parent=workspace
    waves[j]=f
end
while task.wait(.08) do
    tickUI()
    local t=os.clock()
    for v,cf in pairs(craft) do v:PivotTo(cf*CFrame.new(0,.18*math.sin(t*2+cf.X),0)*CFrame.Angles(0,0,.03*math.cos(t))) end
    for j,f in ipairs(waves) do f.Transparency=.57+.4*math.sin(j+t*1.8) end
end
