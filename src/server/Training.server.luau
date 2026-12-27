local Players=game:GetService("Players")
Players.CharacterAutoLoads=false
local Run=game:GetService("RunService")
local RS=game:GetService("ReplicatedStorage")
local event=RS.MovementIntent
local Motion=require(RS.Movement.Motion)
local buildYard=require(script.Parent.Yard)
buildYard()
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
    if s.action or (s.low and not Space.canStand(s.root.Position)) then
        s.pending=not s.pending
        s.char:SetAttribute("Pending",s.pending)
        return
    end
    s.pending=false
    s.char:SetAttribute("Pending",false)
    posture(s,false)
    s.mode=s.mode=="Normal" and "Hunter" or "Normal"
    profiles[s.player]=s.mode
    s.char:SetAttribute("Mode",s.mode)
end

local function resetBudget(s)
    s.safe=s.root.CFrame
    s.allowance=4
    s.limit=Motion[s.mode].walk
end

-- Spending a small distance reserve absorbs packet jitter without adding
-- a fresh tolerance on every frame. Never accept a shortcut through walls.
local function validate(s,limit,dt)
    local root=s.root
    local last=s.safe.Position
    local delta=root.Position-last
    s.limit=math.max(limit,s.limit-Motion[s.mode].brake*dt)
    s.allowance=math.min(4+s.limit*dt,s.allowance+s.limit*dt*1.04)
    local distance=Space.flat(delta).Magnitude
    if distance>s.allowance or delta.Y>2.6 or Space.crossedWall(last,root.Position,s.low) then
        root.CFrame=s.safe
        root.AssemblyLinearVelocity=Vector3.zero
        return false
    end
    s.allowance-=distance
    s.safe=root.CFrame
    return true
end

local function finish(s)
    if s.action=="Vaulting" then
        s.root.Anchored=false
        s.hum.AutoRotate=true
        s.root.AssemblyLinearVelocity=Vector3.zero
    elseif s.action=="Sliding" then
        posture(s,not Space.canStand(s.root.Position))
        s.hum.AutoRotate=true
        s.root.AssemblyLinearVelocity=Vector3.zero
        s.hum:Move(Vector3.zero)
    end
    s.action=nil
    s.char:SetAttribute("Action",nil)
    resetBudget(s)
end

local function special(s,kind)
    if s.action or s.low or s.hum.FloorMaterial==Enum.Material.Air or s.recover>0 or now()<s.ready then return end
    local profile=Motion[s.mode]
    local root=s.root
    if not validate(s,Motion.speed(profile,s.sprint,s.low),0) then return end
    local planar=Space.flat(root.AssemblyLinearVelocity)
    if kind=="Sliding" then
        if not profile.crouch or not s.sprint or now()<s.slideReady or planar.Magnitude<Motion.MinSlide then return end
        s.dir=planar.Unit
        if s.dir:Dot(root.CFrame.LookVector)<0.45 or not Space.slideClear(root.Position,s.dir,1.2) then return end
        s.initial=math.min(profile.run,planar.Magnitude)
        s.slideReady=now()+Motion.SlideCooldown
        s.char:SetAttribute("SlideReady",s.slideReady)
        s.duration=Motion.SlideTime
        posture(s,true)
        s.char:SetAttribute("SlideDir",s.dir)
        s.char:SetAttribute("Initial",s.initial)
    else
        local a,b,high,bar=Space.route(root)
        if not a then return end
        s.start,s.dest,s.high,s.bar=a,b,high,bar
        s.dir=Space.flat(b-a).Unit
        local fast=s.sprint and planar.Magnitude>=9 and s.mode=="Normal"
        s.duration=fast and profile.fast or profile.slow
        s.char:SetAttribute("Fast",fast)
        root.Anchored=true
    end
    s.action=kind
    s.state=kind
    s.char:SetAttribute("State",kind)
    s.hum.AutoRotate=false
    s.at=now()
    s.ready=s.at+s.duration+0.2
    s.char:SetAttribute("Started",s.at)
    s.char:SetAttribute("Duration",s.duration)
    s.char:SetAttribute("Action",kind)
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
    elseif op=="Crouch" and not s.action and s.mode=="Normal" and now()>=s.nextLow then
        s.nextLow=now()+0.16
        if s.low then
            if Space.canStand(s.root.Position) then posture(s,false) end
        elseif s.hum.FloorMaterial~=Enum.Material.Air then posture(s,true) end
    elseif op=="Sliding" or op=="Vaulting" then
        special(s,op)
    end
