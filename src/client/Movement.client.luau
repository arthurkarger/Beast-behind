local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local RS=game:GetService("ReplicatedStorage")
local me=Players.LocalPlayer
local M=require(RS:WaitForChild("Movement"):WaitForChild("Motion"))
local event=RS:WaitForChild("MovementIntent")
local Controls=require(script.Parent:WaitForChild("Controls"))
local actors,connections={},{}
local current,view,hum,root
local velocity=Vector3.zero
local clientState="Idle"
local latch,flight,launch=false,nil,0
local function send(op,arg,pitch)
    if current and current.Parent and hum.Health>0 then event:FireServer(current,op,arg,pitch) end
end
-- Mount touch controls independently of map streaming and animation setup.
local input=Controls.new(send)
local Space=require(RS.Movement:WaitForChild("Space"))
local View=require(script.Parent:WaitForChild("View"))
local Poses=require(script.Parent:WaitForChild("Poses"))

local function unbind(char)
    actors[char]=nil
    if current~=char then return end
    View.remove(view)
    current,view,hum,root=nil,nil,nil,nil
    velocity=Vector3.zero
    if input.terminal then input.terminal:leave() end
    input:reset()
end

local function bind(player,char)
    if actors[char]~=nil then return end
    actors[char]=false
    task.spawn(function()
        local h=char:WaitForChild("Humanoid",15)
        local r=char:WaitForChild("HumanoidRootPart",15)
        if not h or not r or player.Character~=char or actors[char]==nil then return end
        if player==me then
            if current and current~=char then unbind(current) end
            current,view,hum,root=char,View.new(char),h,r
            h.AutoJumpEnabled=false
            latch,flight,launch=false,nil,0
            h.UseJumpPower=true
            h.JumpPower=M.JumpPower
            h:SetStateEnabled(Enum.HumanoidStateType.Jumping,true)
            h:SetStateEnabled(Enum.HumanoidStateType.Climbing,false)
            if workspace.CurrentCamera then workspace.CurrentCamera.CameraSubject=h end
            if input.terminal then input.terminal:leave() end
    input:reset()
        end
        while actors[char]==false and player.Character==char do
            local rig=Poses.bind(char)
            if rig then actors[char]=rig break end
            task.wait(0.15)
        end
    end)
end
local function watch(player)
    if connections[player] then return end
    connections[player]={
        player.CharacterAdded:Connect(function(c) bind(player,c) end),
        player.CharacterRemoving:Connect(unbind),
    }
    if player.Character then bind(player,player.Character) end
end
Players.PlayerAdded:Connect(watch)
Players.PlayerRemoving:Connect(function(p)
    for _,link in connections[p] or {} do link:Disconnect() end
    connections[p]=nil
    if p.Character then unbind(p.Character) end
end)
for _,p in Players:GetPlayers() do watch(p) end

Run.PreSimulation:Connect(function(dt)
    if not root or not root.Parent then return end
    for char,a in actors do
        if a and a.root.Parent then
            local mine=char==current
            local distance=(a.root.Position-root.Position).Magnitude
            a.elapsed+=dt
            if mine or distance<54 or a.elapsed>=(distance<105 and 1/24 or 1/10) then
                Poses.step(a,math.min(a.elapsed,0.15),mine and view.look or nil,mine and clientState or nil)
                a.elapsed=0
            end
        end
    end
end)

local nextUI,nextLook=0,0
local sent=Vector3.zero
Run:BindToRenderStep("BeastMovement",Enum.RenderPriority.Camera.Value+2,function(dt)
    if not current or not root.Parent or hum.Health<=0 then return end
    dt=math.min(dt,0.1)
    local profile=M[current:GetAttribute("Mode") or "Normal"]
    local hunter=profile==M.Hunter
    local low=current:GetAttribute("Low")
    local time=workspace:GetServerTimeNow()
    local planar=Space.flat(root.AssemblyLinearVelocity)
    local grounded=hum.FloorMaterial~=Enum.Material.Air
    if not grounded then
        latch=false
    elseif not latch or time-launch>0.18 then
        latch,flight=false,nil
    end
    View.render(view,input,root,actors[current],dt)
    hum.AutoRotate=false
    local raw=input:move()
    local forward=CFrame.Angles(0,view.yaw,0)
    local dir=forward:VectorToWorldSpace(raw)
    local pressed=input:takeJump()
    local terminal=input.terminal
    if terminal and terminal.token then
        if hunter or low or raw.Magnitude>0.12 or not grounded then
            terminal:leave()
        else
            if pressed then terminal:answer() end
            local goal=terminal.goal
            local delta=Space.flat(goal.Position-root.Position)
            velocity=Vector3.zero
            hum.Jump=false
            hum.WalkSpeed=math.min(profile.walk,delta.Magnitude*12)
            hum:Move(delta.Magnitude>0.025 and delta.Unit or Vector3.zero,false)
            local cf=root.CFrame
            root.CFrame=cf:Lerp(CFrame.lookAt(cf.Position,cf.Position+goal.LookVector),M.alpha(18,dt))
            clientState=planar.Magnitude>0.6 and "Walking" or "Idle"
            input:display(false,false,false)
            return
        end
    end
    local jump=pressed and M.canJump(grounded,latch,low,not low or Space.canStand(root.Position))
    if not jump and hum.Jump then hum.Jump=false end
    if jump then
        -- Native jump only. Choose launch power once and keep the stick live.
        local approach=planar
        if dir.Magnitude<0.05 or approach:Dot(dir.Unit)<0.75*approach.Magnitude then
            approach=Vector3.zero
        end
        flight=Space.route(root.Position,approach)
        launch,latch=time,true
        if low then send("Jump") end
        low=false
        hum.JumpPower=flight and flight.power or M.JumpPower
        hum.Jump=true
        local a=actors[current]
        if a then
            a.localLaunch=time
            a.localRail=flight
        end
    end
    local target=M.speed(profile,input.sprint,low)
    velocity=M.steer(velocity,dir,target,profile,grounded and not jump,dt)
    hum.WalkSpeed=velocity.Magnitude
    hum:Move(velocity.Magnitude>0.01 and velocity.Unit or Vector3.zero,false)
    if hunter or dir.Magnitude>0.06 then
        local facing=hunter and forward.LookVector or dir.Unit
        local cf=root.CFrame
        root.CFrame=cf:Lerp(CFrame.lookAt(cf.Position,cf.Position+facing),M.alpha(hunter and 22 or 30,dt))
    end
    clientState=M.state(grounded and not latch,root.AssemblyLinearVelocity.Y,low,planar.Magnitude,
        input.sprint,flight,time-(current:GetAttribute("Landed") or 0)<0.11)
    if time>=nextUI then
        nextUI=time+0.05
        input:display(hunter,low,current:GetAttribute("Pending"))
    end
    if time>=nextLook and (view.look-sent).Magnitude>0.075 then
        sent=view.look
        nextLook=time+0.16
        send("Look",sent.X,sent.Y)
    end
end)

-- Keep touch movement usable even while terminal assets are replicating.
task.spawn(function()
    require(script.Parent:WaitForChild("TerminalUI")).mount(input)
end)
