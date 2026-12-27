-- Run the actual server with a deterministic clock, three seats and a spy
-- remote. Positions are studs along the front of a desk on a flat floor.
local t=0
local workspace={GetServerTimeNow=function() return t end}
local Random={new=function()
    return {NextNumber=function(_,a) return a end,NextInteger=function() return 100 end}
end}
local function signal()
    return {Connect=function(self,f) self.fire=f end}
end
local V={}
local function point(x,y,z) return setmetatable({X=x,Y=y,Z=z},V) end
V.__sub=function(a,b) return {Magnitude=math.sqrt((a.X-b.X)^2+(a.Y-b.Y)^2+(a.Z-b.Z)^2)} end
local Vector3={new=point}
local face={Dot=function() return 1 end}
local CFrame={new=function(x,y,z) return {Position=point(x,y,z),LookVector=face} end}
local origin=setmetatable({PointToObjectSpace=function(_,p) return p end},{__mul=function(_,p) return p end})
local function object()
    return {GetAttribute=function(self,k) return self[k] end,SetAttribute=function(self,k,v) self[k]=v end}
end
local function player(mode,x)
    local c=object()
    c.Mode,c.Parent=mode,true
    c.FindFirstChild=function(self,key) return self[key] end
    c.FindFirstChildOfClass=c.FindFirstChild
    c.Humanoid={Health=100,FloorMaterial="Concrete"}
    c.HumanoidRootPart={Parent=c,Position=point(x,3,3.32),CFrame={LookVector=face}}
    return {Character=c,Parent=true,GetNetworkPing=function() return 0 end}
end
local Enum={Material={Air="Air"}}
local p,q,r,h,extra=player("Normal",0),player("Normal",4.55),player("Normal",-4.55),player("Hunter",0),player("Normal",0)
local players={PlayerRemoving=signal(),GetPlayers=function() return {p,q,r,h,extra} end}
local event={OnServerEvent=signal(),FireClient=function(_,who,op,id,token,arg)
    if op=="Enter" then who.token=token who.slot=arg who.id=id
    elseif op=="Check" then who.check=arg
    elseif op=="Exit" then who.token=nil
    elseif op=="Result" then who.result=arg
    elseif op=="Alert" then assert(who.Character.Mode=="Hunter") who.alarm=id end
end}
local H=(function()
-- RULES
end)()
local game={ReplicatedStorage={Movement={Hacking=H},TerminalEvent=event},
    RunService={Heartbeat=signal()},Players=players,GetService=function(self,k) return self[k] end}
local function require(m) return m end
local factory=(function()
-- SERVER
end)()
local models,folder={},object()
for id=1,H.Count do models[id]=object() models[id].Origin=origin end
factory(folder,models)
local function tick(dt)
    t+=dt
    game.RunService.Heartbeat.fire()
end
local function send(who,op,id,nonce)
    event.OnServerEvent.fire(who,who.Character,op,id or who.id,who.token,nonce)
end
local s=models[1]
send(h,"Join",1)
assert(not h.token)
extra.Character.HumanoidRootPart.Position=point(20,3,3.32)
send(extra,"Join",1)
assert(not extra.token)
for _,who in ipairs({p,q,r}) do send(who,"Join",1) end
extra.Character.HumanoidRootPart.Position=point(0,3,3.32)
send(extra,"Join",1)
tick(.1)
assert(s.Users==3 and p.slot==2 and q.slot==3 and r.slot==1 and not extra.token)
tick(6.1)
assert(p.check and p.check.id~=q.check.id and s.Progress>22)
tick(.7+105*H.Revolution/360)
send(p,"Answer",2,p.check.id)
assert(not p.result)
send(p,"Answer",1,p.check.id)
assert(p.result=="Perfect")
local bonus=s.Progress
send(p,"Answer",1,p.check.id)
assert(s.Progress==bonus)
tick(.13)
send(q,"Answer",1,q.check.id)
assert(q.result=="Good")
tick(.6)
send(r,"Answer",1,r.check.id)
assert(s.State=="Fault" and h.alarm==1 and r.result=="Miss")
local paused=s.Progress
tick(1.9)
assert(s.Progress==paused)
send(q,"Leave")
r.Character.Mode="Hunter"
tick(.3)
assert(not q.token and not r.token and s.Users==1)
p.Character.HumanoidRootPart.Position=point(20,3,3.32)
tick(.3)
assert(s.Users==0 and not p.token)
local saved=s.Progress
tick(4)
assert(s.Progress==saved)
send(extra,"Join",1)
tick(.1)
players.PlayerRemoving.fire(extra)
assert(not extra.token and s.Users==0)
send(q,"Join",1)
tick(.1)
q.Character.Humanoid.Health=0
tick(.1)
assert(not q.token and s.Users==0)
p.Character.HumanoidRootPart.Position=point(0,3,3.32)
for id=1,H.Count do
    send(p,"Join",id)
    tick(.1)
    assert(p.token)
    if id==1 then
        tick(6.1)
        tick(3)
        assert(models[1].State=="Fault")
        tick(2.1)
    end
    for i=1,12 do
        if not p.token then break end
        tick(6.1)
        if p.token then
            tick(.7+130*H.Revolution/360)
            send(p,"Answer",id,p.check.id)
        end
    end
    assert(not p.token and folder.Completed==id and models[id].Progress==100)
    send(p,"Join",id)
    assert(not p.token)
end
print("Five terminals, occupancy, cancellation, timeout, alerts and completion passed")
