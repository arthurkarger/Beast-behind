-- One responsive window for gear, daily objectives and the visiting trader.
local Rep=game:GetService("ReplicatedStorage")
local Armor=require(Rep:WaitForChild("ArmorView"))
return function(ui,remote,M,B,player,actions)
    local w=ui.widgets
    local px,at,mid=UDim2.fromOffset,UDim2.new,Vector2.new(.5,.5)
    local hex=Color3.fromHex
    local ink,navy,sea,cream,gold,aqua=hex("13253B"),hex("103753"),hex("17557B"),hex("FFF9E9"),hex("FFCA40"),hex("39E4D4")
    local muted=hex("B2DEED")
    local page: {[string]: any}={selected=1,gear={},counts={},day=1}
    local function button(host,name,title,x,y,width,h,color,fn)
        local node,face=w.input(host,name,px(x,y),width,h)
        w.edge(face,2,11,2)
        local pad=w.box(face,"Pad",px(0,0),px(width,h),color,11)
        local l=w.text(face,"Title",title,2,0,width-4,h,16,ink)
        node.Activated:Connect(fn)
        return node,l,pad,face
    end
    local function line(host,key,x,y,width,h,size,tone)
        local l=w.text(host,key,"",x,y,width,h,size,tone)
        l.TextXAlignment=Enum.TextXAlignment.Left
        l.TextWrapped=true
        return l
    end
    local launch=button(ui.screen,"Journal","",11,8,95,40,navy,function() actions.book("orders") end)
    local scale=w.scaled(launch)
    w.picture(launch,3,2,36,"Chart")
    w.text(launch,"Caption",ui.mobile and "Diário" or "Diário J",36,0,57,40,15,cream)
    local shade=w.box(ui.screen,"CrewBook",px(0,0),at(1,0,1,0),ink)
    shade.BackgroundTransparency=.39
    shade.Active,shade.ZIndex,shade.Visible=true,9,false
    local window=w.box(shade,"Page",at(.5,0,.5,0),px(554,396),navy,18)
    window.AnchorPoint=mid
    w.make("UIStroke",window,{Color=sea,Thickness=3})
    local zoom=w.scaled(window)
    local function tab(name,label,x,width)
        return button(window,name,label,x,12,width,40,gold,function() actions.book(name) end)
    end
    local _,gearLabel,gearFill=tab("gear","Armaduras",14,124)
    local _,ordersLabel,ordersFill=tab("orders","Missões",148,107)
    local leave=button(window,"Close","×",495,12,43,40,hex("FF8062"),actions.close)
    local wallet=line(window,"Wallet",266,12,218,40,17,gold)
    wallet.TextXAlignment=Enum.TextXAlignment.Right
    local gear=w.box(window,"Equipment",px(0,62),px(554,327))
    local orders=w.box(window,"Missions",px(0,62),px(554,327))
    local market=w.box(window,"Trade",px(0,62),px(554,327))
    local tabs,slots,quests,deals={},{},{},{}
    local preview=w.make("ViewportFrame",gear,{Name="Preview",Position=px(14,49),Size=px(149,193),
        BackgroundColor3=ink,Ambient=hex("BCC9E9"),LightColor=cream,LightDirection=Vector3.new(.2,-.8,.74)})
    w.make("UICorner",preview,{CornerRadius=UDim.new(0,14)})
    local cam=w.make("Camera",preview,{FieldOfView=37,CFrame=CFrame.lookAt(Vector3.new(3,1.55,-10.7),Vector3.new(0,-.2,0))})
    preview.CurrentCamera=cam
    local rarity=w.text(gear,"Rarity","",10,244,159,23,16,aqua)
    local guard=w.text(gear,"Defense","",10,267,159,27,18,cream)
    local how=line(gear,"Source",15,293,531,29,15,muted)
    local function materials(cost: {[string]: number})
        local need={}
        for k,n in pairs(cost) do
            local name=({Tooth="Dente",Hide="Couro",Coral="Coral"})[k] or M.items[k].name
            table.insert(need,name.." "..B.total(ui.bag,k).."/"..n)
        end
        table.sort(need)
        return table.concat(need,"  ·  ")
    end
    local function style(row,active)
        row.fill.BackgroundColor3=active and gold or sea
        row.label.TextColor3=active and ink or cream
    end
    for i,set in ipairs(M.armors) do
        local node,l,pad,face=button(gear,"Set"..i,set.name,14+(i-1)*177,0,169,37,sea,function()
            page.selected=i
            page.refresh()
        end)
        tabs[i]={label=l,fill=pad,node=node,face=face}
    end
    for i=1,3 do
        local row=w.box(gear,"Slot"..i,px(173,49+82*(i-1)),px(366,76),ink,12)
        local cell={row=row,icon=w.picture(row,4,13,48),name=line(row,"Name",56,3,200,25,16,cream),
            worn=line(row,"Equipped",56,25,200,19,14,aqua),cost=line(row,"Cost",12,47,345,26,14,muted)}
        local _,label,fill=button(row,"Action","",259,8,98,36,aqua,function()
            if cell.op=="craft" then remote:FireServer("craft",cell.key)
            else remote:FireServer("wear",cell.key,cell.op=="remove") end
        end)
        cell.label,cell.fill=label,fill
        slots[i]=cell
    end
    local dayTitle=line(orders,"Today",18,0,520,27,18,cream)
    for i,key in ipairs(M.orderKeys) do
        local q=M.orders[key]
        local row=w.box(orders,key,px(14,33+67*(i-1)),px(526,60),ink,13)
        w.picture(row,6,5,49,q.icon)
        local title=line(row,"Task",63,2,333,38,16,cream)
        title.Text=q.title
        local rail=w.box(row,"Track",px(63,42),px(326,8),sea,4)
        local fill=w.box(rail,"Progress",px(0,0),px(0,8),aqua,4)
        quests[key]={row=row,title=title,rail=rail,bar=fill,progress=w.text(row,"Count","",389,4,49,48,16,muted),
            reward=w.text(row,"Coins","+"..q.coins,437,4,84,48,18,gold)}
    end
    local footer=w.text(orders,"Reset","Crédito automático  •  Novas missões a cada amanhecer",5,301,544,24,15,muted)
    local tradeTitle=line(market,"Trader",17,0,521,28,17,gold)
    tradeTitle.Text="Mercador do mar   •   Uma troca por oferta e por pessoa"
    for i,offer in ipairs(M.trades) do
        local row=w.box(market,"Offer"..i,px(14,33+(i-1)*59),px(526,53),ink,11)
        w.picture(row,6,3,46,offer.icon)
        line(row,"Goods",60,1,342,24,17,cream).Text=offer.name
        local buy,label,pad=button(row,"Buy","Trocar",417,7,100,38,aqua,function()
            remote:FireServer("trade",page.visitDay,i)
        end)
        deals[i]={row=row,buy=buy,label=label,pad=pad,cost=line(row,"Cost",60,22,350,29,14,muted)}
    end
    local function coins()
        wallet.Text=tostring(player:GetAttribute("Log_coins") or page.localCoins or 0).." moedas"
    end
    player:GetAttributeChangedSignal("Log_coins"):Connect(coins)
    function page.refresh()
        if not page.mode then return end
        coins()
        if page.mode=="gear" then
            local set=M.armors[page.selected]
            if page.display~=set then
                if page.model then page.model:Destroy() end
                page.model=Armor.preview(preview,set)
                page.display=set
            end
            for i,tab in ipairs(tabs) do style(tab,i==page.selected) end
            rarity.Text,rarity.TextColor3=set.rarity,hex(set.tone)
            guard.Text="Defesa atual "..M.guard(page.gear).."%"
            how.Text=({"Bancada avançada  •  Funda minério no forno.",
                "Bancada avançada  •  Busque coral nos baús das grutas.",
                "Bancada avançada  •  Derrote o Megalodon a partir do dia 18."})[page.selected]
            for i,d in ipairs(set) do
                local key=d[1]
                local row,old=slots[i],page.gear[i]
                row.key=key
                row.icon(key)
                row.name.Text=M.armorSlots[i].."   +"..d[2].."%"
                row.worn.Text=old and ("Em uso • "..M.items[old].set) or "Espaço livre"
                row.cost.Text=materials(d[3])
                row.op=old==key and "remove" or B.total(ui.bag,key)>0 and "wear" or "craft"
                row.label.Text=({remove="Tirar",wear=old and "Trocar" or "Equipar",craft="Fabricar"})[row.op]
                row.fill.BackgroundColor3=row.op=="remove" and gold or aqua
                row.cost.TextColor3=B.canPay(ui.bag,d[3]) and aqua or muted
            end
        elseif page.mode=="orders" then
            dayTitle.Text="Dia "..page.day.."   •   Missões da tripulação"
            for key,r in pairs(quests) do
                local q=M.orders[key]
                local n=page.counts[key] or 0
                r.bar.Size=at(n/q.goal,0,1,0)
                r.progress.Text=n.."/"..q.goal
                r.reward.Text=n==q.goal and "Pago" or "+"..q.coins
                r.reward.TextColor3=n==q.goal and aqua or gold
            end
        elseif page.mode=="market" then
            for i,r in ipairs(deals) do
                local cost=M.trades[i].cost
                r.cost.Text=materials(cost)
                r.cost.TextColor3=B.canPay(ui.bag,cost) and aqua or muted
                r.label.Text=page.bought[i] and "Esgotado" or "Trocar"
                r.pad.BackgroundColor3=page.bought[i] and muted or aqua
            end
        end
    end
    local resize
    function page.show(mode)
        page.mode=mode
        resize()
        shade.Visible=mode~=nil
        gear.Visible,orders.Visible,market.Visible=mode=="gear",mode=="orders",mode=="market"
        style({fill=gearFill,label=gearLabel},gear.Visible)
        style({fill=ordersFill,label=ordersLabel},orders.Visible)
        if not gear.Visible and page.model then
            page.model:Destroy()
            page.model,page.display=nil,nil
        end
        page.refresh()
    end
    function page.message(op,a,b,c)
        if op=="gear" then page.gear=a
        elseif op=="orders" then page.day,page.counts,page.localCoins=a,b,c
        elseif op=="market" and b and b.Parent then
            page.visitDay,page.point,page.bought=a,b,c
            if page.mode~="market" then actions.book("market") end
        elseif op~="bag" then return end
        page.refresh()
    end
    function page.tick(root)
        launch.Visible=not ui.open and not ui.block and ui.bag~=nil
        if page.mode=="market" and (not root or not page.point.Parent or (root.Position-page.point.Position).Magnitude>9) then
            actions.close()
        end
    end
    resize=function()
        local size=ui.screen.AbsoluteSize
        local narrow=size.X<520 and size.Y>size.X
        local width,height=narrow and 394 or 554,narrow and 592 or 396
        if narrow and page.mode~="gear" then height=449 end
        window.Size=px(width,height)
        zoom.Scale=math.max(.15,math.min(1.18,(size.X-16)/width,(size.Y-14)/height))
        leave.Position=px(width-59,12)
        wallet.Position=narrow and px(252,12) or px(266,12)
        wallet.Size=px(narrow and 77 or 218,40)
        wallet.TextSize=narrow and 14 or 17
        for i,tab in ipairs(tabs) do
            local step=narrow and 124 or 177
            tab.node.Position=px(14+(i-1)*step,0)
            local bounds=px(step-8,37)
            tab.node.Size,tab.face.Size,tab.fill.Size=bounds,bounds,bounds
            tab.label.Size=px(step-12,37)
        end
        for i,r in ipairs(slots) do
            r.row.Position=narrow and px(14,228+(i-1)*82) or px(173,49+(i-1)*82)
        end
        rarity.Position=narrow and px(184,85) or px(10,244)
        guard.Position=narrow and px(184,120) or px(10,267)
        preview.Size=narrow and px(149,166) or px(149,193)
        how.Position=narrow and px(17,471) or px(15,293)
        how.Size=narrow and px(360,49) or px(531,29)
        dayTitle.Size=px(width-35,27)
        for key,r in pairs(quests) do
            r.row.Size=px(width-28,60)
            r.title.Size=px(width-206,38)
            r.title.TextSize=narrow and 14 or 16
            r.rail.Size=px(width-216,8)
            r.progress.Position=px(width-157,4)
            r.reward.Position=px(width-110,4)
        end
        footer.Size=px(width-10,narrow and 53 or 24)
        footer.TextWrapped=true
        tradeTitle.Size=px(width-30,narrow and 43 or 28)
        for i,r in ipairs(deals) do
            r.row.Position=px(14,(narrow and 51 or 33)+(i-1)*(narrow and 64 or 59))
            r.row.Size=px(width-28,narrow and 60 or 53)
            r.buy.Position=px(width-137,narrow and 11 or 7)
            r.cost.Size=px(width-205,narrow and 36 or 29)
            r.cost.TextSize=narrow and 13 or 14
        end
        scale.Scale=math.clamp(math.min(size.X/440,size.Y/345),.74,1.06)
    end
    ui.screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    resize()
    return page
end
