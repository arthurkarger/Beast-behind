-- Exercise the playback controller in standalone Lua/Luau. Frames store
-- interpolated channels, not Roblox physics. cloud_pose uses real Motor6Ds.
math.clamp=math.clamp or function(x,a,b) return math.max(a,math.min(x,b)) end
local clips=dofile("src/DeckClips.luau")
local realRequire=require
if _VERSION~="Luau" then
    script={Parent={WaitForChild=function(_,k) return k end}}
    require=function(k) assert(k=="DeckClips") return clips end
end
local F={}
F.__index=F
function F.new(...) return setmetatable({...},F) end
function F:Lerp(b,u)
    assert(u>=0 and u<=1)
    local result=F.new()
    for i=1,7 do result[i]=self[i]*(1-u)+b[i]*u end
    return result
end
local axis=setmetatable({Inverse=function(self) return self end},{__mul=function(_,f) return f end})
function F.__mul(f,right) assert(right==axis) return f end
CFrame=F
local states={Running=1,Swimming=2,Jumping=3,Freefall=4}
Enum={HumanoidStateType=states}
local motion=dofile("src/DeckMotion.luau")
if _VERSION~="Luau" then require=realRequire end
local function vec(x,y) return setmetatable({X=x,Y=y,Z=0},{__sub=function(a,b) return {X=a.X-b.X,Y=a.Y-b.Y,Z=0} end}) end
local motors={}
local torso={FindFirstChild=function(_,k) return assert(motors[k]) end}
local root={FindFirstChild=torso.FindFirstChild,Position=vec(0,0),AssemblyLinearVelocity=vec(0,0)}
for _,name in ipairs({"RootJoint","Neck","Right Shoulder","Left Shoulder","Right Hip","Left Hip"}) do
    motors[name]={C0={Rotation=axis},Transform=F.new(),IsA=function(_,class) return class=="Motor6D" end}
end
local hum={RootPart=root,Health=100,state=1,GetState=function(self) return self.state end}
local p={Character={}}
local deck={Position=vec(0,0),AssemblyLinearVelocity=vec(0,0),GetAttribute=function() return 5 end}
local rig={t=0,phase="idle"}
local function tick(t)
    local applied={}
    motion.pose(p,rig,torso,hum,applied,t,1/60,deck)
    for _,j in pairs(motors) do assert(applied[j] and #j.Transform==7) end
end
local function checkBase(state,x,y,when,key)
    motion.forget(p)
    hum.state=state
    root.AssemblyLinearVelocity=vec(x,y)
    tick(when)
    local expected={}
    motion.sample(expected,key,state==1 and x>0 and 1/60 or 0,false)
    for i=1,7 do assert(math.abs(expected[3][i]-motors["Right Shoulder"].Transform[i])<1e-5,key) end
end
checkBase(1,0,0,0,"idle")
checkBase(1,8,0,0,"walk")
checkBase(1,16,0,0,"run")
checkBase(2,0,0,0,"swim")
checkBase(3,0,12,0,"jump")
checkBase(4,0,-5,0,"fall")
hum.state=1
root.AssemblyLinearVelocity=vec(0,0)
tick(.3)
for i,phase in ipairs({"charge","fly","float","reel","idle"}) do
    rig.t,rig.phase=i,phase
    tick(i+.2)
end
local actions={"equip","stow","axe","pick","hammer","build","spear","harpoon","hurt","eat","drink","bandage","gather","plant","harvest","chest","station","craft","revive","death"}
for i,key in ipairs(actions) do
    local t=i*3+6
    motion.action(p,key,t)
    tick(t)
    local before=motors["Right Shoulder"].Transform
    for n=1,clips[key].hit do tick(t+n/60) end
    local after=motors["Right Shoulder"].Transform
    local delta=0
    for j=4,7 do delta=delta+math.abs(after[j]-before[j]) end
    assert(delta>.01,key)
end
motion.action(p,"eat",80)
local _,death=motion.tool(p)
assert(death=="death")
p.Character={}
tick(81)
local _,fresh=motion.tool(p)
assert(fresh==nil)
motion.forget(p)
print("OK: R6 controller, six joints, movement, hook, 20 actions and respawn")
