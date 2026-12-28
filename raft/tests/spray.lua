-- Run with Lua 5.3+ from raft. Record local transforms and emitter calls
-- across dives without requiring Roblox graphics or a live character.
math.atan2 = math.atan2 or math.atan
local sin,cos=math.sin,math.cos
math.clamp=function(a,b,c) return math.min(math.max(a,b),c) end
local V={}
function V.__index(a,k)
 if k=="Magnitude" then return math.sqrt(a:Dot(a)) end
 if k=="Unit" then return a/a.Magnitude end
 return V[k]
end
local function v(x,y,z) return setmetatable({X=x,Y=y,Z=z},V) end
function V.__add(a,b) return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
function V.__sub(a,b) return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
function V.__mul(a,b) return v(a.X*b,a.Y*b,a.Z*b) end
function V.__div(a,b) return a*(1/b) end
function V:Dot(b) return self.X*b.X+self.Y*b.Y+self.Z*b.Z end
local C={}
local function cf(p,a,b,c) return setmetatable({Position=p,a=a,b=b,c=c},C) end
local function tr(x,y,z) return cf(v(x,y,z),v(1,0,0),v(0,1,0),v(0,0,1)) end
local function dot(c,p) return c.a*p.X+c.b*p.Y+c.c*p.Z end
function C.__mul(a,b) return cf(a.Position+dot(a,b.Position), dot(a,b.a), dot(a,b.b),dot(a,b.c)) end
function C.__add(a,b) return cf(a.Position+b,a.a,a.b,a.c) end
local function rot(x,y,z)
local o=v(0,0,0)
return cf(o,v(1,0,0),v(0,cos(x),sin(x)),v(0,-sin(x),cos(x)))*cf(o,v(cos(y),0,-sin(y)),v(0,1,0),v(sin(y),0,cos(y)))*cf(o,v(cos(z),sin(z),0),v(-sin(z),cos(z),0),v(0,0,1))
end
CFrame={new=tr,Angles=rot,fromMatrix=cf}
CFrame.lookAt=function(a,b)
 local direction=(b-a).Unit
 assert(direction.Z>0)
 return {Position=a,dir=direction}
end
Vector3={new=v}
Color3={fromRGB=v}
local fps=tonumber(arg[1]) or 30
local second,step,under=0,nil,false
local totals,live,objs,clearCount,maxLive={},{},{},0,0
math.randomseed(tonumber(arg[2]) or 17)
function time() return second end
Random={new=function() return {NextNumber=function(_,a,b) return a+(b-a)*math.random() end} end}
Enum={ParticleOrientation={FacingCamera=0,FacingCameraWorldUp=1,VelocityPerpendicular=3},NormalId={Top=1}}
Enum.MeshType={Sphere=3}
Enum.Material={Neon=1,SmoothPlastic=2}
local function new(name)
 local o={Class=name,CFrame=tr(0,0,0),Position=v(0,0,0)}
 if name=="Sky panel 4" then o.Position=v(0,65,-152) o.Size=v(126,130,0.2) end
 if name=="Sun" then o.Size={X={Scale=.087},Y={Scale=.084}} end
 if name=="Hull" then o.Parent=workspace end
 if name=="Deck" then o.Position=v(0,1.05,4.5) end
 if name=="Waterline" then o.CFrame=tr(0,0,4.5) end
 function o:GetAttribute() return nil end
 function o:GetSunDirection() return v(-.792,.48,.37) end
 function o:PivotTo(p) self.CFrame=p end
 function o:WaitForChild(c) if c=='Motion' or c=='TideView' then return c end return new(c) end
 function o:Emit(n)
   assert(not under and self.Orientation and self.Parent.Class=='Attachment')
   local k=self.Name
   assert(k=="Current" or k=="Sun flecks")
   if k=="Current" then
       assert(self.Squash<-.6 and self.Rotation[2]-self.Rotation[1]<=6)
       assert(self.Parent.Position.Y<0.1 and self.LockedToPart)
   end
   totals[k]=(totals[k] or 0)+n
   for i=1,n do live[#live+1]=second+self.Lifetime[2] end
 end
 function o:Clear() clearCount=clearCount+1 live={} end
 objs[#objs+1]=o
 return o
end
Instance={new=new}
game={GetService=function(_,name)
 if name=="RunService" then return {RenderStepped={Connect=function(_,fn) step=fn end}} end
 return new(name)
end}
-- TideView pool is exercised separately in reefview.lua.
package.loaded.TideView=function() return function() end end
package.loaded.Motion=dofile("src/Motion.luau")
workspace=new('Workspace')
workspace.CurrentCamera=new("Camera")
workspace.Terrain={}
ColorSequence={new=function(a,b) return {a,b} end}
NumberSequence={new=function(a) return a end}
NumberSequenceKeypoint={new=function(t,v,w) assert(v>=0 and v<=100 and (w or 0)<=v) return v end}
Vector2={new=function(x,y) return {X=x,Y=y} end}
UDim2={fromScale=Vector2.new}
NumberRange={new=function(a,b) return {a,b or a} end}
workspace.CurrentCamera.CFrame=tr(0,6,10)
dofile("src/Sailing.client.luau")
local count=#objs
local drops={}
for _,o in ipairs(objs) do
   if o.Class=="SpecialMesh" then
       assert(o.MeshType==3 and o.Parent.Name=="SplashDrop")
       drops[#drops+1]=o
   end
end
assert(#drops==30)
local previous={}
local highest,maxVisible,arcs,shrink=0,0,0,0
local last={0,0}
local before
for i=1,60*fps do
 second=i/fps
 under=second>=15 and second<19 or second>=32 and second<34
 if second==32 then before=totals["Sun flecks"] or 0 end
 workspace.CurrentCamera.CFrame=tr(sin(second)*28,under and -4 or 6,cos(second)*27)*rot(0,second,0)
 step(1/fps)
 local visible=0
 for _,m in ipairs(drops) do
    local p=m.Parent
    assert(not p.CanTouch and not p.CanCollide and not p.CanQuery and p.Anchored)
    if p.Transparency==0 then
       assert(not under)
       visible=visible+1
       local pos,axis=p.CFrame.Position,p.CFrame.dir
       local k=pos.X<0 and 1 or 2
       last[k]=second
       assert(axis.X*pos.X>0 and math.abs(pos.X)>8.8 and pos.Y<2.6)
       highest=math.max(highest,pos.Y)
       assert(m.Scale.X>0 and m.Scale.Z>=m.Scale.X and m.Scale.Z<1)
       local prev=previous[p]
       if prev then
          assert(pos.Z>prev.pos.Z and math.abs(pos.X)>math.abs(prev.pos.X))
          if prev.axis.Y>0 and axis.Y<=0 then arcs=arcs+1 end
          if axis.Y<0 and m.Scale.X<prev.w then shrink=shrink+1 end
       end
       previous[p]={pos=pos,axis=axis,w=m.Scale.X}
    else
       previous[p]=nil
    end
 end
 maxVisible=math.max(visible,maxVisible)
 if under then last={second,second} end
 for k=1,2 do assert(second-last[k]<0.35) end
 for j=#live,1,-1 do if live[j]<=second then table.remove(live,j) end end
 maxLive=math.max(#live,maxLive)
 assert(#objs==count and (not under or #live==0))
end
assert(clearCount==32 and totals.Current>150 and totals["Sun flecks"]>before and maxLive<55)
assert(arcs>900 and shrink>arcs and highest>1.6)
print(("%d Hz: %d arcs, peak %.2f studs, %d/30 drops visible at peak. No growth in instance count. Two dives OK."):format(fps,arcs,highest,maxVisible))
