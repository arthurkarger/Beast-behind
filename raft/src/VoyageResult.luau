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
    local downOnly=false
    local function offer()
        local count=player:GetAttribute("Log_credits") or 0
        revive.Visible=downOnly and (count>0 or rep:GetAttribute("ReviveId")~=nil)
        caption.Text=count>0 and "Usar resgate  •  "..count or "Comprar resgate"
        card.Size=px(340,revive.Visible and 288 or 234)
        restart.Position=px(24,revive.Visible and 210 or 158)
        waitLabel.Position=px(12,revive.Visible and 264 or 211)
        resize()
    end
    player:GetAttributeChangedSignal("Log_credits"):Connect(offer)
    rep:GetAttributeChangedSignal("ReviveId"):Connect(offer)
    revive.Activated:Connect(function()
        if not downOnly then return end
        if (player:GetAttribute("Log_credits") or 0)>0 then
            rep:WaitForChild("HarborAccount"):FireServer("revive")
        elseif rep:GetAttribute("ReviveId") then
            game:GetService("MarketplaceService"):PromptProductPurchase(player,rep:GetAttribute("ReviveId"))
        end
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
        downOnly=down and not over
        offer()
    end
    return R
end
