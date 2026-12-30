-- Exercise the actual presentation controller with a recording camera and render clock.
math.clamp=math.clamp or function(x,l,h) return math.min(h,math.max(x,l)) end
math.atan2=math.atan2 or math.atan
local V={}
function V.__index(a,k)
    if k=="Magnitude" then return math.sqrt(a.X*a.X+a.Y*a.Y+a.Z*a.Z) end
    if k=="Unit" then return a*(1/a.Magnitude) end
    return V[k]
end
local function v(x,y,z) return setmetatable({X=x or 0,Y=y or 0,Z=z or 0},V) end
function V.__add(a,b) return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
function V.__sub(a,b) return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
function V.__mul(a,b) return v(a.X*b,a.Y*b,a.Z*b) end
function V:Lerp(b,u) return self+(b-self)*u end
Vector3,Vector2={new=v},{new=v}
local C={}
C.__index=C
local function cf(x,y,z) return setmetatable({Position=type(x)=="table" and x or v(x,y,z),LookVector=v(0,0,-1)},C) end
function C.__mul(a,b) return cf(a.Position+b.Position) end
function C:Lerp(b,n) return cf(self.Position:Lerp(b.Position,n)) end
CFrame={new=cf,Angles=function() return cf() end,lookAt=cf}
Color3={fromHex=function(a) return a end}
Enum=setmetatable({RenderPriority={Camera={Value=100}}},{__index=function() return setmetatable({},{__index=function(_,k) return k end}) end})
UDim2={new=v,fromOffset=v}
UDim={new=v}
TweenInfo={new=v}
local tick,hook,moved,count=0,nil,0,0
local function noop() end
warn=error
local function instance(kind)
    count=count+1
    return {Activated={Connect=noop},GetChildren=function() return {} end,FindFirstChild=noop,Destroy=noop,Play=noop,Stop=noop}
end
Instance={new=instance}
local player={WaitForChild=instance,SetAttribute=function(self,k,value) self[k]=value end,GetAttribute=function(self,k) return self[k] end}
local service={LocalPlayer=player,BindToRenderStep=function(_,key,priority,fn) hook=fn end,
    UnbindFromRenderStep=function() error("lost render binding") end,Create=instance,AddItem=noop}
game={GetService=function() return service end}
local cam={CFrame=cf(0,4,3),CameraType="Custom",FieldOfView=71,ViewportSize=v(720,364)}
workspace={CurrentCamera=cam,GetServerTimeNow=function() return tick end,BulkMoveTo=function(_,parts,poses)
    assert(#parts==#poses and #poses>12)
    for _,pose in ipairs(poses) do assert(pose.Position.Magnitude<300) end
    moved=moved+1
end}
local A=dofile("src/Abyss.luau")
local B=dofile("src/BuildRules.luau")
local bank=dofile("src/ApexRig.luau")
local factory
if _VERSION=="Luau" then
    factory=dofile("src/TerrorView.luau")
else
    script={Parent={WaitForChild=function(_,key) return key end}}
    package.loaded.BeastRig=dofile("src/BeastRig.luau")
    package.loaded.ApexRig=bank
    package.loaded.Abyss=A
    package.loaded.BuildRules=B
    package.loaded.Kit={}
    factory=dofile("src/TerrorView.luau")
end
local ui={bag={{k="Chart",n=1},{k="Compass",n=1}},screen={Enabled=true}}
local show=factory({}, {Position=v()}, {sound=noop,splash=noop},ui)
local function render(start,n)
    for i=0,n-1 do tick=start+i/30 hook() end
end
show.receive("chart",{x=21,z=13,mark=v(20,0,-40),site={40,11},cave={20,20},hits=1,rank=3,name="PalmCove",rows={{0,10,50}}})
render(0,10)
show.receive("chart",false)
local group={}
for i,k in ipairs({"Moray","Hammerhead","Volt"}) do group[i]={kind=k,pos=v(i*3,-6,2),dir=v(0,0,1),mode="snap",since=1} end
show.receive("shoal",group)
local before=count
render(1,30)
assert(moved>60 and count==before)
show.receive("shoal",{})
local b={mode="intro",t=3,radius=32,duration=12,hp=560,max=560,phase=1}
show.receive("apex",b)
local spawned=count
render(3,360)
assert(count==spawned)
assert(cam.CameraType=="Scriptable" and player.BossCamera and moved>=420)
b.mode,b.t,b.angle,b.arc,b.duration="circle",15,math.pi,3.2,9
show.receive("apex",b)
assert(cam.CameraType=="Custom" and cam.FieldOfView==71 and not player.BossCamera)
render(15,100)
b.at,b.dir=A.track(b,19)
b.mode,b.t,b.duration="sink",19,4.5
show.receive("apex",b)
render(19,60)
assert(player.BossCamera)
show.receive("apex",false)
assert(not player.BossCamera and cam.CameraType=="Custom" and cam.FieldOfView==71)
print("OK: touch viewport, chart, 3 predators, Blender pose playback, intro, camera restore and interrupted ending")

player.UserId=123
for _,mobile in ipairs({false,true}) do
    service.TouchEnabled=mobile
    cam.ViewportSize=mobile and v(390,840) or v(1440,900)
    local beast={mode="intro",beast=true,born=24,t=24,duration=10,angle=-math.pi/2,radius=32,hp=1020,max=1020,phase=1}
    show.receive("apex",beast)
    local pool=count
    render(24,300)
    assert(player.BossCamera and count==pool)
    beast.at=A.track(beast,34)
    beast.t,beast.duration,beast.mode,beast.arc=34,4,"circle",2
    show.receive("apex",beast)
    assert(not player.BossCamera)
    render(34,120)
    beast.at=A.track(beast,38)
    beast.angle=beast.angle+beast.arc
    beast.rest=A.rad(beast.angle)*14+v(0,4,0)
    beast.duration,beast.impact=6,2
    for j,mode in ipairs({"fang","vents","jet","tide"}) do
        beast.t,beast.mode=38+(j-1)*6,mode
        beast.victim=(j%2==1) and 123 or nil
        beast.mark=beast.victim and v(0,3,0) or nil
        beast.spots=mode=="vents" and {v(0,3,0),v(5,3,5)} or nil
        beast.size=4
        show.receive("apex",beast)
        render(beast.t,180)
        assert(count==pool)
    end
    beast.at,beast.dir=A.track(beast,62)
    beast.t,beast.mode,beast.impact=62,"sink",nil
    show.receive("apex",beast)
    render(62,60)
    assert(player.BossCamera)
    show.receive("apex",false)
    assert(not player.BossCamera and cam.CameraType=="Custom" and cam.FieldOfView==71)
    tick=0
end
print("OK: Sea Beast desktop and portrait, 4 telegraphs, stable pools, camera restoration on interrupted defeat")
