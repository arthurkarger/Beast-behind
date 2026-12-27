local Tags = game:GetService("CollectionService")
local V = Vector3.new
local Motion=require(script.Parent.Motion)
local Space = {}
local scan=OverlapParams.new()
scan.FilterType=Enum.RaycastFilterType.Include
scan.FilterDescendantsInstances={workspace:WaitForChild("TestFloor")}
scan.RespectCanCollide=true
local cast=RaycastParams.new()
cast.FilterType=scan.FilterType
cast.FilterDescendantsInstances=scan.FilterDescendantsInstances
cast.RespectCanCollide=true

function Space.flat(v)
    return V(v.X,0,v.Z)
end

function Space.blocked(center,size,ignore)
    for _,part in workspace:GetPartBoundsInBox(CFrame.new(center),size,scan) do
        if part ~= ignore then return true end
    end
    return false
end

function Space.canStand(p)
    return not Space.blocked(p+V(0,1.4,0),V(2.2,1.7,2.2))
end

function Space.crossedWall(a,b,low)
    local delta=b-a
    if delta.Magnitude<0.02 then return false end
    if workspace:Raycast(a-V(0,0.85,0),delta,cast) then return true end
    return not low and workspace:Raycast(a+V(0,1.25,0),delta,cast)~=nil
end

-- Inspect the same physical jump on both peers. Never change collisions
-- or move the root to the estimated landing point.
function Space.route(start,velocity)
    local speed=velocity.Magnitude
    if speed<5 then return end
    local dir=velocity.Unit
    local hit=workspace:Raycast(start-V(0,1.75,0),dir*8,cast)
    if not hit or not Tags:HasTag(hit.Instance,"VaultRail") then return end
    local bar=hit.Instance
    local align=math.abs(dir:Dot(bar.CFrame.LookVector))
    if align<0.65 or math.abs(hit.Normal:Dot(bar.CFrame.LookVector))<0.95 then return end
    local dep=bar.Size.Z/align
    local distance=hit.Distance+dep/2
    local center=bar.CFrame:PointToObjectSpace(start+dir*distance)
    if math.abs(center.X)>bar.Size.X/2-1.35 then return end
    local height=bar.Position.Y+bar.Size.Y/2-(start.Y-3)
    local g=workspace.Gravity
    local power,duration=Motion.arc(distance,dep,speed,height,g)
    if not power then return end
    local goal=start+velocity*duration
    local floor=workspace:Raycast(goal,V(0,-4,0),cast)
    if not floor or floor.Instance==bar or floor.Normal.Y<0.92 or math.abs(floor.Distance-3)>0.5 then return end
    if Space.blocked(floor.Position+V(0,2.65,0),V(2.2,5,2.2)) then return end
    local last=start
    -- Sweep a torso/head volume in segments. Feet clear the sill by Motion.arc.
    for i=1,8 do
        local t=duration*i/8
        local pos=start+velocity*t+V(0,power*t-0.5*g*t*t,0)
        if workspace:Blockcast(CFrame.new(last-V(0,0.32,0)),V(1.85,4.65,1.85),pos-last,cast) then return end
        last=pos
    end
    return {
        power=power, height=height, duration=duration, contact=distance/speed,
        kind=bar:GetAttribute("Window") and "Window" or "Barrier",
    }
end
return Space
