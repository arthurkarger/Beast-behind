-- Local feedback. A swing carries no damage. Only "contact" may show a number.
local Tween=game:GetService("TweenService")
local touch=game:GetService("UserInputService").TouchEnabled
local v,cf,hex=Vector3.new,CFrame.new,Color3.fromHex
local tint={Sunbrand="FF9226",Spear="FFF4BA",IronSpear="CAECFF",Fang="FF9474",CoralBlade="61FFCF",Harpoon="C1F5FF",DepthGun="72DEFF"}
local function slide(node,duration,props)
    Tween:Create(node,TweenInfo.new(duration,Enum.EasingStyle.Quad),props):Play()
end
local function create(folder)
    local p=Instance.new("Part")
    p.Name="Strike"
    p.Size=v(.1,.1,.1)
    p.Transparency=1
    p.Anchored,p.CanQuery,p.CanCollide,p.CanTouch,p.CastShadow=true,false,false,false,false
    local a,b=Instance.new("Attachment"),Instance.new("Attachment")
    a.Parent,b.Parent=p,p
    local line=Instance.new("Beam")
    line.Attachment0,line.Attachment1=a,b
    line.FaceCamera,line.Enabled=true,false
    line.LightEmission,line.LightInfluence=.82,0
    line.Transparency=NumberSequence.new({
        NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.2,.46),
        NumberSequenceKeypoint.new(.66,.05),NumberSequenceKeypoint.new(1,1)})
    line.Parent=p
    local gui=Instance.new("BillboardGui")
    gui.Size=UDim2.fromOffset(76,38)
    gui.MaxDistance,gui.Enabled=72,false
    gui.Parent=p
    local text=Instance.new("TextLabel")
    text.Size=UDim2.fromScale(1,1)
    text.BackgroundTransparency=1
    text.Font=Enum.Font.FredokaOne
    text.TextStrokeColor3=hex("102339")
    text.Parent=gui
    local sample=Instance.new("Sound")
    sample.RollOffMinDistance,sample.RollOffMaxDistance=7,46
    sample.Parent=p
    p.Parent=folder
    return {p=p,a=a,b=b,line=line,gui=gui,text=text,sound=sample,serial=0}
end
return function(folder,player,animator,splash,predator)
    local slots,idx={},0
    local function borrow(where)
        idx=idx%(touch and 10 or 18)+1
        local fx=slots[idx] or create(folder)
        slots[idx]=fx
        fx.serial+=1
        local serial=fx.serial
        fx.gui.Enabled,fx.line.Enabled=false,false
        fx.sound:Stop()
        fx.p.CFrame=cf(where)
        task.delay(.63,function()
            if serial~=fx.serial then return end
            fx.gui.Enabled,fx.line.Enabled=false,false
            fx.sound:Stop()
        end)
        return fx
    end
    local function play(fx,file,speed,volume)
        local sound=fx.sound
        sound.SoundId="rbxasset://sounds/"..file
        sound.PlaybackSpeed,sound.Volume=speed+math.random()*.09,volume
        sound:Play()
    end
    local function stroke(fx,color,from,to,width,curve)
        local beam=fx.line
        fx.a.CFrame,fx.b.CFrame=from,to
        beam.CurveSize0,beam.CurveSize1=curve,-curve
        beam.Segments=curve==0 and 1 or 10
        beam.Color=ColorSequence.new(hex(color),hex("FFFFFF"))
        beam.Width0,beam.Width1=width*.16,width
        beam.Enabled=true
        slide(beam,.155,{Width0=0,Width1=0})
    end
    local function near(pos)
        local cam=workspace.CurrentCamera
        return cam and (cam.CFrame.Position-pos).Magnitude<75
    end
    local function swing(p,clip,t,key,dir)
        local ch=p.Character
        local root=ch and ch:FindFirstChild("HumanoidRootPart")
        if not root or not near(root.Position) then return end
        local wet=clip:sub(1,4)=="dive"
        local stage=tonumber(clip:sub(-1))
        local delay=t+animator.hit(clip)-workspace:GetServerTimeNow()-.055
        if delay<-.28 then return end
        task.delay(math.max(delay,0),function()
            if p.Character~=ch or not root.Parent or root.Anchored then return end
            local fx=borrow(root.Position)
            if key=="Harpoon" or key=="DepthGun" then
                play(fx,"action_jump_land.mp3",wet and 1.25 or 2.3,.31)
                return
            end
            play(fx,"action_falling.ogg",(wet and 1.36 or 2.14)-stage*.11,.19)
            fx.p.CFrame=CFrame.lookAt(root.Position,root.Position+dir)
                *CFrame.Angles(0,0,stage==2 and .37 or stage==3 and -1.1 or -.18)
            local sign=stage==2 and -1 or 1
            if key~="Sunbrand" and key~="CoralBlade" and stage==1 then
                stroke(fx,tint[key],cf(.95,-.12,-1.3),cf(.3,.1,-6.8),.29,0)
            else
                stroke(fx,tint[key],cf(-3*sign,0,-2)*CFrame.Angles(0,1.57,0),
                    cf(3*sign,0,-2)*CFrame.Angles(0,1.57,0),stage==3 and .72 or .46,4)
            end
        end)
    end
    local function contact(p,key,at,damage,details)
        if not near(at) then return end
        local kind,index,wet=details[1],details[2],details[3]
        local fx=borrow(at)
        if key=="Harpoon" or key=="DepthGun" then
            local ch=p.Character
            local hand=ch and (ch:FindFirstChild("Right Arm") or ch:FindFirstChild("RightHand"))
            if hand then stroke(fx,tint[key],cf(hand.Position-at),cf(),.125,0) end
        end
        if damage<=0 then return end
        if kind=="Shark" then predator.hit() end
        local heavy=index==3
        splash(at,heavy and 11 or 6,not wet)
        play(fx,wet and "impact_water.mp3" or "action_jump_land.mp3",heavy and .8 or 1.36,heavy and .46 or .33)
        if p~=player then return end
        local gui,label=fx.gui,fx.text
        gui.StudsOffsetWorldSpace=v(index*.49-.98,.78,0)
        label.Text="−"..damage
        label.TextColor3=hex(heavy and "FFCA40" or tint[key])
        label.TextSize=heavy and 25 or 20
        label.TextTransparency,label.TextStrokeTransparency=0,.18
        gui.Enabled=true
        slide(gui,.57,{StudsOffsetWorldSpace=v(index*.75-1.5,2.68,0)})
        local serial=fx.serial
        task.delay(.31,function()
            if serial==fx.serial then slide(label,.25,{TextTransparency=1,TextStrokeTransparency=1}) end
        end)
    end
    return swing,contact
end
