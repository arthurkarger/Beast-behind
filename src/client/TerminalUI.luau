local RS=game:GetService("ReplicatedStorage")
local H=require(RS.Movement.Hacking)
local event=RS:WaitForChild("TerminalEvent")
local player=game:GetService("Players").LocalPlayer
local touch=game:GetService("UserInputService").TouchEnabled
local rgb,px,at=Color3.fromRGB,UDim2.fromOffset,UDim2.fromScale
local dark,white,green,red=rgb(14,19,23),rgb(241,244,243),rgb(74,239,171),rgb(255,65,61)
local colors={Ready=rgb(12,65,133),Busy=rgb(14,87,132),Fault=rgb(149,20,21),Done=rgb(7,100,72)}
local function make(kind,parent,props)
    local o=Instance.new(kind)
    for key,value in pairs(props) do o[key]=value end
    o.Parent=parent
    return o
end
local function box(parent,kind,size,pos,color,text,radius)
    local o=make(kind,parent,{Size=size,Position=pos,AnchorPoint=Vector2.new(0.5,0.5),
        BackgroundColor3=color,BorderSizePixel=0})
    if text then
        o.Text=text
        o.TextColor3=white
        o.Font=Enum.Font.GothamBold
        o.TextSize=13
    end
    if radius then make("UICorner",o,{CornerRadius=UDim.new(0,radius)}) end
    return o
end
local function clock() return workspace:GetServerTimeNow() end
local function cue(parent,file,vol,rate,limit)
    local s=make("Sound",parent,{SoundId="rbxasset://sounds/"..file,Volume=vol,
        PlaybackSpeed=rate,RollOffMinDistance=6,RollOffMaxDistance=55})
    local generation=0
    return function()
        s:Stop()
        s:Play()
        if limit then
            generation+=1
            local tag=generation
            task.delay(limit,function() if tag==generation and s.Parent then s:Stop() end end)
        end
    end
end
local function ping(parent,rate)
    return cue(parent,"volume_slider.ogg",0.39,rate,0.35)
end
local function setup(model)
    local screen=model:WaitForChild("Display")
    local text=screen:WaitForChild("Glass"):WaitForChild("Output")
    local sparks=make("Sparkles",screen,{Enabled=false,SparkleColor=rgb(255,154,68)})
    local s={model=model,origin=model:GetAttribute("Origin"),screen=screen,text=text,sparks=sparks,
        type=cue(screen,"action_footsteps_plastic.mp3",0.13,2.6,0.055),process=ping(screen,0.69),fault=ping(screen,0.46),
        done=ping(screen,1.32),alert=ping(screen,0.8),tap=0,hum=0,occupied={}}
    for i=1,3 do
        local lamp=model:WaitForChild("Lamp"..i)
        lamp.Material=Enum.Material.Neon
    end
    return s
end
local function update(s,id,now)
    local m=s.model
    local state=m:GetAttribute("State")
    if state~=s.state then
        s.screen.Color=colors[state]
        s.sparks.Enabled=state=="Fault"
        if state=="Fault" then s.fault() task.delay(0.3,s.fault) end
        if state=="Done" and s.state then s.done() end
        s.state=state
    end
    local status="AGUARDANDO  >>"
    if state=="Busy" then
        local hex=string.format("%06X",math.floor(now*7)%16777216)
        status="> READ   "..hex.."\n> SYNC   "..string.rep("|",math.floor(now*6)%12+1)
        if now>s.tap then s.type() s.tap=now+math.random(9,21)/100 end
        if now>s.hum then s.process() s.hum=now+3.4 end
    elseif state=="Fault" then status="ERRO  //  SINAL PERDIDO"
    elseif state=="Done" then status="ACESSO AUTORIZADO" end
    local percent=m:GetAttribute("Progress")
    local message=string.format("BB   /   TERMINAL  %02d\n-------------------------\n%s\n\n%03d%%   [ %d / 3 ]",
        id,status,math.floor(percent),m:GetAttribute("Users"))
    if s.text.Text~=message then s.text.Text=message end
    for slot=1,3 do
        local taken=m:GetAttribute("Seat"..slot)
        s.occupied[slot]=taken
        m["Lamp"..slot].Color=state=="Fault" and red or (taken or state=="Done") and green or rgb(81,157,233)
    end
