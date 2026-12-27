local Players=game:GetService("Players")
Players.CharacterAutoLoads=false
local Run=game:GetService("RunService")
local RS=game:GetService("ReplicatedStorage")
local event=RS.MovementIntent
local Motion=require(RS.Movement.Motion)
local build=require(script.Parent.Stations)
local floor,stations=build()
local terminals=require(script.Parent.Terminals)(floor,stations)
local Space=require(RS.Movement.Space)
local sessions={}
local profiles={}
local function now() return workspace:GetServerTimeNow() end

local function posture(s,low)
    if low==s.low then return end
    s.low=low
    for _,part in s.char:GetDescendants() do
        if part==s.clearance then
            part.CollisionGroup="Clearance"
            part.CanCollide=low
        elseif part:IsA("BasePart") then
            part.CollisionGroup=low and "LowBody" or "Standing"
        end
    end
    s.char:SetAttribute("Low",low)
end

local function switch(s)
    if s.low and not Space.canStand(s.root.Position) then
        s.pending=not s.pending
        s.char:SetAttribute("Pending",s.pending)
        return
    end
    s.pending=false
    s.char:SetAttribute("Pending",false)
    posture(s,false)
    terminals.cancel(s.player)
    s.mode=s.mode=="Normal" and "Hunter" or "Normal"
    profiles[s.player]=s.mode
    s.char:SetAttribute("Mode",s.mode)
end

local function resetBudget(s)
    s.safe=s.root.CFrame
    s.allowance=5
    s.ground=s.root.Position
    s.planar=Vector3.zero
    s.limit=Motion[s.mode].walk
end

-- Spending a small distance reserve absorbs packet jitter without adding
-- a fresh tolerance on every frame. Never accept a shortcut through walls.
local function validate(s,limit,dt)
    local root=s.root
    local last=s.safe.Position
    local delta=root.Position-last
    s.limit=math.max(limit,s.limit-Motion[s.mode].brake*dt)
    s.allowance=math.min(5+s.limit*dt,s.allowance+s.limit*dt*1.04)
    local distance=Space.flat(delta).Magnitude
    local rise=root.Position.Y-s.ground.Y
    local maxRise=Motion.JumpPower^2/(2*math.max(1,workspace.Gravity))+1.35
    if distance>s.allowance or rise>maxRise or Space.crossedWall(last,root.Position,s.low) then
        root.CFrame=s.safe
        root.AssemblyLinearVelocity=Vector3.zero
        return false
    end
    s.allowance-=distance
    s.safe=root.CFrame
    return true
end

event.OnServerEvent:Connect(function(player,char,op,arg,pitch)
    local s=sessions[player]
    if not s or s.char~=char or s.hum.Health<=0 or s.tokens<1 then return end
    s.tokens-=1
    if op=="Look" then
        if typeof(arg)=="number" and typeof(pitch)=="number" and math.abs(arg)<=1 and math.abs(pitch)<=1 and now()>=s.nextLook then
            s.nextLook=now()+0.115
            char:SetAttribute("Look",Vector3.new(arg,pitch,0))
        end
    elseif op=="Sprint" and typeof(arg)=="boolean" then
        s.sprint=arg
        char:SetAttribute("Sprint",arg)
    elseif op=="Mode" and now()>=s.nextMode then
        s.nextMode=now()+0.32
        switch(s)
    elseif op=="Crouch" and s.mode=="Normal" then
        if not s.low or Space.canStand(s.root.Position) then posture(s,not s.low) end
    elseif op=="Jump" and s.low and Space.canStand(s.root.Position) then
        posture(s,false)
    end
end)

-- Jump physics belong to the ordinary humanoid. This server derives
-- visual context from observed takeoff, never from a supplied endpoint.
local function flight(s,grounded,planar,vertical,time)
    local char=s.char
    if grounded then
        if s.airborne then
            local impact=Motion.impact(s.fall)
            if impact>0.05 then
                s.landUntil=time+0.11
                char:SetAttribute("Impact",impact)
                char:SetAttribute("Landed",time)
            end
            char:SetAttribute("Rail",nil)
        end
        s.ground=s.root.Position
        s.planar=planar
        s.airborne=false
        s.fall=0
        s.rail=nil
        return
    end
    if not s.airborne then
        s.airborne=true
        if vertical>3 then
            local v=s.planar.Magnitude>4 and s.planar or planar
            local limit=Motion[s.mode].run
            if v.Magnitude>limit then v=v.Unit*limit end
            local route=Space.route(s.ground,v)
            if route then
                s.rail=route
                char:SetAttribute("RailHeight",route.height)
                char:SetAttribute("Contact",route.contact)
                char:SetAttribute("Flight",route.duration)
                char:SetAttribute("Rail",route.kind)
            end
            char:SetAttribute("Takeoff",time)
        end
    end
    s.fall=math.max(s.fall,-vertical)
