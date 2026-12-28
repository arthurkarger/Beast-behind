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
local forms=dofile("src/AnglingModels.luau")
local function cast(t)
    S.windup(a,s,t-.5)
    S.cast(a,s,t,v(-1,0,0))
end
water=false cast(5) assert(s.rig.phase=="idle")
water=true
S.windup(a,s,6)
S.cast(a,s,6.5,v(0/0,0,1)) assert(s.rig.phase=="idle")
cast(8) assert(s.rig.phase=="fishing")
S.strike(a,s,8.5) assert(s.rig.phase=="idle")
cast(10) S.step(a,s,14,.1) S.step(a,s,18,.1)
assert(s.rig.phase=="idle" and B.total(s.bag,"Sardine")==0)
cast(19) root(a).Position=v(12,0,0)
S.step(a,s,20,.1) assert(s.rig.phase=="idle")
root(a).Position=v(0,4.35,4.5)
assert(M.power(0)==0 and M.power(M.chargeTime)==1 and M.power(1.8)<.5)
local index=3
rng.NextInteger=function(_,lo,hi) return index end
rng.NextNumber=function(_,lo,hi) if lo==0 and hi==1 then return roll else return lo end end
local count=0
local function simulate(t,follow)
    cast(t)
    S.step(a,s,t+4,.1)
    local r=s.rig
    assert(r.phase=="bite" and r.hit==t+4)
    S.strike(a,s,r.hit+.5) S.strike(a,s,r.hit+.5)
    assert(r.phase=="fight")
    local pull=true
    for step=0,790 do
        local dt=step/30
        if follow and step%4==0 then
            pull=M.fishPos(r.key,dt+.06,r.seed)>r.cursor
            S.pull(a,s,pull,r.start+dt)
        end
        S.step(a,s,r.start+dt,1/30)
        if s.rig.phase~="fight" then break end
    end
    return r
end
roll=.1
simulate(25,false)
assert(s.rig.phase=="idle" and B.total(s.bag,"Sardine")==0,"constant hold must fail")
for tier,school in ipairs(M.schools) do
    roll=({.1,.6,.8,.94,.99})[tier]
    for j=3,#school do
        index=j
        local k=school[j]
        local f=M.species[k]
        assert(f.tier==tier and M.items[M.items[k].cooks].food>0)
        assert(#forms.fish(f)>=12 and B.total(s.bag,k)==0)
        local t=60+count*40
        local r=simulate(t,true)
        assert(s.rig.phase=="land" and r.key==k and r.kg==f.min,k)
        S.strike(a,s,t+30)
        S.step(a,s,t+35,.1)
        assert(B.total(s.bag,k)==1 and s.rig.phase=="idle")
        count=count+1
    end
end
assert(count==15)
roll,index=.44,3
assert(M.drawFish(rng,nil,0,false)=="Sardine" and M.drawFish(rng,nil,.95,true)=="Snapper")
local bag=s.bag
s.bag=M.bag()
for i=1,M.slots do s.bag[i]={k="Wood",n=50} end
s.bag[s.selected]={k="Rod",n=1}
simulate(770,true)
assert(s.rig.phase=="idle" and B.total(s.bag,"Sardine")==0)
s.bag=bag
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
-- A regular shower can overlap an island. A storm takes priority.
local meta,exposed=nil,true
api.setRain=function(v) meta=v end
api.clearSky=function() return exposed end
rng.NextInteger=function(_,lo) return lo end
rng.NextNumber=function(_,lo) return lo end
S.weather(0,nil) S.weather(64,nil) assert(api.rain==0)
S.weather(65,"island") assert(meta and api.rain==0)
S.weather(72,"island") assert(api.rain>.4)
u.selected=2
exposed=false S.fill(b,u,72) assert(u.rig.phase=="idle")
exposed=true S.fill(b,u,73) assert(u.rig.phase=="fill")
S.step(b,u,76,.1) assert(u.bag[2].k=="Cup")
exposed=false S.step(b,u,77,.1) assert(u.bag[2].k=="Cup" and u.rig.phase=="idle")
exposed=true S.fill(b,u,78) S.step(b,u,82,.1)
assert(u.bag[2].k=="FreshCup" and u.rig.phase=="idle")
S.weather(83,"storm") assert(api.rain==0 and meta=="")
u.water=40 S.consume(b,u,210,2,"FreshCup")
assert(u.bag[2].k=="Cup" and u.water==82)
S.fill(b,u,211) assert(u.rig.phase=="idle")
assert(M.rainLevel(44,0,45,.9)<.2 and M.rainLevel(45,0,45,.9)==0)
api.create=function(q) q.model={PrimaryPart={Position=v(4,3,4)}} end
s.bag=M.deposit(s.bag,{Wood=4,Plastic=3,Cup=1})
for i,item in ipairs(s.bag) do if item and item.k=="Cup" then s.selected=i break end end
request(a,222,"place","Collector",0,0,0,0)
local tank=assert(w.layout.byId[3])
exposed=false
for i=1,40 do w.rain(i*.5,1) end
assert(tank.stored==0)
exposed=true
for i=41,270 do w.rain(i*.5,1) end
assert(tank.stored==8 and tank.sequence==8 and not B.removable(w.layout,tank))
request(b,260,"use",3,8) request(a,260,"use",3,8)
assert(u.bag[2].k=="FreshCup" and s.bag[s.selected].k=="Cup" and tank.stored==7)
request(b,261,"use",3,9) assert(tank.stored==7)
request(a,261,"use",3,9) assert(tank.stored==6 and s.bag[s.selected].k=="FreshCup")
print("OK: vitals, 15 species and models, bite, minigame, invalid casts, overflow, rain, roofs, cups, 3 stations and multiplayer races")
