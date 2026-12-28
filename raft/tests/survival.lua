-- Server logic with two players, no engine or simulated client authority.
math.clamp=function(x,a,b) return math.max(a,math.min(x,b)) end
local V={}
function V.__index(a,k)
    if k=="Magnitude" then return math.sqrt(a.X^2+a.Y^2+a.Z^2) end
    if k=="Unit" then return a*(1/a.Magnitude) end
    return V[k]
end
local function v(x,y,z) return setmetatable({X=x,Y=y,Z=z},V) end
function V.__add(a,b) return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
function V.__sub(a,b) return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
function V.__mul(a,b) return v(a.X*b,a.Y*b,a.Z*b) end
function typeof(x) return getmetatable(x)==V and "Vector3" or type(x) end
Vector3={new=v}
Enum={Material={Water="Water"}}
local water=true
workspace={Raycast=function() return {Material=water and "Water" or "Wood"} end}
local M,B=dofile("src/Scavenge.luau"),dofile("src/BuildRules.luau")
local function player(id)
    local h={MaxHealth=100,Health=100,RootPart={Position=v(0,4.35,4.5)}}
    function h:TakeDamage(n) self.Health=math.max(0,self.Health-n) end
    return {UserId=id,hum=h,Character={FindFirstChildOfClass=function() return h end}}
end
local a,b=player(1321),player(1923)
local function root(p) return p.hum.RootPart end
local users={[a]={selected=1,deadline=0,bag=M.bag()},[b]={selected=1,deadline=0,bag=M.bag()}}
local function noop() end
local function idle(_,s) s.rig={phase="idle"} end
local api={pack=noop,send=noop,all=noop,occupied=noop,standing=noop,create=noop,destroy=noop,users=users}
local w=dofile("src/Workshop.luau")(B,M,api)
local deck={Position=v(0,1.05,4.5)}
local roll=1
local rng={NextNumber=function(_,n) return n end,NextInteger=function() return roll end}
local S=dofile("src/Survival.luau")(M,B,api,rng,root,deck,idle,noop)
local s,u=users[a],users[b]
idle(a,s) idle(b,u)
S.reset(s,false) S.reset(u,false)
for t=1,600 do S.step(a,s,t,1,"island") end
assert(math.abs(s.water)<.001 and s.food==25 and u.water==100)
S.step(a,s,601,1,"fog") assert(a.hum.Health<100)
local last=a.hum.Health
s.bag=M.deposit(s.bag,{Coconut=2})
S.consume(a,s,602,2,"Mango") assert(s.bag[2].n==2)
S.consume(a,s,602,2,"Coconut") S.consume(a,s,602.1,2,"Coconut")
assert(s.bag[2].n==1 and s.water==24 and s.food>36)
S.step(a,s,603,1) assert(a.hum.Health==last)
S.reset(s,true) assert(s.food==70 and s.water==70 and s.bag[2].n==1)
S.step(a,s,605,1) assert(a.hum.Health>last)
local pos=v(0,3,0)
local function request(p,t,op,...) w.request(p,users[p],pos,t,op,...) end
s.bag=M.deposit(M.bag(),{Wood=20,Plastic=3,Scrap=2,Leaf=2,SaltCup=1})
request(a,1,"craft","Rod") assert(B.total(s.bag,"Rod")==0)
request(a,2,"craft",1) request(a,3,"craft","Rod")
assert(B.total(s.bag,"Wood")==17 and B.total(s.bag,"Rope")==0)
for i,item in ipairs(s.bag) do if item and item.k=="Rod" then s.selected=i end end
assert(s.selected<=M.hotbar and s.bag[s.selected].k=="Rod")
local function cast(t) S.cast(a,s,t,v(-1,0,0)) end
water=false cast(5) assert(s.rig.phase=="idle")
water=true
S.cast(a,s,5,v(0/0,0,1)) assert(s.rig.phase=="idle")
cast(6) assert(s.rig.phase=="fishing")
S.strike(a,s,6.5) assert(s.rig.phase=="idle")
cast(9) S.step(a,s,13,.1) S.step(a,s,18,.1)
assert(s.rig.phase=="idle" and B.total(s.bag,"Sardine")==0)
cast(19) root(a).Position=v(12,0,0)
S.step(a,s,20,.1) assert(s.rig.phase=="idle")
root(a).Position=v(0,4.35,4.5)
for i,k in ipairs({"Sardine","Snapper","Tuna","Dorado","Mackerel"}) do
    roll=({10,62,85,95,75})[i]
    local t=30+10*i
    cast(t)
    S.step(a,s,t+4,.1)
    local r=s.rig
    assert(r.phase=="bite" and r.hit>t+4)
    local weather=i==3 and "storm" or "fog"
    S.strike(a,s,r.hit+.5,weather) S.strike(a,s,r.hit+.5,weather)
    assert(B.total(s.bag,k)==1 and s.rig.phase=="idle")
end
request(a,80,"place","Grill",0,-1,0,0)
request(a,80,"place","Purifier",-1,0,0,0)
local g,p=w.layout.byId[1],w.layout.byId[2]
assert(g and p and B.total(s.bag,"Wood")==9)
for i,item in ipairs(s.bag) do if item and item.k=="Snapper" then s.selected=i end end
request(a,82,"use",g.id,0) request(a,82,"use",p.id,0)
assert(g.batch.item=="GrilledSnapper" and p.batch.item=="FreshCup")
assert(B.total(s.bag,"Wood")==7 and B.total(s.bag,"Snapper")==0)
request(a,83,"salvage",p.id) request(b,84,"use",p.id,1)
assert(w.layout.count==2 and p.batch and p.sequence==1)
request(a,96,"use",g.id,1) request(b,96,"use",g.id,1)
assert(B.total(s.bag,"GrilledSnapper")==1 and not g.batch and g.sequence==2)
assert(B.total(u.bag,"GrilledSnapper")==0)
for i=2,30 do u.bag[i]={k="Wood",n=50} end
request(b,101,"use",p.id,1) assert(p.batch and p.sequence==1)
u.bag[2]=false
request(b,102,"use",p.id,1) request(a,102,"use",p.id,1)
assert(not p.batch and p.sequence==2 and u.bag[2].k=="FreshCup" and B.total(s.bag,"Wood")==7)
S.consume(b,u,105,2,"FreshCup") assert(u.bag[2],"do not waste water")
u.water=50
S.consume(b,u,106,2,"FreshCup") assert(u.bag[2].k=="Cup" and u.water==92)
local f={t=0,x=20,z=4.5,speed=5,origin=4.5,mid=0,seed=0,slope=0,swing=0,sign=1,rate=0}
M.deck=deck
local z=M.drift(f,3).Z
deck.Position=v(0,1.05,-137.5)
assert(M.drift(f,3).Z==z-142)
print("OK: needs, healing, respawn, fish timing, invalid casts, 5 fish, 2 stations, full bag, shared claims, moving drift")
