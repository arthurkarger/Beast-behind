-- End-to-end transactions without Roblox physics. Simulated clock, crew and DataStore.
local V={}
local function v(x,y,z) return setmetatable({X=x,Y=y,Z=z},V) end
function V.__add(a,b) return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
function V.__sub(a,b) return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
function V.__unm(a) return v(-a.X,-a.Y,-a.Z) end
function V.__mul(a,b) return v(a.X*b,a.Y*b,a.Z*b) end
function V:Dot(b) return self.X*b.X+self.Y*b.Y+self.Z*b.Z end
function V.__index(a,k)
    if k=="Magnitude" then return math.sqrt(a:Dot(a)) end
    if k=="Unit" then return a*(1/a.Magnitude) end
    return V[k]
end
Vector3={new=v}
local M=dofile("src/Scavenge.luau")
local B=dofile("src/BuildRules.luau")
local function noop() end
local a,b={UserId=14,Parent=true},{UserId=18,Parent=true}
local users={[a]={selected=2,manual=0},[b]={selected=1,manual=0}}
local u=users[a]
local api={perform=noop,users=users,pack=noop,send=noop,all=noop,accounts={day=noop}}
local deck={Position=v(0,1,0),GetAttribute=function() return 100 end}
local records={}
local store={GetAsync=function(_,k) return records[k] end,UpdateAsync=function(_,k,f) records[k]=f(records[k]) return records[k] end}
game={GetService=function() return {IsStudio=function() return false end,GetDataStore=function() return store end} end}
local timers={}
task={delay=function(n,fn) timers[n]=fn end,spawn=function(f,...) f(...) end}
local function signal() return {Connect=function(o,f) o.fire=f end} end
Instance={new=function() return {AddTag=noop,SetAttribute=noop,Destroy=noop} end}
Color3={fromHex=noop}
Enum={Material={Neon=1},GameAvatarType={R6=0}}
function typeof(part) return type(part)=="table" and "Instance" or type(part) end
local cf={}
cf.__index=cf
function cf.__mul(x,y) return x end
function cf:PointToObjectSpace(pt) return pt-self.Position end
function cf:PointToWorldSpace(pt) return pt+self.Position end
CFrame={new=function(x,y,z)
    return setmetatable({Position=type(x)=="table" and x or v(x,y,z),Rotation=1},cf)
end}
deck.CFrame=CFrame.new(deck.Position)
local E=dofile("src/Expedition.luau")({},api,M,B,deck,{reset=noop,sync=noop},noop,noop,function() return 1 end)
for p,s in pairs(users) do
    function p:SetAttribute(k,val) self[k]=val end
    p.CharacterAdded=signal()
    function p:LoadCharacterAsync()
        self.h={HealthChanged=signal(),Died=signal(),Health=100,MaxHealth=100}
        local root={Position=v(3,4,0),CFrame=CFrame.new(3,4,0)}
        self.h.RootPart=root
        self.Character={FindFirstChild=function(_,name) if name=="HumanoidRootPart" then return root end end,GetChildren=function() return {} end,WaitForChild=function() return self.h end,GetPivot=function() return root.CFrame end,PivotTo=noop}
        self.CharacterAdded.fire(self.Character)
    end
    p.Character=nil
    E.attach(p,s)
end
local r6=0
function b:LoadCharacterWithAvatarRulesAsync(rules)
    assert(rules.AvatarBodyRules.AvatarType==0)
    r6=r6+1
    self:LoadCharacterAsync()
end
E.complete()
assert(records["14"]==1 and records["18"]==1)
b.h.Died.fire()
assert(users[b].down and not E.over)
u.bag=M.deposit(M.bag(),{Bandage=2})
local mark=users[b].marker
assert(b.h.RootPart.Anchored and mark.Position.X==3)
deck.CFrame=CFrame.new(11,1,0)
E.follow()
assert(mark.Position.X==14 and b.h.RootPart.CFrame.Position.X==14)
E.help(a,u,mark,{Position=v(0,1,0)},2) assert(users[b].down)
E.help(a,u,mark,{Position=v(14,1,0)},3)
E.help(a,u,mark,{Position=v(14,1,0)},5)
assert(r6==1 and not users[b].down and not b.h.RootPart.Anchored and b.h.Health==42 and B.total(u.bag,"Bandage")==1)
local kept=u.bag
u.gear={"IronHelm","CoralMail","ApexLegs"}
u.chain={key="Spear",index=2}
a.h.Died.fire() b.h.Died.fire()
assert(not E.over and E.deadline==36 and a.RescueUntil==36 and a.Knockdown==1)
assert(E.recover(a,u,true))
assert(not E.recover(a,u,true))
assert(not E.deadline and not a.RescueUntil and a.h.Health==100 and u.food==50 and u.water==50)
assert(u.bag==kept and u.days==1 and u.best==1 and timers[5])
assert(u.chain==nil and M.guard(u.gear)==30)
timers[5]()
timers[35]()
assert(not E.over)
E.leave(b,users[b])
a.h.Died.fire()
assert(not E.over and E.deadline)
timers[35]()
assert(E.over and not E.recover(a,u,true))
print("OK: free rescue, paid stats, 5s shield, preserved inventory, solo timeout and final lock")
