-- Frame-level replay of the actual server sites and mobile client emitters.
-- The Blender review consumes the same transforms with a recording callback.
local V={}
local function vec(x,y,z) return setmetatable({X=x or 0,Y=y or 0,Z=z or 0},V) end
function V:Dot(q) return self.X*q.X+self.Y*q.Y+self.Z*q.Z end
function V:cross(b) return vec(self.Y*b.Z-self.Z*b.Y,self.Z*b.X-self.X*b.Z,self.X*b.Y-self.Y*b.X) end
function V.__index(p,k)
    if k=="Magnitude" then return math.sqrt(p:Dot(p)) end
    if k=="Unit" then return p*(1/p.Magnitude) end
    return V[k]
end
function V.__add(a,b) return vec(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
function V.__sub(a,b) return vec(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
function V.__mul(a,s) return vec(a.X*s,a.Y*s,a.Z*s) end
local F={}
local X,Y,Z=vec(1,0,0),vec(0,1,0),vec(0,0,1)
local function frame(at,x,y,z) return setmetatable({Position=at,x=x or X,y=y or Y,z=z or Z},F) end
local function transform(f,p) return f.x*p.X+f.y*p.Y+f.z*p.Z end
function F.__mul(a,b)
    if getmetatable(b)==V then return a.Position+transform(a,b) end
    return frame(a*b.Position,transform(a,b.x),transform(a,b.y),transform(a,b.z))
end
local function cf(x,y,z) return frame(type(x)=="table" and x or vec(x,y,z)) end
local function rotate(a,b,c)
    local co,si=math.cos,math.sin
    return frame(vec(),X,vec(0,co(a),si(a)),vec(0,-si(a),co(a)))
        *frame(vec(),vec(co(b),0,-si(b)),Y,vec(si(b),0,co(b)))
        *frame(vec(),vec(co(c),si(c),0),vec(-si(c),co(c),0),Z)
end
Vector3={new=vec}
CFrame={new=cf,Angles=rotate,lookAt=function(a,b)
    local back=(a-b).Unit
    local right=Y:cross(back).Unit
    return frame(a,right,back:cross(right),back)
end}
local function noop() end
local function signal() return {Connect=function(self,f) self.fire=f return {Disconnect=noop} end} end
local made={}
local function node(class)
    local p={ClassName=class,AddTag=noop,RemoveTag=noop,Destroy=function(self) self.closed=true end,Play=noop,
        FindFirstChild=function(self,k)
            for _,child in ipairs(made) do if child.Parent==self and child.Name==k then return child end end
        end,SetAttribute=function(self,k,v) self[k]=v end,GetAttribute=function(self,k) return self[k] end}
    table.insert(made,p)
    return setmetatable(p,{__index=function(self,k) if k=="Position" then return self.CFrame.Position end end})
end
Instance={new=node}
NumberRange,NumberSequence,Vector2,ColorSequence={new=vec},{new=vec},{new=vec},{new=vec}
Color3={fromHex=function(s) assert(#s==6) return s end}
Enum={Material=setmetatable({},{__index=function(_,k) return k end}),SurfaceType={Smooth=1},
    PartType={Block="box",Ball="sphere",Cylinder="tube"}}
local P=dofile("src/SeaPulse.luau")
local map=dofile("src/Caldera.luau")
local coast=dofile("src/Coast.luau")
local B=dofile("src/BuildRules.luau")
local D=dofile("src/DayConfig.luau")
local M=dofile("src/Scavenge.luau")
local kit={habitat=function(name,rows)
    assert(#rows>400)
    return {PivotTo=noop,GetChildren=function() return {} end}
end}
local motion={}
local deck=node("Deck")
deck.Position=vec(-17,1,0)
local rep=node("ReplicatedStorage")
rep.WaitForChild=function(_,k) return k end
local signals={Wind=signal(),Voyage=signal(),Waters=signal()}
rep.GetAttributeChangedSignal=function(_,key) return signals[key] end
local tick=signal()
local current=0
local services={ReplicatedStorage=rep,RunService={Heartbeat=tick},UserInputService={TouchEnabled=true}}
game={GetService=function(_,k) return assert(services[k]) end}
workspace={GetServerTimeNow=function() return current end,WaitForChild=function() return {WaitForChild=function() return deck end} end}
script.Destroying=signal()
package.loaded.SeaPulse=P
package.loaded.Caldera=map
package.loaded.DayConfig=D
package.loaded.Kit=kit
package.loaded.Coast=coast
package.loaded.Motion=motion
package.loaded.FireIsland=dofile("src/FireIsland.luau")
local env={rules=B,layout=B.new(),deck=deck,treasure={chest=noop},rng={},notice=noop,heat=noop,hazard=noop}
local build=dofile("src/SeaSites.luau")(rep,env)
dofile("src/EventView.client.luau")
local seed=18
for n=1,150 do
    local seen={}
    for wave=1,3 do
        for slot=1,3 do
            local idx=P.drop(n,wave,slot)
            local hit=P.impact(n,wave,slot)
            assert(not seen[idx] and hit>32 and hit+P.hot<D.length-D.final)
            seen[idx]=true
            local to=vec(table.unpack(map.drops[idx]))
            assert((P.arc(deck.Position,to,1,slot)-to).Magnitude<.01)
        end
    end
end
for _,k in ipairs({"drops","veins","cache","guards"}) do
    for i,r in ipairs(map[k]) do
        local y=coast.height(map.land,r[1],r[3])
        assert(y and math.abs(y-r[2])<.05,k..i)
    end
end
for _,r in ipairs(map.art) do assert(math.min(r[7],r[8],r[9])>.01) end
for i=1,5 do
    local cost,sale=M.price(i,i)
    assert(sale and B.canPay(M.deposit(M.bag(),M.trades[i].cost),cost))
    assert(not B.canPay(M.deposit(M.bag(),cost),M.trades[i].cost))
end
local maxParts=0
for index,id in ipairs({"ghost","supply","whirlpool","wreck","fog","storm","island","luminous","bloom","volcano"}) do
    local callbacks={}
    local c={folder=node("folder"),seed=seed,started=0,own=function(f) table.insert(callbacks,f) end}
    made={}
    if id=="ghost" or id=="supply" or id=="whirlpool" or id=="luminous" or id=="volcano" then
        build(c,id=="supply" and "merchant" or id)
    elseif id=="fog" then env.signals(c)
    elseif id=="storm" then deck.BreakerAt=52
    elseif id=="wreck" then deck.WreckSite=vec(19,-16,30)
    elseif id=="island" then deck.BerthX,deck.BerthZ=17,0 end
    if record then record(id,made,-1) end
    made={}
    rep.Voyage=D.snapshot(index,"Active",0,D.length)
    rep.Waters=table.concat({index,id,1,seed,0,0},"|")
    signals.Waters.fire()
    for j=0,((id=="volcano" or id=="storm") and 300 or 12) do
        current=(id=="volcano" and P.launch(seed,1)-3 or 40)+j/16
        tick.fire()
        if record and id=="volcano" and j<=240 then record("frame",made,j) end
    end
    for _,p in ipairs(made) do
        if p.ClassName=="Part" then
            assert(p.Anchored and not p.CanCollide and not p.CanQuery)
            assert(p.CFrame and p.Transparency>=0 and p.Transparency<=1)
        end
    end
    maxParts=math.max(maxParts,#made)
    assert(#made<=105,id.." pool "..#made)
    rep.Voyage=D.snapshot(index,"Ending",D.length,D.length)
    signals.Voyage.fire()
    assert(motion.ash==0 and not motion.surge and made[1].closed)
    for _,f in ipairs(callbacks) do f() end
    deck.WreckSite,deck.BreakerAt,deck.BerthX,deck.BerthZ=nil,nil,nil,nil
end
if not record then print("OK: 10 mobile event replays, volcano grounding, 1350 trajectories, 5 offers, pool peak",maxParts) end
-- The ship hints must always describe the actual sequence. Try a wrong
-- start, solve in order, and collect once with a competing second attempt.
local player,root={},{}
local api={send=noop,users={[player]={}},perform=noop}
local rng={NextInteger=function(_,a) return a end,NextNumber=function(_,a) return a end}
local config=dofile("src/WatersConfig.luau")
local depth=dofile("src/Depths.luau")({},api,deck,M,B,{},function() return root end,rng,{},rep,config)
local unique,awarded={},0
kit.prop=function() return {GetChildren=function() return {} end,PivotTo=noop} end
kit.coffer=function()
    local lid=node("Part")
    return {PivotTo=function(_,p) lid.CFrame=p end,FindFirstChild=function() return lid end}
end
kit.openChest=noop
for i=0,5 do
    local cleanup
    local c={seed=i+36,folder={},targets={},own=function(fn) cleanup=fn end}
    local function grant() awarded+=1 return true end
    depth.wreck(c,{now=function() return 25 end,collect=grant},vec(0,0,16))
    local labels,lid={}
    for pt in pairs(c.targets) do
        if pt.Label:find("→") then lid=pt else labels[pt.Label]=pt end
    end
    local line=lid.Label
    assert(not unique[line])
    unique[line]=true
    local function use(pt)
        root.Position=pt.Position
        if c.targets[pt] then c.targets[pt](player) end
    end
    use(lid)
    assert(awarded==i)
    local route=string.split(string.split(line,"  •")[1]," → ")
    use(labels[route[2]])
    assert(lid.Label==line)
    for _,key in ipairs(route) do use(labels[key]) end
    use(lid) use(lid)
    assert(awarded==i+1 and not next(c.targets))
    cleanup()
    assert(not deck.WreckSite)
end
if not record then print("OK: all six wreck hints, wrong start, correct route and shared coffer") end
