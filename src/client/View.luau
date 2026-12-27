local UIS=game:GetService("UserInputService")
local GuiService=game:GetService("GuiService")
local M=require(game.ReplicatedStorage.Movement.Motion)
local View={}
local rot=CFrame.Angles
local cast=RaycastParams.new()
cast.FilterType=Enum.RaycastFilterType.Include
cast.FilterDescendantsInstances={workspace:WaitForChild("TestFloor")}
cast.RespectCanCollide=true

function View.new(char)
    local parts={}
    local function track(obj)
        if obj:IsA("BasePart") or obj:IsA("Decal") then parts[obj]=true end
    end
    for _,obj in char:GetDescendants() do track(obj) end
    return {char=char,yaw=0,pitch=-0.15,back=0,radius=8.6,height=1.6,fov=70,
        look=Vector3.zero,parts=parts,added=char.DescendantAdded:Connect(track)}
end
function View.remove(v)
    v.added:Disconnect()
    UIS.MouseBehavior=Enum.MouseBehavior.Default
    UIS.MouseIconEnabled=true
end

function View.render(v,input,root,actor,dt)
    local camera=workspace.CurrentCamera
    if not camera then return end
    camera.CameraType=Enum.CameraType.Scriptable
    local hunter=v.char:GetAttribute("Mode")=="Hunter"
    local locked=hunter and not input.free and not GuiService.MenuIsOpen and not UIS:GetFocusedTextBox()
    if UIS.MouseEnabled then
        UIS.MouseBehavior=locked and Enum.MouseBehavior.LockCenter or
            (input.drag and Enum.MouseBehavior.LockCurrentPosition or Enum.MouseBehavior.Default)
        UIS.MouseIconEnabled=not locked
    end
    v.yaw-=input.delta.X
    v.pitch=math.clamp(v.pitch-input.delta.Y,-1.15,1.1)
    input.delta=Vector2.zero
    v.back+=((input.back and not hunter and math.pi or 0)-v.back)*M.alpha(21,dt)
    local low=v.char:GetAttribute("Low")
    local height=hunter and 1.48 or (low and -0.12 or 1.72)
    local run=actor and actor.run or 0
    local bob=actor and actor.bob or 0
    local land=actor and actor.impact or 0
    v.height+=(height-v.height)*M.alpha(17,dt)
    v.fov+=((hunter and 76 or 70)+run*3.5-v.fov)*M.alpha(8,dt)
    local orientation=rot(0,v.yaw+v.back,0)*rot(v.pitch,0,0)
    local offset=Vector3.new(0,v.height+bob*(hunter and 0.047 or 0.026)-land*0.14,0)
    local base=root.Position
    -- Smooth vertical head motion without forcing pitch or delaying yaw.
    v.eyeY=(v.eyeY or base.Y)+(base.Y-(v.eyeY or base.Y))*M.alpha(hunter and 30 or 21,dt)
    offset+=Vector3.new(0,math.clamp(v.eyeY-base.Y,-0.85,0.65),0)
    local headHit=offset.Magnitude>0.001 and workspace:Spherecast(base,0.21,offset,cast)
    local focus=base+(headHit and offset.Unit*math.max(0,headHit.Distance-0.05) or offset)
    local wanted=hunter and 0 or 8.6
    v.radius+=(wanted-v.radius)*M.alpha(hunter and 23 or 11,dt)
    local path=-orientation.LookVector*math.max(v.radius,0.01)
    local hit=workspace:Spherecast(focus,0.34,path,cast)
    if hit then v.radius=math.max(0,hit.Distance-0.08) end
    if v.radius<0.01 then v.radius=0 end
    local hide=hunter or v.radius<1.25
    for part in v.parts do
        if part.Parent then
            local transparency=hide and 1 or 0
            if part.LocalTransparencyModifier~=transparency then part.LocalTransparencyModifier=transparency end
        else v.parts[part]=nil end
    end
    local eye=focus-orientation.LookVector*v.radius
    camera.CFrame=CFrame.new(eye)*orientation
    camera.Focus=CFrame.new(eye+orientation.LookVector*math.max(v.radius,5))
    camera.FieldOfView=v.fov
    local rel=root.CFrame:VectorToObjectSpace(orientation.LookVector)
    v.look=Vector3.new(math.clamp(math.atan2(-rel.X,-rel.Z)/1.65,-1,1),v.pitch/1.15,0)
end
return View
