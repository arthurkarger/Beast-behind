local me=game:GetService("Players").LocalPlayer
local playerGui=me:WaitForChild("PlayerGui")
local rep=game:GetService("ReplicatedStorage")
local remote=rep:WaitForChild("Port")
local tween=game:GetService("TweenService")
local px,uv,hex=UDim2.fromOffset,UDim2.fromScale,Color3.fromHex
local ink,navy,off,gold,white,aqua,soft,red="10293F","173B55","28536D","FFCB55","FFF9E9","46E2C2","A9D5DD","FF8976"
local colors={"FF8269","FFCB55","46E2C2","7CBBFF","F9A1CA"}
local screen=Instance.new("ScreenGui")
screen.Name="Harbor"
screen.ResetOnSpawn=false
screen.DisplayOrder=15
screen.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
screen.Parent=playerGui
local function cell(parent,x,y,w,h,str,c,tc,size,click)
    local f=Instance.new(click and "TextButton" or "TextLabel")
    f.Size=px(w,h)
    f.Position=px(x,y)
    f.BorderSizePixel=0
    f.Text=str
    f.TextColor3=hex(tc or white)
    f.TextSize=size or 17
    f.Font=Enum.Font.FredokaOne
    f.TextTruncate=Enum.TextTruncate.AtEnd
    f.BackgroundColor3=hex(c or navy)
    f.BackgroundTransparency=c and 0 or 1
    Instance.new("UICorner",f).CornerRadius=UDim.new(0,11)
    if click then f.Activated:Connect(click) end
    f.Parent=parent
    return f
end
local function rim(f,c,n)
    local s=Instance.new("UIStroke")
    s.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    s.Color=hex(c)
    s.Thickness=n
    s.Parent=f
end
local function centered(f,y)
    f.AnchorPoint=Vector2.new(.5,.5)
    f.Position=uv(.5,y)
end
local rooms,panel,scale,current,timer,bar,loading,signature,chooser
local buttons,signs={},{}
local count,private,auto=5,false,true
local function fit()
    if scale then scale.Scale=math.clamp(math.min((screen.AbsoluteSize.X-22)/396,
        (screen.AbsoluteSize.Y-24)/panel.Size.Y.Offset),.45,1.08) end
end
screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
local redraw
local open=cell(screen,0,0,168,44,"Escolher píer",gold,ink,19,function()
    if current then return end
    chooser=true
    redraw()
end)
open.AnchorPoint=Vector2.new(.5,1)
open.Position=UDim2.new(.5,0,1,-16)
rim(open,ink,3)
local toast=cell(screen,0,0,285,36,"",ink,gold,14)
toast.Name="Notice"
toast.AnchorPoint=Vector2.new(.5,0)
toast.Position=UDim2.new(.5,0,0,8)
toast.Visible=false
toast.ZIndex=9
local noticeId=0
local function notice(str)
    noticeId=noticeId+1
    local id=noticeId
    toast.Text=str
    toast.Visible=true
    task.delay(3,function() if id==noticeId then toast.Visible=false end end)
end

local function card(h,title,right,color)
    panel=cell(screen,0,0,396,h,"",navy)
    panel.Name="Boarding"
    panel.Active=true
    panel.ClipsDescendants=true
    panel.UICorner.CornerRadius=UDim.new(0,20)
    centered(panel,.54)
    rim(panel,ink,4)
    scale=Instance.new("UIScale",panel)
    fit()
    tween:Create(panel,TweenInfo.new(.16,Enum.EasingStyle.Quad),{Position=uv(.5,.5)}):Play()
    local head=cell(panel,0,-12,396,68,"",ink)
    head.UICorner.CornerRadius=UDim.new(0,0)
    cell(panel,20,0,240,56,title,nil,white,26).TextXAlignment=Enum.TextXAlignment.Left
    if right=="" then return end
    if color then cell(panel,288,12,88,32,right,color,ink,16)
    else cell(panel,236,0,140,56,right,nil,aqua,19).TextXAlignment=Enum.TextXAlignment.Right end
end
local function choose()
    card(350,"Escolher píer","")
    cell(panel,288,12,88,32,"Fechar",gold,ink,16,function() chooser=false redraw() end)
    if not rooms then cell(panel,20,152,356,48,"Conectando...") return end
    for i,r in ipairs(rooms) do
        local y=68+(i-1)*55
        local available=r.state=="Available"
        local joinable=(r.state=="Waiting" or r.state=="Countdown") and #r.ids<r.cap
        local cb
        if available or joinable then cb=function() remote:FireServer("pier",i,r.serial) end end
        local row=cell(panel,20,y,356,47,"",off,white,15,cb)
        cell(row,6,5,42,37,"0"..i,colors[i],ink,18)
        buttons[i]=cell(row,52,0,210,47,"",nil,white,15)
        cell(row,264,5,86,37,available and "Criar" or joinable and "Entrar" or "Ocupado",
            cb and aqua or ink,cb and ink or soft,16)
    end
end
local function leave() remote:FireServer("leave") end
local function config(i)
    card(308,"Criar sala","PÍER 0"..i,colors[i])
    cell(panel,20,62,200,24,"TAMANHO DO GRUPO",nil,soft,13).TextXAlignment=Enum.TextXAlignment.Left
    local options={}
    local function refresh()
        for j,f in ipairs(options) do
            local on=j==count or j==(private and 7 or 6) or j==(auto and 8 or 9)
            f.BackgroundColor3=hex(on and (j<=5 and gold or aqua) or off)
            f.TextColor3=hex(on and ink or white)
        end
    end
    for j=1,5 do
        options[j]=cell(panel,20+(j-1)*73,90,64,44,tostring(j),off,white,23,function() count=j refresh() end)
    end
    for j,str in ipairs({"Pública","Só amigos","Auto 20s","Manual"}) do
        options[j+5]=cell(panel,j%2==1 and 20 or 203,j<=2 and 144 or 192,173,39,str,off,white,17,function()
            if j<=2 then private=j==2 else auto=j==3 end
            refresh()
        end)
    end
    refresh()
    cell(panel,20,244,120,46,"Cancelar",red,ink,18,leave)
    cell(panel,150,244,226,46,"Criar",gold,ink,21,function() remote:FireServer("create",count,private,auto) end)
