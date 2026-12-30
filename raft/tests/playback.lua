-- Standalone integration test. Feed actual LocalScript callbacks a minimal scene,
-- simulate joint constraints independently and check the post-physics probe.
math.clamp=math.clamp or function(n,a,b) return math.min(b,math.max(a,n)) end
local V={}
local function vec(x,y,z) return setmetatable({X=x,Y=y,Z=z},V) end
function V.__index(p,k)
    if k=="Magnitude" then return math.sqrt(p.X^2+p.Y^2+p.Z^2) end
end
function V.__add(a,b) return vec(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
function V.__sub(a,b) return vec(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
function V.__mul(p,k) return vec(p.X*k,p.Y*k,p.Z*k) end
Vector3={new=vec}
local F={}
local function frame(x,y,z,i,j,k,w)
    i,j,k,w=i or 0,j or 0,k or 0,w or 1
    local n=math.sqrt(i*i+j*j+k*k+w*w)
    i,j,k,w=i/n,j/n,k/n,w/n
    return setmetatable({Position=vec(x or 0,y or 0,z or 0),i=i,j=j,k=k,w=w,
        XVector=vec(1-2*(j*j+k*k),2*(i*j+w*k),2*(i*k-w*j)),
        YVector=vec(2*(i*j-w*k),1-2*(i*i+k*k),2*(j*k+w*i)),
        ZVector=vec(2*(i*k+w*j),2*(j*k-w*i),1-2*(i*i+j*j))},F)
end
function F.__index(a,k)
    if k=="Rotation" then return frame(0,0,0,a.i,a.j,a.k,a.w) end
    return F[k]
end
function F:rotate(p) return self.XVector*p.X+self.YVector*p.Y+self.ZVector*p.Z end
function F.__mul(a,b)
    local p=a.Position+a:rotate(b.Position)
    return frame(p.X,p.Y,p.Z,a.w*b.i+a.i*b.w+a.j*b.k-a.k*b.j,a.w*b.j-a.i*b.k+a.j*b.w+a.k*b.i,
        a.w*b.k+a.i*b.j-a.j*b.i+a.k*b.w,a.w*b.w-a.i*b.i-a.j*b.j-a.k*b.k)
end
function F:Inverse()
    local g=frame(0,0,0,-self.i,-self.j,-self.k,self.w)
    g.Position=g:rotate(self.Position)*-1
    return g
end
function F:ToObjectSpace(b) return self:Inverse()*b end
function F:VectorToObjectSpace(v) return self:Inverse():rotate(v) end
function F:Lerp(b,x)
    local y=1-x
    local p=self.Position*y+b.Position*x
    if self.w*b.w+self.i*b.i+self.j*b.j+self.k*b.k<0 then x=-x end
    return frame(p.X,p.Y,p.Z,self.i*y+b.i*x,self.j*y+b.j*x,self.k*y+b.k*x,self.w*y+b.w*x)
end
CFrame={new=frame,Angles=function(_,yaw) return frame(0,0,0,0,math.sin(yaw/2),0,math.cos(yaw/2)) end}
Enum={HumanoidStateType={Running=1,Swimming=2,Jumping=3,Freefall=4}}
local function signal() return {Connect=function(self,cb) self.fire=cb end} end
local time=10
local function get(t,k) return assert(t[k],k) end
local zero=vec(0,0,0)
local deck={Position=zero,AssemblyLinearVelocity=zero,GetAttribute=function() return 0 end}
workspace={GetServerTimeNow=function() return time end,WaitForChild=get,Raft={WaitForChild=get,Deck=deck}}
local function model(split)
    local m={Parent=workspace,joints={},GetDescendants=function(self) return self.joints end,GetAttribute=function(self,k) return self[k] end,SetAttribute=function(self,k,v) self[k]=v end}
    local function part(name) return {Name=name,Parent=m,CFrame=frame(),Position=zero,AssemblyLinearVelocity=vec(16,0,0)} end
    local root=part("HumanoidRootPart")
    local h={RootPart=root,Health=100,GetState=function() return 1 end,MoveDirection=zero}
    m.FindFirstChildOfClass=function() return h end
    local section
    local names=split and {"LowerTorso","Head","RightUpperArm","LeftUpperArm","RightUpperLeg","LeftUpperLeg"} or {"Torso","Head","Right Arm","Left Arm","Right Leg","Left Leg"}
    for i,name in ipairs(names) do
        local a=i==1 and root or section
        if split and i>=2 and i<=4 then a=part("UpperTorso") end
        local b=part(name)
        if i==1 then section=b end
        local c0=frame(i/5,.5,0,0,.7071,0,.7071)
        local c1=frame(.03,.45,0,0,.7071,0,.7071)
        local class=split and "AnimationConstraint" or "Motor6D"
        m.joints[i]={IsA=function(_,k) return k==class end,Parent=b,Transform=frame(),Part0=a,Part1=b,C0=c0,C1=c1,
            Attachment0={Parent=a,CFrame=c0},Attachment1={Parent=b,CFrame=c1}}
    end
    return m
end
local localPlayer,other={Character=model(false)},{Character=model(true)}
local run={PreAnimation=signal(),PreSimulation=signal(),PostSimulation=signal()}
local pool={localPlayer,other}
local players={PlayerAdded=signal(),PlayerRemoving=signal(),LocalPlayer=localPlayer,GetPlayers=function() return pool end}
local remote=signal()
local rep={WaitForChild=function(_,k) if k=="OceanPlay" then return {OnClientEvent=remote} end return k end}
game={GetService=get,Players=players,ReplicatedStorage=rep,RunService=run}
math.atan2=math.atan2 or math.atan
local oldRequire=require
local libs={}
if _VERSION~="Luau" then
    script={Parent=rep}
    require=function(k) return assert(libs[k],k) end
end
libs.DeckClips=dofile("src/DeckClips.luau")
libs.AnglerClips=dofile("src/AnglerClips.luau")
libs.DeckMotion=dofile("src/DeckMotion.luau")
if _VERSION=="Luau" then package.loaded.DeckMotion=libs.DeckMotion end
dofile("src/DeckPlayback.client.luau")
local function step(n,block)
    for _=1,n do
        time=time+1/60
        run.PreAnimation.fire()
        run.PreSimulation.fire(1/60)
        for _,p in ipairs(pool) do
            for i,j in ipairs(p.Character.joints) do
                j.Part1.CFrame=j.Part0.CFrame*j.C0*(i==block and frame(6,0,0) or j.Transform)*j.C1:Inverse()
            end
        end
        run.PostSimulation.fire()
    end
end
local ch=localPlayer.Character
local elbow=table.remove(ch.joints,6)
step(12)
assert(ch.DeckCheck:match("^5/6"),ch.DeckCheck)
ch.joints[6]=elbow
step(25)
assert(ch.DeckClip=="run" and ch.DeckCheck:match("^6/6") and not ch.DeckCheck:match(" 0 movimentos"),ch.DeckCheck)
assert(math.abs(other.Character.joints[3].Transform.w)<.99999)
ch.joints[3].C0=frame(1.3,.5,0,0,.7071,0,.7071)
step(66)
assert(ch.DeckCheck:match("^6/6"),ch.DeckCheck)
step(11,3)
assert(ch.DeckCheck:match("^5/6"),ch.DeckCheck)
remote.fire("rig",localPlayer,{phase="idle",tool="Axe",t=time})
remote.fire("impact",localPlayer,"Axe",nil,nil,time)
step(16)
assert(ch.DeckClip=="axe" and ch.DeckCheck:match("^6/6"),ch.DeckCheck)
for _,clip in ipairs({"deckSpear1","deckSpear2","deckSpear3","diveCoralBlade3","diveDepthGun1","deckHarpoon1"}) do
    remote.fire("swing",localPlayer,clip,time,"Spear",vec(.6,0,-.8))
    remote.fire("swing",other,clip,time,"Spear",vec(-.6,0,-.8))
    step(11)
    assert(ch.DeckClip==clip and ch.DeckCheck:match("^6/6"),ch.DeckCheck)
    assert(select(2,libs.DeckMotion.tool(other))==clip)
    local here=libs.DeckMotion.tool(localPlayer)
    local there=libs.DeckMotion.tool(other)
    assert(math.abs(here.j-there.j)>.12,clip)
    step(40)
end
-- Load the fishing model after startup, the same order as the late inventory UI.
local angler=dofile("src/AnglerView.luau")({deck=deck})
libs.DeckMotion.angler=angler
step(50)
for _,ph in ipairs({"windup","fishing","bite","fight","land"}) do
    remote.fire("rig",localPlayer,{phase=ph,rod=true,t=time,hit=time,landed=time,start=time+.35,to=vec(0,0,-15),baseZ=0})
    step(18)
    assert(ch.DeckClip==ph and ch.DeckCheck:match("^6/6"),ch.DeckCheck)
end
remote.fire("rig",localPlayer,{phase="idle",t=time})
remote.fire("perform",localPlayer,"death",time)
step(12)
assert(ch.DeckClip=="death")
localPlayer.Character=model(false)
step(14)
assert(localPlayer.Character.DeckClip=="run")
players.PlayerRemoving.fire(other)
pool[2]=nil
if _VERSION~="Luau" then require=oldRequire end
print("OK: playback before inventory, late joint, two rigs, blocked arm, attack, death, respawn")
