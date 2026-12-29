Vector3={new=function(x,y,z) return {X=x,Y=y,Z=z} end}
local M=dofile("src/Scavenge.luau")
local B=dofile("src/BuildRules.luau")
local L=dofile("../harbor/Logbook.luau")
assert(M.hit(20,1)==20 and M.hit(20,3)==20 and M.hit(20,18)==28 and M.hit(20,99999)==35)
local d=L.commit(nil,{id="a",days=5,kills=3,bosses=0})
for _,days in ipairs({5,3,10,6}) do d=L.commit(d,{id="a",days=days,kills=3,bosses=0}) end
d=L.commit(d,{id="b",days=20,kills=7,bosses=1})
assert(d.days==30 and d.runs==2 and d.kills==10 and d.bosses==1 and d.best==20)
for i=1,7 do assert(L.available(d,i)==(i<=3 or i==7)) end
for i=1,4 do d=L.grant(d,"r1","Revive") end
d=L.grant(d,"d1","Donation")
assert(d.credits==1 and d.donations==1 and not L.grant(d,"bad","Unknown"))
local rows={{Name="Revive",ProductId=2134483461},{Name="Donation",ProductId=2134545270}}
assert(not next(L.products(rows)))
table.insert(rows,{Name="Revive",ProductId=301})
table.insert(rows,{Name=" Donation ",ProductId=302})
assert(L.products(rows).Revive==301 and L.products(rows).Donation==302)
table.insert(rows,{Name="Revive",ProductId=303})
assert(not L.products(rows).Revive)
local bag=M.bag()
for i=2,M.slots do bag[i]={k="Wood",n=50} end
assert(not M.deposit(bag,{Pearl=1}))
for i=31,36 do bag[i]=false end
bag=M.deposit(bag,{Pearl=1})
assert(#bag==36 and bag[31].k=="Pearl")
assert(#B.spend(bag,{Wood=1})==36)
local actor={UserId=44}
local function noop() end
local user={bag=M.deposit(M.bag(),{Wood=20,Leaf=2,Rope=1,Scrap=1,Stone=2,Pearl=2,Sand=2,Iron=3})}
local api={users={[actor]=user},send=noop,pack=noop,all=noop,perform=noop,create=noop,occupied=noop,extent=noop}
local W=dofile("src/Workshop.luau")(B,M,api)
local here={X=0,Y=3,Z=0}
local function req(...) W.request(actor,user,here,0,...) end
local original=user.bag
req("craft","Pick")
req("craft","Lens")
req("craft","Reel")
assert(original==user.bag)
req("place","Bench",0,0,0,0)
req("place","Press",0,-1,0,1)
req("place","Forge",-1,-1,0,2)
assert(W.layout.count==3)
W.request(actor,user,{X=60,Y=3,Z=0},1,"craft","Pick")
assert(B.total(user.bag,"Pick")==0)
req("craft","Pick")
req("craft","Lens")
assert(B.total(user.bag,"Pick")==1 and B.total(user.bag,"Lens")==1)
req("craft",1)
req("craft","Reel")
assert(B.total(user.bag,"Reel")==1 and B.total(user.bag,"Lens")==0)
print("OK: damage cap, 7 titles, save retries, receipt deduplication, pass exclusions, backpack and 3 bench gates")
