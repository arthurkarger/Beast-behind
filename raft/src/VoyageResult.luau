-- Client presentation only. Server decides the run result and restart.
return function(ui,remote,player,view)
    local w=ui.widgets
    local px,at,mid=UDim2.fromOffset,UDim2.new,Vector2.new(.5,.5)
    local color=Color3.fromHex
    local ink,cream,aqua,gold=color("13253B"),color("FFF9E9"),color("39E4D4"),color("FFCA40")
    local R={blocked=false}
    local screen=w.make("ScreenGui",player:WaitForChild("PlayerGui"),{
        Name="RunResult",DisplayOrder=45,ResetOnSpawn=false,ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets,
        ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
    local function notice(name,y,width,c)
        local box=w.box(screen,name,at(.5,0,0,y),px(width,34),ink,17)
        box.AnchorPoint=mid
        box.Visible=false
        local text=w.text(box,"Text","",4,0,width-8,34,16,c)
        local seq=0
        return function(msg,time)
            seq=seq+1
            local token=seq
            text.Text=msg
            box.Visible=true
            task.delay(time,function() if token==seq then box.Visible=false end end)
        end
    end
    local intro=notice("PersonalBest",65,241,aqua)
    local shade=w.box(screen,"Shade",px(0,0),at(1,0,1,0),ink)
    shade.BackgroundTransparency=.45
    shade.Active=true
    shade.Visible=false
    local card=w.box(shade,"Outcome",at(.5,0,.5,0),px(340,234),ink,22)
    card.AnchorPoint=mid
    local scale=w.scaled(card)
    local function resize()
        scale.Scale=math.clamp(math.min((screen.AbsoluteSize.X-18)/340,(screen.AbsoluteSize.Y-18)/card.Size.Y.Offset),.5,1.1)
    end
    screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    resize()
    local title=w.text(card,"Title","",0,14,340,40,28,cream)
    local days=w.text(card,"Days","",0,59,340,36,23,gold)
    local best=w.text(card,"Best","",0,98,340,34,18,cream)
    local status=w.text(card,"Status","",0,129,340,21,13,gold)
    local restart,face=w.input(card,"Restart",px(24,158),292,52)
    w.box(face,"Button",px(0,0),px(292,52),aqua,14)
    w.text(face,"New","Nova partida",0,0,292,52,22,ink)
    restart.Activated:Connect(function() if restart.Visible then remote:FireServer("restart") end end)
    local waitLabel=w.text(card,"Help","Um aliado pode usar uma bandagem.",12,151,316,63,17,aqua)
    waitLabel.TextWrapped=true
    local rep=game:GetService("ReplicatedStorage")
    local revive,front=w.input(card,"Revive",px(24,157),292,45)
    w.box(front,"Button",px(0,0),px(292,45),gold,13)
    local caption=w.text(front,"Label","Usar resgate",0,0,292,45,17,ink)
    local market=game:GetService("MarketplaceService")
    local account=rep:FindFirstChild("HarborAccount")
    local deck=workspace:WaitForChild("Raft"):WaitForChild("Deck")
    local downOnly,busy,price=false,false,nil
    local function offer()
        local count=player:GetAttribute("Log_credits") or 0
        local deadline=player:GetAttribute("RescueUntil")
        local remaining=deadline and math.ceil(deadline-workspace:GetServerTimeNow())
        local valid=downOnly and not player:GetAttribute("Returning") and (deck:GetAttribute("Integrity") or 100)>0
            and player:GetAttribute("HasLogbook") and (not remaining or remaining>0)
        revive.Visible=valid==true and (count>0 or price~=nil)
        caption.Text=busy and "Aguardando Roblox…" or count>0 and "Usar resgate  •  "..count or "Reviver  •  "..tostring(price).." Robux"
        waitLabel.Text=remaining and ("Último resgate  •  "..math.max(0,remaining).." s") or "Um aliado pode usar uma bandagem."
        card.Size=px(340,revive.Visible and 288 or 234)
        restart.Position=px(24,revive.Visible and 210 or 158)
        waitLabel.Position=px(12,revive.Visible and 264 or 211)
        resize()
    end
    local function lookup()
        local id=rep:GetAttribute("ReviveId")
        if not id then price=nil offer() return end
        local book=require(rep:WaitForChild("Logbook"))
        for attempt=1,3 do
            local ok,info=pcall(function() return market:GetProductInfoAsync(id,Enum.InfoType.Product) end)
            if ok and book.offer("Revive",id,info) then price=info.PriceInRobux offer() return end
            task.wait(attempt)
        end
    end
    for _,key in ipairs({"Log_credits","RescueUntil","Returning","HasLogbook"}) do
        player:GetAttributeChangedSignal(key):Connect(offer)
    end
    deck:GetAttributeChangedSignal("Integrity"):Connect(offer)
    rep:GetAttributeChangedSignal("ReviveId"):Connect(lookup)
    task.spawn(lookup)
    task.spawn(function()
        account=rep:WaitForChild("HarborAccount",30)
        if not account then return end
        account.OnClientEvent:Connect(function(op,id,death)
            if op~="prompt" or not busy or not revive.Visible or player:GetAttribute("Knockdown")~=death
                or id~=rep:GetAttribute("ReviveId") then return end
            local ok=pcall(function() market:PromptProductPurchase(player,id) end)
            if not ok then busy=false offer() end
        end)
        while screen.Parent and task.wait(.5) do
            if downOnly and player:GetAttribute("RescueUntil") then offer() end
        end
    end)
    market.PromptProductPurchaseFinished:Connect(function(uid,id,purchased)
        if uid==player.UserId and id==rep:GetAttribute("ReviveId") then
            if not purchased then busy=false offer() end
        end
    end)
    local requestId=0
    revive.Activated:Connect(function()
        if not downOnly or busy or not account or not revive.Visible then return end
        busy=true
        requestId+=1
        local token=requestId
        offer()
        account:FireServer((player:GetAttribute("Log_credits") or 0)>0 and "revive" or "buyRevive")
        task.delay(10,function() if token==requestId then busy=false offer() end end)
    end)
    local shown=false
    function R.show(n,high,over,down,saved)
        local blocked=over or down
        if not blocked and (not shown or R.blocked or n==0) then
            intro("Recorde   •   "..high..(high==1 and " dia" or " dias"),4)
            shown=true
        end
        R.blocked=blocked
        shade.Visible=blocked
        ui.screen.Enabled=not blocked and not player:GetAttribute("TravelCamera")
        title.Text=over and "Fim da viagem" or "À espera de ajuda"
        days.Text=n..(n==1 and " dia sobrevivido" or " dias sobrevividos")
        best.Text="Recorde pessoal   •   "..high..(high==1 and " dia" or " dias")
        status.Text=saved and "" or "Recorde local • gravação não confirmada"
        restart.Visible=over
        waitLabel.Visible=not over
        if downOnly and not blocked then intro("De volta à jangada",3) end
        if not down or over then busy=false end
        downOnly=down and not over
        offer()
    end
    return R
end
