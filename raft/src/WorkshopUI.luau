-- Reuse the 0.2.1 backpack palette, safe insets, press response and icon pool.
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
    local craftBtn=button(ui.pack,"Craft","Fabricar",235,10,135,39,gold,actions.craft,19)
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
        craft=window("CraftRope","Fabricar",382,496),chest=window("SharedChest","Baú compartilhado",690,424)}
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
    local card=box(craft,"Recipe",px(16,70),px(350,154),ink,16)
    picture(card,9,18,105,"Rope")
    text(card,"Item","Corda",115,13,208,40,27)
    local fiberCount=text(card,"FiberCount","",119,60,209,34,21,aqua)
    picture(card,125,59,34,"Leaf")
    text(card,"Cost","2 fibras por corda",116,102,211,33,17)
    local count=text(craft,"Quantity","1",90,244,80,55,26)
    local function quantity(n)
        local available=B.total(ui.bag,"Leaf")
        panel.n=math.clamp(n,1,math.max(1,math.floor(available/2)))
        local ok=available>=2*panel.n
        count.Text=tostring(panel.n)
        fiberCount.Text=available.." / "..(2*panel.n)
        fiberCount.TextColor3=ok and aqua or gold
        panel.craftFill.BackgroundColor3=ok and aqua or blue
        panel.craftTitle.TextColor3=ok and ink or cream
        panel.craftTitle.Text=ok and ("Fabricar "..panel.n..(panel.n==1 and " corda" or " cordas")) or "Faltam fibras"
    end
    button(craft,"Minus","−",18,244,64,55,blue,function() quantity(panel.n-1) end,26)
    button(craft,"Plus","+",178,244,64,55,blue,function() quantity(panel.n+1) end,26)
    button(craft,"Max","Máx.",255,244,108,55,blue,function() quantity(750) end,19)
    local _,craftTitle,craftFill=button(craft,"Make","Fabricar",18,318,345,68,aqua,function()
        if B.total(ui.bag,"Leaf")>=panel.n*2 then remote:FireServer("craft",panel.n) else ui:note("Colete folhas para obter fibras") end
    end,23)
    panel.craftTitle,panel.craftFill=craftTitle,craftFill
    local index=1
    local _,_,_,rodFace=button(craft,"Rod","",65,400,252,76,sea,function()
        remote:FireServer("craft",M.recipeList[index])
    end)
    local pictureOf=picture(rodFace,3,13,48,"Rod")
    local itemTitle=text(rodFace,"Title","",49,4,196,32,17,gold)
    local price=text(rodFace,"Cost","",47,34,198,34,15,cream)
    price.TextWrapped=true
    local function recipe(step)
        index=(index+step-1)%#M.recipeList+1
        local key=M.recipeList[index]
        pictureOf(key)
        itemTitle.Text=M.items[key].name
        local costs={}
        for _,k in ipairs({"Wood","Plastic","Scrap","Leaf","Rope","Iron","Copper","Glass","Tooth","Hide"}) do
            local n=M.recipes[key][k]
            if n then costs[#costs+1]=n.." "..M.items[k].name end
        end
        price.Text=table.concat(costs," + ")
    end
    button(craft,"Previous","‹",13,400,45,76,blue,function() recipe(-1) end,30)
    button(craft,"Next","›",324,400,45,76,blue,function() recipe(1) end,30)
    recipe(0)
    local chest=pages.chest.frame
    local deposit= text(chest,"Deposit","Mochila   •   Depositar",14,52,382,31,20,aqua)
    local withdraw=text(chest,"Withdraw","Baú   •   Retirar",408,52,264,31,20,gold)
    local tip=text(chest,"Help","Escolha uma pilha para transferir de uma vez.",422,292,236,83,18)
    tip.TextWrapped=true
    local grids={}
    for _,inBag in ipairs({true,false}) do
        local n=inBag and M.slots or B.storage
        local cols=inBag and 6 or 4
        local grid={}
        grids[inBag and 1 or 2]=grid
        for i=1,n do
            local b,face=input(chest,(inBag and "Pack" or "Store")..i,
                px((inBag and 19 or 420)+(i-1)%cols*64,91+math.floor((i-1)/cols)*64),57,57)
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
        local portrait=height>width and width<525
        pages.menu.width,pages.menu.height=portrait and 444 or 646,portrait and 573 or 406
        pages.chest.width,pages.chest.height=portrait and 420 or 690,portrait and 666 or 424
        remove.Position=px(pages.menu.width-217,10)
        for i,tab in ipairs(tabs) do
            tab.node.Position=portrait and px(16+(i-1)%2*210,64+math.floor((i-1)/2)*55) or px(16,64+(i-1)*55)
        end
        for i,row in ipairs(rows) do row.b.Position=px(portrait and 23 or 232,(portrait and 232 or 64)+66*(i-1)) end
        withdraw.Position=portrait and px(78,419) or px(408,52)
        tip.Position=portrait and px(286,466) or px(422,292)
        tip.Size=portrait and px(119,150) or px(236,83)
        for i,c in ipairs(grids[2]) do
            c.node.Position=px((portrait and 19 or 420)+(i-1)%4*64,(portrait and 455 or 91)+math.floor((i-1)/4)*64)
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
        craftBtn.Position=px(portrait and 224 or 248,10)
    end
    screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    resize()
    function panel:refresh()
        if self.mode=="menu" then showGroup(self.group)
        elseif self.mode=="craft" then quantity(self.n)
        elseif self.mode=="chest" then
            for j,grid in ipairs(grids) do
                local inventory=j==1 and ui.bag or self.slots
                for i,c in ipairs(grid) do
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
