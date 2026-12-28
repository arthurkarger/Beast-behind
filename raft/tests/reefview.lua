-- Smoke test the real kit loader, joint interpolation and deck-relative prompts.
local V={}
local function v(x,y,z) return setmetatable({X=x or 0,Y=y or 0,Z=z or 0},V) end
function V.__add(a,b) return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
function V.__sub(a,b) return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
function V.__mul(a,b) return v(a.X*b,a.Y*b,a.Z*b) end
function V.__index(a,k)
    if k=="Magnitude" then return math.sqrt(a.X^2+a.Y^2+a.Z^2) end
    return V[k]
end
function V:Lerp(b,n) return self+(b-self)*n end
Vector3={new=v}
math.clamp=function(n,a,b) return math.min(math.max(n,a),b) end
local C={}
C.__index=C
local function cf(x,y,z) return setmetatable({Position=type(x)=="table" and x or v(x,y,z)},C) end
function C.__mul(a,b) return cf(a.Position+b.Position) end
function C:Lerp(b,n) return cf(self.Position:Lerp(b.Position,n)) end
CFrame={new=cf,Angles=function() return cf() end,lookAt=cf}
Color3={fromHex=function() return v(1,1,1) end}
Enum=setmetatable({},{__index=function() return setmetatable({},{__index=function(_,k) return k end}) end})
local made,moved=0,0
local function instance(kind)
    made=made+1
    local obj={kids={}}
    function obj:Destroy() self.Parent=nil end
    function obj:GetChildren() return self.kids end
    function obj:Clone()
        local x=instance(kind)
        x.Name=self.Name
        for _,k in ipairs(self.kids) do k:Clone().Parent=x end
        x.Color=self.Color
        return x
    end
    function obj:ScaleTo(f) assert(f>0) end
    function obj:PivotTo(pose)
        moved=moved+1
        assert(#self.kids>0 and pose.Position.Magnitude<1000)
    end
    return setmetatable(obj,{__newindex=function(o,k,p)
        if k=="Parent" and p and p.kids then table.insert(p.kids,o) end
        rawset(o,k,p)
    end})
end
Instance={new=instance}
local rep={WaitForChild=function(_,k) return k end}
game={GetService=function() return rep end}
script={Parent=rep}
workspace={CurrentCamera={CFrame=cf(0,5,0)}}
for _,k in ipairs({"Scavenge","Forms","Structures","AnglingModels","IslandForms","Motion","ReefKit","Reef","Kit"}) do
    package.loaded[k]=dofile("src/"..k..".luau")
end
local R,M=package.loaded.Reef,package.loaded.Scavenge
local B=dofile("src/BuildRules.luau")
M.layout=B.new()
local deck={Position=v(0,1.05,4.5)}
local ui={tool="Pick"}
local view=dofile("src/ReefView.luau")(M,deck,ui)
local c=R.anchors(B,M.layout)
local states={}
for j=1,9 do states[j]={2,j} end
view.show(c,states)
local count=made
for j=1,110 do
    M.layout.predator=v(-22,0,4)
    deck.Position=v(0,1.05,4.5-.12*j)
    view.update(1800000000+j/25,M.flat(deck.Position))
end
assert(made==count and moved>3000)
local point=R.node(c,3)
local offered={}
view.targets(point+M.flat(deck.Position),function(op,id,pos,lift,label,seq)
    assert(op=="dig" and id==3 and seq==3 and label=="Cobre  2")
    offered[id]=true
end)
assert(offered[3])
view.deposit(3,{0,11})
view.targets(point+M.flat(deck.Position),function(_,id) assert(id~=3) end)
view.deposit(3,{2,12})
view.show(c,states)
assert(made==count)
print("OK: reef clients reuse the same models on sync, animate on the moving deck, remove and refill targets")
