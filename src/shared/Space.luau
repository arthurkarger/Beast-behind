local Tags = game:GetService("CollectionService")
local V = Vector3.new
local Space = {}
local scan=OverlapParams.new()
scan.FilterType=Enum.RaycastFilterType.Include
scan.FilterDescendantsInstances={workspace:WaitForChild("Oficina")}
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

function Space.slideClear(p,dir,distance)
    return not workspace:Blockcast(CFrame.new(p-V(0,1.15,0)),V(1.85,2.8,1.85),dir*distance,cast)
end

-- Only level rails are supported. Endpoints are derived from the server's geometry.
function Space.near(root)
    local best, distance=nil,5
    for _,bar in Tags:GetTagged("VaultRail") do
        local rel=bar.CFrame:PointToObjectSpace(root.Position)
        local d=math.abs(rel.Z)
        if d>=1.05 and d<distance and math.abs(rel.X)<bar.Size.X/2-1.45
            and math.abs(rel.Y-1.5)<0.85 and root.CFrame.LookVector:Dot(bar.CFrame.LookVector)*math.sign(rel.Z)>0.48 then
            best,distance=bar,d
        end
    end
    return best
end

function Space.route(root)
    local bar=Space.near(root)
    if not bar then return end
    local start=root.Position
    local rel=bar.CFrame:PointToObjectSpace(start)
    local side=math.sign(rel.Z)
    local dest=bar.CFrame:PointToWorldSpace(V(rel.X,rel.Y,-side*3.15))
    local floor=workspace:Raycast(dest,V(0,-4,0),cast)
    if not floor or floor.Normal.Y<0.94 or math.abs(floor.Distance-3)>0.65 then return end
    dest=floor.Position+V(0,3,0)
    local top=bar.Position.Y+bar.Size.Y/2
    local high=top+3.16
    local span=dest-start
    if Space.blocked(dest,V(2.4,5.65,2.4)) then return end
    if Space.blocked((start+dest)*0.5+V(0,1.65,0),V(math.abs(span.X)+2.3,8.5,math.abs(span.Z)+2.3),bar) then return end
    return start,dest,high,bar
end
return Space