end
local function alert(s,gui,stamp)
    if s.marker then s.marker:Destroy() end
    local marker=make("BillboardGui",gui,{Adornee=s.screen,Size=px(104,78),AlwaysOnTop=true,
        StudsOffsetWorldSpace=Vector3.new(0,3,0)})
    local icon=box(marker,"TextLabel",px(46,46),at(0.5,0.5),red,"!",23)
    icon.TextSize=30
    s.marker,s.icon,s.untilTime=marker,icon,stamp+H.Alert
    s.alert()
end
local function mount(input)
    local area=workspace:WaitForChild("TestFloor")
    local stations={}
    for i=1,H.Count do stations[i]=setup(area:WaitForChild("Terminal"..i)) end
    local ui={}
    local gui=make("ScreenGui",player:WaitForChild("PlayerGui"),{Name="Objectives",DisplayOrder=6,
        ResetOnSpawn=false,ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets})
    local count=box(gui,"TextLabel",px(185,36),px(104,27),dark,"",8)
    local action=box(gui,"TextButton",px(121,46),UDim2.new(1,-179,1,-109),dark,"",11)
    local banner=box(gui,"TextLabel",px(296,39),at(0.5,0.23),dark,"",8)
    local panel=box(gui,"Frame",px(254,61),UDim2.new(0.5,0,1,-46),dark,nil,9)
    local info=box(panel,"TextLabel",at(0.94,0.50),at(0.5,0.34),dark,"")
    local track=box(panel,"Frame",at(0.88,0.1),at(0.5,0.74),rgb(55,66,71),nil,3)
    local bar=box(track,"Frame",at(0,1),at(0,0.5),green,nil,3)
    bar.AnchorPoint=Vector2.new(0,0.5)
    local dial=box(gui,"Frame",px(186,186),at(0.5,0.46),dark,nil,93)
    dial.BackgroundTransparency=0.09
    local scale=make("UIScale",dial,{Scale=1})
    local segments={}
    for i=0,179 do
        local theta=math.rad(i*2)
        local tick=box(dial,"Frame",px(3.2,6),px(93+79*math.sin(theta),93-79*math.cos(theta)),white)
        tick.Rotation=i*2
        segments[i]=tick
    end
    local holder=box(dial,"Frame",px(180,180),at(0.5,0.5),dark)
    holder.BackgroundTransparency=1
    box(holder,"Frame",px(4,51),px(90,27),red,nil,2)
    local press=box(dial,"TextButton",px(86,86),at(0.5,0.5),rgb(42,51,56),touch and "TOCAR" or "ESPAÇO",43)
    local warnCue=ping(gui,0.91)
    local tones={Perfect=ping(gui,1.67),Good=ping(gui,1.18),Miss=ping(gui,0.5)}
    local feedback={Perfect="PERFEITO   +2%",Good="ACERTO",Miss="FALHA   −5%"}
    local expires,nextScan,lastCount=0,0,-1
    local shown=0
    local function flash(text,color,seconds)
        banner.Text,banner.TextColor3=text,color
        expires=clock()+seconds
    end
    local function clear()
        ui.token,ui.check,ui.id,ui.goal=nil,nil,nil,nil
        dial.Visible,panel.Visible=false,false
        input.jump=false
        nextScan=0
    end
    function ui:leave()
        if self.token then event:FireServer(player.Character,"Leave",self.id,self.token) end
        clear()
    end
    function ui:interact()
        if self.token then self:leave()
        elseif self.near then event:FireServer(player.Character,"Join",self.near) end
    end
    function ui:answer()
        local check=self.check
        if check and self.token and clock()>=check.start then
            self.check=nil
            dial.Visible=false
            event:FireServer(player.Character,"Answer",self.id,self.token,check.id)
        end
    end
    action.Activated:Connect(function() ui:interact() end)
    press.InputBegan:Connect(function(key)
        if key.UserInputType==Enum.UserInputType.Touch or key.UserInputType==Enum.UserInputType.MouseButton1 then ui:answer() end
    end)
    clear()
    action.Visible,banner.Visible=false,false
    input.terminal=ui
    event.OnClientEvent:Connect(function(op,id,token,value)
        local s=stations[id]
        if op=="Alert" then
            alert(s,gui,token)
        elseif op=="Enter" then
            ui.id,ui.token,ui.goal=id,token,H.goal(s.origin,value)
            shown=s.model:GetAttribute("Progress")
            input.jump=false
            nextScan=0
        elseif ui.token==token and ui.id==id then
            if op=="Exit" then clear()
            elseif op=="Check" then
                ui.check=value
                warnCue()
                for i,tick in pairs(segments) do
                    local d=i*2-value.angle
                    local hit=d>=0 and d<=H.Arc
                    tick.BackgroundColor3=hit and (d<=H.Perfect and green or white) or rgb(75,85,92)
                    tick.Size=px(3.2,hit and 13 or 5)
                end
            elseif op=="Result" then
                ui.check=nil
                tones[value]()
                flash(feedback[value],value=="Miss" and red or green,0.9)
            elseif op=="Pause" then ui.check=nil end
        end
    end)
    game:GetService("RunService").RenderStepped:Connect(function(dt)
        local now=clock()
        local char=player.Character
        local root=char and char:FindFirstChild("HumanoidRootPart")
        local hunter=char and char:GetAttribute("Mode")=="Hunter"
        if now>=nextScan then
            nextScan=now+0.10
            ui.near=nil
            for i,s in ipairs(stations) do
                update(s,i,now)
                if root and not hunter and not char:GetAttribute("Low") and
                    (s.state=="Ready" or s.state=="Busy") and H.nearest(s.origin,root.Position,s.occupied) then ui.near=i end
            end
            action.Visible=ui.token~=nil or ui.near~=nil
            action.Text=(touch and "" or "[E]  ")..(ui.token and "CANCELAR" or "HACKEAR")
            action.BackgroundColor3=ui.token and rgb(121,36,39) or rgb(21,76,72)
            local total=area:GetAttribute("Completed") or 0
            count.Text="COMPUTADORES   "..total.." / "..H.Count
            if total==H.Count and lastCount>=0 and total~=lastCount then flash("TODOS OS COMPUTADORES HACKEADOS",green,4) end
            lastCount=total
        end
        for _,s in ipairs(stations) do
            if s.marker then
                local left=s.untilTime-now
                if left<=0 or not hunter then s.marker:Destroy() s.marker=nil
                else
                    local size=47+math.sin(left*9)*5
                    s.icon.Size=px(size,size)
                    s.icon.BackgroundTransparency=1-math.min(1,left*2)
                    s.icon.TextTransparency=s.icon.BackgroundTransparency
                end
            end
        end
        banner.Visible=now<expires
        panel.Visible=ui.token~=nil
        if ui.token then
            local station=stations[ui.id].model
            local target=station:GetAttribute("Progress")
            shown+=(target-shown)*(1-math.exp(-13*dt))
            bar.Size=at(shown/100,1)
            local fault=station:GetAttribute("State")=="Fault"
            bar.BackgroundColor3=fault and red or green
            info.Text=string.format("%s   %d%%    •    %d / 3",fault and "FALHA" or "HACKEANDO",math.floor(shown),station:GetAttribute("Users"))
        end
        local age=ui.check and now-ui.check.start
        dial.Visible=age~=nil and age>=0 and age<=H.Revolution
        if dial.Visible then
            holder.Rotation=360*age/H.Revolution
            scale.Scale=math.min(1,gui.AbsoluteSize.Y/343)*(0.91+0.09*math.min(1,age*12,(H.Revolution-age)*14))
        end
    end)
end
return {mount=mount}
