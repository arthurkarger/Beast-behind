-- Executed by check.py with the shipped server and state machine inserted below.
local Rooms=(function()
-- ROOMS_SOURCE
end)()
local function signal()
    return {Connect=function(self,cb) self.fire=cb end}
end
local now,scheduled=0,{}
local function advance(dt)
    now=now+dt
    local work=scheduled
    scheduled={}
    for _,callback in ipairs(work) do callback() end
end
local task={spawn=function(fn,...) fn(...) end,wait=function() return false end,
    delay=function(_,fn) table.insert(scheduled,fn) end}
local CFrame={new=function() return 1 end}
local Vector3={zero=0}
local function get(t,k) return t[k] end
local workspace={WaitForChild=get,GetServerTimeNow=function() return now end}
for i=1,5 do workspace["Pier"..i]={WaitForChild=get,Pad={CFrame=1}} end
local script={Parent={Rooms=Rooms,WaitForChild=get}}
local require=function(x) return x end
local crew={PlayerAdded=signal(),PlayerRemoving=signal(),GetPlayers=function() return {} end}
local function player(id,friend)
    local root={Position={Y=4,Magnitude=9}}
    return {UserId=id,DisplayName="P"..id,Parent=crew,IsFriendsWithAsync=function() return friend end,
        Character={FindFirstChildOfClass=function() return {Health=100} end,
            FindFirstChild=function() return root end, PivotTo=function() end}}
end
local a,b,c=player(1),player(2,true),player(3,false)
local last,err,allow,called,attempt
local remote={OnServerEvent=signal(),
    FireClient=function(_,p,op,msg) if op=="error" then err=msg end end,
    FireAllClients=function(_,op,list) if op=="rooms" then last=list end end}
local Instance={new=function() return {
    SetTeleportData=function(self,data) self.data=data end,GetTeleportData=function(self) return self.data end} end}
local teleport={TeleportInitFailed=signal(),TeleportAsync=function(_,place,group,opt)
    called=called+1
    assert(place==114663547468277 and opt.ReservedServerId=="test-guid")
    assert(opt.data.trip=="test-guid" and #group>0)
    assert(allow[1]==1 and allow[2]==2)
    attempt=opt
end}
local services={RunService={IsStudio=function() return false end},Players=crew,TeleportService=teleport,
    HttpService={GenerateGUID=function() return "test-guid" end},ReplicatedStorage={WaitForChild=get,Port=remote},
    MemoryStoreService={GetHashMap=function(_,k)
        assert(k=="HarborPass1")
        return {SetAsync=function(_,id,ids,ttl) assert(id=="test-guid" and ttl>=50) allow=ids end}
    end}}
local game={GetService=function(_,k) return services[k] end}
local function run()
-- SERVER_SOURCE
end
run()
local function send(p,...)
    now=now+.25
    remote.OnServerEvent.fire(p,...)
end
called=0
send(a,"pier",8,1)
assert(not last)
send(a,"pier",1,1)
assert(last[1].state=="Configuration")
send(a,"create",3,true,false)
send(c,"pier",1,1)
assert(err=="Friends only." and #last[1].ids==1)
send(b,"pier",1,1)
assert(#last[1].ids==2)
send(b,"start")
assert(called==0)
send(a,"start")
assert(called==1 and last[1].state=="Teleporting" and attempt.data.attempt==1)
local first=attempt
crew.PlayerRemoving.fire(a)
local function fail(opt) teleport.TeleportInitFailed.fire(b,nil,nil,114663547468277,opt) end
fail(first)
advance(2)
assert(called==2 and attempt.data.attempt==2)
fail(first)
advance(2)
assert(called==2)
fail(attempt)
advance(4)
assert(called==3 and attempt.data.attempt==3)
fail(attempt)
assert(last[1].state=="Available" and err=="Travel failed. Try boarding again.")
print("Boarding OK: server RPCs, friends, leader, destination, membership, same reservation retry and failure recovery")
