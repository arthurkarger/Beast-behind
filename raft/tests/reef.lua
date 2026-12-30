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
Enum.HumanoidStateType={Swimming="Swimming"}
local R=dofile("src/Reef.luau")
local kit=dofile("src/ReefKit.luau")
local gardens={
    Shoal=dofile("src/ReefShoal.luau"),
    Terrace=dofile("src/ReefTerrace.luau"),
    Spur=dofile("src/ReefSpur.luau"),
}
for name,models in pairs(gardens) do
    assert(#models[name]>0 and #models[name.."Detail"]>0)
    assert(#kit.clips[name]==4)
    for key,rows in pairs(models) do
        assert(not kit[key])
        kit[key]=rows
    end
end
assert(#kit.clips.Jelly==22)
local joints=0
for name,clip in pairs(kit.clips) do
    assert(#kit[name]>=2)
    for i,j in ipairs(clip) do
        assert(#kit[j.name]>0 and j.parent<=i and j.parent>=1)
        assert(#j.frames==20)
        local moving=false
        for _,pose in ipairs(j.frames) do
            if j.name=="Crown" then
                assert(#pose==8 and pose[8]>=8300 and pose[8]<=10000)
            else
                assert(#pose==7)
            end
            local len=0
            for k=4,7 do len=len+(pose[k]/10000)^2 end
            assert(math.abs(1-len)<.0003)
            for k=1,7 do if pose[k]~=j.frames[1][k] then moving=true end end
        end
        assert(moving,j.name)
        joints=joints+1
    end
end
assert(joints==46)
for k,parts in pairs(kit) do
    if k~="clips" then
        for _,p in ipairs(parts) do
            assert(#p==18 and p[7]>0 and p[8]>0 and p[9]>0 and #p[3]==6,k)
            for j=10,16,3 do for n=10,16,3 do
                local dot=p[j]*p[n]+p[j+1]*p[n+1]+p[j+2]*p[n+2]
                assert(math.abs(dot-(n==j and 1 or 0))<.0001)
            end end
        end
    end
end
local function player(id)
    local h={Health=100,mode="Swimming",RootPart={Position=v(0,4,0)}}
    function h:GetState() return self.mode end
    function h:TakeDamage(d) self.Health=self.Health-d end
    return {UserId=id,h=h,Character={FindFirstChildOfClass=function() return h end}}
end
local a,b=player(1),player(2)
local function root(p) return p.h.RootPart end
local function user() return {selected=1,manual=0,deadline=0,bag=M.bag(),rig={phase="idle"}} end
local s,u=user(),user()
local function noop() end
local api={pack=noop,occupied=noop,standing=noop,create=noop,destroy=noop,extent=noop,users={[a]=s,[b]=u}}
local centers,nodes,synced,raised
function api.all(op,x,y)
    if op=="reef" then centers,nodes=x,y
    elseif op=="deposit" then nodes[x]=y end
end
function api.send(p,op,x,y)
    if op=="reef" then assert(p==b and x==centers and #y==15) synced=true end
end
function api.reefBeds(c) raised=c end
local W=dofile("src/Workshop.luau")(B,M,api)
M.layout,M.rules=W.layout,B
local deck={Position=v(0,1.05,4.5)}
local reef=dofile("src/ReefServer.luau")(R,M,B,api,deck,root,{
    NextInteger=function(_,a,b) return if b==100 then 1 else a end
},dofile("src/WatersConfig.luau"))
local function run(d,t) reef.step({day=d},t) end
run(1,0)
assert(raised==centers and #centers==3 and #nodes==15)
assert(not api.atReef(v(0,0,0)) and api.atReef(centers[1]))
assert(api.reefDepth(centers[2])>centers[2].Y+1)
for id=1,9 do
    local pos,k=R.node(centers,id)
    assert(kit[k] and M.smelts[k] and pos.Magnitude<=34 and pos.Y>=-8)
    assert(nodes[id][1]==(R.ore[k] and 2 or 1))
end
local function at(p,id)
    local pt=R.node(centers,id)
    root(p).Position=M.flat(deck.Position)+pt+v(0,2,0)
end
local function hit(p,t,id,serial) reef.harvest(p,api.users[p],t,id,serial or nodes[id][2]) end
for _,id in ipairs({0,11,1.5,0/0,false,"1"}) do hit(a,1,id,1) end
hit(a,1,1) assert(B.total(s.bag,"Clay")==0)
at(a,1) at(b,1)
local version=nodes[1][2]
hit(a,2,1) hit(b,2,1,version)
assert(B.total(s.bag,"Clay")==3 and B.total(u.bag,"Clay")==0)
assert(nodes[1][1]==0)
reef.sync(b) assert(synced)
at(a,3) hit(a,4,3) assert(nodes[3][1]==2)
s.bag[3]={k="Pick",n=1} s.selected=3
version=nodes[3][2]
hit(a,5,3) hit(a,5.1,3) hit(a,6,3,version)
assert(nodes[3][1]==1)
hit(a,7,3) assert(B.total(s.bag,"CopperOre")==2)
for j=2,M.slots do u.bag[j]={k="Stone",n=50} end
at(b,2) hit(b,8,2) assert(nodes[2][1]==1)
u.bag[2]=false hit(b,9,2) assert(B.total(u.bag,"Sand")==2)
-- The chest is single-use for the entire crew and never consumed on overflow.
assert(nodes[13][3]==1 and nodes[14][1]==0 and nodes[15][1]==0)
u.bag[2]={k="Sand",n=50}
at(b,13) hit(b,10,13) assert(nodes[13][1]==1)
at(a,13) local prior=nodes[13][2]
hit(a,11,13) hit(b,12,13,prior)
assert(B.total(s.bag,"Wood")==2 and B.total(u.bag,"Wood")==0 and B.total(s.bag,"Coral")==0)
assert(nodes[13][1]==0 and B.total(s.bag,"Pearl")==0 and B.total(u.bag,"Pearl")==0)
at(a,10) hit(a,13,10) assert(B.total(s.bag,"Pearl")==1)
local function touch(d,t)
    root(a).Position=M.flat(deck.Position)+R.jelly(centers[2],2,t)
    run(d,t)
end
touch(1,76) assert(a.h.Health==100 and nodes[1][1]==0)
run(1,78) assert(nodes[13][1]==0) assert(nodes[1][1]==1)
a.h.mode="Walking" touch(2,80) assert(a.h.Health==100)
a.h.mode="Swimming" touch(2,81) touch(2,82) touch(2,84.7)
assert(a.h.Health==92)
touch(2,85.1) assert(a.h.Health==84)
s.down=true touch(2,90) assert(a.h.Health==84) s.down=nil
-- Actual workshop transactions. A full backpack and a stale click cannot discard a batch.
local function request(p,t,op,...) W.request(p,api.users[p],v(0,3,0),t,op,...) end
s.bag=M.deposit(M.bag(),{Wood=42,Clay=6,IronOre=2,CopperOre=1,Sand=2,Sardine=2})
local function selectKey(k)
    for i,slot in ipairs(s.bag) do if slot and slot.k==k then M.move(s.bag,i,2) s.selected=2 return end end
    error(k)
end
request(a,91,"place","Kiln",0,0,0,1)
local kiln=assert(W.layout.byId[1])
assert(B.total(s.bag,"Clay")==3)
s.selected=1
request(a,92,"use",1,0) assert(not kiln.batch)
for j,k in ipairs({"Clay","IronOre","CopperOre","Sand","Clay","Sand","Clay","IronOre"}) do
    local t=100+j*13
    local count=B.total(s.bag,M.smelts[k])
    local wood=B.total(s.bag,"Wood")
    local seq=(j-1)*2
    selectKey(k)
    request(a,t,"use",1,seq)
    assert(kiln.batch and kiln.batch.item==M.smelts[k] and not B.removable(W.layout,kiln))
    request(a,t+9,"use",1,seq+1) assert(kiln.batch)
    request(b,t+10,"use",1,seq+1) assert(kiln.batch)
    request(a,t+11,"use",1,seq+1)
    request(a,t+11,"use",1,seq+1)
    assert(not kiln.batch and B.total(s.bag,M.smelts[k])==count+1 and B.total(s.bag,"Wood")==wood-1)
end
request(a,215,"place","Stove",-1,0,0,1)
request(a,216,"use",2,0)
local stove=assert(W.layout.byId[2])
assert(stove.batch.qty==2 and B.total(s.bag,"Sardine")==0)
request(a,225,"use",2,1) assert(B.total(s.bag,"GrilledSardine")==2)
request(a,226,"place","Window",0,0,0,1)
request(a,227,"place","Lamp",-1,0,0,3)
assert(W.layout.byId[3].k=="Window" and W.layout.byId[4].k=="Lamp")
assert(B.valid(W.layout,{k="Floor",x=0,z=0,h=1,r=0}))
local old=centers[1]
request(a,228,"place","Armored",-2,0,0,0)
assert(W.layout.byId[5].hp==370)
W.damage(W.layout.byId[5],105) assert(W.layout.byId[5].hp==265)
run(2,229) assert(centers[1].X<old.X)
-- Landing the float above a reef accelerates bites and converts some common rolls.
local rng={NextNumber=function(_,lo) return lo end,NextInteger=function(_,lo) return lo end}
local S=dofile("src/Survival.luau")(M,B,api,rng,root,deck,noop,noop)
local target=centers[2]
root(a).Position=v(0,4.35,4.5)
s.bag[2]={k="Rod",n=1} s.selected=2
S.windup(a,s,240)
S.cast(a,s,240.45,M.flat(target).Unit)
assert(s.rig.reef and s.biteAt<240.45+s.rig.duration+2)
s.rig.phase,s.rig.hit="bite",243
S.strike(a,s,243.1)
assert(s.rig.key=="Clown")
print("OK: 46 Blender joints, reef fishing, two divers, inventory races, stings, regeneration, four furnace recipes and five builds")
