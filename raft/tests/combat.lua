math.clamp=math.clamp or function(x,a,b) return math.max(a,math.min(x,b)) end
-- Server attack timing, isolation and deterministic hit tests.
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
function typeof(x) return getmetatable(x)==V and "Vector3" or type(x) end
Enum={RaycastFilterType={Include="include"}}
RaycastParams={new=function() return {} end}
workspace={Raycast=function() return nil end}
local B=dofile("src/BuildRules.luau")
local M=dofile("src/Scavenge.luau")
local rules=dofile("src/Seamanship.luau")
local deck={Position=v(0,1,0),CFrame=v(0,1,0)}
function deck:SetAttribute(k,value) self[k]=value end
local clips=dofile("src/DeckClips.luau")
local A=dofile("src/Abyss.luau")
local dir=v(1,0,0)
local o=v(0,0,0)
local n=0
for key,spec in pairs(rules.weapons) do
    local ranged=spec.range>20
    for _,wet in ipairs({true,false}) do
        local attack
        for i=1,(ranged and 1 or 3) do
            attack=rules.swing(attack,key,attack and attack.ready or 0,wet)
            assert(attack.index==i)
            local rows=clips[attack.clip]
            assert(rows and rows.hit>4 and rows.hit<rows[#rows][1] and rows.hit/60<spec.cooldown)
            assert(rules.contact(o,dir,dir*spec.range,1,attack))
            assert(not rules.contact(o,dir,dir*(spec.range+1.01),1,attack))
            assert(not rules.contact(o,dir,dir*(-1),1,attack))
            assert(not rules.contact(o,dir,dir*12+v(0,ranged and 2 or 6,0),1,attack))
            assert(rules.swing(attack,key,attack.expires+.01,wet).index==1)
            n+=1
        end
        assert(rules.swing(attack,key,attack.ready,wet).index==1)
    end
end
assert(n==34)
assert(A.inBite("dive",dir,dir) and not A.inBite("dive",v(0,0,5),dir))
assert(A.inBite("breach",v(0,0,5),dir) and not A.inBite("bite",dir*(-6),dir))
local p={Character={}}
local s={rig={phase="idle"},bag={{k="Spear",n=1}},selected=1}
local root={Position=v(0,-3,0)}
local launched,damage,loss,hits,clip=0,0,0,0
local far,close=0,0
local api={sea=rules,clips=clips,users={[p]=s}}
function api.all(op,who,key,at,value)
    if op=="swing" then
        assert(who==p)
        launched+=1
        clip=key
    elseif op=="contact" then
        assert(who==p and key==s.bag[1].k)
        hits+=1
        damage+=value
    end
end
local function victim() return root end
function api.hunt(_,swing,pos,t,offer)
    offer(pos+dir*8,1,"Moray",function() far+=1 return 4 end)
end
local shark={}
local offset=v(0,0,0)
function shark.offer(_,t,swing,pos,offer)
    offer(pos+dir*5+offset,1,"Shark",function()
        close+=1
        return rules.damage(rules.weapons[swing.key].damage,40,swing.index)
    end)
end
local H=dofile("src/HighSeas.luau")(api,deck,{},victim,M,B,{})
local c={def={id="calm"},day=4}
H.step(c,0,.03)
local function attack(t,axis) H.attack(p,s,t,s.bag[1].k,axis,shark) end
local function tick(t) H.step(c,t,.03) end
for _,bad in ipairs({o,v(0/0,0,0),v(math.huge,0,0),v(4,0,0),"Spear",{},42}) do attack(.01,bad) end
assert(launched==0)
for i=1,3 do
    local t=i*.6
    attack(t,dir)
    attack(t+.001,dir)
    assert(launched==i and clip=="diveSpear"..i)
    tick(t+clips[clip].hit/60-.001)
    assert(hits==i-1)
    tick(t+clips[clip].hit/60+.001)
    attack(t+.28,dir)
    assert(launched==i and hits==i and close==i and far==0)
end
assert(damage==4)
root.Position=v(0,4,0)
attack(3,dir)
assert(clip=="deckSpear1")
offset=v(0,0,8)
tick(3.2)
assert(far==1 and close==3)
local original=workspace.Raycast
workspace.Raycast=function() return {Position=v(1,4,0)} end
attack(4,dir)
tick(4.2)
assert(hits==4)
workspace.Raycast=original
attack(5,dir)
s.down=true
tick(5.2)
s.down=false
attack(6,dir)
s.bag[1].k="Fang"
tick(6.25)
attack(7,dir)
assert(clip=="deckFang1")
root={Position=v(0,0,0)}
tick(7.25)
attack(8,dir)
s.rig={phase="idle"}
tick(8.25)
assert(hits==4 and damage==8)
assert(rules.damage(42,10,3)==10)
for i=1,5000 do
    attack(10+i,dir)
    tick(10+i+.24)
end
assert(far==5001 and hits==5004)
print("OK: 34 weapon and animation combinations, 3-hit chain, shared hit selection, dodges, obstruction, spam, cancellation, 5000 contacts")
