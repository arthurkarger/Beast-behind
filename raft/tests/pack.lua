-- Exercise the shipped UI module with simple value, signal and tween doubles.
-- No assumption about actual Roblox rendering, joystick layout or font metrics.
math.clamp=function(x,a,b) return math.min(b,math.max(a,x)) end
local function v(x,y) return {X=x,Y=y} end
local mt={__add=function(a,b) return UDim2.new(a[1]+b[1],a[2]+b[2],a[3]+b[3],a[4]+b[4]) end}
UDim2={new=function(...) return setmetatable({...},mt) end,fromOffset=function(x,y) return UDim2.new(0,x,0,y) end}
Vector2={new=v}
Vector3={new=v}
local function any(...) return {...} end
UDim={new=any}
Color3={fromHex=function(x) assert(#x==6) return x end}
TweenInfo={new=any}
Enum=setmetatable({},{__index=function() return setmetatable({},{__index=function(_,key) return key end}) end})
local function signal()
    local s={}
    function s:Connect(fn) self[#self+1]=fn end
    function s:fire(...) for _,fn in ipairs(self) do fn(...) end end
    return s
end
local nodes,timers={},{}
local function obj(kind)
    local o={kind=kind,Name=kind,Visible=true,AbsoluteSize=v(1280,720),resized=signal()}
    if kind=="TextButton" then
        for _,name in ipairs({"MouseEnter","MouseLeave","MouseButton1Down","MouseButton1Up","Activated"}) do
            o[name]=signal()
        end
    end
    function o:GetPropertyChangedSignal(key) assert(key=="AbsoluteSize") return self.resized end
    function o:Destroy() self.Parent=nil end
    nodes[#nodes+1]=o
    return o
end
local function child(p,key)
    for _,o in ipairs(nodes) do if o.Parent==p and o.Name==key then return o end end
    error("Missing "..key)
end
Instance={new=obj}
task={delay=function(_,fn) timers[#timers+1]=fn end}
local function drain()
    while #timers>0 do table.remove(timers,1)() end
end
local gui=obj("PlayerGui")
local services={
    Players={LocalPlayer={WaitForChild=function() return gui end}},
    TweenService={Create=function(_,target,_,values)
        return {Play=function() for k,value in pairs(values) do target[k]=value end end}
    end},
    UserInputService={TouchEnabled=false},
    ReplicatedStorage={WaitForChild=function(_,k) return k end},
}
game={GetService=function(_,key) return assert(services[key]) end}
local M=dofile("src/Scavenge.luau")
package.loaded.Scavenge=M
package.loaded.Icons=dofile("src/Icons.luau")
local sent
local remote={FireServer=function(_,...) sent={...} end}
for _,touch in ipairs({false,true}) do
    nodes={}
    services.UserInputService.TouchEnabled=touch
    local build=dofile("src/PackView.luau")
    local ui=build(remote)
    local screen=child(gui,"Salvage")
    local pack,bar=child(screen,"Inventory"),child(screen,"Hotbar")
    local bag=M.bag()
    bag[3]={k="Wood",n=4}
    bag[9]={k="Wood",n=48}
    ui:setBag(bag,1)
    ui:update("idle",true,0,0,nil)
    assert(ui.hook and ui.action.Visible==touch and not pack.Visible)
    assert(child(child(pack,"Capacity"),"Used").Text=="1 / 24")
    for _,size in ipairs({v(1440,810),v(844,390),v(732,320),v(568,268),v(360,692),v(320,540),v(960,600)}) do
        screen.AbsoluteSize=size
        screen.resized:fire()
        local scale=child(pack,"UIScale").Scale
        local barScale=child(bar,"UIScale").Scale
        assert(pack.Size[2]*scale+12<=size.X and bar.Size[2]*barScale+8<=size.X)
        local top=pack.Position[4]-scale*pack.Size[4]/2
        local bottom=pack.Position[4]+scale*pack.Size[4]/2
        local barTop=size.Y+bar.Position[4]-bar.Size[4]*barScale
        assert(top>4 and bottom+10<barTop,"panel collision")
    end
    ui:update("charge",true,.75,31,nil)
    assert(child(screen,"Charge").Visible and child(child(screen,"Charge"),"Distance").Text=="31 studs")
    assert(ui.cancel.Visible==touch)
    if touch then assert(child(child(ui.action,"Face"),"Action").Text=="Soltar") end
    ui:update("float",true,0,0,nil)
    if touch then assert(child(child(ui.action,"Face"),"Action").Text=="Puxar") end
    ui:update("reel",true,0,0,nil)
    assert(not ui.action.Visible)
    child(bar,"Backpack").Activated:fire()
    assert(ui.open and pack.Visible and sent[1]=="cancel")
    ui:update("idle",true,0,0,nil)
    child(bar,"Slot3").Activated:fire()
    assert(child(child(pack,"Details"),"Item").Text=="Madeira")
    child(pack,"Slot9").Activated:fire()
    assert(sent[1]=="move" and sent[2]==3 and sent[3]==9)
    M.move(bag,3,9)
    ui:setBag(bag,1)
    assert(child(child(child(pack,"Slot9"),"Face"),"Quantity").Text=="50")
    child(pack,"Close").Activated:fire()
    assert(not ui.open)
    ui:received({Wood=1,Plastic=1})
    ui:received({Wood=2,Scrap=2,Leaf=1})
    local wood=child(child(screen,"Loot"),"Wood")
    assert(wood.Visible and child(wood,"Added").Text=="+3")
    drain()
    assert(not wood.Visible)
    ui:update("idle",false,0,0,{k="Barrel"})
    assert(ui.pickup.Visible and not ui.action.Visible)
    local tag=child(child(ui.pickup,"Face"),"Resource")
    assert(child(tag,"Material").Text=="Barril" and child(child(tag,"Picture"),"Barrel"))
    ui:update("idle",false,0,0,{k="Crate"})
    assert(child(tag,"Material").Text=="Caixa" and child(child(tag,"Picture"),"Crate"))
    ui:choose(3)
    assert(sent[1]=="select" and sent[2]==3)
    local n=#nodes
    for i=1,1000 do ui:update("idle",true,0,0,nil) end
    assert(n==#nodes,"per frame allocation")
    -- Auxiliary panels share this ScreenGui and reuse the hotbar state.
    local B=dofile("src/BuildRules.luau")
    local fakeV={__index=function(self,k) if k=="Unit" then return self end end,
        __mul=function(a,b) return a end,__add=function(a,b) return a end}
    local function vector() return setmetatable({},fakeV) end
    Vector3.new=vector
    CFrame={new=any,lookAt=any}
    local kit={recycle=function() end,prop=function(k)
        assert(B.types[k])
        return {PivotTo=function() end,GetBoundingBox=function()
            return {Position=vector()},{X=8,Y=8,Z=8}
        end}
    end}
    local commands={}
    local selected
    function commands.select(k) selected=k end
    local workshop=dofile("src/WorkshopUI.luau")(ui,remote,B,M,kit,commands)
    local modal=child(screen,"WorkshopShade")
    local recipe=child(modal,"BuildMenu")
    local seen=0
    workshop:modeTo("menu")
    for i,g in ipairs(B.groups) do
        child(recipe,"Category"..i).Activated:fire()
        for j=2,#g do
            local row=child(recipe,"Recipe"..(j-1))
            assert(row.Visible)
            row.Activated:fire()
            assert(selected==g[j])
            seen=seen+1
        end
    end
    assert(seen==13)
    bag[5]={k="Leaf",n=9}
    workshop:modeTo("craft")
    local craft=child(modal,"CraftRope")
    child(craft,"Max").Activated:fire()
    child(craft,"Make").Activated:fire()
    assert(sent[1]=="craft" and sent[2]==4)
    workshop.id,workshop.slots,workshop.version=5,{{k="Rope",n=2}},1
    workshop:modeTo("chest")
    local chest=child(modal,"SharedChest")
    child(chest,"Store1").Activated:fire()
    assert(sent[1]=="transfer" and sent[2]==5 and sent[3]=="out" and sent[4]==1 and sent[5]==1 and sent[6]=="Rope")
    child(chest,"Pack5").Activated:fire()
    assert(sent[3]=="in" and sent[4]==5 and sent[6]=="Leaf")
    workshop:modeTo("place","Foundation")
    assert(ui.block and not bar.Visible and child(screen,"BuildActions").Visible)
    workshop:modeTo("idle")
    drain()
    assert(not ui.block and bar.Visible and not modal.Visible)
    print(touch and "Touch" or "Mouse","OK: seven layouts, stack move, charge, cancel, grouped loot, no idle allocations, 13 menu choices, multi-craft and chest transfers")
end
