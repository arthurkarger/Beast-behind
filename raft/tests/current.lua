-- Feed movement and state transitions into the actual controller. These
-- check the requested velocity, not the Roblox physics solver.
math.clamp = math.clamp or function(x,a,b) return math.min(b,math.max(a,x)) end
local vec = {}
local function v(x,y,z) return setmetatable({X=x,Y=y,Z=z},vec) end
function vec:Dot(other) return self.X*other.X+self.Y*other.Y+self.Z*other.Z end
function vec.__index(self,k)
    if k=="Magnitude" then return math.sqrt(self:Dot(self)) end
    return vec[k]
end
function vec.__sub(a,b) return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
local zero = v(0,0,0)
local deck = {Position=v(0,1.05,4.5),Size=v(16,0.6,16)}
local root = {Position=v(0,4,4.5),AssemblyMass=12}
local hum = {RootPart=root,Health=100,WalkSpeed=16,MoveDirection=zero,state="Running"}
function hum:GetState() return self.state end
local update,remove,drive
local count = 0
local player = {
    Character={FindFirstChildOfClass=function() return hum end},
    CharacterRemoving={Connect=function(_,fn) remove=fn end},
}
local services = {
    ReplicatedStorage={WaitForChild=function() return "Motion" end},
    Players={LocalPlayer=player},
    RunService={PreSimulation={Connect=function(_,fn) update=fn end}},
}
local function new(kind)
    local o = {Destroy=function(self) self.Parent=nil end}
    if kind=="LinearVelocity" then drive=o end
    count=count+1
    return o
end
function deck:GetAttribute() return self.course end
local motion={bind=function() end}
local env=setmetatable({
    require=function() return motion end,
    Vector3={new=v},Instance={new=new},
    Enum={HumanoidStateType={Swimming="Swimming"},ActuatorRelativeTo={World="World"},
        VelocityConstraintMode={Line="Line"},ForceLimitMode={Magnitude="Magnitude"}},
    workspace={WaitForChild=function() return {WaitForChild=function() return deck end} end},
    game={GetService=function(_,name) return services[name] end},
},{__index=_G})
assert(loadfile("src/Current.client.luau","t",env))()
local function checkAxis()
    local a=drive.LineDirection
    assert(drive.Enabled and drive.Parent==hum.RootPart and drive.Attachment0.Parent==hum.RootPart)
    assert(drive.RelativeTo=="World" and drive.VelocityConstraintMode=="Line")
    assert(a.Y==0 and math.abs(a.Magnitude-1)<1e-6 and drive.MaxForce>0)
    return a
end
update(1/30)
assert(count==0)
for _,rate in ipairs({15,30,60,120}) do
    local dt=1/rate
    hum.state="Swimming"
    hum.MoveDirection=zero
    local z=10
    for _=1,rate*3 do
        root.Position=v(0,-0.5,z+4.5)
        update(dt)
        local axis=checkAxis()
        assert(axis.Z==1 and drive.LineVelocity>=0 and drive.LineVelocity<=4.61)
        z=z+dt*drive.LineVelocity
    end
    assert(z>22 and z<24)
    local behind=z
    hum.MoveDirection=v(0,0,-1)
    local frames=0
    while z>9 do
        root.Position=v(0,-0.5,z+4.5)
        update(dt)
        assert(drive.LineVelocity< -9)
        z=z+dt*drive.LineVelocity
        frames=frames+1
    end
    assert(frames<rate*1.6)
    print(("%d Hz: idle +%.2f studs in 3s, return target in %.2fs"):format(rate,behind-10,frames*dt))
    hum.MoveDirection=zero
    for _,side in ipairs({-1,1}) do
        local x,bowZ=side*0.5,-12
        for _=1,rate*5 do
            root.Position=v(x,0,4.5+bowZ)
            update(dt)
            local axis=checkAxis()
            x=x+dt*axis.X*drive.LineVelocity
            bowZ=bowZ+dt*axis.Z*drive.LineVelocity
            assert(math.max(math.abs(x),math.abs(bowZ))>9,"bow blocked")
        end
        assert(x*side>10 and bowZ>0)
    end
    for _,state in ipairs({"Jumping","Freefall","Running","Dead"}) do
        hum.state=state
        update(dt)
        assert(not drive.Enabled)
    end
    hum.state="Swimming"
    root.Position=v(0,4,4.5)
    update(dt)
    assert(not drive.Enabled,"server rescue must end drift")
end
assert(count==2)
remove()
assert(not drive.Parent and not drive.Attachment0.Parent)
hum.RootPart={Position=v(10,0,4.5),AssemblyMass=18}
update(1/30)
checkAxis()
assert(count==4)
motion.throttle=0 hum.MoveDirection=zero update(.5) assert(drive.LineVelocity==0)
deck.course=true update(.1) assert(not drive.Enabled,"island swimmers must be free")
deck.course=nil motion.coast=true update(.1) assert(not drive.Enabled)
motion.coast=false
hum.Health=0
update(1/30)
assert(not drive.Enabled)
print("OK: bow deflection, dry deck, jump, rescue, respawn and death")
