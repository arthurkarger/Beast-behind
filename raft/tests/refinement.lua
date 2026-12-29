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
local hits
local api={perform=noop,users=users,pack=noop,send=noop,occupied=noop,standing=noop,create=noop,destroy=noop,extent=noop}
function api.all(kind,pt,dir,state)
    if kind=="impact" then hits=(hits or 0)+1 end
end
local W=dofile("src/Workshop.luau")(B,M,api)
local u=users[a]
local pos=v(0,3,0)
for seed,d in pairs(M.crops) do
    u.bag=M.deposit(M.bag(),{Wood=6,Leaf=4,[seed]=1,FreshCup=1})
    for i,item in ipairs(u.bag) do if item and item.k==seed then u.selected=i end end
    W.request(a,u,pos,0,"place","Planter",0,0,0,0)
    local q=W.layout.inside[B.key(0,0,0)]
    local function use(t,n) W.request(a,u,pos,t,"use",q.id,n) end
    use(1,0) assert(q.batch.dry)
    use(2,0) assert(q.batch.dry)
    use(3,1) assert(B.total(u.bag,"Cup")==1 and q.batch.ready==3+d.seconds)
    use(4,2) assert(q.batch)
    use(309,2) use(309,2)
    assert(not q.batch and B.total(u.bag,d.fruit)==d.qty and B.total(u.bag,seed)==1)
    W.reset()
end
u.bag=M.deposit(M.bag(),{Wood=30,Stone=3})
W.request(a,u,pos,1,"place","Reinforced",1,0,0,0)
local q=W.layout.tile[B.key(1,0,0)]
assert(q and q.hp==220)
W.request(a,u,pos,1,"place","Foundation",2,0,0,1)
W.damage(q,300)
assert(q.hp==1 and W.layout.byId[q.id])
W.repair(a,u,v(5,3,0),q.id)
assert(q.hp==49 and B.total(u.bag,"Wood")==21)
W.damage(W.layout.tile[B.key(2,0,0)],999)
assert(not W.layout.tile[B.key(2,0,0)])
W.reset()
local deck={Position=v(0,1,0),GetAttribute=function() return 0 end}
-- Attack behavior is exercised in shark.lua, including blocked approaches.
assert(M.tier(21).gap>M.tier(999).gap)
local records={}
local store={GetAsync=function(_,k) return records[k] end,UpdateAsync=function(_,k,f) records[k]=f(records[k]) return records[k] end}
game={GetService=function() return {GetDataStore=function() return store end} end}
task={spawn=function(f,...) f(...) end}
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
a.h.Died.fire() b.h.Died.fire()
assert(E.over)
E.restart(7)
assert(not E.over and not u.down and u.days==0 and u.best==1 and B.total(u.bag,"Bandage")==0)
print("OK: all crops, cup return, duplicate claims, protected supports, repairs, records, revive range and restart")
