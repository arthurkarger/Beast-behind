-- Run the real navigation, predator, movement, bite and durability code against a simulated crew.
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
math.clamp=function(x,a,b) return math.min(math.max(x,a),b) end
Enum={HumanoidStateType={Swimming=1}}
local B,M=dofile("src/BuildRules.luau"),dofile("src/Scavenge.luau")
local make,route=dofile("src/ReefShark.luau"),dofile("src/SharkRoute.luau")
local function player(x,z)
    local root={Position=v(x,0,z)}
    local h={Health=100,MaxHealth=100,GetState=function() return 1 end}
    function h:TakeDamage(d) self.Health=self.Health-d end
    return {root=root,h=h,Character={FindFirstChildOfClass=function() return h end}}
end
local function new(day,x,z)
    local a=player(x,z)
    local seen,users={events={},turn=1,t=0,hits=0,chews=0},{[a]={}}
    local function noop() end
    local api={sea=dofile("src/Seamanship.luau"),users=users,pack=noop,send=noop,standing=noop,occupied=noop,destroy=noop,extent=noop}
    function api.all(kind,pt,dir,state,since,sample)
        assert(kind~="alert","attack notification")
        if kind=="shark" then
            if not pt then seen.at=nil return end
            if seen.dir then seen.turn=math.min(seen.turn,dir:Dot(seen.dir)) end
            if state~=seen.state then
                seen.events[#seen.events+1]=string.format("%.2f %s (%.1f,%.1f)",sample,state,pt.X,pt.Z)
            end
            seen[state]=true
            seen.at,seen.dir,seen.state,seen.since=pt,dir,state,since
        elseif kind=="biteFX" then
            if dir then seen.chews=seen.chews+1 else seen.hits=seen.hits+1 end
        end
    end
    local W=dofile("src/Workshop.luau")(B,M,api)
    local deck={Position=v(0,1,0),GetAttribute=function() return 0 end}
    local function root(p) return p.root end
    local shark=make(M,B,W,api,deck,root,{NextNumber=function(_,lo,hi) return (lo+hi)*.5 end},route)
    function shark.repel(p,t)
        local best,resolve=math.huge
        local attack=api.sea.swing(nil,"Spear",t,false)
        local at=p.root.Position
        shark.offer(p,t,attack,at,function(center,r,kind,hit)
            local score=api.sea.contact(at,(seen.at-at).Unit,center,r,attack)
            if score and score<best then best,resolve=score,hit end
        end)
        if resolve then return resolve() end
    end
    function seen.run(n,callback,step)
        step=step or 1/30
        for i=1,math.ceil(n/step) do
            seen.t=seen.t+step
            shark.step({day=day},seen.t)
            if callback and callback(seen.t,seen.state) then break end
        end
    end
    seen.users,seen.deck=users,deck
    return seen,a,shark,W
end
local first=new(1,-18,8)
first.run(70)
assert(not first.at and #first.events==0 and first.hits==0)
-- The same code must go around either end of the raft and not tunnel on a slow frame.
for _,dt in ipairs({1/30,.057,.11}) do
    for _,pt in ipairs({{-21,0},{20,0},{0,20},{0,-9},{-26,17},{9,0}}) do
        local s,p,sh,W=new(2,pt[1],pt[2])
        s.run(14,function(t,mode)
            assert(math.max(math.abs(s.at.X),math.abs(s.at.Z))>=12.94)
            return s.hits>0
        end,dt)
        assert(s.investigate and s.windup and (s.strike or dt>.06) and s.hits==1 and p.h.Health==78,
            tostring(dt).." "..table.concat(s.events," | "))
        assert(s.turn>.69)
        sh.clear()
        assert(not s.at and not W.layout.predator)
    end
end
-- Swimming, rescue, vertical separation and changing direction after launch.
for _,action in ipairs({"rescue","dive","dodge","down","leave","spear"}) do
    local s,p,sh=new(2,-19,15)
    local reacted,launch,dodgedAt
    s.run(6,function(t,mode)
        if not reacted and mode=="strike" then
            reacted=true launch=s.at
            if action=="dodge" then dodgedAt=t
            elseif action=="dive" then p.root.Position=v(-19,-8,15)
            elseif action=="rescue" then p.root.Position=v(-4,4,0)
            elseif action=="down" then s.users[p].down=true
            elseif action=="leave" then s.users[p]=nil
            else p.root.Position=s.at+s.dir*5 sh.repel(p,t) end
        end
        if dodgedAt then p.root.Position=v(-19-12*(t-dodgedAt),0,15) end
    end)
    assert(reacted and s.hits==0 and p.h.Health==100,action)
    if action=="spear" then assert(s.flee) else assert(s.recover) end
    if action=="dodge" then assert((s.at-launch).Magnitude>5) end
end
for i=0,11 do
    for _,radius in ipairs({14,17,26,34}) do
        local angle=math.pi*i/6
        local s=new(6,radius*math.cos(angle),radius*math.sin(angle))
        s.run(16,function() return s.hits>0 end)
        assert(s.hits==1,table.concat(s.events," "))
    end
end
local moving,p=new(11,-24,0)
moving.run(20,function(t)
    p.root.Position=v(-24,0,math.sin(t*.48)*21)
    return moving.hits==2
end)
assert(moving.hits==2 and p.h.Health==56,"repeat interception")
local s,a=new(6,-17,5)
local b=player(-18,6)
b.h.Health=35
s.users[b]={}
s.run(10,function() return s.hits>0 end)
assert(a.h.Health==100 and b.h.Health==13,"exposed, weaker target")
-- Server-owned foundation damage, shared spear cooldown and invalidation.
for _,test in ipairs({"break","defend","remove","reinforced","block"}) do
    local s,p,sh,W=new(6,0,0)
    p.root.Position=v(0,4,0)
    local q={id=1,k=test=="reinforced" and "Reinforced" or "Foundation",h=0,
        hp=test=="reinforced" and 220 or 100,x=1,z=0}
    B.set(W.layout,q,true)
    local changed=false
    s.run(42,function(t,state)
        if s.chews==1 and not changed then
            changed=true
            assert(q.hp==(test=="reinforced" and 205 or 85))
            if test=="defend" then
                p.root.Position=s.at+s.dir*6+v(0,4,0)
                sh.repel(p,t) sh.repel(p,t)
            elseif test=="remove" then B.set(W.layout,q,false)
            elseif test=="block" then
                local x,z=B.cell(12-s.dir.X*8),B.cell(4-s.dir.Z*8)
                B.set(W.layout,{id=2,k="Net",h=0,x=x,z=z},true)
            end
        elseif test=="defend" and changed and state=="latch" and t-s.since>1.06 then
            sh.repel(p,t)
        end
    end)
    assert(s.latch and changed,table.concat(s.events," "))
    if test=="break" then assert(s.chews==7 and not W.layout.byId[1])
    elseif test=="reinforced" then assert(s.chews==7 and q.hp==115)
    else assert(s.chews==1 and q.hp==85 and (test~="defend" or s.flee)) end
end
local coast,p,sh,W=new(21,40,0)
W.layout.coast={x=17,z=0,span=142}
coast.run(45,function()
    assert(coast.at.X<17-3-M.balance.shark.body)
end)
assert(coast.hits==0 and not coast.chase)
print("OK: shark navigation, swim intercept, escape, attack cooldown, spear, coast and progressive hull damage")

local rig=dofile("src/SharkRig.luau")
assert(#rig.joints==8)
local parts={}
for i,j in ipairs(rig.joints) do
    assert(j[2]<i and (i==1 or j[2]>=1))
end
for _,r in ipairs(rig.shapes) do
    assert(rig.joints[r[1]] and #r==19 and #r[4]==6)
    assert(r[8]>0 and r[9]>0 and r[10]>0)
    for j=11,17,3 do
        for k=11,17,3 do
            local dot=r[j]*r[k]+r[j+1]*r[k+1]+r[j+2]*r[k+2]
            assert(math.abs(dot-(j==k and 1 or 0))<.0001)
        end
    end
    parts[r[1]]=true
end
for i=1,#rig.joints do assert(parts[i]) end
for _,name in ipairs({"cruise","port","starboard","dive","rise","load","pursuit","lunge","chew","recoil","escape"}) do
    local frames=assert(rig.clips[name])
    assert(#frames>=9)
    for _,pose in ipairs(frames) do
        assert(#pose==3+#rig.joints*4)
        for j=4,#pose,4 do
            local q=0
            for k=0,3 do q=q+(pose[j+k]*.0001)^2 end
            assert(math.abs(1-q)<.00024)
        end
    end
end
assert(math.abs(rig.clips.chew[2][12]-rig.clips.chew[8][12])>1800)
print("OK: 48 approach angles and distances, 8 shark bones, 11 Blender clips and",#rig.shapes,"parts")
