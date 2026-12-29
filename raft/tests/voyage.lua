math.clamp=function(n,a,b) return math.max(a,math.min(b,n)) end
local D=dofile("src/DayConfig.luau")
local stages,folders,locks,drift,now,day={},0,0,0,12345,0
local snapshots={}
local env={studio=false,now=function() return now end,settle=function() locks=locks+1 end,
    inspect=function() return {} end,difficulty=function() return 1 end,
    startDrift=function() assert(drift==0) drift=9 end,stopDrift=function() end,
    clearDrift=function() drift=0 end,
    folder=function()
        folders=folders+1
        assert(folders==1)
        return {Destroy=function() folders=folders-1 end}
    end,
    crew={hold=function() assert(locks==1) end,recall=function() assert(locks==1) end,
        release=function() locks=locks-1 assert(locks==0) end},
    publish=function(data)
        local i=assert(D.read(data))
        if i.state=="Active" and i.day~=day then day=day+1 assert(i.day==day) end
        stages[i.state]=true
        snapshots[#snapshots+1]=i
    end}
math.randomseed(177)
local rng={NextNumber=function(_,a,b) return a+math.random()*(b-a) end,
    NextInteger=function(_,a,b) return math.random(a,b) end}
local E=dofile("src/SeaEvents.luau")(rng,env)
env.events=E
E.register(dofile("src/OpenOcean.luau"))
local V=dofile("src/Voyage.luau")(D,env)
for i,t in ipairs({0,30,120,210,270}) do assert(D.phase(t,D.length)==i) end
V.debug("film",nil,now)
for n=1,100 do
    assert(V.active(now) and day==n and drift==9)
    local info=snapshots[#snapshots]
    assert(info.length==300)
    for _,t in ipairs({.1,30,158.4,240,290,299.99}) do
        V.step(now+t)
        local _,left=D.time(info,now+t)
        assert(left==math.ceil(300-t) and V.active(now+t))
    end
    now=now+300
    assert(not V.active(now))
    V.step(now)
    assert(locks==1 and drift==9)
    V.step(now+1)
    local joined=snapshots[#snapshots]
    assert(joined.state=="Cinematic" and joined.day==n and D.time(joined,now+1.75)==1.75)
    V.step(now+2.95)
    assert(drift==9)
    V.step(now+3.02)
    assert(drift==0 and folders==1 and snapshots[#snapshots].state=="PreparingNext")
    V.step(now+5.999)
    assert(not V.active(now+5.999))
    now=now+6
    V.step(now)
    assert(V.active(now) and locks==0 and drift==9)
end
assert(day==101 and #snapshots==403)
for _,state in ipairs({"Initializing","Preparing","Active","Ending","Cinematic","PreparingNext"}) do assert(stages[state]) end
local owner={Name="Hindraa3"}
local skips=0
env.complete=function() skips=skips+1 end
V.skip({Name="Guest",DisplayName="Hindraa3"},101,now)
V.skip(owner,102,now)
assert(V.active(now) and skips==0)
V.skip(owner,101,now)
V.skip(owner,101,now)
assert(not V.active(now) and skips==1)
now=now+6
V.step(now)
V.skip(owner,101,now)
assert(day==102 and V.active(now) and skips==1)
env.studio=true
local stops=0
for _,id in ipairs({"rare","port","test"}) do
    E.register({id=id,weight=id=="rare" and 4 or 35,duration="day",variations={1,2},
        requires=function(ctx) return ctx.studio and ctx.difficulty==1 end,
        start=function(c) c.startDrift() end,finish=function() stops=stops+1 end,
        cleanup=function(c) c.clearDrift() end})
end
V.debug("length",4,now)
assert(V.debug("inspect",nil,now).length==4)
V.debug("event","rare",now)
V.debug("film",nil,now)
V.step(now+6)
assert(E.current.def.id=="rare")
local seen={}
local prev,older
for n=1,400 do
    E.prepare(n)
    E.begin(now)
    local k=E.current.def.id
    seen[k]=true
    assert(k~=prev or k~=older)
    older,prev=prev,k
end
E.finish()
assert(seen.port and seen.test and seen.rare and seen.open and stops>10 and folders==0 and drift==0)
print("OK: 100 days, 403 snapshots, phase boundaries, join mid-film, controls restored, Studio-only commands, 400 weighted events and cleanup")
