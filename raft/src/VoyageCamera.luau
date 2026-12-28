local Players=game:GetService("Players")
local CAS=game:GetService("ContextActionService")
local player=Players.LocalPlayer
local Motion=require(game:GetService("ReplicatedStorage"):WaitForChild("Motion"))
local raft=workspace:WaitForChild("Raft")
local deck=raft:WaitForChild("Deck")
local solids=raft:WaitForChild("StructureCollision")
local v,cf=Vector3.new,CFrame.new
local function root()
    local ch=player.Character
    return ch and ch:FindFirstChild("HumanoidRootPart")
end
local function ease(x) x=math.clamp(x,0,1) return x*x*(3-2*x) end
local cast=RaycastParams.new()
cast.FilterType=Enum.RaycastFilterType.Include
cast.FilterDescendantsInstances={solids,deck}
local function blocked(a,b)
    local dir=b-a
    return dir.Magnitude>.01 and workspace:Raycast(a,dir,cast)
end
-- Bound physical structures only. Sky, resources and local foam never enter
-- the framing calculation. Project all eight corners for each aspect ratio.
local function bounds()
    local lo,hi=deck.Position-v(9,1.9,9),deck.Position+v(9,6.8,9)
    for _,p in ipairs(solids:GetDescendants()) do
        if p:IsA("BasePart") then
            local c,s=p.CFrame,p.Size*.5
            local ext=c.RightVector:Abs()*s.X+c.UpVector:Abs()*s.Y+c.LookVector:Abs()*s.Z
            lo=lo:Min(p.Position-ext)
            hi=hi:Max(p.Position+ext+v(0,5.7,0))
        end
    end
    local center=(lo+hi)*.5
    local corners={}
    for _,x in ipairs({lo.X,hi.X}) do for _,y in ipairs({lo.Y,hi.Y}) do
        for _,z in ipairs({lo.Z,hi.Z}) do corners[#corners+1]=v(x,y,z)-center end
    end end
    return center,corners
end
local function framing(center,corners,aspect,heading,tilt,fov)
    local back=v(math.sin(heading),tilt,math.cos(heading)).Unit
    local frame=CFrame.lookAt(center+back,center)
    local distance=10
    local half=math.tan(math.rad(fov)*.5)
    for _,delta in ipairs(corners) do
        local p=frame:VectorToObjectSpace(delta)
        distance=math.max(distance,p.Z+math.max(math.abs(p.X)/aspect,math.abs(p.Y)*1.19)/half)
    end
    return distance*1.17+2
end
local V={}
local state
local function take(cam)
    local part=root()
    return {cam=cam,mode=cam.CameraType,subject=cam.CameraSubject,pose=cam.CFrame,
        focus=cam.Focus,fov=cam.FieldOfView,from=part and part.Position}
end
local function destination(s)
    local part=root()
    if not part then return s.pose,s.focus end
    local delta=s.from and part.Position-s.from or Vector3.zero
    local pose,focus=s.pose+delta,s.focus+delta
    local hit=blocked(part.Position,pose.Position)
    if hit then
        local offset=pose.Position-part.Position
        pose=cf(part.Position+offset.Unit*math.max(.2,hit.Distance-.55))*pose.Rotation
    end
    return pose,focus
end
function V.release()
    Motion.travelRange=nil
    CAS:UnbindAction("VoyageLock")
    player:SetAttribute("TravelCamera",false)
    if not state then return end
    local s=state.saved
    if state.touch and state.touch.Parent then state.touch.Enabled=state.touchEnabled end
    state=nil
    local cam=workspace.CurrentCamera
    if not cam then return end
    cam.CameraType=Enum.CameraType.Custom
    if cam==s.cam then
        cam.FieldOfView=s.fov
        cam.CFrame,cam.Focus=destination(s)
        if s.subject and s.subject.Parent then cam.CameraSubject=s.subject
        elseif player.Character then
            local hum=player.Character:FindFirstChildOfClass("Humanoid")
            if hum then cam.CameraSubject=hum end
        end
        cam.CameraType=s.mode
    end
end
function V.begin()
    if state then return end
    local cam=workspace.CurrentCamera
    if not cam then return end
    local center,corners=bounds()
    local look=workspace.BlueHour:GetPivot().LookVector
    local yaw=math.atan2(-look.X,-look.Z)
    if Motion.coast then yaw=-.65 end
    state={saved=take(cam),anchor=deck.Position,center=center,corners=corners,yaw=yaw}
    local gui=player:FindFirstChildOfClass("PlayerGui")
    local touch=gui and gui:FindFirstChild("TouchGui")
    if touch and touch:IsA("ScreenGui") then
        state.touch,state.touchEnabled=touch,touch.Enabled
        touch.Enabled=false
    end
    player:SetAttribute("TravelCamera",true)
    CAS:BindActionAtPriority("VoyageLock",function() return Enum.ContextActionResult.Sink end,
        false,4000,table.unpack(Enum.PlayerActions:GetEnumItems()))
end
function V.frame(t)
    local cam=workspace.CurrentCamera
    if not cam then return end
    V.begin()
    if not state then return end
    local s=state.saved
    if s.cam~=cam then
        if s.cam.Parent then s.cam.CameraType=s.mode s.cam.FieldOfView=s.fov end
        s=take(cam)
        state.saved=s
    end
    cam.CameraType=Enum.CameraType.Scriptable
    local center=state.center+(deck.Position-state.anchor)
    local size=cam.ViewportSize
    local aspect=math.max(.28,size.X/math.max(size.Y,1))
    local fov=55+6*ease((t-1)/3)
    local angle=state.yaw-.29+.58*ease((t-.4)/5.2)
    local tilt=.24+.14*math.sin(math.pi*t/6)
    local distance=framing(center,state.corners,aspect,angle,tilt,fov)
    local away=v(math.sin(angle),tilt,math.cos(angle)).Unit
    local eye=center+away*distance*(.94+.18*ease((t-.42)/2))
    -- Give wide portrait shots room inside the painted panorama.
    if t>=.42 and t<5.68 then
        local reach=distance*1.15+state.corners[1].Magnitude
        Motion.travelRange=math.max(Motion.travelRange or 0,reach)
    elseif t>=5.68 then Motion.travelRange=nil end
    local target=center+v(0,1,0)
    local shot=CFrame.lookAt(eye,target)
    local focus=cf(target)
    if t<.48 then
        local offset=-s.pose.LookVector*ease(t/.65)*3
        local hit=blocked(s.pose.Position,s.pose.Position+offset)
        if hit then offset=offset.Unit*math.max(0,hit.Distance-.4) end
        shot=s.pose+offset
        focus=s.focus
        fov=s.fov+3*ease(t/.48)
    elseif t>=.48 and t<1.96 then
        local a=ease((t-.48)/1.48)
        local start=destination(s)
        local delta=start.Position-center
        -- Cut under the wash when a cabin wall blocks the pullback.
        if delta:Dot(away)>1 and not blocked(start.Position,eye) then
            shot=start:Lerp(shot,a)
            fov=s.fov+(fov-s.fov)*a
        end
    elseif t>=4.78 then
        local goal,finalFocus=destination(s)
        local u=ease((t-4.78)/1.22)
        if (goal.Position-center):Dot(away)>0 and not blocked(eye,goal.Position) then
            shot=shot:Lerp(goal,u)
            focus=focus:Lerp(finalFocus,u)
            fov=fov+(s.fov-fov)*u
        elseif t>=5.68 then
            shot,focus,fov=goal,finalFocus,s.fov
        end
    end
    cam.CFrame,cam.Focus,cam.FieldOfView=shot,focus,fov
end
return V
