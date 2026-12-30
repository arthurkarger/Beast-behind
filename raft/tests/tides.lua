-- Rules, actual encounter callbacks and a minimal Roblox scene double.
local V={}
function V.__index(a,k)
    if k=="Magnitude" then return math.sqrt(a.X*a.X+a.Y*a.Y+a.Z*a.Z) end
end
local function vec(x,y,z) return setmetatable({X=x or 0,Y=y or 0,Z=z or 0},V) end
function V.__add(a,b) return vec(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
function V.__sub(a,b) return vec(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
function V.__mul(a,n) return vec(a.X*n,a.Y*n,a.Z*n) end
Vector3={new=vec}
local M=dofile("src/Scavenge.luau")
local B=dofile("src/BuildRules.luau")
local kit=dofile("src/ArmorKit.luau")
local function noop() end
local p={UserId=5,SetAttribute=function(self,k,value) self[k]=value end}
local s={bag=M.bag()}
local sent={}
local api={users={[p]=s},send=function(_,op,a) sent[op]=a end,pack=noop,all=noop,perform=noop,create=noop,extent=noop,occupied=noop}
local O=dofile("src/Outfitter.luau")(M,B,api)
local W=dofile("src/Workshop.luau")(B,M,api)
local function craft(k)
    W.request(p,s,vec(0,3,0),0,"craft",k)
end
O.attach(p,s)
O.dawn(2)
assert(M.guard(s.gear)==0 and p.Outfit=="||")
s.bag=M.deposit(s.bag,{Wood=6,Iron=4,Rope=2})
craft("Vest")
assert(B.total(s.bag,"Vest")==0)
W.request(p,s,vec(0,3,0),0,"place","Forge",0,0,0,0)
craft("Vest")
assert(B.total(s.bag,"Vest")==1 and M.injury(s,100,1)==100)
local saved=s.bag
s.bag=M.deposit(M.bag(),{Iron=1,Obsidian=4})
craft("Sunbrand")
assert(B.total(s.bag,"Sunbrand")==0)
s.bag=M.deposit(s.bag,{MagmaCore=1})
craft("Sunbrand") craft("Sunbrand")
assert(B.total(s.bag,"Sunbrand")==1 and B.total(s.bag,"Obsidian")==0 and B.total(s.bag,"MagmaCore")==0)
s.bag=saved
O.wear(p,s,"Vest",false)
assert(M.injury(s,100,1)==90 and p.Outfit=="|Vest|" and #sent.gear==3 and sent.gear[2]=="Vest")
O.wear(p,s,"IronHelm",false)
O.wear(p,s,"Vest",false)
O.wear(p,s,"Hook",false)
O.wear(p,s,{},true)
assert(B.total(s.bag,"Vest")==0 and not s.gear[1])
s.bag=M.deposit(s.bag,{CoralMail=1})
for i=3,30 do s.bag[i]={k="Stone",n=50} end
O.wear(p,s,"Vest",true)
assert(s.gear[2]=="Vest" and B.total(s.bag,"Vest")==0)
O.wear(p,s,"CoralMail",false)
assert(s.gear[2]=="CoralMail" and B.total(s.bag,"Vest")==1)
O.wear(p,s,"Vest",true)
assert(s.gear[2]=="CoralMail")
s.bag[3]=false
O.wear(p,s,"CoralMail",true)
assert(M.guard(s.gear)==0 and B.total(s.bag,"CoralMail")==1)
for tier,set in ipairs(M.armors) do
    local pieces=0
    for i,item in ipairs(set) do
        local k=item[1]
        if tier==3 then
            assert(not M.recipes[k] and not M.requires[k] and not table.find(M.recipeList,k))
            s.bag=M.deposit(M.bag(),{Iron=6,Tooth=3,Hide=2})
            local before=s.bag
            craft(k)
            assert(s.bag==before and B.total(s.bag,k)==0)
            s.bag=M.deposit(M.bag(),{[k]=1})
        else
            s.bag=M.deposit(M.bag(),M.recipes[k])
            craft(k)
            assert(B.total(s.bag,k)==1 and M.requires[k]=="Forge")
        end
        O.wear(p,s,k,false)
        assert(s.gear[i]==k)
        local painted=false
        for _,r in ipairs(kit.parts[k]) do
            assert(#r==15 and math.min(r[9],r[10],r[11])>0)
            pieces+=1
            if r[15]~="" then assert(#kit.prints[r[15]]>=10) painted=true end
        end
        assert(painted)
    end
    assert(pieces<=96)
    assert(M.guard(s.gear)==10+tier*10 and M.injury(s,100,1)==90-tier*10)
end
local mixed={"IronHelm","ApexMail","CoralLegs"}
assert(M.guard(mixed)==31 and M.guard({"Vest","Vest","Vest"})==10)
assert(M.injury(s,100,999)==105)
for key in pairs(M.orders) do for i=1,20 do api.progress(p,s,key) end end
assert(s.localCoins==35)
O.sync(p,s)
O.dawn(3)
s.down=true api.progress(p,s,"sail") s.down=false
assert(not next(s.orders) and s.localCoins==35)
api.progress(p,s,"sail")
assert(s.localCoins==41)
local root={Position=vec()}
local c={day=3,shop={point={Parent=true,Position=vec(5,0,0)}}}
s.bag=M.deposit(M.bag(),{Wood=7,Leaf=5})
local original=s.bag
O.trade(p,s,c,root,3,1)
assert(s.bag==original)
assert(O.visit(p,s,c,root))
O.trade(p,s,c,root,2,1)
O.trade(p,s,c,root,3,0/0)
O.trade(p,s,c,root,3,2)
root.Position=vec(14,0,0)
O.trade(p,s,c,root,3,1)
assert(s.bag==original)
root.Position=vec()
for i=4,30 do s.bag[i]={k="Stone",n=50} end
O.trade(p,s,c,root,3,1)
assert(s.bag==original and not s.bought[1])
s.bag[4]=false
for _=1,3 do O.trade(p,s,c,root,3,1) end
assert(B.total(s.bag,"Bandage")==2 and B.total(s.bag,"Wood")==4 and B.total(s.bag,"Leaf")==3)
local other={bag=M.deposit(M.bag(),{Wood=3,Leaf=2})}
assert(O.visit(p,other,c,root) and not other.bought[1])
O.trade(p,other,c,root,3,1)
assert(B.total(other.bag,"Bandage")==2)
print("OK: 9 textured pieces, 6 recipes, 3 server rejections, 3 slots, mixed defense, full pack swaps, duplicate and stale trades, 4 daily payouts")

local cfmt={}
local function cf(x,y,z) return setmetatable({Position=vec(x,y,z)},cfmt) end
function cfmt.__mul(a,b) return setmetatable({Position=a.Position+b.Position},cfmt) end
CFrame={new=cf,Angles=function() return cf() end,lookAt=function(p) return cf(p.X,p.Y,p.Z) end}
Color3={fromHex=function(value) assert(#value==6) return value end}
Enum={Material=setmetatable({},{__index=function(_,k) return k end}),SurfaceType={Smooth=1},PartType={Cylinder=1}}
local function new(k)
    local node={ClassName=k,SetAttribute=p.SetAttribute,AddTag=noop,RemoveTag=noop,Destroy=function(self) self.Parent=nil end}
    return setmetatable(node,{__index=function(a,key) if key=="Position" then return a.CFrame.Position end end})
end
Instance={new=new}
local assets={prop=function(k,parent)
    assert(k=="TideChest")
    local box,point=new("Model"),new("Part")
    box.Parent,point.Parent=parent,box
    function box:PivotTo(pose) point.CFrame=pose end
    function box:FindFirstChild(name) assert(name=="Coffer") return point end
    function box:GetChildren() return {point} end
    return box
end}
function assets.habitat(name,rows)
    local m=new("Model")
    function m:PivotTo(pose) self.CFrame=pose end
    function m:GetChildren() return {} end
    return m
end
package.loaded.SeaPulse=dofile("src/SeaPulse.luau")
package.loaded.Caldera=dofile("src/Caldera.luau")
package.loaded.FireIsland=dofile("src/FireIsland.luau")
local rep={WaitForChild=function(_,key) return key end,SetAttribute=p.SetAttribute}
function assets.coffer() return assets.prop("TideChest") end
assets.chestLabels={"Baú comum"}
assets.openChest=function(chest) chest:Destroy() end
package.loaded.Kit=assets
package.loaded.Coast=dofile("src/Coast.luau")
local C=dofile("src/WatersConfig.luau")
package.loaded.WatersConfig=C
package.loaded.Landfall=function() return noop end
local deck={Position=vec(0,1,4.5),SetAttribute=p.SetAttribute}
local busy,loot,visits,hits=0,0,0,0
local env={deck=deck,layout=B.new(),rules=B,studio=true,difficulty=function() return 1 end,
    folder=function() return new("Folder") end,
    heat=function() hits+=1 end,hint=noop,notice=noop,work=function() return true end,hazard=function() hits+=1 end,visit=function() visits+=1 end,
    collect=function(actor,_,_,prize)
        assert(M.deposit(M.bag(),prize))
        if actor==1 then return false end
        loot+=1 return true
    end,
    startDrift=function() busy+=1 end,stopDrift=function() busy-=1 end,clearDrift=noop}
env.site=dofile("src/SeaSites.luau")(rep,env)
local rng={NextNumber=function(_,a,b) return a+(b-a)*.3 end,NextInteger=function(_,a,b) return a end}
local events=dofile("src/SeaEvents.luau")(rng,env)
local open=dofile("src/OpenOcean.luau")
open.manual=true
events.register(open)
warn=error
dofile("src/Uncharted.luau")(rep,rep,env,events,rng)
local total=0
for _,n in pairs(C.weights) do total+=n end
assert(total==100)
events.prepare(1)
assert(events.current.def.id=="open")
events.begin(1)
for i,id in ipairs({"ghost","luminous","whirlpool","volcano","supply"}) do
    events.prepare(i+1,id)
    local ctx=events.current
    assert(ctx.def.id==id and deck.IslandReach and env.layout.coast)
    assert((id=="whirlpool")== (deck.Vortex~=nil))
    assert(deck.BerthKind==(id=="supply" and "merchant" or id))
    local bounds=env.layout.coast
    assert(bounds.half>0 and bounds.last>bounds.x and bounds.span==0)
    assert((bounds.water==true)==(id=="whirlpool" or id=="luminous"))
    local before=loot
    for _,take in pairs(ctx.targets) do take(2) end
    assert(loot==before and visits==0)
    events.begin(10)
    events.tick(11)
    events.tick(11.02)
    assert(busy==1)
    local count=0
    local locked
    for target,take in pairs(ctx.targets) do
        if id=="ghost" and target.Item=="TideChest" then
            locked=target
            take(2)
            assert(loot==before)
        end
    end
    for target,take in pairs(ctx.targets) do
        if target==locked then continue end
        count+=1
        assert((target.Position-deck.Position).Magnitude<deck.IslandReach)
        if id=="supply" then take(1)
        else
            take(1) assert(ctx.targets[target]==take)
            take(2) assert(not ctx.targets[target])
        end
    end
    if locked then
        local cb=ctx.targets[locked]
        cb(2) cb(2)
        assert(not ctx.targets[locked])
        count+=1
    end
    assert(count==({3,6,3,3,1})[i])
    if id=="volcano" then
        local n=0
        for rock,cb in pairs(ctx.nodes) do
            n+=1
            cb(2) cb(2) assert(ctx.nodes[rock] and rock.Hits==1)
            cb(2) assert(not ctx.nodes[rock])
        end
        assert(n==9 and #ctx.runnerSpawns==4 and deck.Mouth and deck.Fall9)
        for t=12,309,.25 do events.tick(t) end
        local cores={}
        for pt,take in pairs(ctx.targets) do
            assert(pt.Item=="MagmaCore")
            table.insert(cores,take)
        end
        assert(#cores==9)
        for _,cb in ipairs(cores) do cb(1) cb(2) cb(2) end
        events.tick(309.9)
        assert(not next(ctx.targets))
    end
    events.finish()
    assert(not deck.IslandReach and not deck.Vortex and not deck.BerthKind and not env.layout.coast and not next(ctx.targets) and busy==0)
end
assert(loot==24 and visits==1 and hits>1000 and not deck.Mouth and not deck.Fall9)
events.prepare(12,"fog")
events.begin(500)
local beacons=0
for pt,take in pairs(events.current.targets) do
    if pt.Item=="Chart" then beacons+=1 take(1) take(2) take(2) end
end
assert(beacons==3 and loot==27)
events.finish()
print("OK: day one, five encounters, skiff, 27 pickups, 9 cores, hazards, rejection and cleanup")

-- Render all three sets through the same R6 client assembler used on respawn.
package.loaded.ArmorKit=kit
Enum.NormalId={Front=1,Back=2}
local totalParts,stamps,welds=0,0,0
local function obj(kind)
    local instance=new(kind)
    function instance:FindFirstChild(name)
        return {CFrame=cf(),Name=name}
    end
    if kind=="SurfaceGui" then stamps+=1 end
    if kind=="Weld" then welds+=1 end
    if kind=="Part" or kind=="WedgePart" then totalParts+=1 end
    return instance
end
Instance.new=obj
Vector2={new=vec}
UDim2={fromScale=vec}
local view=dofile("src/ArmorView.luau")
local function signal() return {Connect=function(self,fn) self.fire=fn end} end
local function character()
    local ch=obj("Model")
    ch.ChildAdded=signal()
    ch.GetChildren=function() return {} end
    ch.WaitForChild=ch.FindFirstChild
    return ch
end
local attr=signal()
local player={CharacterAdded=signal(),Character=character(),GetAttributeChangedSignal=function() return attr end,
    GetAttribute=function(self) return self.gear end}
local players={PlayerAdded=signal(),GetPlayers=function() return {player} end}
task={spawn=function(f,...) f(...) end}
view.watch(players)
for _,set in ipairs(M.armors) do
    local n,w=stamps,welds
    player.gear=table.concat({set[1][1],set[2][1],set[3][1]},"|")
    attr.fire()
    assert(stamps==n+8 and welds-w<=96 and welds-w>=60)
    local count=totalParts
    attr.fire()
    assert(count==totalParts)
    local mannequin=view.preview({},set)
    assert(mannequin and totalParts>count+80 and stamps==n+8)
end
local previous=welds
player.Character=character()
player.CharacterAdded.fire(player.Character)
assert(welds==previous+#kit.parts.ApexHelm+#kit.parts.ApexMail+#kit.parts.ApexLegs)
player.gear="||"
attr.fire()
print("OK: all R6 outfits, print faces, viewport assembly, respawn and empty slots")

-- Late arm, segmented fallback and replicated slot changes on a second avatar.
local missing=true
local late=character()
function late:FindFirstChild(name)
    if name=="Torso" or name:find(" ") or name=="RightLowerArm" and missing then return end
    return {Name=name,Size=vec(1,1,1),CFrame=cf()}
end
local peer={Character=late,CharacterAdded=signal(),gear="IronHelm|CoralMail|ApexLegs",
    GetAttribute=player.GetAttribute,GetAttributeChangedSignal=function() return signal() end}
local start=welds
players.PlayerAdded.fire(peer)
assert(welds==start)
task.defer=function(f) f() end
missing=false
late.ChildAdded.fire({IsA=function(_,t) return t=="BasePart" end})
assert(welds-start==#kit.parts.IronHelm+#kit.parts.CoralMail+#kit.parts.ApexLegs)
print("OK: mixed plates on peer arriving late with articulated limbs")
