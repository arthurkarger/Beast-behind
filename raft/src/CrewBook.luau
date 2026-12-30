-- Session discoveries are cosmetic. The trader still requires a nearby shop.
return function(ui,remote,M,B,player,actions)
    local w=ui.widgets
    local px,at,mid=UDim2.fromOffset,UDim2.new,Vector2.new(.5,.5)
    local hex=Color3.fromHex
    local ink,navy,sea,cream,gold,aqua=hex("13253B"),hex("103753"),hex("17557B"),hex("FFF9E9"),hex("FFCA40"),hex("39E4D4")
    local muted=hex("B2DEED")
    local page: {[string]: any}={seen={},counts={},day=1}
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
    local _,seenLabel,seenFill=tab("discoveries","Descobertas",130,126)
    local _,ordersLabel,ordersFill=tab("orders","Missões",14,107)
    local leave=button(window,"Close","×",495,12,43,40,hex("FF8062"),actions.close)
    local wallet=line(window,"Wallet",266,12,218,40,17,gold)
    wallet.TextXAlignment=Enum.TextXAlignment.Right
    local seen=w.box(window,"Finds",px(0,62),px(554,327))
    local orders=w.box(window,"Missions",px(0,62),px(554,327))
    local market=w.box(window,"Trade",px(0,62),px(554,327))
    local quests,deals={},{}
    local logTitle=line(seen,"Species",15,0,360,30,17,aqua)
    local fish={}
    for _,group in ipairs(M.schools) do
        for j=3,#group do
            local k=group[j]
            local cell=w.box(seen,k,px(0,0),px(168,48),ink,10)
            table.insert(fish,{key=k,cell=cell,icon=w.picture(cell,2,3,42),
                name=line(cell,"Name",46,1,118,46,15,cream)})
        end
    end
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
        if page.mode=="discoveries" then
            local n=0
            for _,f in ipairs(fish) do
                local found=page.seen[f.key]
                if found then n+=1 end
                f.icon(found and f.key or nil)
                f.name.Text=found and M.items[f.key].name or "?"
                f.name.TextColor3=found and cream or muted
            end
            logTitle.Text="Peixes na mochila nesta sessão    "..n.." / "..#fish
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
                local cost,sale=M.price(page.visitDay,i)
                r.cost.Text=(sale and "Oferta  •  " or "")..materials(cost)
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
        seen.Visible,orders.Visible,market.Visible=mode=="discoveries",mode=="orders",mode=="market"
        style({fill=seenFill,label=seenLabel},seen.Visible)
        style({fill=ordersFill,label=ordersLabel},orders.Visible)
        page.refresh()
    end
    function page.message(op,a,b,c)
        if op=="bag" then
            for _,slot in ipairs(a or ui.bag or {}) do
                if slot and M.species[slot.k] then page.seen[slot.k]=true end
            end
        elseif op=="orders" then page.day,page.counts,page.localCoins=a,b,c
        elseif op=="market" and b and b.Parent then
            page.visitDay,page.point,page.bought=a,b,c
            if page.mode~="market" then actions.book("market") end
        else return end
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
        local width,height=narrow and 394 or 554,narrow and 449 or 396
        if page.mode=="discoveries" then height=110+math.ceil(#fish/(narrow and 2 or 3))*54 end
        window.Size=px(width,height)
        zoom.Scale=math.max(.15,math.min(1.18,(size.X-16)/width,(size.Y-14)/height))
        leave.Position=px(width-59,12)
        wallet.Position=narrow and px(252,12) or px(266,12)
        wallet.Size=px(narrow and 77 or 218,40)
        wallet.TextSize=narrow and 14 or 17
        for i,f in ipairs(fish) do
            local cols=narrow and 2 or 3
            f.cell.Position=px(15+(i-1)%cols*(narrow and 185 or 177),35+math.floor((i-1)/cols)*54)
        end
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
