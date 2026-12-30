-- One pooled screen-space action for shore, structures and drifting items.
-- Never scale the badge by world distance or camera zoom.
return function(ui,remote,M,view,build,player)
    local tags=game:GetService("CollectionService")
    local UIS=game:GetService("UserInputService")
    local w=ui.widgets
    local px,at,v=UDim2.fromOffset,UDim2.new,Vector2.new
    local col=Color3.fromHex
    local ink,cream,teal,gold=col("13253B"),col("FFF9E9"),col("39E4D4"),col("FFCA40")
    local screen=ui.screen
    local H={}
    local meters=w.box(screen,"Vitals",px(14,14),px(145,92))
    local zoom=w.scaled(meters)
    local warning=col("AC342F")
    local gauges={}
    for i,key in ipairs({"Health","Hunger","Water"}) do
        local y=31*(i-1)
        local track=w.box(meters,key,px(11,y+5),px(125,21),ink,11)
        local color=col(({"FF5966","FFAB36","35CEFF"})[i])
        local fill=w.box(track,"Amount",px(4,4),px(117,13),color,7)
        w.box(fill,"Shine",px(2,1),at(1,-4,0,3),cream,2).BackgroundTransparency=.6
        w.picture(meters,0,y-1,31,key)
        local n=w.text(track,"Value","100",20,0,100,21,14,cream,1.6)
        gauges[i]={fill=fill,value=n,track=track,color=color}
    end
    local function show(i,amount)
        local g=gauges[i]
        amount=math.clamp(math.ceil(amount),0,100)
        if g.last==amount then return end
        if i>1 and amount<=20 and (not g.last or g.last>20) then
            view.chime()
            ui:note(i==2 and "Coma algo logo" or "Beba água logo")
        end
        g.last=amount
        g.value.Text=tostring(amount)
        g.fill.Visible=amount>0
        w.tween(g.fill,.23,{Size=px(math.max(6,amount*1.17),13)})
    end
    function H.vitals(food,water)
        show(2,food)
        show(3,water)
    end
    local deck=M.deck
    local air=w.box(meters,"Air",px(11,97),px(125,21),ink,11)
    local oxygen=w.box(air,"Fill",px(4,4),px(117,13),teal,7)
    local airLabel=w.text(air,"Time","",0,0,125,21,14,cream,1.6)
    local hull=w.box(meters,"Hull",px(11,122),px(125,21),ink,11)
    local wood=w.box(hull,"Fill",px(4,4),px(117,13),gold,7)
    local hullLabel=w.text(hull,"Value","",0,0,125,21,14,cream,1.6)
    air.Visible=false
    local low=false
    function H.air(n,capacity)
        air.Visible=n<capacity
        if n<=7 and not low then ui:note("Suba para respirar!") view.chime() end
        low=n<=7
        oxygen.BackgroundColor3=low and warning or teal
        oxygen.Visible=n>0
        airLabel.Text="O₂  "..n.." s"
        w.tween(oxygen,.23,{Size=px(math.max(6,n*117/capacity),13)})
    end
    local function integrity()
        local n=deck:GetAttribute("Integrity") or 100
        hull.Visible=n<100
        wood.BackgroundColor3=n<=35 and warning or gold
        hullLabel.Text="Casco  "..n.."%"
        w.tween(wood,.23,{Size=px(math.max(6,n*1.17),13)})
        if n<=35 then ui:note("Repare o centro da jangada com o martelo!") end
    end
    deck:GetAttributeChangedSignal("Integrity"):Connect(integrity)
    integrity()
    local marker,face,pulse=w.input(screen,"Context",px(0,0),116,48)
    marker.AnchorPoint=v(.5,.5)
    marker.Visible=false
    local badge=w.box(face,"Badge",px(0,10),px(116,28),ink,14)
    local label=w.text(badge,"Action","",26,0,86,28,14,cream)
    local key=w.box(badge,"Key",px(3,3),px(22,22),teal,11)
    if ui.mobile then w.picture(key,1,1,20,"Take")
    else w.text(key,"Keycode","E",0,0,22,22,15,ink) end
    local function panel(name,x,y,width,height)
        local root=w.box(screen,name,at(x,0,y,0),px(width,height),ink,14)
        root.AnchorPoint=v(.5,.5)
        root.Visible=false
        return root,w.scaled(root)
    end
    local bite,biteScale=panel("Strike",.5,.4,166,44)
    local message=w.text(bite,"Title","Puxe agora!",18,2,144,36,19,cream)
    local bang=w.text(bite,"Alert","!",4,-12,34,55,44,gold,3)
    local timeout=w.box(bite,"Time",px(10,37),px(146,4),gold,2)
    local cue
    function H.bite(start,atTime)
        cue=atTime
        if ui.mobile then
            pcall(function()
                local h=Instance.new("HapticEffect")
                h.Type=Enum.HapticEffectType.UIClick
                h.Parent=workspace
                game:GetService("Debris"):AddItem(h,1)
                h:Play()
            end)
        end
    end
    local power,powerScale=panel("RodPower",.64,.45,28,158)
    w.box(power,"Perfect",px(5,5),px(18,12),teal,4)
    local force=w.box(power,"Power",px(6,153),px(16,4),gold,5)
    force.AnchorPoint=v(0,1)
    local strength=w.text(power,"Value","",-34,159,96,25,18,cream,2)
    local bar,barScale=panel("Reeling",.5,.65,296,82)
    local help=w.text(bar,"Guide","Segure →    Solte ←",0,2,296,23,16,cream)
    local track=w.box(bar,"Track",px(13,29),px(270,28),col("23547C"),10)
    local zone=w.box(track,"Safe",px(0,0),px(74,28),teal,9)
    local _,fish=w.picture(track,0,-4,36,"Sardine")
    local goal=w.box(bar,"Goal",px(13,64),px(270,8),col("325571"),4)
    local progress=w.box(goal,"Progress",px(0,0),px(60,8),gold,4)
    local card,cardScale=panel("Landed",.5,.31,258,76)
    local setFish=w.picture(card,6,6,64)
    local speciesName=w.text(card,"Species","",68,9,184,27,21,cream)
    local info=w.text(card,"Weight","",68,38,184,25,16,teal)
    local tiers={"D4EAEC","78EB87","6CCAFF","D49AFE","FFCD48"}
    local fill,fillScale=panel("RainCup",.5,.63,210,52)
    w.text(fill,"Title","Coletando chuva",0,3,210,25,17,cream)
    local trough=w.box(fill,"Track",px(12,31),px(186,10),col("325571"),5)
    local water=w.box(trough,"Water",px(0,0),px(0,10),teal,5)
    local scale=1
    local function resize()
        local size=screen.AbsoluteSize
        zoom.Scale=math.clamp(math.min(size.X/765,size.Y/445),.68,1.04)
        meters.Position=px(11,math.max(10,math.floor(size.Y*.38-46*zoom.Scale)))
        scale=math.clamp(math.min((size.X-24)/296,size.Y/440),.73,1)
        biteScale.Scale,powerScale.Scale,barScale.Scale,fillScale.Scale=scale,scale,scale,scale
        bar.Position=at(.5,0,0,math.floor(math.min(size.Y*.68,size.Y-(ui.mobile and size.X<510 and size.Y>480 and 228 or 107))))
    end
    local cursor,lastFight
    local function fishing(active,t,phase,held,pull,dt)
        local r=view.rigs[player]
        bite.Visible=active and phase=="bite" and cue~=nil or false
        if phase~="bite" then cue=nil end
        if bite.Visible then
            timeout.Size=px(146*math.clamp(1-(t-cue)/M.window,0,1),4)
            bang.Rotation=10*math.sin(21*t)
        end
        power.Visible=active and phase=="windup" or false
        if power.Visible then
            local amount=M.power(held or 0)
            force.Size=px(16,math.max(4,147*amount))
            force.BackgroundColor3=amount>=.94 and teal or gold
            strength.Text=amount>=.94 and "Perfeito!" or math.floor(100*amount).."%"
        end
        bar.Visible=active and phase=="fight" and r~=nil or false
        if bar.Visible then
            local width=M.zone(r.key)
            if r.start~=lastFight then cursor,lastFight=r.cursor,r.start end
            local age=t-r.start
            if age>0 then
                cursor=M.steer(cursor,pull,dt,width)
                cursor=cursor+(r.cursor-cursor)*math.min(1,dt*3)
            end
            local target=M.fishPos(r.key,age,r.seed)
            local tracking=not r.stalled and math.abs(target-cursor)<=width
            zone.Position=px((cursor-width)*270,0)
            zone.Size=px(width*540,28)
            zone.BackgroundColor3=tracking and teal or col("F58A57")
            fish.Position=px(target*270-18,-4)
            progress.Size=px(270*math.clamp(r.progress,0,1),8)
            help.Text=r.stalled and (pull and "Solte para voltar ←" or "Segure para puxar →") or age<0 and "Fisgou!" or "Solte ←    "..math.floor(r.progress*100).."%    → Segure"
        end
        local elapsed=r and r.landed and t-r.landed
        card.Visible=active and phase=="land" and elapsed and elapsed>.62 and elapsed<2.75 or false
        if card.Visible then
            local def=M.items[r.key]
            local tier=M.species[r.key].tier
            setFish(r.key)
            speciesName.Text=def.name
            info.Text=def.rarity.."   •   "..string.format("%.2f kg",r.kg):gsub("%.",",")
            info.TextColor3=col(tiers[tier])
            speciesName.TextColor3=tier==5 and gold or cream
            card.Rotation=tier==5 and math.sin(elapsed*9)*2 or 0
            cardScale.Scale=scale*math.clamp(math.min((elapsed-.62)*6,(2.75-elapsed)*5),.05,1)
        end
        fill.Visible=active and phase=="fill" and r~=nil or false
        if fill.Visible then water.Size=px(186*math.clamp((t-r.t)/M.fillTime,0,1),10) end
    end
    screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    resize()
    local nearby,chosen,prior,nextScan={},nil,nil,0
    local ignored={}
    local shoreNames={Mango="Manga",Coconut="Coco",Kindling="Madeira",Flax="Fibra",TideChest="Tesouro"}
    local function offer(op,id,pos,lift,text,seq)
        nearby[#nearby+1]={op=op,id=id,pos=pos,lift=lift,text=text,seq=seq}
    end
    local function scan(pos,t)
        table.clear(nearby)
        if player.Character and player.Character:GetAttribute("Bunk") then
            offer("stand",0,pos,1.9,"Levantar")
            return
        end
        table.clear(ignored)
        for _,r in pairs(view.rigs) do
            for _,id in ipairs(r.cargo or {}) do ignored[id]=true end
        end
        for id,entry in pairs(view.floats) do
            local pt=M.drift(entry.f,t)
            if not ignored[id] and (pt-pos).Magnitude<=M.reach-.12 then
                offer("take",id,pt,1.2,M.items[entry.f.k].name)
            end
        end
        for _,point in ipairs(tags:GetTagged("ShorePickup")) do
            if (point.Position-pos).Magnitude<=8 then
                local item=point:GetAttribute("Item")
                offer("shore",point,point.Position,item=="TideChest" and 1.8 or .88,point:GetAttribute("Label") or shoreNames[item])
            end
        end
        for _,point in ipairs(tags:GetTagged("Rescue")) do
            if (point.Position-pos).Magnitude<=M.balance.reviveRange then
                offer("revive",point,point.Position,1.7,"Reanimar")
            end
        end
        if ui.tool=="Axe" or ui.tool=="Pick" then
            for _,point in ipairs(tags:GetTagged("HarvestNode")) do
                if point:GetAttribute("Tool")==ui.tool and (point.Position-pos).Magnitude<=M.balance.harvestRange then
                    offer("tool",point,point.Position,2,M.tools[ui.tool].." "..point:GetAttribute("Hits"))
                end
            end
        end
        if ui.tool=="Hammer" and (pos-deck.Position).Magnitude<10 then
            local at=deck:GetAttribute("BreakerAt")
            local brace=at and t>=at-6 and t<at and not deck:GetAttribute("Braced")
            if brace or (deck:GetAttribute("Integrity") or 100)<100 then
                offer("tool",0,deck.Position,1,brace and "Escorar • 1 madeira" or "Casco • 1 madeira")
            end
        end
        if view.reef then view.reef.targets(pos,offer) end
        if view.bed then view.bed.targets(pos,offer,M,ui.tool) end
        build.targets(pos,t,offer)
    end
    function H.tool()
        if ui.tool=="Axe" or ui.tool=="Pick" or ui.tool=="Hammer" then
            if chosen and (chosen.op=="tool" or chosen.op=="dig" or chosen.op=="seabed") then H.use() else ui:note("Mire mais perto do alvo") end
        elseif chosen and chosen.op=="revive" and ui.tool=="Bandage" then H.use()
        else remote:FireServer("tool") end
    end
    function H.use()
        if chosen and not ui.open and not ui.block and screen.Enabled then
            remote:FireServer(chosen.op,chosen.id,chosen.seq)
            key.BackgroundColor3=gold
            w.tween(key,.18,{BackgroundColor3=teal})
            nextScan=0
        end
    end
    marker.Activated:Connect(H.use)
    function H.update(part,t,phase,held,pull,dt)
        local hum=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        local active=part and hum and hum.Health>0 and not ui.open and not ui.block
        meters.Visible=active and true or false
        if active then
            show(1,100*hum.Health/math.max(1,hum.MaxHealth))
            for _,g in ipairs(gauges) do
                if g.last and g.last<=20 then
                    g.track.BackgroundColor3=ink:Lerp(warning,.52+.32*math.sin(5*t))
                    g.warning=true
                elseif g.warning then g.track.BackgroundColor3=ink g.warning=false end
            end
        end
        fishing(active,t,phase,held,pull,dt)
        chosen=nil
        local cam=workspace.CurrentCamera
        local best,x,y=math.huge
        if active and phase=="idle" and cam then
            if t>=nextScan then scan(part.Position,t) nextScan=t+.085 end
            local cursor=ui.mobile and cam.ViewportSize*.5 or UIS:GetMouseLocation()
            for _,a in ipairs(nearby) do
                local pt=a.pos
                if a.op=="take" then
                    local entry=view.floats[a.id]
                    pt=entry and M.drift(entry.f,t)
                elseif (a.op=="shore" or a.op=="revive" or (a.op=="tool" and type(a.id)~="number")) and not a.id.Parent then pt=nil end
                if pt then
                    local p,visible=cam:WorldToViewportPoint(pt+Vector3.new(0,a.lift,0))
                    if visible then
                        local aim=(v(p.X,p.Y)-cursor).Magnitude
                        local d=(pt-part.Position).Magnitude
                        local score=math.min(1,aim/math.max(92,cam.ViewportSize.Y*.34))*8+d
                        if a.op=="revive" or a.op=="tool" then score=score-8 end
                        if prior and a.op==prior.op and a.id==prior.id then score=score-.65 end
                        if score<best then
                            best,chosen=score,a
                            local screenPt=cam:WorldToScreenPoint(pt+Vector3.new(0,a.lift,0))
                            x,y=screenPt.X,screenPt.Y
                        end
                    end
                end
            end
        else nextScan=0 end
        marker.Visible=chosen~=nil
        if chosen then
            if not prior or chosen.id~=prior.id or chosen.op~=prior.op then
                pulse.Scale=.85
                w.tween(pulse,.13,{Scale=1})
            end
            label.Text=chosen.text
            local size=screen.AbsoluteSize
            marker.Position=px(math.clamp(x,60,math.max(60,size.X-60)),math.clamp(y-21,24,math.max(24,size.Y-24)))
        end
        prior=chosen
    end
    return H
end