end

local function step(s,dt)
    local hum,root=s.hum,s.root
    if hum.Health<=0 or not root.Parent then return end
    s.tokens=math.min(18,s.tokens+dt*14)
    local p=Motion[s.mode]
    local time=now()
    if s.pending and (not s.low or Space.canStand(root.Position)) then switch(s) end
    local velocity=root.AssemblyLinearVelocity
    local grounded=hum.FloorMaterial~=Enum.Material.Air
    local limit=Motion.speed(p,s.sprint,s.low)
    if hum.WalkSpeed~=limit then hum.WalkSpeed=limit end
    if not validate(s,grounded and limit or p.run,dt) then return end
    local planar=Space.flat(velocity)
    flight(s,grounded,planar,velocity.Y,time)
    local state=Motion.state(grounded,velocity.Y,s.low,planar.Magnitude,s.sprint,s.rail,time<s.landUntil)
    if state~=s.state then
        s.char:SetAttribute("State",state)
        s.state=state
    end
end

Run.Heartbeat:Connect(function(dt)
    for _,s in sessions do step(s,dt) end
end)

local function spawnR6(player)
    local model
    for attempt=1,3 do
        local ok,result=pcall(function()
            local desc=Players:GetHumanoidDescriptionFromUserIdAsync(player.UserId)
            return Players:CreateHumanoidModelFromDescriptionAsync(desc,Enum.HumanoidRigType.R6)
        end)
        if ok then model=result break end
        warn("R6 appearance unavailable",player.UserId,result)
        task.wait(attempt)
        if not player.Parent then return end
    end
    if not model then
        task.delay(5,function() if player.Parent then spawnR6(player) end end)
        return
    end
    if not player.Parent then model:Destroy() return end
    local hum,root=model:FindFirstChildOfClass("Humanoid"),model.HumanoidRootPart
    model.Name=player.Name
    hum.DisplayName=player.DisplayName
    hum.UseJumpPower=true
    hum.JumpPower=Motion.JumpPower
    hum.AutoJumpEnabled=false
    hum:SetStateEnabled(Enum.HumanoidStateType.Jumping,true)
    hum:SetStateEnabled(Enum.HumanoidStateType.Climbing,false)
    -- A low, welded clearance box keeps an actual collision surface beneath
    -- tagged overhead beams even when the tall R6 parts ignore those beams.
    local clearance=Instance.new("Part")
    clearance.Name="Clearance"
    clearance.Size=Vector3.new(1.85,2.65,1.85)
    clearance.Transparency=1
    clearance.Massless=true
    clearance.CanTouch=false
    clearance.CanCollide=false
    clearance.CFrame=root.CFrame*CFrame.new(0,-0.82,0)
    clearance.Parent=model
    local weld=Instance.new("WeldConstraint")
    weld.Part0=root
    weld.Part1=clearance
    weld.Parent=clearance
    local mode=profiles[player] or "Normal"
    local s={clearance=clearance,player=player,char=model,hum=hum,root=root,mode=mode,
        tokens=18,nextLook=0,nextMode=0,fall=0,landUntil=0,allowance=0,sprint=false,pending=false}
    model:SetAttribute("Mode",mode)
    model:SetAttribute("State","Idle")
    hum.WalkSpeed=Motion[mode].walk
    posture(s,false)
    local animate=model:FindFirstChild("Animate")
    if animate then animate:Destroy() end
    model:PivotTo(CFrame.new((player.UserId%5-2)*2.5,3.4,0))
    model.Parent=workspace
    player.Character=model
    resetBudget(s)
    sessions[player]=s
    hum.Died:Once(function()
        if sessions[player]~=s then return end
        sessions[player]=nil
        task.delay(Players.RespawnTime,function()
            model:Destroy()
            if player.Parent and not sessions[player] then spawnR6(player) end
        end)
    end)
end
Players.PlayerRemoving:Connect(function(player)
    sessions[player]=nil
    profiles[player]=nil
end)
Players.PlayerAdded:Connect(spawnR6)
for _,p in Players:GetPlayers() do task.spawn(spawnR6,p) end
