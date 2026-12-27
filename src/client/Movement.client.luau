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
            h:SetStateEnabled(Enum.HumanoidStateType.Jumping,false)
            h:SetStateEnabled(Enum.HumanoidStateType.Climbing,false)
            if workspace.CurrentCamera then workspace.CurrentCamera.CameraSubject=h end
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
    local action=current:GetAttribute("Action")
    local low=current:GetAttribute("Low")
    local time=workspace:GetServerTimeNow()
    local planar=Space.flat(root.AssemblyLinearVelocity)
    local grounded=hum.FloorMaterial~=Enum.Material.Air
    local recover=(current:GetAttribute("Landed") or 0)+0.09+(current:GetAttribute("Impact") or 0)*0.23-time
    clientState=M.state(action,grounded,recover,low,planar.Magnitude,input.sprint)
    View.render(view,input,root,actors[current],dt)
    hum.Jump=false
    hum.AutoRotate=false
    if action=="Vaulting" or root.Anchored then
        velocity=Vector3.zero
        hum:Move(Vector3.zero)
    elseif action=="Sliding" then
        local dir=current:GetAttribute("SlideDir") or root.CFrame.LookVector
        local progress=(time-(current:GetAttribute("Started") or time))/M.SlideTime
        local speed=M.slideSpeed(current:GetAttribute("Initial") or 0,progress)
        if not Space.slideClear(root.Position,dir,speed*dt+0.18) then speed=0 end
        velocity=dir*speed
        hum.WalkSpeed=speed
        hum:Move(dir,false)
    else
        -- Keep locomotion relative to the original yaw even during a rear glance.
        local raw=input:move()
        if raw.Magnitude>1 then raw=raw.Unit end
        local forward=CFrame.Angles(0,view.yaw,0)
        local dir=forward:VectorToWorldSpace(raw)
        local target=M.speed(profile,input.sprint,low)
        if recover>0.15 then target*=0.7 end
        local change=dir*target-velocity
        local rate=change:Dot(velocity)<0 and profile.brake or profile.accel
        velocity+=change.Magnitude>rate*dt and change.Unit*rate*dt or change
        hum.WalkSpeed=velocity.Magnitude
        hum:Move(velocity.Magnitude>0.01 and velocity.Unit or Vector3.zero,false)
        if hunter or dir.Magnitude>0.06 then
            local facing=hunter and forward.LookVector or dir.Unit
            local cf=root.CFrame
            root.CFrame=cf:Lerp(CFrame.lookAt(cf.Position,cf.Position+facing),M.alpha(hunter and 18 or 22,dt))
        end
    end
    if time>=nextUI then
        nextUI=time+0.065
        local ready=grounded and recover<=0 and not low and not action
        local slide=ready and not hunter and input.sprint and planar.Magnitude>=M.MinSlide
            and time>=(current:GetAttribute("SlideReady") or 0)
        input:display(hunter,low,action~=nil,ready and Space.near(root)~=nil,slide,current:GetAttribute("Pending"))
    end
    if time>=nextLook and (view.look-sent).Magnitude>0.075 then
        sent=view.look
        nextLook=time+0.16
        send("Look",sent.X,sent.Y)
    end
end)
