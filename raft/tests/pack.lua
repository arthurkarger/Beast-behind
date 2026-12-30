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
package.loaded.ArmorView={preview=function(parent,set)
    assert(#set==3 and parent.Name=="Fitting")
    local rig=obj("Model")
    rig.Parent=parent
    return rig
end}
package.loaded.Seamanship=dofile("src/Seamanship.luau")
package.loaded.Abyss=dofile("src/Abyss.luau")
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
    assert(child(child(pack,"Capacity"),"Used").Text=="3 / 30")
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
    bag[6]={k="Mango",n=2}
    ui:setBag(bag,1)
    ui:toggle()
    ui:choose(6)
    local eat=child(child(pack,"Details"),"Eat")
    assert(eat.Visible)
    eat.Activated:fire()
    assert(sent[1]=="eat" and sent[2]==6 and sent[3]=="Mango")
    ui:toggle()
    for k in pairs(M.items) do assert(package.loaded.Icons[k],k) end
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
        assert(B.types[k] or package.loaded.Seamanship.weapons[k])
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
    assert(seen==30)
    bag[5]={k="Leaf",n=9}
    workshop:modeTo("craft")
    local craft=child(modal,"Workshop")
    local detail=child(craft,"Recipe")
    local known={}
    for i,group in ipairs(M.categories) do
        assert(group[1]==({"Ferramentas","Armas","Armaduras","Utilidades"})[i])
        child(craft,"Group"..i).Activated:fire()
        for j=2,#group do
            child(child(craft,"Recipes"),"Recipe"..(j-1)).Activated:fire()
            local item=group[j]
            assert(not known[item])
            known[item]=true
            assert(child(detail,"Fitting").Visible==(i==3 or package.loaded.Seamanship.weapons[item]~=nil))
            child(detail,"Make").Activated:fire()
            assert(sent[1]=="craft" and sent[2]==(group[j]=="Rope" and 1 or group[j]))
        end
    end
    for _,key in ipairs(M.recipeList) do assert(known[key],key) end
    assert(#M.categories[3]==7 and known.Rope and not known.ApexHelm and not known.ApexMail and not known.ApexLegs)
    child(craft,"Group4").Activated:fire()
    child(detail,"Max").Activated:fire()
    child(detail,"Make").Activated:fire()
    assert(sent[1]=="craft" and sent[2]==4)
    workshop.id,workshop.slots,workshop.version=5,{{k="Rope",n=2}},1
    workshop:modeTo("chest")
    local chest=child(modal,"SharedChest")
    child(chest,"Store1").Activated:fire()
    assert(sent[1]=="transfer" and sent[2]==5 and sent[3]=="out" and sent[4]==1 and sent[5]==1 and sent[6]=="Rope")
    child(chest,"Pack5").Activated:fire()
    assert(sent[3]=="in" and sent[4]==5 and sent[6]=="Leaf")
    assert(not child(pack,"Slot45").Visible and not child(chest,"Pack45").Visible)
    for i=31,45 do bag[i]=false end
    bag[45]={k="Pearl",n=1}
    ui:setBag(bag,1)
    workshop:refresh()
    assert(not child(pack,"Slot45").Visible and not child(chest,"Pack45").Visible)
    child(pack,"BagPage").Activated:fire()
    child(chest,"ChestPage").Activated:fire()
    assert(not child(pack,"Slot7").Visible and not child(chest,"Pack1").Visible)
    assert(child(child(pack,"Capacity"),"Used").Text:match("/ 45$"))
    assert(child(pack,"Slot45").Visible and child(chest,"Pack45").Visible)
    workshop:modeTo("place","Foundation")
    assert(ui.block and not bar.Visible and child(screen,"BuildActions").Visible)
    workshop:modeTo("idle")
    drain()
    assert(not ui.block and bar.Visible and not modal.Visible)
    -- The book reflows on orientation changes and reuses the inventory state.
    package.loaded.ArmorView={preview=function() return obj("Model") end}
    local wallet={GetAttribute=function() return 41 end,GetAttributeChangedSignal=function() return signal() end}
    local journal
    function commands.book(mode) journal.show(mode) end
    function commands.close() journal.show(nil) end
    journal=dofile("src/CrewBook.luau")(ui,remote,M,B,wallet,commands)
    local book=child(screen,"CrewBook")
    local page=child(book,"Page")
    local gear=child(pack,"Outfit")
    local finds=child(page,"Finds")
    local orders=child(page,"Missions")
    local shop=child(page,"Trade")
    child(screen,"Journal").Activated:fire()
    assert(orders.Visible and not finds.Visible)
    journal.message("orders",7,{fish=2})
    assert(child(child(orders,"fish"),"Coins").Text=="Pago")
    assert(child(page,"Wallet").Text=="41 moedas")
    local scale=child(page,"UIScale")
    journal.message("bag",{{k="Sardine"}})
    child(page,"discoveries").Activated:fire()
    assert(child(child(finds,"Sardine"),"Name").Text=="Sardinha")
    local catalog=child(craft,"Recipes")
    child(craft,"Group3").Activated:fire()
    assert(child(detail,"Fitting").Visible)
    assert(not child(catalog,"Recipe7").Visible)
    child(catalog,"Recipe6").Activated:fire()
    child(detail,"Make").Activated:fire()
    assert(sent[1]=="craft" and sent[2]=="CoralLegs")
    for _,size in ipairs({v(1440,810),v(844,390),v(732,320),v(568,268),v(360,692),v(320,540),v(960,600)}) do
        screen.AbsoluteSize=size
        screen.resized:fire()
        for _,mode in ipairs({"orders","discoveries"}) do
            child(page,mode).Activated:fire()
            assert(page.Size[2]*scale.Scale<=size.X and page.Size[4]*scale.Scale<=size.Y)
        end
        local last=child(catalog,"Recipe6")
        assert(last.Position[4]+last.Size[4]<=catalog.CanvasSize[4])
        assert(catalog.Position[4]+catalog.Size[4]<=craft.Size[4])
        assert(gear.Position[4]+gear.Size[4]*child(gear,"UIScale").Scale<=pack.Size[4])
    end
    journal.show(nil)
    bag[7]={k="ApexHelm",n=1}
    ui:setBag(bag,1)
    if not ui.open then ui:toggle() end
    ui:choose(7)
    child(child(pack,"Details"),"Eat").Activated:fire()
    assert(sent[1]=="wear" and sent[2]=="ApexHelm" and sent[3]==false)
    bag[7]=false
    ui:setBag(bag,1)
    ui:setGear({"ApexHelm","Vest","CoralLegs"})
    assert(child(gear,"Defense").Text=="Defesa\n29%")
    child(gear,"Worn1").Activated:fire()
    assert(sent[1]=="wear" and sent[2]=="ApexHelm" and sent[3]==true)
    ui:setGear({})
    ui:toggle()
    local seller={Parent=true}
    journal.message("market",4,seller,{})
    assert(shop.Visible and not finds.Visible and not journal.model)
    child(child(shop,"Offer3"),"Buy").Activated:fire()
    assert(sent[1]=="trade" and sent[2]==4 and sent[3]==3)
    seller.Parent=nil
    journal.tick({})
    assert(not book.Visible)
    print("OK: journal, portrait and landscape, rewards, preview, craft, equip, remove and trade")
    -- Run real HUD selection at two zoom levels, for both input profiles.
    local oldV,oldV2=Vector3.new,Vector2.new
    local vec={}
    local function pt(x,y,z) return setmetatable({X=x,Y=y,Z=z or 0},vec) end
    function vec.__add(a,b) return pt(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
    function vec.__sub(a,b) return pt(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
    function vec.__mul(a,b) return pt(a.X*b,a.Y*b,a.Z*b) end
    function vec.__index(a,k) if k=="Magnitude" then return math.sqrt(a.X^2+a.Y^2+a.Z^2) end end
    Vector3.new,Vector2.new=pt,pt
    table.clear=table.clear or function(tab) for k in pairs(tab) do tab[k]=nil end end
    local target={Position=pt(0,0,5),Parent=true,GetAttribute=function(_,key) if key=="Item" then return "Coconut" end end}
    services.CollectionService={GetTagged=function(_,tag) return tag=="ShorePickup" and {target} or {} end}
    services.UserInputService.GetMouseLocation=function() return pt(422,195) end
    local zoom=52
    local function project(_,p) return pt(422+p.X*zoom,195-p.Y*zoom),p.Z>0 end
    workspace={CurrentCamera={ViewportSize=pt(844,390),WorldToScreenPoint=project,WorldToViewportPoint=project}}
    local user={Character={GetAttribute=function() return nil end,FindFirstChildOfClass=function() return {Health=92,MaxHealth=100} end}}
    local construction={targets=function(pos,t,offer) offer("use",7,pt(4,0,1),0,"Assar",2) end}
    local view={rigs={},floats={}}
    local changed=signal()
    M.deck={GetAttribute=function() return 100 end,GetAttributeChangedSignal=function() return changed end}
    local H=dofile("src/SurvivalHUD.luau")(ui,remote,M,view,construction,user)
    local marker=child(screen,"Context")
    local frame=child(child(marker,"Face"),"Badge")
    local part={Position=pt(0,0,0)}
    ui.screen.Enabled=true
    H.vitals(77,64)
    H.air(12,26)
    local meters=child(screen,"Vitals")
    assert(child(meters,"Air").Visible and not child(meters,"Hull").Visible)
    H.air(26,26)
    M.deck.GetAttribute=function() return 52 end
    changed:fire()
    assert(not child(meters,"Air").Visible and child(meters,"Hull").Visible)
    for _,z in ipairs({52,24}) do
        zoom=z
        H.update(part,2,"idle")
        assert(marker.Visible and frame.Size[2]==116 and frame.Size[4]==28 and marker.Size[4]>=44)
        assert(child(frame,"Action").Text=="Coco","center wins against closer object")
        marker.Activated:fire()
        assert(sent[1]=="shore" and sent[2]==target)
    end
    target.Parent=nil
    H.update(part,3,"idle")
    H.use()
    assert(sent[1]=="use" and sent[2]==7 and sent[3]==2)
    H.update(part,4,"windup",1.05)
    assert(child(screen,"RodPower").Visible and child(child(screen,"RodPower"),"Value").Text=="Perfeito!")
    H.bite(4,5)
    H.update(part,5.4,"bite")
    local cue=child(screen,"Strike")
    assert(cue.Visible and child(cue,"Title").Text=="Puxe agora!" and not marker.Visible)
    view.rigs[user]={t=4,start=5.6,key="Sunfish",cursor=.5,seed=.12,progress=.55,kg=113.55}
    H.update(part,5.9,"fight",0,true,.033)
    assert(child(screen,"Reeling").Visible and not cue.Visible)
    view.rigs[user].landed=7
    H.update(part,8,"land")
    local card=child(screen,"Landed")
    assert(card.Visible and child(card,"Species").Text=="Peixe-lua" and child(card,"Weight").Text=="Lendário   •   113,55 kg")
    view.rigs[user]={t=12}
    H.update(part,14,"fill")
    assert(child(screen,"RainCup").Visible and not card.Visible)
    ui.open=true
    H.update(part,15,"idle")
    assert(not cue.Visible and not marker.Visible and not child(screen,"Vitals").Visible)
    Vector3.new,Vector2.new=oldV,oldV2
    print(touch and "Touch" or "Mouse","OK: seven layouts, stack move, charge, cancel, grouped loot, no idle allocations, compact prompt, fishing UI, 30 menu choices, multi-craft and chest transfers")
end
