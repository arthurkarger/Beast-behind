local V={}
local function v(x,y,z) return setmetatable({X=x,Y=y,Z=z},V) end
V.__index=V
function V.__add(a,b) return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
function V.__sub(a,b) return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
local C={}
C.__index=C
local function frame(p) return setmetatable({Position=p,Rotation=true,UpVector=v(0,1,0)},C) end
function C:PointToWorldSpace(p) return p+self.Position end
function C.__mul(a,b) return a end
Vector3={new=v}
CFrame={new=frame}
Enum={RaycastFilterType={Include=1},HumanoidRigType={R6=1}}
RaycastParams={new=function() return {} end}
OverlapParams=RaycastParams
local shields=0
Instance={new=function(k)
    assert(k=="ForceField")
    shields=shields+1
    return {Destroy=function() shields=shields-1 end}
end}
local deck={CFrame=frame(v(0,1.05,4.5)),Size=v(16,.6,16)}
local extra={CFrame=frame(v(12,9.05,8.5)),Size=v(8,.6,8)}
local shapes={GetChildren=function() return {{PrimaryPart=extra}} end}
local raft={WaitForChild=function(_,k) if k=="Deck" then return deck else return shapes end end}
workspace={}
function workspace:Raycast(p,d)
    local part=math.abs(p.X-12)<=4 and math.abs(p.Z-8.5)<=4 and extra or deck
    local height=part.CFrame.Position.Y+.3
    if math.abs(p.X-part.CFrame.Position.X)>part.Size.X*.5 or p.Y<height or p.Y+d.Y>height then return end
    return {Instance=part,Normal=v(0,1,0),Position=v(p.X,height,p.Z)}
end
function workspace:GetPartBoundsInBox(f)
    if f.Position.X<8 then return {true} end
    return {}
end
local function player(pos,health)
    local root={Position=pos,CFrame=frame(pos),Anchored=false,Size=v(2,2,1)}
    local hum={Health=health or 100,HipHeight=0,RigType=1,RootPart=root}
    local ch={GetAttribute=function() return nil end,FindFirstChildOfClass=function() return hum end}
    root.Parent=ch
    return {Character=ch,root=root}
end
local safe=player(v(0,4.35,4.5))
local swimmer=player(v(32,0,5))
local dead=player(v(-34,0,2),0)
local late=player(v(14,0,0))
local list={safe,swimmer,dead}
local crew=dofile("src/ReturnCrew.luau")(raft,{GetPlayers=function() return list end})
crew.hold()
crew.recall()
assert(safe.root.CFrame.Position==safe.root.Position and swimmer.root.CFrame.Position.X>=8)
assert(not dead.root.Anchored and shields==2)
swimmer.root.Position=swimmer.root.CFrame.Position
list[4]=late
crew.hold()
crew.recall()
local d=late.root.CFrame.Position-swimmer.root.Position
assert(late.root.CFrame.Position.Y>11 and d.X*d.X+d.Z*d.Z>9)
swimmer.root.Parent=nil
crew.release()
assert(not late.root.Anchored and not safe.root.Anchored and shields==0)
print("OK: stationary, swimming, dead, late join, disconnect, blocked base, upper landing, shield cleanup")
