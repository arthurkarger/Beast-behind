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
    local marker,face,pulse=w.input(screen,"Context",px(0,0),116,48)
    marker.AnchorPoint=v(.5,.5)
    marker.Visible=false
    local badge=w.box(face,"Badge",px(0,10),px(116,28),ink,14)
    local label=w.text(badge,"Action","",26,0,86,28,14,cream)
    local key=w.box(badge,"Key",px(3,3),px(22,22),teal,11)
    if ui.mobile then w.picture(key,1,1,20,"Take")
    else w.text(key,"Keycode","E",0,0,22,22,15,ink) end
    local bite=w.box(screen,"Strike",at(.5,0,.65,0),px(216,52),ink,16)
    bite.AnchorPoint=v(.5,.5)
    bite.Visible=false
    local message=w.text(bite,"Title","Puxe no verde!",0,1,216,25,17,cream)
    local lane=w.box(bite,"Track",px(12,29),px(192,13),col("325571"),7)
    local target=w.box(lane,"SweetSpot",px(55,0),px(65,13),col("7AF880"),6)
    local needle=w.box(lane,"Cursor",px(4,-4),px(5,21),cream,3)
    local cue,hit
    function H.bite(start,atTime)
        cue,hit=start,atTime
        target.Position=px((hit-cue)*80,0)
        target.Size=px(M.window*80,13)
    end
    local function resize()
        local size=screen.AbsoluteSize
        zoom.Scale=math.clamp(math.min(size.X/765,size.Y/445),.68,1.04)
        meters.Position=px(11,math.max(10,math.floor(size.Y*.46-46*zoom.Scale)))
        bite.Position=at(.5,0,0,math.floor(math.min(size.Y*.66,size.Y-(ui.mobile and size.X<510 and size.Y>480 and 243 or 116))))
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
                offer("shore",point,point.Position,item=="TideChest" and 1.8 or .88,shoreNames[item])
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
        build.targets(pos,t,offer)
    end
    function H.tool()
        if ui.tool=="Axe" or ui.tool=="Pick" or ui.tool=="Hammer" then
            if chosen and chosen.op=="tool" then H.use() else ui:note("Mire mais perto do alvo") end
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
    function H.update(part,t,phase)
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
        bite.Visible=active and phase=="bite" and cue~=nil or false
        if phase~="bite" then cue=nil end
        if bite.Visible then
            needle.Position=px(math.clamp((t-cue)*80,0,192)-2,-4)
            local ok=t>=hit and t<=hit+M.window
            message.Text=ok and "Puxe agora!" or "Puxe no verde!"
            message.TextColor3=ok and col("7AF880") or cream
        end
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
