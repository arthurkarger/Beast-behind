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
local smallest,largest,models=1,0,{}
local function instance(kind)
    made=made+1
    local obj={kids={}}
    function obj:Destroy() self.Parent=nil end
    function obj:GetChildren() return self.kids end
    function obj:SetAttribute(key,val) self[key]=val end
    function obj:FindFirstChild(name)
        for _,p in ipairs(self.kids) do if p.Name==name then return p end end
    end
    function obj:Clone()
        local x=instance(kind)
        x.Name=self.Name
        for _,k in ipairs(self.kids) do k:Clone().Parent=x end
        x.Color=self.Color
        return x
    end
    function obj:ScaleTo(f)
        assert(f>0)
        if self.Name=="Crown" then
            smallest,largest=math.min(smallest,f),math.max(largest,f)
        end
    end
    function obj:PivotTo(pose)
        self.at=pose.Position
        models[self.Name]=self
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
for _,k in ipairs({"Scavenge","Forms","Structures","AnglingModels","IslandForms","Motion","ReefShoal","ReefTerrace","ReefSpur","TideKit","ReefKit","Reef","SalvageKit","Coffers","Kit"}) do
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
for j=1,R.count do states[j]={2,j} end
view.show(c,states)
-- Warm each detail layer, then repeatedly change viewpoint and deck origin.
local now=1800000000
local function pointAt(pos)
    workspace.CurrentCamera.CFrame=cf(pos)
    now=now+.1
    view.update(now,M.flat(deck.Position))
end
local function inspect()
    for i,point in ipairs(c) do
        local focus=point+M.flat(deck.Position)
        pointAt(focus)
        local detail=assert(models[({"Shoal","Terrace","Spur"})[i].."Detail"])
        assert(detail.Parent and (detail.at-focus).Magnitude<.001)
        local r=ui.mobile and 18 or 23
        pointAt(focus+v(0,r+1,0))
        assert(detail.Parent)
        pointAt(focus+v(0,r+5,0))
        assert(not detail.Parent)
    end
end
inspect()
local count=made
ui.mobile=true
inspect()
pointAt(v(220,2,4))
pointAt(v(0,5,0))
local close=now
for j=1,110 do
    M.layout.predator=v(-22,0,4)
    deck.Position=v(0,1.05,4.5-.12*j)
    view.update(close+j/24,M.flat(deck.Position))
end
assert(made==count and moved>3000)
assert(smallest<.855 and largest>.99)
assert(models.ForestA and models.KelpB and models.TuftC)
local point=R.node(c,3)
local offered={}
view.targets(point+M.flat(deck.Position),function(op,id,pos,lift,label,seq)
    assert(op=="dig" and id==3 and seq==3 and label=="Cobre  2")
    offered[id]=true
end)
assert(offered[3])
for id=10,15 do
    local found=false
    local target=R.node(c,id)
    view.targets(target+M.flat(deck.Position),function(op,k,pos,lift,label)
        if k==id then
            found=true
            assert(label==(id>12 and "Baú comum" or "Nácar"))
        end
    end)
    assert(found)
end
view.deposit(3,{0,11})
view.targets(point+M.flat(deck.Position),function(_,id) assert(id~=3) end)
view.deposit(3,{2,12})
view.show(c,states)
assert(made==count)
print("OK: desktop and touch reef detail, bell scale and moving vegetation, stable object count, remove and refill targets")

-- Camera enters and leaves the water, then repeats across several grid cells.
local root={Position=v(2,4,0),AssemblyLinearVelocity=v(0,-5,0)}
local user={Character={FindFirstChild=function() return root end}}
local created={}
local sequence={new=function(x) return x end}
local env=setmetatable({
    Instance={new=function(class)
        local o=instance(class)
        created[#created+1]=o
        return o
    end},
    ColorSequence=sequence,NumberSequence=sequence,NumberSequenceKeypoint=sequence,
    Random={new=function() return {NextNumber=function(_,lo,hi) return (lo+hi)/2 end} end},
    game={GetService=function() return {LocalPlayer=user,TouchEnabled=ui.mobile} end}
},{__index=_G})
local function visible(name)
    local n=0
    for _,o in ipairs(created) do
        if o.Name==name and (o.Enabled or (type(o.Transparency)=="number" and o.Transparency<1)) then n=n+1 end
    end
    return n
end
for _,touch in ipairs({false,true}) do
    ui.mobile=touch
    created={}
    local m={surface=function() return 0 end,sunlight=1}
    local update=assert(loadfile("src/TideView.luau","t",env))()(m,{})
    local center=v(0,0,0)
    root.Position=v(2,4,0)
    update(.1,v(0,5,0),center)
    assert(visible("Wake")== (touch and 14 or 22))
    root.Position=v(2,0,0)
    update(.2,v(0,-3,0),center)
    local warm=made
    assert(visible("Wake")==0 and visible("Dive")==11 and visible("Sunshaft")== (touch and 5 or 9))
    assert(visible("Lagoon")==0 and m.pressure==0)
    for i=1,35 do update(.2+i*.1,v(-3*i,-4,9*i),center) end
    assert(made==warm and visible("Dive")==0 and m.dive>.99)
    m.sunlight,m.throttle=0,0
    update(4,v(0,-1,0),center)
    assert(visible("Sunshaft")==0)
    for i=1,15 do update(4+i*.1,v(0,8,8),center) end
    assert(made==warm and visible("Wake")==0 and m.dive<.001)
end
print("OK: PC and touch camera depth, splash, wake, shafts, night and allocation bounds")
