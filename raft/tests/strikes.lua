-- Run the actual client handlers twice, with mobile and desktop pool sizes.
local V={}
local function v(x,y,z) return setmetatable({X=x,Y=y,Z=z},V) end
function V.__add(a,b) return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
function V.__sub(a,b) return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
function V.__index(a,k)
    if k=="Magnitude" then return math.sqrt(a.X*a.X+a.Y*a.Y+a.Z*a.Z) end
end
local dummy=setmetatable({},{__mul=function(a,b) return a end})
local function transform() return dummy end
local function value(a) return a end
local tuple={new=value,fromHex=value,fromScale=value,fromOffset=value}
Vector3={new=v}
CFrame={new=transform,Angles=transform,lookAt=transform}
Color3,ColorSequence,NumberSequence,NumberSequenceKeypoint,UDim2,TweenInfo=tuple,tuple,tuple,tuple,tuple,tuple
Enum={Font={FredokaOne=1},EasingStyle={Quad=1}}
local eye=v(0,0,0)
workspace={CurrentCamera={CFrame={Position=eye}},GetServerTimeNow=function() return 1 end}
local root={Position=eye,Parent={}}
local p={Character={FindFirstChild=function() return root end}}
local seen=0
local function splash() seen+=1 end
local rig={hit=function() return .15 end}
local predator={hit=function() seen+=10 end}
local input={TouchEnabled=false}
local services={UserInputService=input,TweenService={Create=function(_,node,time,goal)
    return {Play=function() for k,x in pairs(goal) do node[k]=x end end}
end}}
game={GetService=function(_,name) return assert(services[name]) end}
local queue={}
task={delay=function(t,fn) table.insert(queue,{t,fn}) end}
local function advance()
    while #queue>0 do
        table.sort(queue,function(a,b) return a[1]>b[1] end)
        table.remove(queue)[2]()
    end
end
for _,touch in ipairs({true,false}) do
    input.TouchEnabled=touch
    local counts,objects={},{}
    Instance={new=function(name)
        counts[name]=(counts[name] or 0)+1
        local obj={Stop=function(self) self.playing=false end,Play=function(self) self.playing=true end}
        objects[name]=objects[name] or {}
        table.insert(objects[name],obj)
        return obj
    end}
    local swing,contact=dofile("src/StrikeView.luau")({},p,rig,splash,predator)
    local direction=v(1,0,0)
    local start=seen
    contact(p,"Fang",v(0,200,0),5,{"Shark",1,false})
    assert(not counts.Part)
    contact(p,"Fang",eye,5,{"Shark",3,true})
    assert(seen==start+11 and objects.TextLabel[1].Text=="−5" and objects.BillboardGui[1].Enabled)
    advance()
    assert(not objects.BillboardGui[1].Enabled)
    contact(p,"Harpoon",eye,0,{"Miss",1,false})
    assert(objects.Beam[2].Enabled and seen==start+11)
    contact({},"Spear",eye,1,{"Crab",1,false})
    assert(not objects.BillboardGui[3].Enabled)
    for i=1,500 do
        for j=1,3 do
            swing(p,"diveCoralBlade"..j,1,"CoralBlade",direction)
            contact(p,"CoralBlade",eye,4,{"Moray",j,true})
        end
        swing(p,"deckDepthGun1",1,"DepthGun",direction)
        contact(p,"DepthGun",eye,26,{"Meg",1,false})
        if i%4==0 then advance() end
    end
    assert(counts.Part==(touch and 10 or 18))
    assert(counts.BillboardGui==counts.Part and counts.Sound==counts.Part and counts.Beam==counts.Part)
    for _,gui in ipairs(objects.BillboardGui) do assert(not gui.Enabled) end
    for _,beam in ipairs(objects.Beam) do assert(not beam.Enabled) end
    for _,sound in ipairs(objects.Sound) do assert(not sound.playing) end
end
print("OK: 4000 bursts per device, ranged misses, remote hits, range culling and 10/18 recycled FX slots")
