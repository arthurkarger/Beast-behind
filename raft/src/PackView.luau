-- Coordinates match the 64-unit orthographic artwork. No 3D inventory cameras.
local Rep=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local Tween=game:GetService("TweenService")
local M=require(Rep:WaitForChild("Scavenge"))
local art=require(Rep:WaitForChild("Icons"))
-- Match the ore seams and fired materials to the colors of the Blender props.
for k,p in pairs({Clay={"C44E35","FFA063"},Sand={"F6B337","FFF2A8"},
    CopperOre={"DE602F","FFAC51"},IronOre={"6D8DBA","C7ECFF"}}) do
    local ore=k=="IronOre" or k=="CopperOre"
    art[k]={
        {"13253B",31,42,53,27,8,-8},{ore and "405578" or p[1],31,42,47,21,5,-8},
        {"13253B",20,31,23,26,5,-28},{p[1],20,31,17,20,4,-28},
        {"13253B",39,26,24,35,5,17},{p[1],39,26,18,28,2,17},
        {p[2],42,16,16,7,2,17},{p[2],17,25,14,5,2,-28},
        {p[2],47,42,12,7,3,-18},
    }
end
for k,p in pairs({Copper={"D05926","FFB363"},Iron={"6787A7","E1F5FF"},
    Brick={"AC3C34","F98951"},Glass={"31A7C7","B1FFFF"}}) do
    local h=k=="Glass" and 38 or 23
    art[k]={
        {"13253B",32,34,53,h+9,6,-20},{p[1],32,34,47,h+3,4,-20},
        {p[2],30,29,45,h-8,3,-20},{"FFFFFF",22,29,11,4,2,-20},
    }
