-- Actual event lifecycle, including the server island builder. Roblox engine
-- instances, CFrames and the network are replaced by a minimal in-memory scene.
local C=dofile("src/WatersConfig.luau")
local coast=dofile("src/Coast.luau")
local B=dofile("src/BuildRules.luau")
local forms=dofile("src/IslandForms.luau")
local layouts=dofile("src/IslandLayouts.luau")
local tide=dofile("src/TideKit.luau")
local props=dofile("src/Structures.luau")
local rng={NextInteger=function(_,a,b) return math.random(a,b) end,
    NextNumber=function(_,a,b) return (a or 0)+math.random()*((b or 1)-(a or 0)) end}
math.randomseed(905)
local s=B.new()
assert(coast.berth(B,s)==17)
B.set(s,{id=1,k="Foundation",h=0,x=6,z=-1},true)
local x,z=coast.berth(B,s)
assert(x==65 and z==-4)
for name,m in pairs(layouts) do
    local g=forms[name]
    local h=assert(coast.height(g,4,m.landing))
    assert(h<1)
    local count=#g
    for _,k in ipairs({"Palm","Breadfruit","Basalt","Slate","FanFern","BeachGrass","sites","chests"}) do
        for _,p in ipairs(m[k]) do
            local function check(dx,dz)
                assert(coast.height(g,p[1]+dx,p[2]+dz),name.." "..k.." "..p[1]..","..p[2])
            end
            check(0,0)
            if k=="FanFern" then assert(coast.height(g,p[1],p[2])>0) end
            if k=="sites" or k=="chests" then
                if k=="chests" then
                    local a=math.rad(p[3])
                    local h=coast.height(g,p[1],p[2])
                    for dx=-2,2 do for dz=-2,2 do
                        local xx,zz=dx*1.04,dz*.74
                        local x1=p[1]+xx*math.cos(a)+zz*math.sin(a)
                        local z1=p[2]-xx*math.sin(a)+zz*math.cos(a)
                        assert(math.abs(assert(coast.height(g,x1,z1))-h)<.85,name.." uneven chest")
                    end end
                end
                for _,j in ipairs({"Palm","Breadfruit","Basalt","Slate","chests"}) do
                    for _,q in ipairs(m[j]) do
                        if p~=q then
                            local dist=math.sqrt((p[1]-q[1])^2+(p[2]-q[2])^2)
                            local r=j=="chests" and 2 or (j=="Palm" or j=="Breadfruit") and 1.3 or 3.2
                            local gap=dist-r*(j=="chests" and 1 or q[3])-(k=="chests" and 2.2 or 1.2)
                            assert(gap>=0,name.." overlap "..k.." "..j)
                        end
                    end
                end
            else count=count+#forms[k] end
        end
    end
    print(name,count,"before loot")
end
for _,duration in ipairs({3,20,36,90}) do
    local d,speed=142,1
    for i=0,duration*30 do
        local n,u=coast.approach(duration-i/30,duration)
        assert(n<=d+.00001 and u<=speed)
        d,speed=n,u
    end
    assert(d==0 and speed==0)
end
local cf={}
function cf.__mul(a,b) return a end
function cf:ToObjectSpace(x) return x end
cf.__index=cf
local function vec(x,y,z) return {X=x,Y=y,Z=z} end
local function frame(...) return setmetatable({Position=vec(...)},cf) end
local lands,land=0,nil
local function new(class)
    local p={Name=class}
    function p:SetAttribute(k,v) self[k]=v end
    function p:AddTag(key) self.tag=key end
    function p:RemoveTag(key) assert(self.tag==key) self.tag=nil end
    return p
