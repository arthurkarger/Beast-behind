math.clamp=math.clamp or function(x,a,b) return math.max(a,math.min(x,b)) end
-- Run the server encounter and recoveries against a shared clock.
local V={}
local function v(x,y,z) return setmetatable({X=x,Y=y,Z=z},V) end
function V.__add(a,b) return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
function V.__sub(a,b) return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
function V.__mul(a,b) return v(a.X*b,a.Y*b,a.Z*b) end
function V:Dot(b) return self.X*b.X+self.Y*b.Y+self.Z*b.Z end
function V.__index(a,k)
    if k=="Magnitude" then return math.sqrt(a:Dot(a)) end
    if k=="Unit" then return a*(1/a.Magnitude) end
    return V[k]
end
Vector3={new=v}
function V:Lerp(b,u) return self+(b-self)*u end
math.atan2=math.atan2 or math.atan
local B=dofile("src/BuildRules.luau")
local M=dofile("src/Scavenge.luau")
local A=dofile("src/Abyss.luau")
local S=dofile("src/Seamanship.luau")
local bank=dofile("src/ApexRig.luau")
local gear=dofile("src/SalvageKit.luau")
local props=dofile("src/Structures.luau")
for key in pairs(S.weapons) do
    local rows=gear[key] or props[key]
    assert(rows and #rows>=7,key)
    for _,row in ipairs(rows) do
        assert(#row==18 and math.min(row[7],row[8],row[9])>0,key)
    end
end
for _,id in ipairs({"Brig","Cutter","Launcher","Trophy","Spade","DepthGun","CoralBlade","Bottle1","Bottle2"}) do
    assert(#gear[id]>2,id)
end
for _,kind in ipairs({"Meg","Moray","Volt","Hammerhead"}) do
    local data=bank[kind]
    for i,j in ipairs(data.joints) do assert(j[1]<i) end
    for _,r in ipairs(data.shapes) do assert(data.joints[r[1]] and r[14]) end
    for _,clip in ipairs({"swim","leap","snap","sink","recoil"}) do
        local rows=data.clips[clip]
        assert(#rows>=6)
        for _,row in ipairs(rows) do
            assert(#row==4*#data.joints)
            for k=1,#row,4 do
                local n=0
                for j=k,k+3 do n=n+(row[j]/10000)^2 end
                assert(math.abs(n-1)<.001)
            end
        end
    end
end
-- Both halves of each native wedge tooth must follow their own jaw.
local meg=bank.Meg
local fangs={[2]=0,[3]=0}
assert(#meg.joints==9 and meg.joints[9][1]==2 and #meg.shapes<=256)
for _,r in ipairs(meg.shapes) do
    assert(math.min(r[7],r[8],r[9])>=.05)
    local norm=0
    for k=10,13 do norm=norm+r[k]^2 end
    assert(math.abs(norm-1)<.0001)
    if r[14]=="Fang" then
        assert(r[2]=="wedge" and fangs[r[1]])
        fangs[r[1]]=fangs[r[1]]+1
    elseif r[14]=="Throat" or r[14]=="Hinge" or r[14]=="Lining" then
        assert(r[1]==9)
    end
end
assert(fangs[2]==34 and fangs[3]==32)
local function gape(row,bone)
    return 2*math.deg(math.asin(math.abs(row[4*bone-3]/10000)))
end
for _,clip in pairs(meg.clips) do
    for _,row in ipairs(clip) do assert(math.abs(gape(row,3)-2*gape(row,9))<.5) end
end
assert(gape(meg.clips.snap[9],3)>50 and gape(meg.clips.snap[11],3)<6)
print("OK: Megalodon bite, hinge, 33 triangular teeth and",#meg.shapes,"parts")
for i=1,17 do assert(not A.encounter(i,nil,0)) end
assert(A.encounter(18,nil,.15) and not A.encounter(20,nil,.99) and A.encounter(21,nil,.999))
assert(not A.encounter(23,18,0) and A.encounter(24,18,.17) and A.encounter(29,18,.99))
assert(A.hp(1)==560 and A.hp(5)==1640 and A.hp(9)==1640)
for k in pairs(S.weapons) do assert(A.power[k] and M.tools[k],k) end
local deck={Position=v(0,0,0),GetAttribute=function() return 10 end}
local p,q={},{}
local state,held,hit,got,treasure=nil,false,0,0,0
local function user() return {manual=0,bag=M.deposit(M.bag(),{Chart=1,Ammo=3})} end
local api={users={[p]=user(),[q]=user()},sea=S,
    all=function(op,data)
        if op=="apex" then state=data elseif op=="treasure" then treasure=treasure+1 end
    end,send=function(_,op,loot) if op=="gain" and loot.Tooth then got=got+1 end end,
    pack=function() end,visible=function() return true end}
local rng={NextNumber=function(_,a,b) return (a+b)/2 end,NextInteger=function(_,a,b) return b end}
local root={Position=v(0,3,0)}
local function rootOf() return root end
local crew={hold=function() held=true end,release=function() held=false end}
local workshop={layout=B.new()}
local L=dofile("src/Leviathan.luau")(A,api,deck,M,B,{bite=function(loss) hit=hit+loss end},workshop,rootOf,rng)
local D=dofile("src/Depths.luau")(A,api,deck,M,B,workshop,rootOf,rng,L,{},dofile("src/WatersConfig.luau"))
L.begin(18,10,crew)
assert(held and state.hp==830 and state.duration==12)
L.damage(900,12)
assert(state.hp==830)
for i=0,360 do
    local a,d,key=A.track(state,10+i/30)
    assert(a.Magnitude<55 and math.abs(d.Magnitude-1)<.00001 and bank.Meg.clips[key])
end
L.step(22)
assert(not held and state.mode=="circle")
local pos=A.track(state,22)
local function shoot(key)
    local swing=S.swing(nil,key,22,false)
    local apply
    L.offer(swing,22,function(at,r,kind,fn)
        if S.contact(root.Position,(pos-root.Position).Unit,at,r,swing) then apply=fn end
    end)
    return apply and apply()
end
assert(not shoot("Spear"))
assert(shoot("DepthGun")==26)
assert(state.hp==804)
local gun={x=0,z=0,h=0,k="Launcher"}
local s=api.users[p]
L.fire(p,s,gun,root,23)
L.fire(q,api.users[q],gun,root,23.1)
assert(state.hp==749 and B.total(s.bag,"Ammo")==2 and B.total(api.users[q].bag,"Ammo")==3)
L.step(31)
assert(state.mode=="bite")
L.step(33.7)
assert(hit==11)
L.step(34)
assert(hit==11)
L.damage(240,34)
assert(state.phase==2)
L.step(36)
L.step(43)
assert(state.mode=="breach")
L.damage(300,44)
assert(state.phase==3)
L.damage(500,45)
assert(state.mode=="sink" and held)
L.step(50)
L.step(51)
assert(not state and not held and got==2)
L.begin(25,100,crew)
assert(state.duration==5 and held)
L.finish()
assert(not held and not state and not L.choose(26))
L.reset()
assert(L.choose(21))
local rankCounts={0,0,0,0,0}
for i=1,100 do local r=A.rank(i) rankCounts[r]=rankCounts[r]+1 end
assert(table.concat(rankCounts,",")=="45,28,17,8,2")
local map={buried={CoralBlade=1,Ammo=8,Pearl=4},chart={mark=v(0,0,0),rank=5,hits=0}}
D.dig(p,s,map,{Position=v(8,0,0)},60)
assert(map.chart.hits==0)
D.dig(p,s,map,root,61)
D.dig(q,api.users[q],map,root,61)
assert(map.chart.hits==2 and B.total(s.bag,"Chart")==1)
for i=1,M.slots do s.bag[i]={k="Chart",n=8} end
D.dig(p,s,map,root,62)
assert(map.chart.hits==2 and B.total(s.bag,"Chart")==M.slots*8)
s.bag=M.deposit(M.bag(),{Chart=1})
D.dig(p,s,map,root,63)
D.dig(q,api.users[q],map,root,63)
assert(not map.chart and treasure==1 and B.total(s.bag,"CoralBlade")==1)
assert(B.total(s.bag,"Chart")==0 and B.total(api.users[q].bag,"Chart")==1)
local shapes=dofile("src/IslandForms.luau")
local layouts=dofile("src/IslandLayouts.luau")
local coast=dofile("src/Coast.luau")
local transform=setmetatable({},{__mul=function(_,pos) return pos end})
layouts.Needles=dofile("src/Needles.luau")
layouts.Sundial=dofile("src/Sundial.luau")
for key,layout in pairs(layouts) do
    shapes[key]=shapes[key] or layout.ground
    local c={runnerSpawns={}}
    D.island(c,key,transform,layout.sites[1],layout,coast,shapes[key])
    assert(#c.chart.rows>10 and c.chart.mark.Y>0 and #c.runnerSpawns==1)
    for _,pt in ipairs(layout.sites) do assert(coast.ground(shapes[key],layout.shelf,pt[1],pt[2])) end
end
print("OK: 20 creature clips, 5 island maps, concurrent digs, bag rollback, day gates, damage, launcher, phases, co-op loot, cleanup")

-- Test through the actual defeat path, with no free slot and duplicate fatal hits.
local down=api.users[q]
down.down=true
s.bag=M.bag()
for i=2,#s.bag do s.bag[i]={k="Wood",n=50} end
local rolls=0
rng.NextInteger=function(_,a,b) assert(a==1 and b==100) rolls+=1 return 15 end
L.begin(18,200,crew)
L.step(212)
L.damage(9999,213)
L.damage(9999,214)
assert(rolls==1 and #s.prizes==2 and not down.prizes)
local apexDay={day=18,def={id="apex"}}
D.step(apexDay,214)
s.bag[2],s.bag[3],s.bag[4]=false,false,false
D.step(apexDay,217)
assert(#s.prizes==1 and s.prizes[1].Tooth==3)
for i=5,7 do s.bag[i]=false end
D.step(apexDay,220)
D.step(apexDay,224)
assert(rolls==1 and not s.prizes and B.total(s.bag,"Tooth")==3)
for _,key in ipairs({"ApexMail","ApexLegs","ApexHelm"}) do
    assert(B.total(s.bag,key)==1 and B.total(down.bag,key)==0)
end
print("OK: boss-only armor, single roll on defeat, eligibility, full bag and delayed delivery")
