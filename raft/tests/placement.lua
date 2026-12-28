-- Client input -> snap preview -> payload -> replicated add -> remove.
local function signal() return {Connect=function(self,fn) self.fire=fn end} end
local V={}
local function v(x,y,z) return setmetatable({X=x or 0,Y=y or 0,Z=z or 0},V) end
function V.__add(a,b) return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
function V.__sub(a,b) return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
function V.__mul(a,b) return v(a.X*b,a.Y*b,a.Z*b) end
function V.__index(a,k)
    if k=="Magnitude" then return math.sqrt(a.X^2+a.Y^2+a.Z^2) end
end
local C={}
C.__index=C
local function cf(x,y,z) return setmetatable({Position=v(x,y,z)},C) end
function C:PointToObjectSpace(p) return p-self.Position end
function C:VectorToObjectSpace(p) return p end
function C.__mul(a,b) return setmetatable({Position=a.Position+b.Position},C) end
function C:Lerp(goal) return goal end
CFrame={new=cf,Angles=function() return cf() end}
Vector3={new=v}
Color3={new=v,fromHex=function(str) return str end}
Enum=setmetatable({},{__index=function() return setmetatable({},{__index=function(_,k) return k end}) end})
RaycastParams={new=function() return {} end}
Instance={new=function() return {} end}
local t=1000
local user={UserId=7,CharacterRemoving=signal()}
local services={Players={LocalPlayer=user,GetPlayers=function() return {} end},UserInputService={GetMouseLocation=function() return v(10,10) end},
    GuiService={MenuOpened=signal()},ReplicatedStorage={WaitForChild=function(_,k) return k end}}
game={GetService=function(_,k) return assert(services[k]) end}
local function cast() return {Origin=v(12,13,8.5),Direction=v(0,-1,0)} end
local raft={Deck={CFrame=cf(0,1.05,4.5),Size=v(16,.6,16)},Hull={GetPivot=function() return cf(0,0,4.5) end},StructureCollision={}}
raft.Deck.GetAttribute=function() end
raft.Deck.GetAttributeChangedSignal=signal
function raft:WaitForChild(k) return assert(self[k]) end
workspace={CurrentCamera={ScreenPointToRay=cast,ViewportPointToRay=cast},GetServerTimeNow=function() return t end,
    WaitForChild=function() return raft end,Raycast=function() return {Instance={Parent={GetAttribute=function() return 1 end}}} end}
local M=dofile("src/Scavenge.luau")
local B=dofile("src/BuildRules.luau")
package.loaded.BuildRules=B
package.loaded.Kit={prop=function(_,parent)
    return {Parent=parent,PivotTo=function() end,GetChildren=function() return {} end,Destroy=function() end}
end}
local state
package.loaded.WorkshopUI=function(ui)
    state={mode="idle",cross={AbsolutePosition=v(),AbsoluteSize=v()},modeTo=function(self,m) self.mode=m ui.block=m~="idle" end,
        hint=function(self,msg,tint) self.tint=tint end,near=function() end,refresh=function() end}
    return state
end
local sent
local remote={FireServer=function(_,...) sent={...} end}
local function root() return {Position=v(0,4.35,4.5)} end
local view={buildEffect=function() end,buildError=function() end}
local function idle() return "idle" end
for _,mobile in ipairs({false,true}) do
    local ui={mobile=mobile,bag=M.bag(),note=function() end}
    local controller=dofile("src/Construction.luau")(ui,remote,M,view,root,idle,idle)
    local function key(k) controller.input({KeyCode=k},false) end
    key("B")
    assert(state.mode=="menu")
    controller.select("Foundation")
    controller.update(root(),t,.016)
    assert(state.tint=="FFCB42")
    ui.bag=M.deposit(ui.bag,{Wood=4})
    key("R")
    controller.update(root(),t,.016)
    assert(state.tint=="8EFF79")
    if mobile then controller.confirm() else controller.input({UserInputType="MouseButton1"},false) end
    assert(sent[1]=="place" and sent[2]=="Foundation" and sent[3]==1 and sent[4]==0 and sent[5]==0 and sent[6]==1)
    controller.message("built",{id=1,k="Foundation",x=1,z=0,h=0,r=1,owner=7})
    controller.update(root(),t,.016)
    assert(state.tint=="FF6757")
    t=t+.3
    key("X")
    controller.confirm()
    assert(sent[1]=="salvage" and sent[2]==1)
    controller.message("removed",1)
    controller.close()
    assert(M.layout.count==0 and state.mode=="idle")
end
print("OK: PC and touch placement, rotation, three preview states, replication and removal request")
