return function()
    local service=game:GetService("TeleportService")
    local gui=Instance.new("ScreenGui")
    gui.Name="VoyageScreen"
    gui.DisplayOrder=500
    gui.ResetOnSpawn=false
    gui.IgnoreGuiInset=true
    local function shape(parent,x,y,w,h,color,text,size)
        local f=Instance.new(text and "TextLabel" or "Frame")
        f.AnchorPoint=Vector2.new(.5,.5)
        f.Position=UDim2.fromScale(x,y)
        f.Size=UDim2.fromOffset(w,h)
        f.BackgroundColor3=Color3.fromHex(color)
        f.BorderSizePixel=0
        if text then
            f.BackgroundTransparency=1
            f.Font=Enum.Font.FredokaOne
            f.TextColor3=f.BackgroundColor3
            f.TextSize=size
            f.Text=text
        end
        f.Parent=parent
        return f
    end
    local bg=shape(gui,.5,.5,1,1,"13253B")
    bg.Size=UDim2.fromScale(1,1)
    local sun=shape(bg,.5,.36,108,108,"FFCA40")
    Instance.new("UICorner",sun).CornerRadius=UDim.new(1,0)
    local boat=shape(sun,.5,.85,96,16,"D57542")
    shape(boat,.45,-2,5,76,"13253B")
    for j=1,6 do shape(boat,.5+j*.041,-4.3+j*.62,j*8,11,"FFF9E9") end
    for j=1,3 do shape(sun,.5,1+j*.079,204-j*43,5,"39E4D4") end
    local stage=shape(bg,.5,.67,310,40,"FFF9E9","Preparing your voyage...",22)
    stage.Name="Stage"
    stage.TextScaled=true
    Instance.new("UITextSizeConstraint",stage).MaxTextSize=22
    local tips={"Use bandagens para reviver aliados.","Fique de olho na sede.","Proteja a jangada dos tubarões."}
    shape(bg,.5,.79,310,30,"39E4D4",tips[math.random(#tips)],15)
    local dots=shape(bg,.5,.89,120,24,"FFCA40","•",20)
    gui:GetPropertyChangedSignal("Enabled"):Connect(function()
        if not gui.Enabled then stage.Text="Preparing your voyage..." end
    end)
    pcall(function() service:SetTeleportGui(gui:Clone()) end)
    gui.Enabled=false
    gui.Parent=game.Players.LocalPlayer:WaitForChild("PlayerGui")
    task.spawn(function()
        while gui.Parent do
            if gui.Enabled then
                boat.Rotation=math.sin(os.clock()*3)*6
                dots.Text=string.rep("• ",math.floor(os.clock()*3)%3+1)
            end
            task.wait(gui.Enabled and .05 or .3)
        end
    end)
    return gui
end
