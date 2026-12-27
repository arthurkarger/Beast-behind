local UIS=game:GetService("UserInputService")
local CAS=game:GetService("ContextActionService")
local Tween=game:GetService("TweenService")
local Players=game:GetService("Players")
local player=Players.LocalPlayer
local Controls={}

function Controls.new(send)
    local gui=Instance.new("ScreenGui")
    gui.Name="TrainingControls"
    gui.ResetOnSpawn=false
    gui.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets
    gui.DisplayOrder=4
    gui.Parent=player:WaitForChild("PlayerGui")
    local input={sprint=false,back=false,drag=false,delta=Vector2.zero,free=false}
    local black=Color3.fromRGB(21,26,31)
    local red=Color3.fromRGB(125,33,39)
    local green=Color3.fromRGB(25,93,83)
    local function button(label,x,y,width,top)
        local b=Instance.new("TextButton")
        b.Name=label
        b.Text=label
        b.AnchorPoint=Vector2.new(1,top and 0 or 1)
        b.Position=UDim2.new(1,x,top and 0 or 1,y)
        b.Size=UDim2.fromOffset(width,46)
        b.BackgroundColor3=black
        b.BackgroundTransparency=0.14
        b.TextColor3=Color3.new(1,1,1)
        b.Font=Enum.Font.GothamBold
        b.TextSize=12
        b.Visible=top or UIS.TouchEnabled
        b.AutoButtonColor=false
        b.Parent=gui
        local edge=Instance.new("UICorner")
        edge.CornerRadius=UDim.new(0,13)
        edge.Parent=b
        local stroke=Instance.new("UIStroke")
        stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
        stroke.Transparency=0.6
        stroke.Color=Color3.new(1,1,1)
        stroke.Parent=b
        local scale=Instance.new("UIScale")
        scale.Parent=b
        b.Activated:Connect(function()
            scale.Scale=0.92
            Tween:Create(scale,TweenInfo.new(0.14),{Scale=1}):Play()
        end)
        return b
    end
    local mode=button("NORMAL",-12,8,142,true)
    local sprint=button("CORRER",-16,-27,93)
    local crouch=button("AGACHAR",-118,-27,100)
    local jump=button("PULAR",-16,-86,93)
    local rear=button("OLHAR",-118,-86,100)
    local function run(value)
        if input.sprint==value then return end
        input.sprint=value
        send("Sprint",value)
        sprint.BackgroundColor3=value and green or black
    end
    local function duck()
        if not input.hunter then send("Crouch") end
    end
    mode.Activated:Connect(function() send("Mode") end)
    sprint.Activated:Connect(function() run(not input.sprint) end)
    crouch.Activated:Connect(duck)
    -- Begin on press. Waiting for Activated would add finger release latency.
    jump.InputBegan:Connect(function(key)
        if key.UserInputType==Enum.UserInputType.Touch or key.UserInputType==Enum.UserInputType.MouseButton1 then
            input.jump=true
        end
    end)
    function input:takeJump()
        local pressed=self.jump
        self.jump=false
        return pressed
    end
    rear.Activated:Connect(function() input.back=not input.back end)
    function input:display(hunter,low,pending)
        if self.hunter~=hunter then
            self.hunter=hunter
            self.back=false
            self.free=false
            mode.BackgroundColor3=hunter and red or black
        end
        mode.Text=(hunter and "PERSEGUIDOR" or "NORMAL")..(pending and " …" or "")
        if UIS.TouchEnabled then
            jump.Visible=true
            sprint.Visible=true
            crouch.Visible=not hunter
            crouch.Text=low and "LEVANTAR" or "AGACHAR"
            rear.Visible=not hunter
            rear.BackgroundColor3=self.back and green or black
        end
    end
    local stick,knob
    local axes=Vector3.zero
    if UIS.TouchEnabled then
        game:GetService("GuiService").TouchControlsEnabled=false
        local pad=Instance.new("Frame")
        pad.Name="Direcao"
        pad.Size=UDim2.fromOffset(118,118)
        pad.AnchorPoint=Vector2.new(0,1)
        pad.Position=UDim2.new(0,32,1,-24)
        pad.BackgroundColor3=black
        pad.BackgroundTransparency=0.48
        pad.Active=true
        pad.Parent=gui
        Instance.new("UICorner",pad).CornerRadius=UDim.new(1,0)
        local ring=Instance.new("UIStroke",pad)
        ring.Color=Color3.new(1,1,1)
        ring.Transparency=0.6
        knob=Instance.new("Frame")
        knob.AnchorPoint=Vector2.new(0.5,0.5)
        knob.Size=UDim2.fromOffset(50,50)
        knob.Position=UDim2.fromScale(0.5,0.5)
        knob.BackgroundColor3=Color3.fromRGB(231,238,241)
        knob.BackgroundTransparency=0.19
        knob.Parent=pad
        Instance.new("UICorner",knob).CornerRadius=UDim.new(1,0)
        local function steer(key)
            local d=Vector2.new(key.Position.X,key.Position.Y)-(pad.AbsolutePosition+pad.AbsoluteSize*0.5)
            local scale=math.min(1,d.Magnitude/41)
            local v=d.Magnitude>4 and d.Unit*scale or Vector2.zero
            axes=Vector3.new(v.X,0,v.Y)
            knob.Position=UDim2.new(0.5,v.X*34,0.5,v.Y*34)
        end
        pad.InputBegan:Connect(function(key)
            if not stick and key.UserInputType==Enum.UserInputType.Touch then
                stick=key
                steer(key)
            end
        end)
        UIS.TouchMoved:Connect(function(key) if key==stick then steer(key) end end)
    end
    local function releaseStick()
        stick=nil
        axes=Vector3.zero
        if knob then knob.Position=UDim2.fromScale(0.5,0.5) end
    end
    function input:move()
        if UIS:GetFocusedTextBox() or game:GetService("GuiService").MenuIsOpen then return Vector3.zero end
        if stick then return axes end
        local function down(k) return UIS:IsKeyDown(k) and 1 or 0 end
        return Vector3.new(down(Enum.KeyCode.D)-down(Enum.KeyCode.A),0,down(Enum.KeyCode.S)-down(Enum.KeyCode.W))
    end

    CAS:BindActionAtPriority("TrainingJump",function(_,state)
        if UIS:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
        if state==Enum.UserInputState.Begin then input.jump=true end
        return Enum.ContextActionResult.Sink
    end,false,3100,Enum.KeyCode.Space)
    local touch
    UIS.InputBegan:Connect(function(key,consumed)
        if consumed or UIS:GetFocusedTextBox() then return end
        local code=key.KeyCode
        if code==Enum.KeyCode.LeftShift or code==Enum.KeyCode.RightShift then run(true)
        elseif code==Enum.KeyCode.C then duck()
        elseif code==Enum.KeyCode.Q and not input.hunter then input.back=true
        elseif code==Enum.KeyCode.T then send("Mode")
        elseif code==Enum.KeyCode.LeftAlt then input.free=true
        elseif key.UserInputType==Enum.UserInputType.MouseButton2 then input.drag=true
        elseif key.UserInputType==Enum.UserInputType.Touch and not touch
            and key.Position.X>workspace.CurrentCamera.ViewportSize.X*0.35 then touch=key end
    end)
    UIS.InputChanged:Connect(function(key)
        if key==touch or (key.UserInputType==Enum.UserInputType.MouseMovement and
            (input.drag or (input.hunter and not input.free)) and not UIS:GetFocusedTextBox()) then
            input.delta+=Vector2.new(key.Delta.X,key.Delta.Y)*(key==touch and 0.006 or 0.0036)
        end
    end)
    UIS.InputEnded:Connect(function(key)
        local code=key.KeyCode
        if code==Enum.KeyCode.LeftShift or code==Enum.KeyCode.RightShift then run(false)
        elseif code==Enum.KeyCode.Q then input.back=false
        elseif code==Enum.KeyCode.LeftAlt then input.free=false
        elseif key.UserInputType==Enum.UserInputType.MouseButton2 then input.drag=false end
        if touch==key then touch=nil end
        if stick==key then releaseStick() end
    end)
    UIS.WindowFocusReleased:Connect(function()
        releaseStick()
        touch=nil
        input.drag=false
        input.jump=false
        input.free=false
        input.back=false
        run(false)
    end)
    function input:reset()
        releaseStick()
        run(false)
        self.back=false
        self.drag=false
        self.delta=Vector2.zero
        touch=nil
        self.jump=false
    end
    return input
end
return Controls