end
local function waitForCrew(i,r)
    local lead=r.ids[1]==me.UserId
    card(278,"Pier 0"..i,#r.ids.."/"..r.cap.." jogadores")
    cell(panel,20,64,356,28,"Líder    •    "..r.names[1],nil,gold,17)
    for j=1,r.cap do
        local x=20+(5-r.cap)*36.5+(j-1)*73
        local slot=cell(panel,x,100,64,54,r.ids[j] and "" or "+",j==1 and gold or off,soft,25)
        if r.ids[j] then
            local im=Instance.new("ImageLabel")
            im.BackgroundTransparency=1
            im.Image="rbxthumb://type=AvatarHeadShot&id="..r.ids[j].."&w=150&h=150"
            im.Size=px(50,50)
            im.Position=px(7,2)
            im.Parent=slot
        end
    end
    timer=cell(panel,20,160,356,35,"",nil,white,17)
    if r.ends then
        local track=cell(panel,20,197,356,5,"",ink)
        bar=cell(track,0,0,356,5,"",aqua)
    end
    cell(panel,20,216,lead and 120 or 356,46,"Sair",red,ink,18,leave)
    if lead then cell(panel,150,216,226,46,"Iniciar",gold,ink,21,function() remote:FireServer("start") end) end
end
local function tickUI()
    local now=workspace:GetServerTimeNow()
    for i,r in ipairs(rooms or {}) do
        local left=r.ends and math.max(0,math.ceil(r.ends-now))
        local status=r.state
        if status=="Countdown" or status=="Waiting" then
            status=#r.ids.."/"..r.cap..(r.private and " amigos" or " jogadores")..(left and "  •  "..left.."s" or "")
        elseif status=="Configuration" then status="Configurando"
        elseif status=="Available" then status="Disponível"
        elseif status=="Teleporting" then status="Embarcando" end
        if buttons[i] then buttons[i].Text=status end
        if signs[i] and signs[i].Text~=status then
            signs[i].Text=status
            signs[i].TextColor3=hex(r.state=="Available" and aqua or gold)
        end
        if current==i and timer then
            timer.Text=(r.private and "Só amigos" or "Pública").."   •   "..(left and "Partida em "..left.."s" or "Aguardando o líder")
            if bar then bar.Size=uv(math.clamp((r.ends-now)/20,0,1),1) end
        end
    end
end
redraw=function()
    if panel then panel:Destroy() end
    panel,scale,timer,bar,buttons=nil,nil,nil,nil,{}
    local r=current and rooms[current]
    open.Visible=not r and not chooser
    me:SetAttribute("Boarding",not open.Visible)
    if loading then loading.Enabled=r~=nil and r.state=="Teleporting" end
    if r then
        if r.state=="Configuration" then config(current)
        elseif r.state=="Teleporting" then
            if not loading then card(76,"Preparando...","PÍER 0"..current,colors[current]) end
        else waitForCrew(current,r) end
    elseif chooser then choose() end
    tickUI()
end
remote.OnClientEvent:Connect(function(op,data)
    if op=="error" then notice(data) return end
    if op=="progress" then
        local label=loading and loading:FindFirstChild("Stage",true)
        if label then label.Text=data end
        return
    end
    if op~="rooms" then return end
    rooms=data
    current=nil
    for i,r in ipairs(data) do
        if table.find(r.ids,me.UserId) then current=i chooser=false break end
    end
    local r=current and data[current]
    local key=r and current.."/"..r.serial.."/"..r.state.."/"..table.concat(r.ids,",") or "-"
    if key~=signature or chooser then signature=key redraw() else tickUI() end
end)
task.spawn(function()
    repeat remote:FireServer("sync") task.wait(2) until rooms
end)
task.spawn(function()
    loading=require(rep:WaitForChild("Crossing"))()
    if current and rooms[current].state=="Teleporting" then redraw() end
end)
-- Physical signs are independent of the controls and attach directly to PlayerGui.
for i=1,5 do
    task.spawn(function()
        local pier=workspace:WaitForChild("Pier"..i)
        local sign=pier:WaitForChild("Sign")
        local face=Instance.new("SurfaceGui")
        face.Name="PierNumber"..i
        face.Adornee=sign
        face.Face=Enum.NormalId.Back
        face.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
        face.CanvasSize=px(400,110)
        face.ResetOnSpawn=false
        face.Parent=playerGui
        cell(face,0,0,400,110,"PÍER  0"..i,ink,colors[i],65)
        local b=Instance.new("BillboardGui")
        b.Adornee=sign
        b.Size=uv(12,2.5)
        b.StudsOffsetWorldSpace=Vector3.new(0,3.1,0)
        b.MaxDistance=79
        b.AlwaysOnTop=false
        b.ResetOnSpawn=false
        b.Parent=playerGui
        local f=cell(b,0,0,1,1,"...",ink,aqua)
        f.Size=uv(1,1)
        f.TextScaled=true
        Instance.new("UITextSizeConstraint",f).MaxTextSize=18
        signs[i]=f
    end)
end
while task.wait(.15) do tickUI() end
