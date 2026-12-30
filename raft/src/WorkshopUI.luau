local Rep=game:GetService("ReplicatedStorage")
local Armor=require(Rep:WaitForChild("ArmorView"))
local weapons=require(Rep:WaitForChild("Seamanship")).weapons
local power=require(Rep:WaitForChild("Abyss")).power
return function(ui,remote,B,M,Kit,actions)
    local w=ui.widgets
    local box,edge,input,picture,text,scale,tween=w.box,w.edge,w.input,w.picture,w.text,w.scaled,w.tween
    local at,px,vec=UDim2.new,UDim2.fromOffset,Vector2.new
    local mid=vec(.5,.5)
    local col=Color3.fromHex
    local ink,dark,blue,sea=col("13253B"),col("103753"),col("307CA1"),col("17557B")
    local cream,aqua,gold,red=col("FFF9E9"),col("39E4D4"),col("FFCA40"),col("FF604B")
    local screen=ui.screen
    local panel={mode="idle",group=1,n=1}
    local function button(p,name,caption,x,y,width,height,bg,fn,size)
        local b,face=input(p,name,px(x,y),width,height)
        edge(face,2,12,2)
        local fill=box(face,"Pad",px(0,0),px(width,height),bg,12)
        local title=text(face,"Label",caption,2,0,width-4,height,size or 18,(bg==aqua or bg==gold) and ink or cream)
        b.Activated:Connect(fn)
        return b,title,fill,face
    end
    local function close() actions.close() end
    local launch,launcher=input(screen,"Build",at(1,-18,0,16),62,62)
    launch.AnchorPoint=vec(1,0)
    edge(launcher,3,16,4)
    box(launcher,"Pad",px(0,0),px(62,62),gold,16)
    picture(launcher,4,1,54,"Build")
    text(launcher,"Key",ui.mobile and "Construir" or "B",-12,ui.mobile and 43 or -5,ui.mobile and 86 or 28,23,ui.mobile and 16 or 18,cream,2)
    launch.Activated:Connect(actions.build)
    local launchScale=scale(launch)
    local craftBtn=button(ui.pack,"Craft","Craft",235,10,98,39,gold,actions.craft,19)
    local shade=box(screen,"WorkshopShade",px(0,0),at(1,0,1,0),ink)
    shade.BackgroundTransparency=.43
    shade.Active=true
    shade.ZIndex=8
    local function window(name,title,width,height)
        local root=box(shade,name,at(.5,0,.5,0),px(width,height),dark,21)
        root.AnchorPoint=mid
        root.Visible=false
        w.make("UIStroke",root,{Color=blue,Thickness=3})
        local titleLabel=text(root,"Heading",title,18,3,width-94,52,29,cream,2)
        titleLabel.TextXAlignment=Enum.TextXAlignment.Left
        local leave,face=input(root,"Close",px(width-55,6),44,44)
        picture(face,0,0,44,"Close")
        leave.Activated:Connect(close)
        return {frame=root,zoom=scale(root),width=width,height=height,leave=leave,title=titleLabel}
    end
    local pages={menu=window("BuildMenu","Construir",646,406),
        craft=window("Workshop","Craft",604,400),chest=window("SharedChest","Baú compartilhado",690,424)}
    local menu=pages.menu.frame
    local remove=button(menu,"Remove","Remover"..(ui.mobile and "" or "   X"),429,10,142,39,red,actions.remove)
    local tabs,rows={},{}
    local function costs(k)
        local d=B.types[k]
        local n=B.total(ui.bag,"Wood")
        local line=n.." / "..d[2]
        return line,B.canPay(ui.bag,d.cost)
    end
    -- Only show live model thumbnails for the current category.
    local function thumbnail(row,k)
        if row.k==k then return end
        if row.model then Kit.recycle(row.model) row.model=nil end
        row.k=k
        if not k then return end
        local m=Kit.prop(k,row.viewport)
        row.model=m
        m:PivotTo(CFrame.new())
        local frame,size=m:GetBoundingBox()
        local aim=frame.Position
        local dist=math.max(size.X,size.Y,size.Z)*1.91
        row.cam.CFrame=CFrame.lookAt(aim+Vector3.new(.73,.78,1.25).Unit*dist,aim)
    end
    local function showGroup(g)
        panel.group=g
        for i,tab in ipairs(tabs) do
            tab.fill.BackgroundColor3=i==g and gold or sea
            tab.title.TextColor3=i==g and ink or cream
        end
        for i,row in ipairs(rows) do
            local k=B.groups[g][i+1]
            row.b.Visible=k~=nil
            thumbnail(row,k)
            if k then
                local def=B.types[k]
                local value,ok=costs(k)
                row.title.Text=def[1]
                row.cost.Text=value
                row.cost.TextColor3=ok and aqua or gold
                local extra=B.extra(k)
                row.title.Size=px(extra and 149 or 198,28)
                row.title.TextSize=extra and (#def[1]>17 and 14 or 16) or 18
                row.wood.Position=px(extra and 218 or 267,5)
                row.rope.Visible=extra~=nil
                if extra then
                    row.icon(extra)
                    row.cost.Text=B.total(ui.bag,"Wood").."/"..def.cost.Wood
                    row.cost.Position=px(246,5)
                    row.cost.Size=px(55,26)
                    row.extra.Text=B.total(ui.bag,extra).."/"..def.cost[extra]
                    row.extra.TextColor3=row.cost.TextColor3
                else
                    row.cost.Position=px(296,5)
                    row.cost.Size=px(96,26)
                end
                row.extra.Visible=extra~=nil
                row.fill.BackgroundColor3=ok and sea or ink
                row.hint.Text=def[4]
            end
        end
    end
    local pitch=math.floor(330/#B.groups)
    for i,group in ipairs(B.groups) do
        local tab,title,fill=button(menu,"Category"..i,group[1],16,64+(i-1)*pitch,202,pitch-7,sea,function() showGroup(i) end,17)
        tabs[i]={title=title,fill=fill,node=tab}
    end
    for i=1,5 do
        local row={}
        rows[i]=row
        local b,_,fill,face=button(menu,"Recipe"..i,"",232,64+66*(i-1),398,59,sea,function()
            if row.k then actions.select(row.k) end
        end)
        row.b,row.fill=b,fill
        row.viewport=w.make("ViewportFrame",face,{Name="Model",BackgroundTransparency=1,Position=px(2,1),Size=px(60,57),
            Ambient=col("D8E5FF"),LightColor=cream,LightDirection=Vector3.new(-.3,-1,-.7)})
        row.cam=w.make("Camera",row.viewport,{FieldOfView=45})
        row.viewport.CurrentCamera=row.cam
        row.title=text(face,"Name","",64,3,200,28,19)
        row.hint=text(face,"Hint","",64,29,330,25,14,col("B2DEED"))
        row.title.TextXAlignment,row.hint.TextXAlignment=Enum.TextXAlignment.Left,Enum.TextXAlignment.Left
        row.cost=text(face,"Count","",296,5,96,26,17,aqua)
        row.extra=text(face,"RopeCount","",332,5,59,26,16,aqua)
        local _,wood=picture(face,267,5,29,"Wood")
        local icon,rope=picture(face,302,5,29,"Rope")
        row.icon=icon
        row.wood,row.rope=wood,rope
    end
    local craft=pages.craft.frame
    local catalog=w.make("ScrollingFrame",craft,{Name="Recipes",Position=px(12,108),Size=px(240,283),
        ScrollBarThickness=4,BackgroundTransparency=1,BorderSizePixel=0,
        ScrollBarImageColor3=aqua,ScrollingDirection=Enum.ScrollingDirection.Y})
    local card=box(craft,"Recipe",px(256,114),px(332,270),ink,16)
    local preview=picture(card,9,6,68,"Rope")
    local function line(p,n,x,y,width,h,sz,color)
        local l=text(p,n,"",x,y,width,h,sz,color)
        l.TextXAlignment=Enum.TextXAlignment.Left
        l.TextWrapped=true
        return l
    end
    local label=line(card,"Item",86,6,239,34,21,gold)
    label.TextScaled=true
    w.make("UITextSizeConstraint",label,{MinTextSize=13,MaxTextSize=19})
    local station=line(card,"Station",86,40,237,27,16,aqua)
    local desc=line(card,"Description",14,71,305,47,16,cream)
    local materials={}
    for i=1,3 do materials[i]=line(card,"Ingredient"..i,14,118+(i-1)*25,300,25,17,aqua) end
    local viewport=w.make("ViewportFrame",card,{Name="Fitting",Position=px(6,7),Size=px(112,121),
        BackgroundTransparency=1,Ambient=col("BCC9E9"),LightColor=cream,LightDirection=Vector3.new(.2,-.8,.74)})
    viewport.CurrentCamera=w.make("Camera",viewport,{FieldOfView=37,
        CFrame=CFrame.lookAt(Vector3.new(3,1.4,-9.6),Vector3.new(0,-.2,0))})
    local suitCamera=viewport.CurrentCamera.CFrame
    local toolCamera=CFrame.lookAt(Vector3.new(2,1.65,-10.7),Vector3.new(0,.75,0),Vector3.new(.76,.65,0))
    local model,shown
    local function clearModel()
        if model then
            if type(shown)=="number" then model:Destroy() else Kit.recycle(model) end
        end
        model,shown=nil,nil
    end
    local category,key=4,"Rope"
    local portrait=false
    local function extent()
        local count=#M.categories[category]-1
        catalog.CanvasSize=px(0,8+math.ceil(count/(portrait and 2 or 1))*40)
    end
    local categories,recipes={},{}
    local draw
    local function choose(i,k)
        if category~=i then catalog.CanvasPosition=vec(0,0) end
        category,key,panel.n=i,k,1
        extent()
        draw()
    end
    for i,g in ipairs(M.categories) do
        local b,l,f=button(craft,"Group"..i,g[1],16+(i-1)*144,60,138,40,sea,function()
            choose(i,g[2])
        end,17)
        categories[i]={node=b,title=l,fill=f}
    end
    local limit=0
    for _,group in ipairs(M.categories) do limit=math.max(limit,#group-1) end
    for i=1,limit do
        local row={}
        local b,_,f,face=button(catalog,"Recipe"..i,"",4,4+(i-1)*40,228,34,ink,function()
            if row.k then choose(category,row.k) end
        end)
        row.b,row.fill,row.set=b,f,picture(face,5,0,34)
        row.title=line(face,"Name",46,0,178,34,16,cream)
        row.accent=box(face,"Tier",px(0,8),px(5,18),sea,3)
        recipes[i]=row
    end
    local qty=text(card,"Quantity","1",53,146,46,42,20,cream)
    local function quantity(n)
        panel.n=math.clamp(n,1,math.max(1,math.floor(B.total(ui.bag,"Leaf")/2)))
        draw()
    end
    local minus=button(card,"Minus","−",8,149,42,37,blue,function() quantity(panel.n-1) end,24)
    local plus=button(card,"Plus","+",103,149,42,37,blue,function() quantity(panel.n+1) end,24)
    local max=button(card,"Max","Máx.",155,149,92,37,blue,function() quantity(750) end,17)
    local _,title,fill=button(card,"Make","Fabricar",12,205,308,52,aqua,function()
        remote:FireServer("craft",key=="Rope" and panel.n or key)
    end,20)
    draw=function()
        for i,c in ipairs(categories) do
            c.fill.BackgroundColor3=i==category and gold or sea
            c.title.TextColor3=i==category and ink or cream
        end
        for i,r in ipairs(recipes) do
            local k=M.categories[category][i+1]
            r.b.Visible=k~=nil
            r.k=k
            if k then
                r.set(k)
                local item=M.items[k]
                r.accent.Visible=item.slot~=nil
                if item.slot then r.accent.BackgroundColor3=col(M.armors[item.tier].tone) end
                r.title.Text=item.slot and (M.armorSlots[item.slot].." · "..item.set) or item.name
                r.title.TextScaled=true
                if not r.constrain then
                    r.constrain=w.make("UITextSizeConstraint",r.title,{MinTextSize=11,MaxTextSize=16})
                end
                r.fill.BackgroundColor3=key==k and blue or ink
            end
        end
        local info=M.items[key]
        local weapon=weapons[key]
        local display=info.tier or (weapon and key)
        preview(if display then nil else key)
        viewport.Visible=display~=nil
        if shown~=display then
            clearModel()
            if info.slot then
                viewport.CurrentCamera.CFrame=suitCamera
                model=Armor.preview(viewport,M.armors[info.tier])
            elseif weapon then
                viewport.CurrentCamera.CFrame=toolCamera
                model=Kit.prop(key,viewport)
                model:PivotTo(CFrame.new())
            end
            shown=display
        end
        label.Position=display and px(119,5) or px(86,6)
        label.Size=display and px(207,35) or px(239,34)
        label.TextSize=display and 17 or 19
        label.Text=info.name..(key=="Ammo" and " ×4" or "")
        station.Position=display and px(119,41) or px(86,40)
        station.Size=px(display and 208 or 237,27)
        desc.Position=display and px(119,66) or px(14,71)
        desc.Size=display and px(206,49) or px(305,47)
        desc.TextSize=weapon and 14 or 16
        desc.Text=info.slot and (info.type.."  ·  +"..info.guard.."% de defesa\nEquipe na mochila")
            or weapon and ("Força "..weapon.damage.."   ·   Abissais "..power[key].."\n"..weapon.range.." studs  ·  "..(weapon.range>20 and "Disparo" or "3 golpes"))
            or info.desc
        local needed=M.requires[key]
        station.Text=needed and B.types[needed][1] or "À mão"
        local rope=key=="Rope"
        qty.Visible,plus.Visible,minus.Visible,max.Visible=rope,rope,rope,rope
        if rope then panel.n=math.min(panel.n,math.max(1,math.floor(B.total(ui.bag,"Leaf")/2))) end
        qty.Text=tostring(panel.n)
        local cost=rope and {Leaf=panel.n*2} or M.recipes[key]
        local keys={}
        for k in pairs(cost) do table.insert(keys,k) end
        table.sort(keys)
        for i,l in ipairs(materials) do
            local k=keys[i]
            l.Visible=k~=nil
            if k then
                local n=B.total(ui.bag,k)
                l.Text=M.items[k].name.."     "..n.." / "..cost[k]
                l.TextColor3=n>=cost[k] and aqua or gold
            end
        end
        local ok=B.canPay(ui.bag,cost)
        title.Text=ok and "Fabricar" or "Faltam materiais"
        title.TextColor3=ok and ink or cream
        fill.BackgroundColor3=ok and aqua or sea
    end
    function panel:selectStation(k)
        for i,g in ipairs(M.categories) do
            for j=2,#g do if M.requires[g[j]]==k then choose(i,g[j]) return end end
        end
    end
    local chest=pages.chest.frame
    local deposit= text(chest,"Deposit","Mochila   •   Depositar",14,52,382,31,20,aqua)
    local withdraw=text(chest,"Withdraw","Baú   •   Retirar",408,52,264,31,20,gold)
    local tip=text(chest,"Help","Escolha uma pilha para transferir de uma vez.",422,292,236,83,18)
    tip.TextWrapped=true
    local grids={}
    local second=false
    deposit.Size=px(280,31)
    local pager,pageLabel=button(chest,"ChestPage","1/2 ›",307,46,86,39,sea,function()
        second=not second
        panel:refresh()
    end,17)
    pager.Visible=false
    for _,inBag in ipairs({true,false}) do
        local n=inBag and M.maxSlots or B.storage
        local cols=inBag and 6 or 4
        local grid={}
        grids[inBag and 1 or 2]=grid
        for i=1,n do
            local b,face=input(chest,(inBag and "Pack" or "Store")..i,
                px((inBag and 19 or 420)+(i-1)%cols*64,91+math.floor(((i-1)%M.slots)/cols)*64),57,57)
            edge(face,2,12,2)
            box(face,"Tile",px(0,0),px(57,57),inBag and sea or blue,12)
            local set=picture(face,3,2,51)
            local label=text(face,"Amount","",16,35,40,23,18,cream,2)
            label.TextXAlignment=Enum.TextXAlignment.Right
            grid[i]={set=set,label=label,node=b}
            b.Activated:Connect(function()
                local slot=(inBag and ui.bag or panel.slots)[i]
                if slot and panel.mode=="chest" then
                    if slot.k=="Hook" then ui:note("Mantenha seu gancho") return end
                    remote:FireServer("transfer",panel.id,inBag and "in" or "out",i,panel.version,slot.k)
                end
            end)
        end
    end
    local dock=box(screen,"BuildActions",at(.5,0,1,-20),px(484,109))
    dock.AnchorPoint=vec(.5,1)
    dock.ZIndex=7
    local dockScale=scale(dock)
    local hintBox=box(dock,"Status",px(0,0),px(484,43),ink,15)
    local status=text(hintBox,"Message","",4,0,476,43,17,cream)
    local confirm,confirmTitle,confirmFill=button(dock,"Confirm","Colocar",0,53,140,54,aqua,actions.confirm,19)
    local spin=button(dock,"Turn",ui.mobile and "Girar" or "Girar  R",150,53,94,54,blue,actions.rotate)
    local list=button(dock,"List","Peças",254,53,93,54,blue,actions.list)
    button(dock,"Cancel",ui.mobile and "Cancelar" or "Sair  Esc",357,53,127,54,red,close)
    local levels=box(screen,"Levels",at(1,-15,.34,0),px(66,153),ink,14)
    levels.AnchorPoint=vec(1,.5)
    local levelScale=scale(levels)
    button(levels,"Up","+",7,7,52,44,blue,function() actions.level(1) end,23)
    local level=text(levels,"Level","",0,56,66,40,16)
    button(levels,"Down","−",7,101,52,44,blue,function() actions.level(-1) end,23)
    local cross=box(screen,"Sight",at(.5,0,.5,0),px(14,14),ink,8)
    cross.AnchorPoint=mid
    box(cross,"Dot",px(3,3),px(8,8),cream,4)
    panel.cross=cross
    local function resize()
        local width,height=screen.AbsoluteSize.X,screen.AbsoluteSize.Y
        portrait=height>width and width<525
        pages.menu.width,pages.menu.height=portrait and 444 or 646,portrait and 605 or 406
        pages.chest.width,pages.chest.height=portrait and 420 or 690,portrait and 730 or 488
        pages.craft.width,pages.craft.height=portrait and 356 or 604,portrait and 594 or 400
        for i,tab in ipairs(categories) do
            tab.node.Position=portrait and px(22+(i-1)%2*165,58+math.floor((i-1)/2)*47) or px(16+(i-1)*144,60)
        end
        catalog.Position=portrait and px(10,148) or px(12,108)
        catalog.Size=portrait and px(339,161) or px(242,282)
        extent()
        for i,r in ipairs(recipes) do
            local width=portrait and 157 or 228
            r.b.Position=portrait and px(4+(i-1)%2*166,4+math.floor((i-1)/2)*40) or px(4,4+(i-1)*40)
            r.b.Size=px(width,34)
            local face=r.fill.Parent
            face.Size=px(width,34)
            r.fill.Size=px(width,34)
            r.title.Size=px(width-46,34)
            r.title.TextSize=portrait and 13 or 16
        end
        card.Position=portrait and px(12,312) or px(256,114)
        remove.Position=px(pages.menu.width-217,10)
        for i,tab in ipairs(tabs) do
            tab.node.Position=portrait and px(16+(i-1)%2*210,64+math.floor((i-1)/2)*41) or px(16,64+(i-1)*pitch)
        end
        for i,row in ipairs(rows) do row.b.Position=px(portrait and 23 or 232,(portrait and 270 or 64)+66*(i-1)) end
        withdraw.Position=portrait and px(78,483) or px(408,52)
        tip.Position=portrait and px(286,530) or px(422,292)
        tip.Size=portrait and px(119,150) or px(236,83)
        for i,c in ipairs(grids[2]) do
            c.node.Position=px((portrait and 19 or 420)+(i-1)%4*64,(portrait and 519 or 91)+math.floor((i-1)/4)*64)
        end
        for _,page in pairs(pages) do
            page.frame.Size=px(page.width,page.height)
            page.leave.Position=px(page.width-55,6)
            page.title.Size=px(page.width-94,52)
            page.size=math.max(.2,math.min(1.18,(width-26)/page.width,(height-22)/page.height))
            page.zoom.Scale=page.size
        end
        local free=ui.mobile and not portrait and math.max(width-265,width*.55) or width-25
        dockScale.Scale=math.max(.38,math.min(1.12,free/484,height/345))
        dock.Position=at(.5,0,1,portrait and -146 or -15)
        levelScale.Scale=math.clamp(height/430,.72,1)
        launchScale.Scale=math.clamp(height/430,.76,1.08)
        craftBtn.Position=px(portrait and 278 or 288,10)
    end
    screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    resize()
    function panel:refresh()
        if self.mode=="menu" then showGroup(self.group)
        elseif self.mode=="craft" then draw()
        elseif self.mode=="chest" then
            pager.Visible=#ui.bag>M.slots
            if not pager.Visible then second=false end
            pageLabel.Text=second and "‹ 2/2" or "1/2 ›"
            for j,grid in ipairs(grids) do
                local inventory=j==1 and ui.bag or self.slots
                for i,c in ipairs(grid) do
                    c.node.Visible=i<=#inventory and (j==2 or (i>M.slots)==second)
                    local slot=inventory[i]
                    c.set(slot and slot.k or nil)
                    c.label.Text=slot and slot.k~="Hook" and tostring(slot.n) or ""
                end
            end
        end
    end
    function panel:modeTo(mode,k)
        local previous=pages[self.mode]
        self.mode=mode
        if mode~="craft" then clearModel() end
        ui:lock(mode~="idle")
        local page=pages[mode]
        shade.Visible=page~=nil or previous~=nil
        for _,v in pairs(pages) do v.frame.Visible=v==page or (not page and v==previous) end
        if mode~="menu" then for _,row in ipairs(rows) do thumbnail(row,nil) end end
        if page then
            page.zoom.Scale=page.size*.92
            tween(page.zoom,.14,{Scale=page.size})
        elseif previous then
            tween(previous.zoom,.09,{Scale=previous.size*.93})
            task.delay(.09,function() if not pages[self.mode] then shade.Visible=false end end)
        end
        dock.Visible=mode=="place" or mode=="remove"
        cross.Visible=dock.Visible and ui.mobile
        spin.Visible=mode=="place"
        levels.Visible=mode=="place" and not B.durability[k] and k~="Net"
        confirmTitle.Text=mode=="remove" and "Remover" or "Colocar"
        confirmFill.BackgroundColor3=mode=="remove" and red or aqua
        confirmTitle.TextColor3=mode=="remove" and cream or ink
        launch.Visible=mode=="idle" and not ui.open
        self:refresh()
    end
    function panel:hint(msg,color,h)
        status.Text=msg
        status.TextColor3=color
        level.Text=h==0 and "Base" or "Piso "..h
    end
    ui.onToggle=function(open) launch.Visible=not open and not ui.block end
    panel:modeTo("idle")
    return panel
end
