-- Run the real server callbacks against two players and an artificial clock.
-- The event recorder retains the resource references so we can arrange a test row.
math.clamp=function(x,a,b) return math.min(b,math.max(x,a)) end
local V={}
function V.__index(a,k)
    if k=="Magnitude" then return math.sqrt(a:Dot(a)) end
    if k=="Unit" then return a*(1/a.Magnitude) end
    return V[k]
end
local function v(x,y,z) return setmetatable({X=x,Y=y,Z=z},V) end
function V.__add(a,b) return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
function V.__sub(a,b) return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
function V.__mul(a,b) return v(a.X*b,a.Y*b,a.Z*b) end
function V:Dot(b) return self.X*b.X+self.Y*b.Y+self.Z*b.Z end
function V:Lerp(b,n) return self+(b-self)*n end
Vector3={new=v}
function typeof(x) return getmetatable(x)==V and "Vector3" or type(x) end
local M=dofile("src/Scavenge.luau")
local forms=dofile("src/Forms.luau")
for k,v in pairs(dofile("src/IslandForms.luau")) do forms[k]=v end
for name,parts in pairs(forms) do
    for _,part in ipairs(parts) do
        assert(#part==18 and #part[3]==6 and part[7]>0 and part[8]>0 and part[9]>0,name)
        for i=10,16,3 do
            for j=i,16,3 do
                local dot=part[i]*part[j]+part[i+1]*part[j+1]+part[i+2]*part[j+2]
                assert(math.abs(dot-(i==j and 1 or 0))<.0001)
            end
        end
    end
end
for _,key in ipairs({"Wood","Leaf","Plastic","Scrap","Barrel","Crate"}) do
    assert(forms[key.."1"] and forms[key.."2"])
end
local initial=M.bag()
local bag=M.deposit(initial,{Wood=51,Plastic=5})
assert(not initial[2] and bag[1].k=="Hook")
local full=M.bag()
for i=2,M.slots do full[i]={k="Scrap",n=50} end
full[2].n=49
assert(not M.deposit(full,{Scrap=1,Wood=1}) and full[2].n==49)
full[3].n=16
M.move(full,3,2)
assert(full[3].n==15 and full[2].n==50)
M.move(full,1,30)
assert(full[30].k=="Hook")
local function signal()
    return {Connect=function(self,fn) self.fire=fn end}
end
local center=v(0,0,4.5)
local deck=center+v(0,4.35,0)
local function newPlayer()
    local hum={RootPart={Position=deck},Health=100,MaxHealth=100,TakeDamage=function() end}
    return {hum=hum,Character={FindFirstChildOfClass=function() return hum end},CharacterRemoving=signal()}
end
local a,b=newPlayer(),newPlayer()
local players={GetPlayers=function() return {a,b} end, PlayerAdded=signal(),PlayerRemoving=signal()}
local run={Heartbeat=signal()}
local event={OnServerEvent=signal()}
local items,rigs,bags,won={},{},{},{}
function event:FireAllClients(op,p,x,y)
    if op=="add" then items[p.id]=p
    elseif op=="gone" then items[p]=nil
    elseif op=="rig" then rigs[p]=x
    elseif op=="earned" then
        local n=0
        for _,inc in pairs(y) do n=n+inc end
        if x=="Barrel" then assert(n>=3 and n<=6) else assert(n==1) end
        won[p]=(won[p] or 0)+n
    end
end
function event:FireClient(p,op,x)
    if op=="bag" then bags[p]=x end
end
math.randomseed(24)
Random={new=function()
    return {NextInteger=function(_,i,j) return math.random(i,j) end,
        NextNumber=function(_,i,j) return i+(j-i)*math.random() end}
end}
local t=1000
local B=dofile("src/BuildRules.luau")
a.UserId,b.UserId=100,101
local modules={Survival=dofile("src/Survival.luau"),WatersConfig=dofile("src/WatersConfig.luau"),BuildRules=B,Scavenge=M,Workshop=dofile("src/Workshop.luau")}
modules.Expedition=function() return {attach=function() end,leave=function() end,score=function() end,follow=function() end,complete=function() end} end
modules.Seamanship=dofile("src/Seamanship.luau")
for _,name in ipairs({"Abyss","Leviathan","Depths"}) do modules[name]=dofile("src/"..name..".luau") end
modules.HighSeas=dofile("src/HighSeas.luau")
modules.Reef=dofile("src/Reef.luau")
modules.ReefServer=dofile("src/ReefServer.luau")
modules.SharkRoute=dofile("src/SharkRoute.luau")
modules.ReefShark=function() return {step=function() end,clear=function() end} end
local day,manager
modules.DayServer=function(_,_,_,env)
    if arg[1]=="profile" then
        local k=arg[2]
        local multiplier=tonumber(arg[3]) or 1
        local density=modules.WatersConfig.density
        env.startDrift(k and {def={id=k},density=density[k]*multiplier})
        return {active=function() return true end,step=function() end}
    end
    local D=dofile("src/DayConfig.luau")
    env.studio=true
    env.difficulty=function() return 1 end
    local function noop() end
    env.folder=function() return {Destroy=noop} end
    env.crew={hold=noop,release=noop,recall=noop}
    env.publish=function(data) day=D.read(data) end
    env.events=dofile("src/SeaEvents.luau")(Random.new(),env)
    env.events.register(dofile("src/OpenOcean.luau"))
    manager=dofile("src/Voyage.luau")(D,env)
    return manager
end
modules.BuildPhysics=function(_,_,_,rootOf,api)
    api.position=function(p) return rootOf(p).Position-center-v(0,1.35,0) end
    api.occupied=function() return false end
    api.standing=api.occupied
    api.create,api.rotate,api.extent,api.destroy=function() end,function() end,function() end,function() end
end
local folder={SetAttribute=function() end,WaitForChild=function(_,k) return assert(modules[k]) end}
local services={Players=players,RunService=run,ReplicatedStorage=folder,ServerScriptService=folder}
local env=setmetatable({
    game={GetService=function(_,name) return services[name] end},
    require=function(m) return m end,
    workspace={GetServerTimeNow=function() return t end,WaitForChild=function() return {WaitForChild=function() return {Position=deck,SetAttribute=function() end} end} end},
    Instance={new=function(name) assert(name=="RemoteEvent") return event end}
},{__index=_G})
assert(loadfile("src/Harvest.server.luau","t",env))()
local request=event.OnServerEvent.fire
local function step(seconds)
    for i=1,math.ceil(60*seconds) do t=t+1/60 run.Heartbeat.fire() end
end
if arg[1]=="profile" then
    local n,low,hi,barrels,seen=0,100,0,0,{}
    local j,samples,near,swings,peak=0,0,0,0,0
    local lastBarrel=-math.huge
    local minGap=1000
    local tight=1000
    local seconds=600
    for i=1,seconds*10 do
        t=t+.1 run.Heartbeat.fire()
        local count=0
        local points={}
        for id,f in pairs(items) do
            count=count+1
            local p=M.drift(f,t)
            if not seen[id] then
                seen[id]=p.X j=j+1
                if f.k=="Barrel" then
                    barrels=barrels+1
                    minGap=math.min(minGap,t-lastBarrel)
                    lastBarrel=t
                end
            end
            if math.abs(p.Z-center.Z)<11 then
                assert(math.abs(p.X)>11)
            end
            if math.abs(p.Z-center.Z)<8 then
                samples=samples+1
                if math.abs(p.X)<15 then near=near+1 end
                if math.abs(p.X-seen[id])>3 then swings=swings+1 end
                peak=math.max(peak,math.abs(p.X))
            end
            for _,a in ipairs(points) do tight=math.min(tight,(a-p).Magnitude) end
            points[#points+1]=p
        end
        low=math.min(low,count) hi=math.max(hi,count) n=n+count
    end
    print(string.format("mean %.3f min %d max %d | barrels %d/%d, gap %.2f s | under 15 studs %.2f%% | >3 lateral %.2f%% | farthest %.2f | closest pair %.2f",n/(seconds*10),low,hi,barrels,j,minGap,100*near/samples,100*swings/samples,peak,tight))
    if arg[2] then
        local mean=n/(seconds*10)
        if arg[2]=="supply" then assert(mean>13.95 and mean<17.1 and hi<=20)
        elseif arg[2]=="storm" then assert(mean<7) end
        return
    end
    assert(low>=8 and hi<=11 and n/(seconds*10)<10)
    assert(barrels>0 and minGap>=M.barrelGap-.01 and barrels/j<.075)
    assert(near/samples<.4 and near/samples>.08 and swings/samples>.38)
    assert(peak<40 and tight>4.5)
    return
end
request(a,"sync") request(b,"sync")
assert(bags[a]~=bags[b])
-- Choose a real, distant record. Barrels no longer have a fixed ID.
local id
for _=1,2400 do
    for key,f in pairs(items) do
        if f.k=="Barrel" and (M.drift(f,t)-deck).Magnitude>8 then id=key break end
    end
    if id then break end
    step(.25)
end
assert(id,"missing barrel")
request(a,"take",id)
assert(not won[a],"too far")
local bx=M.drift(items[id],t)
a.hum.RootPart.Position=bx b.hum.RootPart.Position=bx
request(a,"take",id) request(b,"take",id)
assert(won[a] and not won[b] and not items[id],"single owner on race")
a.hum.RootPart.Position=deck b.hum.RootPart.Position=deck
request(a,"move",1,31) request(a,"move",1,1.5)
request(a,"move",1,8)
request(a,"charge")
assert(rigs[a].phase=="idle")
request(a,"move",8,1)
request(a,"charge") request(a,"cast",v(0/0,0,0)) request(a,"cast",v(math.huge,0,0))
assert(rigs[a].phase=="charge")
step(1.2)
request(a,"cast",v(1,0,0)) request(a,"cast",v(-1,0,0))
local r=rigs[a]
assert(r.phase=="fly" and r.to.X==40 and M.flight(r,r.t+r.duration/2).Y>7)
step(1)
assert(rigs[a].phase=="float")
local function arrange()
    local row={}
    for id,f in pairs(items) do
        f.x,f.sign,f.slope,f.swing=24,-1,0,0
        if #row<4 and f.k~="Barrel" then
            f.sign,f.t,f.seed,f.z,f.speed,f.x=1,t,0,4.5,0,34-6*#row
            table.insert(row,id)
        end
    end
    assert(#row==4)
    return row
end
local row=arrange()
local before=won[a]
request(a,"reel")
step(.44)
assert(#rigs[a].cargo>=1 and won[a]==before)
b.hum.RootPart.Position=M.drift(items[row[1]],t)
request(b,"take",row[1])
assert(not won[b],"reserved on reel")
step(1.6)
assert(rigs[a].phase=="idle" and won[a]==before+3 and items[row[4]])
request(a,"charge") step(1.1) request(a,"cast",v(1,0,0)) step(1.01)
row=arrange()
request(a,"reel") step(.44)
assert(#rigs[a].cargo>=1)
request(a,"cancel")
assert(items[row[1]] and rigs[a].phase=="idle" and won[a]==before+3)
b.hum.RootPart.Position=M.drift(items[row[1]],t)
request(b,"take",row[1])
assert(won[b]==1)
assert(M.fits({},"Barrel",false) and not M.fits({1},"Barrel",false) and not M.fits({1},"Wood",true))
request(a,"charge") step(.2) request(a,"cast",v(1,0,0))
a.hum.Health=0 step(.1) assert(rigs[a].phase=="idle")
for i=1,100 do
    step(.2)
    local n=0
    for _,f in pairs(items) do
        n=n+1
        local pos=M.drift(f,t)
        assert(math.abs(pos.Z-center.Z)>11 or math.abs(pos.X)>11)
    end
    assert(n<=M.limit)
end
-- Test the same OceanPlay dispatcher and claim records used by the real net.
a.hum.Health=100
for i=2,M.slots do bags[a][i]=false end
bags[a][2]={k="Wood",n=12}
bags[a][3]={k="Leaf",n=6}
request(a,"craft",3)
assert(B.total(bags[a],"Rope")==3)
request(a,"place","Net",1,0,0,0)
local net=assert(M.layout.nets[B.key(1,0,0)])
assert(B.total(bags[a],"Wood")==8)
local real
for key,f in pairs(items) do
    f.sign,f.x,f.slope,f.swing=-1,28,0,0
    if not real and f.k~="Barrel" then real=f end
end
real.sign,real.t,real.seed,real.z,real.speed,real.x=1,t,0,8.5,0,13
step(.2)
assert(#net.cargo==1 and not items[real.id])
a.hum.RootPart.Position=v(6,4.35,8.5)
request(a,"use",net.id)
assert(#net.cargo==0)
request(a,"place","Foundation",0,-2,0,0)
a.hum.RootPart.Position=v(4,4.35,-7.5)
request(a,"charge")
assert(rigs[a].phase=="charge")
request(a,"cancel")
print("OK: OceanPlay craft, real drift intercepted once, extension hook")
print("OK: two players, distance, single claim, barrel, full bag, 40-stud flight, triple catch, cancel, death, drift and art")

-- Close the active day using live inventory, chest and drift records.
a.hum.RootPart.Position=deck
bags[a][2]={k="Wood",n=14}
bags[a][3]={k="Leaf",n=4}
request(a,"place","Chest",0,0,0,0)
local chest=assert(M.layout.inside[B.key(0,0,0)])
request(a,"use",chest.id)
request(a,"transfer",chest.id,"in",3,0,"Leaf")
assert(B.total(chest.slots,"Leaf")==4)
local previous={}
for key,f in pairs(items) do
    f.sign,f.x,f.slope,f.swing=-1,28,0,0
    if not next(previous) then f.sign,f.t,f.seed,f.z,f.speed,f.x=1,t,0,8.5,0,13 end
    previous[key]=true
end
step(.2)
assert(#net.cargo==1)
local stored=net.cargo[1]
local oldDay=day.day
local count=M.layout.count
local wood=B.total(bags[a],"Wood")
manager.debug("next",nil,t)
request(a,"salvage",net.id)
request(a,"place","Foundation",-2,0,0,0)
request(a,"charge")
assert(rigs[a].phase=="idle" and M.layout.count==count)
step(3.4)
assert(day.state=="PreparingNext" and not next(items))
step(2.8)
assert(day.day==oldDay+1 and day.state=="Active" and next(items))
for key in pairs(items) do assert(not previous[key]) end
assert(M.layout.count==count and B.total(bags[a],"Wood")==wood)
assert(net.cargo[1]==stored and B.total(chest.slots,"Leaf")==4)
request(a,"charge")
assert(rigs[a].phase=="charge")
print("OK: previous drift cleared, actions suspended then restored, cargo, chest, bag and structures preserved")