end
local big={Needles=dofile("src/Needles.luau"),Sundial=dofile("src/Sundial.luau")}
local kit={}
function kit.habitat(name,rows) return kit.prop(name,rows) end
function kit.coffer() return kit.prop("TideChest") end
function kit.openChest(m) m:FindFirstChild("Coffer"):RemoveTag("ShorePickup") m.opened=true end
function kit.prop(name,rows)
    local a=new(name)
    local terrain=layouts[name]~=nil or big[name]~=nil
    if terrain then lands=lands+1 land=a end
    local list={}
    for _,part in ipairs(rows or forms[name] or tide[name] or props[name]) do list[#list+1]=new(part[1]) end
    function a:GetChildren() return list end
    a.GetDescendants=a.GetChildren
    function a:FindFirstChild(n) for _,p in ipairs(list) do if p.Name==n then return p end end end
    function a:PivotTo(pos) self.pivot=pos end
    function a:GetPivot() return self.pivot end
    function a:ScaleTo() end
    function a:Destroy() if terrain then lands=lands-1 end self.removed=true end
    function a:IsDescendantOf(f) return not self.removed and self.Parent.Parent==f end
    return a
end
local modules={Needles=big.Needles,Sundial=big.Sundial,TideKit=tide,Seamanship=dofile("src/Seamanship.luau"),Reef={anchors=function() return {[3]=vec(-4,-6,22)} end},IslandForms=forms,IslandLayouts=layouts,Kit=kit,Coast=coast,WatersConfig=C}
task={delay=function(_,callback) callback() end}
local storage=new("Rep")
function storage:WaitForChild(n) return assert(modules[n]) end
local tween={Create=function() return {Play=function() end} end}
local scope=setmetatable({Vector3={new=vec},CFrame={new=frame,Angles=frame},Instance={new=new},
    Color3={fromHex=function(s) return s end},NumberRange={new=vec},NumberSequence={new=vec},Enum={Material={Grass=1,Slate=2},KeyCode={F=1},EasingStyle={Back=1},EasingDirection={Out=1}},TweenInfo={new=frame},
    game={GetService=function() return tween end},require=function(n) return n end},{__index=_G})
modules.Landfall=assert(loadfile("src/Landfall.luau","t",scope))()
function typeof(v) return type(v)=="table" and "RBXScriptConnection" or type(v) end
warn=error
local drift,awards,folders=0,0,0
local deck=new("Deck")
deck.Position={X=0,Z=4.5}
local env={balance={woodHits=3,stoneHits=4},resetCourse=function() end,deck=deck,layout=s,rules=B,studio=true,difficulty=function() return 1 end,
    startDrift=function() assert(drift==0) drift=1 end,stopDrift=function() end,
    clearDrift=function() drift=0 end,collect=function(p) if p==3 then return false end awards=awards+1 return true end,
    folder=function() folders=folders+1 return {Destroy=function() folders=folders-1 end} end}
local E=dofile("src/SeaEvents.luau")(rng,env)
local open=dofile("src/OpenOcean.luau")
open.manual=true
E.register(open)
assert(loadfile("src/Uncharted.luau","t",scope))()(storage,storage,env,E,rng)
local counts={}
for i=1,10000 do
    local k=E.draw({studio=false},"open").id
    counts[k]=(counts[k] or 0)+1
end
for k,w in pairs(C.weights) do assert(math.abs(counts[k]/100-w)<2) end
for _,name in ipairs(C.variations.island) do
    assert(env.tools("island",name))
    E.prepare(1,"island")
    local c=E.current
    assert(lands==1 and land.Parent==c.folder and deck.IslandReach>200)
    for _,part in ipairs(land:GetChildren()) do assert(part.CanCollide and part.CanQuery) end
    local origin=land.pivot.Position
    E.begin(100)
    local course=coast.decode(deck.Course)
    local chests,fruit,slots=0,0,{}
    for pt in pairs(c.targets) do slots[#slots+1]=pt end
    E.tick(110)
    assert(not c.docked and deck.IslandReach>200)
    for _,pt in ipairs(slots) do
        local before=awards
        if pt.Item=="TideChest" then chests=chests+1 end
        if pt.Item=="Mango" or pt.Item=="Coconut" then fruit=fruit+1 end
        assert(pt.tag=="ShorePickup")
        c.targets[pt](3) assert(awards==before)
        c.targets[pt](1)
        assert(awards==before+1 and not pt.tag and not c.targets[pt])
    end
    assert(chests==(c.cacheRank and 1 or 0) and fruit>=4)
    if c.large then assert(#c.runnerSpawns>=6 and s.coast.half>=big[name].half) end
    local previous=4.5
    for i=0,1080 do
        local z,velocity=coast.frame(course,100+i/30)
        assert(z<=previous+.0001 and velocity<=0 and origin==land.pivot.Position)
        previous=z
    end
    assert(math.abs(previous+137.5)<.0001)
    assert(math.abs(origin.Z+(layouts[name] or big[name]).landing-(previous-4))<.0001)
    E.tick(136)
    assert(c.docked and deck.IslandReach and land.pivot.Position==origin)
    E.finish()
    assert(lands==0 and not deck.IslandReach and not deck.Course and not s.coast)
end
local a,b
for i=1,200 do
    E.prepare(i)
    E.begin(i*300)
    E.tick(i*300+40)
    local k=E.current.def.id
    assert((i==1 and k=="open") or (i>1 and C.weights[k] and (k~=a or k~=b)))
    assert(folders==1 and drift==1)
    a,b=b,k
end
E.finish()
assert(folders==0 and drift==0 and lands==0 and not storage.Waters)
print("OK: 10000 random starts, 200 transitions, 5 docks, early landings, single claims, no leftover targets or land")

local epoch=1798416092.457
local course=coast.decode(coast.encode(epoch,36,4.5))
assert(math.abs(course.arrival-epoch)<.00001)
for _,elapsed in ipairs({0,5,18,31,35,36,60}) do
    local z,speed=coast.frame(course,epoch-36+elapsed)
    local d,_,sp=coast.approach(36-elapsed,36)
    assert(math.abs(z+137.5-d)<.001 and math.abs(speed+sp)<.001)
end
print("OK: epoch precision and late joins")