end)

local function step(s,dt)
    local hum,root=s.hum,s.root
    if hum.Health<=0 or not root.Parent then return end
    s.tokens=math.min(18,s.tokens+dt*14)
    local p=Motion[s.mode]
    local time=now()
    if s.action then
        local t=math.clamp((time-s.at)/s.duration,0,1)
        if s.action=="Vaulting" then
            local u,h=Motion.vaultCurve(t)
            local pos=s.start:Lerp(s.dest,u)
            pos=pos+Vector3.new(0,(s.high-pos.Y)*h,0)
            if Space.blocked(pos,Vector3.new(2,5.55,2),s.bar) then
                root.CFrame=CFrame.lookAt(s.start,s.start+s.dir)
                finish(s)
                return
            end
            root.CFrame=CFrame.lookAt(pos,pos+s.dir)
        else
            local speed=Motion.slideSpeed(s.initial,t)
            if not validate(s,speed,dt) or not Space.slideClear(root.Position,s.dir,speed*dt+0.25)
                or hum.FloorMaterial==Enum.Material.Air then
                finish(s)
                return
            end
            hum.WalkSpeed=speed
            hum:Move(s.dir)
        end
        if t>=1 then finish(s) end
        return
    end
    if s.pending and (not s.low or Space.canStand(root.Position)) then switch(s) end
    local grounded=hum.FloorMaterial~=Enum.Material.Air
    if not grounded then
        s.fall=math.max(s.fall,-root.AssemblyLinearVelocity.Y)
    elseif s.fall>0 then
        local impact=Motion.impact(s.fall)
        if impact>0.05 then
            s.recover=0.09+impact*0.23
            s.char:SetAttribute("Impact",impact)
            s.char:SetAttribute("Landed",time)
        end
        s.fall=0
    end
    s.recover=math.max(0,s.recover-dt)
    local limit=Motion.speed(p,s.sprint,s.low)
    if s.recover>0.15 then limit*=0.7 end
    hum.WalkSpeed=limit
    validate(s,grounded and limit or p.run,dt)
    local state=Motion.state(nil,grounded,s.recover,s.low,Space.flat(root.AssemblyLinearVelocity).Magnitude,s.sprint)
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
    hum.JumpPower=0
    hum.JumpHeight=0
    hum.AutoJumpEnabled=false
    hum:SetStateEnabled(Enum.HumanoidStateType.Jumping,false)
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
    local s={clearance=clearance,player=player,char=model,hum=hum,root=root,mode=mode,ready=0,slideReady=0,
        tokens=18,nextLook=0,nextLow=0,nextMode=0,fall=0,recover=0,allowance=0,sprint=false,pending=false}
    model:SetAttribute("Mode",mode)
    model:SetAttribute("State","Idle")
    hum.WalkSpeed=Motion[mode].walk
    posture(s,false)
    local animate=model:FindFirstChild("Animate")
    if animate then animate:Destroy() end
    model:PivotTo(CFrame.new((player.UserId%5-2)*4,3.4,43))
    model.Parent=workspace
    player.Character=model
    resetBudget(s)
    sessions[player]=s
    hum.Died:Once(function()
        if sessions[player]~=s then return end
        sessions[player]=nil
        root.Anchored=false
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
