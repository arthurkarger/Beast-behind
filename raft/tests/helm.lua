math.clamp=math.clamp or function(x,a,b) return math.max(a,math.min(x,b)) end
-- Same hull and crab simulation as the server. Includes two competing players.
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
local function add()
    local h={Health=100}
    function h:TakeDamage(n) self.Health=self.Health-n end
    local p={h=h,Character={FindFirstChildOfClass=function() return h end},
        root={Position=v(0,4,0),CFrame={LookVector=v(1,0,0)}}}
    return p,{bag=M.deposit(M.bag(),{Wood=3})}
end
local a,s=add()
local b,u=add()
local function noop() end
local count=0
local api={clips=dofile("src/DeckClips.luau"),sea=rules,users={[a]=s,[b]=u},pack=noop,send=noop,all=function(k) if k=="breaker" then count=count+1 end end}
local function rootOf(p) return p.root end
local rng={NextInteger=function(_,lo) return lo end}
local W={layout=B.new(),damage=noop}
local H=dofile("src/HighSeas.luau")(api,deck,W,rootOf,M,B,rng)
local storm={day=3,def={id="storm"}}
local island={day=4,def={id="island"},land={},runnerSpawns={v(3,1,0)}}
H.step(storm,0,.1)
H.step(storm,26,.1)
assert(deck.Integrity==100)
H.step(storm,27,.1)
assert(count==1 and deck.Integrity<100)
H.patch(a,s,a.root,28)
H.patch(b,u,b.root,28)
assert(deck.Integrity==100 and B.total(s.bag,"Wood")==2 and B.total(u.bag,"Wood")==3)
H.step(island,30,.1)
H.step(island,31.1,.1)
H.step(island,31.6,.1)
assert(a.h.Health+b.h.Health==188)
local shark={offer=noop}
for p,state in pairs(api.users) do
    state.selected,state.rig=2,{phase="idle"}
    state.bag[2]={k="IronSpear",n=1}
    H.attack(p,state,32,"IronSpear",v(1,0,0),shark)
    assert(B.total(state.bag,"Scrap")==0)
end
H.step(island,32.19,.1)
assert(B.total(s.bag,"Scrap")+B.total(u.bag,"Scrap")==2)
for i=1,3300 do H.step(storm,40+i*.1,.1) end
assert(deck.Integrity==0 and deck.Submersion>1.78 and a.h.Health==0 and b.h.Health==0)
H.reset()
assert(deck.Integrity==100 and deck.Submersion==0)
print("OK: two players, storm timing, damage, atomic repair, single crab reward, sinking and restart")

-- The first crab disappears. The second must remain targetable in the sparse table.
local group={day=4,def={id="island"},land={},large=true,runnerSpawns={v(3,1,0),v(9,1,0)}}
local packet
api.all=function(k,_,rows) if k=="runners" then packet=rows end end
a.h.Health,b.h.Health=100,100
b.root.Position=v(-60,4,0)
s.bag=M.deposit(M.bag(),{Fang=1})
s.selected,s.rig,s.chain,s.manual=2,{phase="idle"},nil,0
H.step(group,401,.1)
assert(#packet==2 and packet[1][6]==7 and packet[1][7])
H.step(group,402.1,.1)
H.step(group,402.6,.1)
assert(a.h.Health==79)
for _,now in ipairs({403,404,406,407}) do
    H.attack(a,s,now,"Fang",v(1,0,0),shark)
    H.step(group,now+api.clips[s.chain.clip].hit/60+.01,.1)
    H.step(group,now+.65,.1)
end
assert(B.total(s.bag,"Iron")==2 and B.total(s.bag,"Coral")==4 and B.total(s.bag,"Pearl")==2)
print("OK: armored crab HP, damage, hit resolution and both elite rewards")

-- A single plank braces a full hull. Another player can't charge the crew twice.
H.reset()
s.bag=M.deposit(M.bag(),{Wood=2})
u.bag=M.deposit(M.bag(),{Wood=2})
b.root.Position=a.root.Position
H.step(storm,501,.1)
assert(deck.BreakerAt==528 and not deck.Braced)
H.patch(a,s,a.root,521.99)
assert(not deck.Braced and B.total(s.bag,"Wood")==2)
H.patch(a,s,a.root,522)
H.patch(b,u,b.root,523)
assert(deck.Braced and B.total(s.bag,"Wood")==1 and B.total(u.bag,"Wood")==2)
H.step(storm,528,.1)
local _,damage=rules.storm(storm.day,0)
assert(deck.Integrity==100-math.ceil(damage*.3) and not deck.Braced)
H.step(island,529,.1)
assert(not deck.BreakerAt)
print("OK: six-second warning, one brace, simultaneous attempts and damage mitigation")
