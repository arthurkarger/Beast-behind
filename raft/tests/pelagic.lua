-- Simulate client frame callbacks and a position-only deck (rotations are
-- validated separately on the baked keys). Never use these timings as FPS.
local V,F={},{}
local function vec(x,y,z) return setmetatable({X=x or 0,Y=y or 0,Z=z or 0},V) end
function V.__add(a,b) return vec(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
function V.__sub(a,b) return vec(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
function V.__mul(a,b) return vec(a.X*b,a.Y*b,a.Z*b) end
function V.__div(a,b) return a*(1/b) end
function V.__index(p,k)
    if k=="Magnitude" then return math.sqrt(p.X*p.X+p.Y*p.Y+p.Z*p.Z) end
    if k=="Unit" then return p*(1/p.Magnitude) end
    return V[k]
end
function V:Cross(b) return vec(self.Y*b.Z-self.Z*b.Y,self.Z*b.X-self.X*b.Z,self.X*b.Y-self.Y*b.X) end
function V:Lerp(b,k) return self+(b-self)*k end
local function cf(x,y,z) return setmetatable({Position=type(x)=="table" and x or vec(x,y,z)},F) end
function F.__index(a,k) if k=="Rotation" then return cf() end return F[k] end
function F.__add(a,b) return cf(a.Position+b) end
function F.__mul(a,b) return cf(a.Position+b.Position) end
function F:Lerp(b,k) return cf(self.Position:Lerp(b.Position,k)) end
function F:ToObjectSpace(b) return cf(b.Position-self.Position) end
Vector3={new=vec,zero=vec()}
Vector2=Vector3
CFrame={new=cf,Angles=function() return cf() end,fromMatrix=function(p) return cf(p) end,lookAt=function(p) return cf(p) end,identity=cf()}
Color3={fromRGB=vec,fromHex=function() return vec() end}
Enum=setmetatable({},{__index=function() return setmetatable({},{__index=function(_,k) return k end}) end})
NumberSequence={new=function() return {} end}
NumberSequenceKeypoint,ColorSequence,NumberRange=NumberSequence,NumberSequence,NumberSequence
local noop=function() end
task={defer=noop}
local made,moves,emitted=0,0,0
local function obj()
    made+=1
    return {Destroy=noop,Emit=function() emitted+=1 end,GetAttribute=function(s,k) return s[k] end,SetAttribute=function(s,k,v) s[k]=v end}
end
Instance={new=obj}
local deck=obj()
deck.Size,deck.CFrame,deck.Position=vec(16,.6,16),cf(),vec()
deck.Parent={WaitForChild=function() return {GetPivot=function() return cf() end} end}
local B=dofile("src/BuildRules.luau")
local layout=B.new()
local p,q={root=obj()},{root=obj()}
p.root.Parent,q.root.Parent=obj(),obj()
p.root.CFrame,q.root.CFrame=cf(-4,3.3,7),cf(-4,3.3,7)
local berths=dofile("src/Berths.luau")(B,layout,{avatar=function(user) return user.root end},deck)
local id=B.rest(layout,vec(-4,3,7))
assert(id)
berths.enter(p,p.root,id)
berths.enter(q,q.root,id)
assert(p.root.Parent.Bunk=="perch" and p.root.Anchored and not q.root.Anchored)
berths.step(true)
assert(not p.root.Anchored and not p.root.Parent.Bunk)
local bed={id=76,x=-1,z=0,r=0,h=0,k="Bed"}
B.set(layout,bed,true)
berths.enter(p,p.root,"bed76")
assert(p.root.Anchored and p.root.Parent.Bunk=="lie")
B.set(layout,bed,false)
berths.step(false)
assert(not p.root.Anchored and not p.root.Parent.Bunk)
local clock,cb=0,nil
local cam={CFrame=cf()}
workspace={CurrentCamera=cam,Terrain={},GetServerTimeNow=function() return clock end,
    WaitForChild=function() return {WaitForChild=function() return deck end} end,
    BulkMoveTo=function(_,ps,fs)
        assert(#ps==#fs and #ps<=2600)
        local visited={}
        for j,piece in ipairs(ps) do
            assert(not visited[piece],"duplicate part in one movement batch")
            visited[piece]=true
            assert(piece.Anchored and not piece.CanCollide and fs[j].Position.Magnitude<2000)
        end
        moves+=1
    end}
local user={Character={FindFirstChild=function() return {Position=cam.CFrame.Position} end}}
game={GetService=function() return {WaitForChild=function(_,name) return name end,TouchEnabled=true,
    GetPlayers=function() return {user} end,Heartbeat={Connect=function(_,fn) cb=fn end}} end}
local map=require("Bathymetry")
map.ground=function(a) return vec(a.x,a.y,a.z),vec(0,1,0) end
local m=require("Scavenge")
m.layout,m.rules=layout,B
local art=require("Pelagic")
dofile("src/SeaLife.client.luau")
local peak=0
for i=1,1600 do
    local dt=i<400 and .025 or .073
    clock+=dt
    local x=math.max(0,i-650)
    cam.CFrame=cf(x,i<610 and 2 or map.field(x,0)+8,0)
    cb(dt)
    peak=math.max(peak,art.live)
    assert(art.live<=62 and art.spares<=28)
end
assert(require("Motion").reduced and emitted>0 and moves>900 and peak>25)
print("Berths: single occupant and removed bed. Client: adaptive swim, surface visits, peak active models",peak,"pool",art.spares)