end
table.insert(art.Glass,{"FFFFFF",37,26,4,21,2,17})
table.insert(art.Brick,{"732C2B",39,26,12,6,2,-20})
-- Reuse each species' palette in the bag, grill and catch card.
for k,f in pairs(M.species) do
    if not art[k] then
        local h=math.clamp(12+f.height/f.length*32,19,38)
        local function icon(raw)
            local fin=raw and f.fin or "A44626"
            local body=raw and f.color or "FCA448"
            local layers={
                {"13253B",12,36,16,26,4,-14},{fin,12,36,10,20,3,-14},
                {"13253B",33,23,23,22,5,-22},{fin,33,23,17,16,3,-22},
                {"13253B",36,34,46,h+6,15,-12},{body,36,34,40,h,13,-12},
                {"FFF5D0",38,34+h*.31,23,4,2,-12},
                {"13253B",48,30,6,6,3,0},
            }
            for j=1,3 do layers[#layers+1]={raw and k=="Clown" and "FFFDEA" or fin,18+j*6,36-j,
                3,raw and f.pattern=="dots" and 3 or h*.55,2,-23} end
            if k=="Swordfish" then layers[#layers+1]={fin,56,30,15,3,1,-12} end
            return layers
        end
        art[k],art["Grilled"..k]=icon(true),icon(false)
    end
end
-- Rope and hammer share the backpack's 64-unit rounded icon system.
art.Crate={
        {"13253B",32,32,51,48,6,-9},
        {"BE602A",32,32,45,42,3,-9},
        {"FFBA47",32,32,48,7,2,30},
        {"FFBA47",32,32,48,7,2,-48},
        {"FFDC72",29,16,45,7,2,-9},
        {"F3952D",35,48,45,7,2,-9},
        {"E95434",19,34,6,41,2,-9},
        {"E95434",45,30,6,41,2,-9},
    }
art.Rope={
    {"13253B",31,30,49,46,22,-26},{"CE7835",31,30,43,40,20,-26},
    {"FFDD80",30,28,41,35,17,-26},{"944724",30,29,32,27,13,-26},
    {"FFB84A",30,29,27,23,11,-26},{"13253B",30,29,17,13,6,-26},
    {"13253B",39,48,39,12,5,-32},{"FFD566",39,48,34,6,3,-32},
    {"13253B",29,48,13,19,3,-20},{"F97B34",29,48,8,15,2,-20},
}
art.Build={
    {"13253B",30,35,16,54,6,37},{"B05A2C",30,35,10,48,4,37},
    {"FFCB56",33,29,7,33,3,37},{"13253B",39,19,45,22,4,37},
    {"6E93A5",39,19,39,16,3,37},{"DEF5FF",41,15,36,6,2,37},
    {"13253B",28,11,12,23,3,37},{"FF9E35",28,11,7,17,2,37},
}
local at,px,vec=UDim2.new,UDim2.fromOffset,Vector2.new
local mid=vec(.5,.5)
local color=Color3.fromHex
for k,colors in pairs({Pearl={"F9A6A8","FFEBCE"},Lens={"5ACED6","BBFCFF"},Beacon={"EAA42E","FFF575"},Reel={"CB6332","C8DEFA"}}) do
    art[k]={{"13253B",32,34,50,50,25,0},{colors[1],32,34,43,43,22,0},{colors[2],29,31,31,31,16,0},
        {"FFFFFF",22,21,14,6,3,-38},{"FFFFFF",32,17,5,4,2,-15}}
    if k=="Reel" then table.insert(art[k],{"13253B",32,34,14,14,7,0}) end
    if k=="Beacon" then table.insert(art[k],{"13253B",32,54,42,10,4,0}) end
end
art.Obsidian={{"12182D",30,34,38,41,6,34},{"47386C",30,34,32,35,4,34},{"9273DE",30,22,26,9,2,34},
    {"292342",21,40,15,21,2,34},{"C9B5FF",40,22,7,4,1,34},{"8F61EC",41,38,4,18,2,34}}
art.MagmaCore={{"222039",32,33,43,43,7,45},{"A43629",32,33,37,37,5,45},{"FF7821",32,31,29,29,4,45},
    {"FFDF4F",33,30,19,19,3,45},{"FFF7B3",30,26,9,9,3,45},{"FFBE50",14,12,4,9,2,-24}}
art.Sunbrand={{"13253B",32,32,13,66,4,40},{"47283E",32,32,8,63,3,40},{"FF8628",35,31,5,47,2,40},
    {"FFF1A0",44,18,3,21,1,40},{"182639",20,44,37,11,3,40},{"FFBC39",20,44,33,6,2,40},{"F34622",20,44,10,10,2,0}}
art.Sunken=art.Crate
art.Coral={{"13253B",33,35,15,50,5,8},{"FF7B69",33,35,9,45,4,8},{"FF8C83",21,34,22,9,3,35},
    {"FF8C83",14,25,9,19,4,0},{"FF8C83",44,26,22,9,4,-36},{"FFF0A1",51,16,8,13,3,0},{"FFF0A1",34,14,9,9,4,0}}
for _,set in ipairs(M.armors) do
    local base,tone,trim=set.base,set.tone,set.trim
    art[set[1][1]]={{"13253B",32,32,52,43,12,0},{base,32,31,46,38,9,0},{tone,32,21,40,15,6,0},
        {"13253B",32,42,30,26,3,0},{trim,32,28,52,6,2,0},{trim,32,20,13,13,2,45}}
    art[set[2][1]]={{"13253B",32,34,44,48,6,0},{base,32,34,38,41,5,0},{tone,13,22,20,18,4,-18},
        {tone,51,22,20,18,4,18},{trim,32,30,17,17,2,45},{trim,32,48,41,6,2,0}}
    local boots={}
    for _,x in ipairs({18,46}) do
        for _,row in ipairs({{"13253B",x,33,26,48,5,0},{base,x,33,20,42,3,0},{tone,x,48,21,12,3,0},
            {trim,x,20,14,14,2,45}}) do table.insert(boots,row) end
    end
    art[set[3][1]]=boots
    -- Repeat the distinguishing silhouette of each suit at hotbar scale.
    local helm,mail=art[set[1][1]],art[set[2][1]]
    if set.boss then
        table.insert(helm,{tone,32,11,7,20,2,18})
        for _,side in ipairs({-1,1}) do
            table.insert(helm,{"6CFFFF",32+side*11,21,12,4,1,-side*18})
            table.insert(helm,{"FFEBC1",32+side*13,35,5,13,1,0})
            table.insert(mail,{trim,32+side*24,14,5,17,1,side*20})
            table.insert(mail,{"F8EAC7",32+side*20,27,6,11,1,side*13})
            table.insert(boots,{tone,32+side*25,31,6,21,1,side*15})
        end
    elseif set.name=="Coral" then
        for _,side in ipairs({-1,1}) do
            table.insert(helm,{trim,32+side*19,12,6,17,2,-side*28})
            table.insert(helm,{trim,32+side*24,13,10,4,2,-side*15})
            table.insert(mail,{"AAFFE6",32+side*19,21,9,9,4,0})
            table.insert(boots,{tone,32+side*24,25,6,16,2,side*22})
        end
    else
        table.insert(helm,{"AE452F",32,10,8,15,3,0})
        for _,x in ipairs({13,51}) do table.insert(mail,{trim,x,21,6,6,1,45}) end
    end
end
local ink,dark,sea,blue=color("13253B"),color("103753"),color("17557B"),color("307CA1")
local cream,aqua,gold,coral=color("FFF9E9"),color("39E4D4"),color("FFCA40"),color("FF604B")
local bright,orange,peach=color("52BFDC"),color("FFB435"),color("FFD755")
local function make(class,parent,props)
    local o=Instance.new(class)
    for k,v in pairs(props) do o[k]=v end
    o.Parent=parent
    return o
end
local function tween(node,seconds,props)
    Tween:Create(node,TweenInfo.new(seconds,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),props):Play()
end
local function round(o,r)
    if r>0 then make("UICorner",o,{CornerRadius=UDim.new(0,r)}) end
end
local function box(p,name,pos,size,bg,r)
    local o=make("Frame",p,{Name=name,Position=pos,Size=size,BorderSizePixel=0,
        BackgroundColor3=bg or ink,BackgroundTransparency=bg and 0 or 1})
    round(o,r or 0)
    return o
end
local function scaled(p) return make("UIScale",p,{Scale=1}) end
local function text(p,name,str,x,y,w,h,sz,c,outline)
    local o=make("TextLabel",p,{Name=name,BackgroundTransparency=1,Position=px(x,y),Size=px(w,h),
        Font=Enum.Font.FredokaOne,TextSize=sz,TextColor3=c or cream,Text=str})
    if outline then make("UIStroke",o,{Color=ink,Thickness=outline,LineJoinMode=Enum.LineJoinMode.Round}) end
    return o
end
local function edge(p,d,r,shade)
    return box(p,"Outline",px(-d,-d),at(1,2*d,1,2*d+(shade or 0)),ink,r+d)
end
-- Draw each icon only when its key changes. Reuse recently released layers.
local cache={}
local function picture(p,x,y,w,key)
    local host=box(p,"Picture",px(x,y),px(w,w))
    local current,image
    local function set(k)
        if k==current then return end
        if image then
            image.Parent=nil
            local pool=cache[current]
            if #pool<5 then table.insert(pool,image) else image:Destroy() end
            image=nil
        end
        current=k
        if not k then return end
        cache[k]=cache[k] or {}
        image=table.remove(cache[k])
        if not image then
            image=box(nil,k,px(0,0),at(1,0,1,0))
            for i,v in ipairs(art[k]) do
                local layer=box(image,"Layer"..i,at(v[2]/64,0,v[3]/64,0),
                    at(v[4]/64,0,v[5]/64,0),color(v[1]))
                layer.AnchorPoint=mid
                layer.Rotation=v[7]
                layer.ZIndex=i
                if v[6]>0 then
                    make("UICorner",layer,{CornerRadius=UDim.new(v[6]/math.min(v[4],v[5]),0)})
                end
            end
        end
        image.Parent=host
    end
    set(key)
    return set,host
end
local function input(p,name,pos,w,h)
    local b=make("TextButton",p,{Name=name,Text="",AutoButtonColor=false,Position=pos,
        Size=px(w,h),BackgroundTransparency=1,BorderSizePixel=0})
    local artboard=box(b,"Face",at(.5,0,.5,0),px(w,h))
    artboard.AnchorPoint=mid
    local zoom=scaled(artboard)
    local over,down=false,false
    local function press()
        tween(zoom,.085,{Scale=down and .91 or (over and 1.05 or 1)})
    end
    b.MouseEnter:Connect(function() if not UIS.TouchEnabled then over=true press() end end)
    b.MouseLeave:Connect(function() over=false down=false press() end)
    b.MouseButton1Down:Connect(function() down=true press() end)
    b.MouseButton1Up:Connect(function() down=false press() end)
    return b,artboard,zoom
end
local function build(remote)
    local player=game:GetService("Players").LocalPlayer
    local ui={open=false,selected=1,mobile=UIS.TouchEnabled}
    local screen=make("ScreenGui",player:WaitForChild("PlayerGui"),{Name="Salvage",ResetOnSpawn=false,
        DisplayOrder=4,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets})
    local veil=box(screen,"Shade",px(0,0),at(1,0,1,0),ink)
    veil.Visible=false
    veil.ZIndex=4
    local bar=box(screen,"Hotbar",at(.5,0,1,-15),px(480,60))
    bar.AnchorPoint=vec(.5,1)
    bar.ZIndex=6
    local barScale=scaled(bar)
    local toggle,bagFace=input(bar,"Backpack",px(420,0),60,60)
    edge(bagFace,3,15,4)
    box(bagFace,"Seafoam",px(0,0),px(60,60),aqua,15)
    picture(bagFace,2,1,56,"Pack")
    if not ui.mobile then text(bagFace,"Key","I",-3,-5,20,21,16,cream,2) end
    local pack=box(screen,"Inventory",at(.5,0,.5,0),px(606,352))
    pack.AnchorPoint=mid
    pack.ZIndex=5
    pack.Active=true
    pack.Visible=false
    local packScale=scaled(pack)
    edge(pack,5,24,7)
    box(pack,"Lining",px(0,0),at(1,0,1,0),blue,24)
    box(pack,"Inside",px(3,3),at(1,-6,1,-6),dark,21)
    picture(pack,15,-9,72,"Pack")
    local heading=text(pack,"Title","Mochila",89,2,143,52,31,cream,3)
    heading.TextXAlignment=Enum.TextXAlignment.Left
    local capacity=box(pack,"Capacity",px(414,13),px(116,34),ink,17)
    local count=text(capacity,"Used","",0,0,116,34,20)
    local close,closeFace=input(pack,"Close",px(548,6),44,44)
    edge(closeFace,3,13,3)
    box(closeFace,"Coral",px(0,0),px(44,44),coral,13)
    picture(closeFace,3,3,38,"Close")
    local detail=box(pack,"Details",px(437,67),px(151,269),ink,16)
    local medallion=box(detail,"Medallion",px(22,12),px(107,107),sea,54)
    local preview=picture(medallion,4,4,99,"Pack")
    local name=text(detail,"Item","",1,121,149,32,25)
    local info=text(detail,"Stack","",2,153,147,24,16,aqua)
    local line=box(detail,"Divider",px(16,185),px(119,2),sea,1)
    local hint=text(detail,"Hint","",6,191,139,69,15)
    hint.TextWrapped=true
    local cells={}
    local moving,slots
    local eat,eatFace=input(detail,"Eat",px(10,214),131,42)
    box(eatFace,"Pad",px(0,0),px(131,42),aqua,12)
    local eatLabel=text(eatFace,"EatLabel","Comer",0,0,131,42,19,ink)
    eat.Activated:Connect(function()
        local i=moving or ui.selected
        if slots and slots[i] and ui.open then
            local key=slots[i].k
            if M.items[key].slot then remote:FireServer("wear",key,false)
            else remote:FireServer("eat",i,key) end
        end
    end)
    local worn={}
    local rail=box(pack,"Outfit",px(18,345),px(570,59),ink,14)
    local defense=text(rail,"Defense","",0,0,96,59,16,aqua)
    local function fit(gear)
        defense.Text="Defesa\n"..M.guard(gear).."%"
        for slot,cell in ipairs(worn) do
            local key=gear[slot]
            local piece=key and M.items[key]
            cell.key=key
            cell.icon(key or nil)
            cell.top.Text=piece and (piece.set.." +"..piece.guard.."%") or M.armorSlots[slot]
            cell.sub.Text=piece and "Remover" or "Livre"
            cell.sub.TextColor3=piece and gold or bright
        end
    end
    for i=1,3 do
        local button,face=input(rail,"Worn"..i,px(94+(i-1)*158,4),153,51)
        box(face,"Tile",px(0,0),at(1,0,1,0),sea,11)
        local cell={icon=picture(face,3,4,43),top=text(face,"Piece","",43,2,109,23,15,cream),
            sub=text(face,"Action","",43,25,109,22,14,gold)}
        cell.top.TextScaled=true
        make("UITextSizeConstraint",cell.top,{MinTextSize=10,MaxTextSize=15})
        button.Activated:Connect(function()
            if ui.open and cell.key then remote:FireServer("wear",cell.key,true) end
        end)
        worn[i]=cell
    end
    local railScale=scaled(rail)
    fit({})
    local resizePack
    local second=false
    local page,pg=input(pack,"BagPage",px(193,7),64,43)
    box(pg,"Face",px(0,0),px(64,43),blue,12)
    local pageLabel=text(pg,"Page","1/2 ›",0,0,64,43,17,cream)
    page.Visible=false
    local function paint()
        local used=0
        page.Visible=slots~=nil and #slots>M.slots
        if not page.Visible then second=false end
        pageLabel.Text=second and "‹ 2/2" or "1/2 ›"
        for i,c in ipairs(cells) do
            c.button.Visible=i<=M.hotbar or (slots~=nil and i<=#slots and (i>M.slots)==second)
            local slot=slots and slots[i]
            local key=slot and slot.k or nil
            local n=slot and slot.n or 0
            if key then used=used+1 end
            if key~=c.key then c.set(key) end
            if c.n~=n then
                c.qty.Text=(n>0 and key~="Hook" and key~="Rod") and tostring(n) or ""
                if slots and c.n and n>c.n and (i<=M.hotbar or ui.open) then
                    c.zoom.Scale=1.12
                    tween(c.zoom,.19,{Scale=1})
                end
            end
            c.key,c.n=key,n
            local active=(moving or ui.selected)==i
            if active~=c.active then
                c.active=active
                c.rim.BackgroundColor3=active and peach or blue
                c.face.BackgroundColor3=active and orange or sea
                tween(c.root,.12,{Position=at(.5,0,.5,active and -4 or 0)})
            end
        end
        count.Text=used.." / "..(slots and #slots or M.slots)
        local slot=slots and slots[moving or ui.selected]
        local item=slot and M.items[slot.k]
        preview(item and slot.k or "Pack")
        name.Text=item and (item.slot and M.armorSlots[item.slot] or item.name) or "Mochila"
        info.Text=item and (item.type.."  ×"..slot.n) or ((slots and #slots or M.slots).." espaços")
        name.TextSize=#name.Text>12 and 16 or 22
        eat.Visible=item~=nil and (item.food~=nil or item.slot~=nil)
        hint.Visible=not eat.Visible
        if eat.Visible then
            info.Text=item.slot and (item.set.." • "..item.guard.."%") or item.desc
            info.TextSize=14
            eatLabel.Text=item.slot and (ui.gear and ui.gear[item.slot] and "Trocar" or "Equipar") or (slot.k=="Water" or slot.k=="FreshCup") and "Beber" or "Comer"
        else info.TextSize=16 end
        if item and item.cooks then hint.Text="Asse na grelha com 1 madeira."
        elseif item and (slot.k=="Obsidian" or slot.k=="MagmaCore" or slot.k=="Coral" or slot.k=="Pearl" or slot.k=="Lens" or slot.k=="Beacon" or slot.k=="Reel" or slot.k=="Rod" or M.smelts[slot.k] or item.type=="Metal" or slot.k=="Glass" or slot.k=="Brick" or M.tools[slot.k] or M.crops[slot.k] or slot.k=="SaltCup" or slot.k=="Chart" or slot.k=="Compass" or slot.k=="Ammo" or slot.k=="Fins" or slot.k=="Mask" or slot.k=="Tooth" or slot.k=="Hide") then hint.Text=item.desc
        elseif moving then
            hint.Text=ui.mobile and "Toque no espaço\nde destino" or "Clique no espaço\nde destino"
        else
            hint.Text=ui.mobile and "Toque em um item para mover ou juntar." or "Clique em um item para mover ou juntar."
        end
    end
    page.Activated:Connect(function() second=not second paint() end)
    function ui:setGear(gear)
        self.gear=gear
        fit(gear)
        if slots then paint() end
    end
    function ui:setBag(data,index)
        local changed=not slots or #slots~=#data
        slots=data
        if changed and resizePack then resizePack() end
        self.bag=data
        self.selected=index
        local selected=slots[index]
        self.tool=selected and M.tools[selected.k] and selected.k or nil
        self.meal=selected and M.items[selected.k].food and selected.k or nil
        self.rod=slots[index] and slots[index].k=="Rod" or false
        self.hook=slots[index] and slots[index].k=="Hook" or false
        moving=nil
        paint()
    end
    function ui:choose(i)
        if not slots then return end
        if self.block then return end
        if not self.open then
            if i>M.hotbar then return end
            if self.busy then remote:FireServer("cancel") end
            remote:FireServer("select",i)
        elseif moving then
            if moving~=i then remote:FireServer("move",moving,i) end
            moving=nil
            paint()
        elseif slots[i] then
            moving=i
            paint()
        end
    end
    for i=1,M.maxSlots do
        local hot=i<=M.hotbar
        local j=(i-M.hotbar-1)%(M.slots-M.hotbar)
        local pos=hot and px((i-1)*70,0) or px(18+(j%6)*69,68+math.floor(j/6)*69)
        local b,face,zoom=input(hot and bar or pack,"Slot"..i,pos,60,60)
        edge(face,3,13,4)
        local rim=box(face,"Rim",px(0,0),px(60,60),blue,13)
        local inside=box(face,"Tile",px(4,5),px(52,51),sea,9)
        local set=picture(face,3,3,54)
        if hot and not ui.mobile then text(face,"Key",tostring(i),-3,-5,19,21,15,cream,2) end
        local qty=text(face,"Quantity","",18,39,42,23,19,cream,2)
        qty.TextXAlignment=Enum.TextXAlignment.Right
        cells[i]={button=b,root=face,rim=rim,face=inside,set=set,qty=qty,zoom=zoom}
        b.Activated:Connect(function() ui:choose(i) end)
        b.MouseEnter:Connect(function()
            if not ui.mobile and not cells[i].active then inside.BackgroundColor3=blue end
        end)
        b.MouseLeave:Connect(function()
            if not cells[i].active then inside.BackgroundColor3=sea end
        end)
    end
    -- These footprints only appear while the corresponding operation is legal.
    local action,face=input(screen,"Cast",at(1,-28,.43,0),72,72)
    action.AnchorPoint=vec(1,.5)
    edge(face,4,36,5)
    local base=box(face,"Surface",px(0,0),px(72,72),gold,36)
    box(face,"Ring",px(3,3),px(66,66),cream,33)
    local actionFill=box(face,"Fill",px(5,5),px(62,62),gold,31)
    local actionIcon=picture(face,12,3,48,"Cast")
    local caption=text(face,"Action","Lançar",0,42,72,26,17,cream,2)
    local cancel,cancelFace=input(screen,"Cancel",at(1,-116,.43,0),52,52)
    cancel.AnchorPoint=vec(1,.5)
    picture(cancelFace,0,0,52,"Cancel")
    local gauge=box(screen,"Charge",at(.5,0,.5,31),px(146,16),ink,9)
    gauge.AnchorPoint=vec(.5,0)
    local fill=box(gauge,"Power",px(3,3),px(4,10),gold,5)
    local distance=text(gauge,"Distance","",0,19,146,25,17,cream,2)
    local dot=box(screen,"Aim",at(.5,0,.5,0),px(12,12),ink,6)
    dot.AnchorPoint=mid
    box(dot,"Dot",px(2,2),px(8,8),cream,4)
    local tip=text(screen,"Hint","",0,0,410,28,18,cream,2)
    tip.AnchorPoint=vec(.5,1)
    local toast=text(screen,"Notice","",0,0,280,35,21,cream,2)
    toast.AnchorPoint=vec(.5,0)
    toast.Visible=false
    toast.ZIndex=15
    local notices=box(screen,"Loot",px(18,28),px(174,196))
    local compactLoot=false
    local entries={}
    local keys={"Wood","Leaf","Plastic","Scrap","Rope"}
    for _,k in ipairs(keys) do
        local root=box(notices,k,px(0,0),px(174,42))
        edge(root,2,16,3)
        local pill=box(root,"Pill",px(0,0),px(174,42),dark,16)
        picture(root,1,-1,44,k)
        local amount=text(root,"Added","",42,0,43,42,20,aqua)
        local title=text(root,"Name",M.items[k].name,86,0,86,42,18)
        title.TextXAlignment=Enum.TextXAlignment.Left
        root.Visible=false
        entries[k]={pill=pill,root=root,amount=amount,title=title,total=0}
    end
    local function stack()
        local offset=0
        for _,k in ipairs(keys) do
            local e=entries[k]
            if e.total>0 then
                if not e.root.Visible then
                    e.root.Position=px(-48,offset)
                    e.root.Visible=true
                end
                local x=compactLoot and offset%2*92 or 0
                local y=compactLoot and math.floor(offset/2)*48 or offset*51
                tween(e.root,.15,{Position=px(x,y)})
                offset=offset+1
            end
        end
    end
    local serial=0
    function ui:received(loot)
        local list={}
        for k,n in pairs(loot) do
            if not entries[k] then list[#list+1]="+"..n.." "..M.items[k].name end
        end
        if #list>0 then self:note(table.concat(list,"  ")) end
        serial=serial+1
        local ticket=serial
        for key,n in pairs(loot) do
            local e=entries[key]
            if e then
                e.total=e.total+n
                e.amount.Text="+"..e.total
                e.amount.TextSize=e.total>=100 and 15 or 20
            end
        end
        stack()
        task.delay(2.25,function()
            if ticket~=serial then return end
            for _,e in pairs(entries) do
                if e.total>0 then
                    tween(e.root,.14,{Position=e.root.Position+px(-215,0)})
                end
            end
            task.delay(.15,function()
                if ticket~=serial then return end
                for _,e in pairs(entries) do e.root.Visible=false e.total=0 end
            end)
        end)
    end
    local warning=0
    function ui:note(message)
        warning=warning+1
        local ticket=warning
        toast.Text=message
        toast.Visible=true
        toast.Position=at(.5,0,.29,9)
        tween(toast,.13,{Position=at(.5,0,.29,0)})
        task.delay(1.9,function() if ticket==warning then toast.Visible=false end end)
    end
    local aScale,cScale=scaled(action),scaled(cancel)
    local lootScale,tipScale=scaled(notices),scaled(tip)
    local panelTarget=1
    local function resize()
        local size=screen.AbsoluteSize
        local w,h=math.max(1,size.X),math.max(1,size.Y)
        local compact=ui.mobile and w<510 and h>480
        local bottom=compact and 141 or 15
        local safeWidth=ui.mobile and not compact and math.max(w*.56,w-260) or w-30
        local s=math.clamp(math.min(safeWidth/480,h/415),.48,ui.mobile and .95 or 1.12)
        -- Preserve small-screen hit targets when the bar is already constrained.
        s=math.min(s,math.max(ui.mobile and .74 or .65,s*.85))
        barScale.Scale=s
        bar.Position=at(.5,0,1,-bottom)
        tip.Position=at(.5,0,1,-bottom-60*s-12)
        tipScale.Scale=math.min(1,(w-24)/410,math.max(.71,h/435))
        local free=h-bottom-60*s-12
        local narrow=w<525 and h>w
        local extra=narrow and 52 or 64
        railScale.Scale=narrow and 408/570 or 1
        local pw,ph=narrow and 444 or 606,(narrow and 488 or 352)+extra
        panelTarget=math.max(.25,math.min(1.16,(w-28)/pw,(free-24)/ph))
        pack.Size=px(pw,ph)
        pack.Position=at(.5,0,0,math.floor(free*.5))
        packScale.Scale=panelTarget
        close.Position=px(pw-58,6)
        capacity.Position=px(narrow and 82 or pw-192,13)
        capacity.Visible=true
        heading.Visible=not narrow
        heading.TextSize=25
        page.Position=px(narrow and 206 or 196,7)
        detail.Position=narrow and px(18,354+extra) or px(437,67)
        detail.Size=narrow and px(408,117) or px(151,269)
        medallion.Position=narrow and px(6,5) or px(22,12)
        name.Position=narrow and px(117,5) or px(1,121)
        info.Position=narrow and px(117,36) or px(2,153)
        hint.Position=narrow and px(115,61) or px(6,191)
        hint.Size=narrow and px(281,48) or px(139,69)
        line.Visible=not narrow
        local a=math.clamp(math.min(h/355,w/550),.8,1.12)
        aScale.Scale,cScale.Scale=a,a
        local right=math.min(30,w*.043)
        local y=math.min(h*.43,math.max(68,h-125-38*a))
        action.Position=at(1,-right,0,y)
        cancel.Position=at(1,-right-85*a,0,y)
        eat.Position=narrow and px(181,67) or px(10,210)
        compactLoot=h<680 or w<600
        for _,e in pairs(entries) do
            e.title.Visible=not compactLoot
            e.root.Size=px(compactLoot and 84 or 174,42)
            e.pill.Size=e.root.Size
        end
        stack()
        lootScale.Scale=compactLoot and math.clamp((h*.46-48)/144,.49,.77) or 1
        notices.Position=if h<510 then px(112,9) else px(12,57)
        toast.TextSize=math.min(21,math.max(16,math.floor(w/22)))
    end
    resizePack=resize
    screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    resize()
    function ui:toggle()
        if not slots or self.block then return end
        if not self.open and self.busy then remote:FireServer("cancel") end
        self.open=not self.open
        moving=nil
        pack.Visible=self.open
        veil.Visible=self.open
        notices.Visible=not self.open
        if self.open then
            packScale.Scale=panelTarget*.9
            tween(packScale,.155,{Scale=panelTarget})
            veil.BackgroundTransparency=1
            tween(veil,.14,{BackgroundTransparency=.48})
        end
        paint()
        if self.onToggle then self.onToggle(self.open) end
    end
    close.Activated:Connect(function() ui:toggle() end)
    toggle.Activated:Connect(function() ui:toggle() end)
    ui.action,ui.cancel,ui.dot=action,cancel,dot
    ui.widgets={make=make,box=box,edge=edge,input=input,picture=picture,text=text,scaled=scaled,tween=tween}
    ui.screen,ui.pack,ui.bar=screen,pack,bar
    function ui:lock(value)
        self.block=value
        bar.Visible=not value
        notices.Visible=not value and not self.open
    end
    local hasCast=false
    local heldTool,hintUntil=nil,0
    local previousPhase,previousRod,previousRange,previousMeal
    function ui:update(phase,canCast,held,range)
        self.busy=phase~="idle"
        if self.block then
            action.Visible,cancel.Visible=false,false
            gauge.Visible,dot.Visible,tip.Visible=false,false,false
            return
        end
        local ready=not self.open and (self.tool~=nil or self.meal~=nil or (self.hook==true or self.rod==true) and canCast==true)
        local charging=phase=="charge"
        local pull=phase=="fly" or phase=="float"
        local idle=phase=="idle"
        action.Visible=self.mobile and ready and phase~="reel" and phase~="land"
        cancel.Visible=self.mobile and self.busy and phase~="land" and not self.open
        gauge.Visible=ready and charging
        dot.Visible=ready and not self.meal and self.mobile and (idle or charging or phase=="windup")
        if charging then
            local progress=math.clamp(held/M.chargeTime,0,1)
            fill.Size=px(math.max(4,140*progress),10)
            fill.BackgroundColor3=progress>=1 and aqua or gold
            local meters=math.floor(range+.5)
            if previousRange~=meters then distance.Text=meters.." studs" previousRange=meters end
        end
        if self.tool~=self.previousTool or phase~=previousPhase or self.rod~=previousRod or self.meal~=previousMeal then
            self.previousTool=self.tool
            previousMeal=self.meal
            previousRod=self.rod
            previousPhase=phase
            if phase=="fly" then hasCast=true end
            if self.mobile then
                local tone=charging and color("FF993C") or (pull and aqua or gold)
                base.BackgroundColor3,actionFill.BackgroundColor3=tone,tone
                caption.Text=charging and "Soltar" or (pull and "Puxar" or "Lançar")
                if self.rod then
                    caption.Text=idle and "Pescar" or phase=="windup" and "Soltar" or phase=="bite" and "Fisgar" or phase=="fight" and "Puxar" or "Esperar"
                    local hue=phase=="bite" and coral or phase=="fight" and aqua or gold
                    base.BackgroundColor3,actionFill.BackgroundColor3=hue,hue
                end
                if self.meal then caption.Text=(self.meal=="Water" or self.meal=="FreshCup") and "Beber" or "Comer" end
                if self.tool then caption.Text=M.tools[self.tool] end
                actionIcon(self.tool or self.meal or self.rod and "Rod" or pull and "Pull" or "Cast")
            end
            tip.Text=self.mobile and "Segure para mirar e solte para lançar" or
                (idle and "Lançar com clique    •    B  Construir    •    I  Mochila" or
                (pull and "Clique para puxar    •    Q  Cancelar" or
                (charging and "Solte para lançar    •    Q  Cancelar" or "Recolhendo    •    Q  Cancelar")))
        end
        if self.tool~=heldTool then
            heldTool,hintUntil=self.tool,os.clock()+2.6
        end
        if self.tool then
            tip.Text=(self.mobile and "" or "Clique   •   ")..M.items[self.tool].desc
        elseif self.meal then
            tip.Text=(self.mobile and "" or "Clique   •   ")..M.items[self.meal].name.."   "..M.items[self.meal].desc
        elseif self.rod then
            tip.Text=idle and "Segure para mirar e solte para lançar" or "Espere a boia afundar…"
        end
        local hint=self.meal~=nil or self.rod and (idle or phase=="fishing") or
            self.hook and (not self.mobile or idle) and (not idle or not hasCast)
        if self.tool then hint=os.clock()<hintUntil end
        tip.Visible=ready and phase~="fill" and hint==true
    end
    ui:update("idle",false,0,0,nil)
    return ui
end
return build
