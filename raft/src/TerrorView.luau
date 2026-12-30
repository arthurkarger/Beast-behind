-- Client presentation only. Positions, clip starts, strikes and loot come from the server.
local A=require(script.Parent:WaitForChild("Abyss"))
local Beast=require(script.Parent:WaitForChild("BeastRig"))
local bank=require(script.Parent:WaitForChild("ApexRig"))
local Kit=require(script.Parent:WaitForChild("Kit"))
local B=require(script.Parent:WaitForChild("BuildRules"))
local run=game:GetService("RunService")
local tween=game:GetService("TweenService")
local debris=game:GetService("Debris")
local player=game:GetService("Players").LocalPlayer
local cf,v,hex=CFrame.new,Vector3.new,Color3.fromHex
local px,at=UDim2.fromOffset,UDim2.new
local ink,cream,gold=hex("13253B"),hex("FFF5D6"),hex("FFCA40")
local musicId=0 -- Undertow
local function make(parent,class,name,props)
    local n=Instance.new(class)
    n.Name=name
    for k,x in pairs(props or {}) do n[k]=x end
    n.Parent=parent
    return n
end
local function round(parent,n)
    make(parent,"UICorner","Edge",{CornerRadius=UDim.new(0,n)})
end
local function rect(p,pos,size,tone,r)
    local f=make(p,"Frame","Panel",{Position=pos,Size=size,BackgroundColor3=tone,BorderSizePixel=0})
    if r then round(f,r) end
    return f
end
local function text(p,pos,size,s,n,c)
    local f=make(p,"TextLabel","Label",{Position=pos,Size=size,Text=s,TextSize=n,TextColor3=c or cream,
        Font=Enum.Font.FredokaOne,BackgroundTransparency=1})
    make(f,"UIStroke","Ink",{Thickness=n>36 and 4 or 2,Color=ink})
    return f
end
local function decode(asset)
    if asset.ready then return end
    for _,clip in pairs(asset.clips) do
        for i,row in ipairs(clip) do
            local frame={}
            for j,joint in ipairs(asset.joints) do
                local k=j*4
                frame[j]=cf(joint[2],joint[3],joint[4],row[k-3]*.0001,row[k-2]*.0001,row[k-1]*.0001,row[k]*.0001)
            end
            clip[i]=frame
        end
    end
    asset.ready=true
end
local function rig(kind)
    local asset=bank[kind]
    decode(asset)
    local model=make(workspace,"Model",kind)
    local parts,offsets,frames,bones,light={},{},{},{}
    for i,row in ipairs(asset.shapes) do
        local p=make(model,row[2]=="wedge" and "WedgePart" or "Part",row[14],{
            Anchored=true,CanCollide=false,CanQuery=false,CanTouch=false,CastShadow=false,
            Size=v(row[7],row[8],row[9]),Color=hex(row[3]),Material=Enum.Material.SmoothPlastic})
        if row[2]=="oval" then make(p,"SpecialMesh","Contour",{MeshType=Enum.MeshType.Sphere}) end
        if row[14]=="Glow" then
            p.Material=Enum.Material.Neon
            if not light then light=make(p,"PointLight","Charge",{Color=hex("55FFFF"),Brightness=.5,Range=11}) end
        end
        parts[i],offsets[i]=p,cf(row[4],row[5],row[6],row[10],row[11],row[12],row[13])
    end
    local actor={model=model,kind=kind}
    function actor.pose(root,mode,sec)
        local clip=asset.clips[mode]
        local f=math.max(0,sec*15)
        f=mode=="swim" and f%(#clip-1) or math.min(f,#clip-1)
        local i=math.min(#clip-1,math.floor(f)+1)
        bones[0]=root
        for j,joint in ipairs(asset.joints) do
            bones[j]=bones[joint[1]]*clip[i][j]:Lerp(clip[i+1][j],f-i+1)
        end
        for k,row in ipairs(asset.shapes) do frames[k]=bones[row[1]]*offsets[k] end
        workspace:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged)
        if light then light.Brightness=mode=="snap" and 4 or .5 end
    end
    return actor
end
local function facing(point,dir)
    return CFrame.lookAt(point,point+dir,math.abs(dir.Y)>.998 and v(0,0,1) or v(0,1,0))
end
return function(M,deck,view,ui)
    local V={}
    local pg=player:WaitForChild("PlayerGui")
    local screen=make(pg,"ScreenGui","DeepSea",{DisplayOrder=8,ResetOnSpawn=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
    local film=make(pg,"ScreenGui","Breach",{DisplayOrder=18,ResetOnSpawn=false,Enabled=false,ScreenInsets=Enum.ScreenInsets.None})
    rect(film,at(),at(1,0,.092,0),ink)
    rect(film,at(0,0,.908,0),at(1,0,.092,0),ink)
    local title=text(film,at(.5,-300,.67,0),px(600,69),"MEGALODON",59,gold)
    title.AnchorPoint=Vector2.new(.5,0)
    title.Position=at(.5,0,.67,0)
    local titleScale=make(title,"UIScale","Fit")
    local subtitle=text(title,px(0,63),px(600,29),"TERROR DAS PROFUNDEZAS",20)
    local bar=rect(screen,at(.5,0,0,58),px(362,42),ink,15)
    bar.AnchorPoint=Vector2.new(.5,0)
    bar.Visible=false
    local barScale=make(bar,"UIScale","Fit")
    local hp=rect(bar,px(5,26),px(352,11),hex("F34E46"),6)
    local status=text(bar,px(0,0),px(362,26),"MEGALODON",18)
    local warning=text(bar,px(-15,43),px(392,28),"",18,gold)
    local button=make(screen,"TextButton","Chart",{Text="MAPA",TextColor3=ink,Font=Enum.Font.FredokaOne,
        TextSize=17,BackgroundColor3=gold,Position=at(1,-89,.32,0),Size=px(78,38),Visible=false})
    round(button,11)
    local compass=text(screen,at(.5,-114,0,61),px(228,27),"",17,gold)
    local chart=rect(screen,at(.5,0,.5,0),px(282,341),hex("EFB767"),19)
    chart.AnchorPoint=Vector2.new(.5,.5)
    chart.Visible=false
    local chartScale=make(chart,"UIScale","Fit")
    make(chart,"UIStroke","Binding",{Thickness=5,Color=ink})
    local chartName=text(chart,px(0,4),px(282,35),"",20)
    local map=rect(chart,px(12,43),px(258,231),hex("FFDB92"),14)
    local legend=text(chart,px(0,275),px(282,30),"▲  marco      ●  gruta      N ↑",15)
    local hint=text(chart,px(0,302),px(282,31),"",17)
    local close=make(chart,"TextButton","Close",{Text="×",Size=px(40,40),Position=px(241,0),TextSize=31,Font=Enum.Font.FredokaOne,
        BackgroundTransparency=1,TextColor3=ink})
    close.Activated:Connect(function() chart.Visible=false end)
    button.Activated:Connect(function() chart.Visible=not chart.Visible end)
    local function draw(m)
        for _,o in ipairs(map:GetChildren()) do if o:IsA("GuiObject") then o:Destroy() end end
        local names={PalmCove="Enseada",RockyHaven="Farol",EmeraldIsle="Esmeralda",Needles="Agulhas",Sundial="Ilha do Sol"}
        chartName.Text=names[m.name].."  •  "..A.names[m.rank]
        chartName.TextColor3=hex(A.colors[m.rank])
        hint.Text="Cave no X com a pá   "..m.hits.."/3"
        local scale=m.width and math.min(229/m.width,100/m.half) or 1.37
        local left=m.width and 129-.5*m.width*scale or 61
        local function point(x,z) return px(left+x*scale,115+z*scale) end
        for _,row in ipairs(m.rows) do
            local width=(row[3]-row[2])*scale
            rect(map,point(row[2],row[1]),px(width+5,6),hex("C58E48"))
            if width>14 then rect(map,point(row[2]+5/scale,row[1]),px(width-10,6),hex("8AAC65")) end
        end
        for i,q in ipairs({m.site,m.cave,{m.x,m.z}}) do
            local sign=text(map,point(q[1],q[2]),px(28,28),({"▲","●","X"})[i],i==3 and 26 or 14,i==3 and hex("FF5437") or cream)
            sign.AnchorPoint=Vector2.new(.5,.5)
        end
    end
    local water=make(game:GetService("Lighting"),"ColorCorrectionEffect","ReefDepth",{Enabled=false})
    local abyssLight=make(game:GetService("Lighting"),"ColorCorrectionEffect","AbyssLight",{
        Enabled=false,TintColor=hex("B4EAFF"),Saturation=-.07,Contrast=.12})
    local torch
    local mask=make(game:GetService("Lighting"),"ColorCorrectionEffect","DivingMask",{Enabled=false,Brightness=.08,
        Contrast=.14,Saturation=.13,TintColor=hex("FFF6EF")})
    local song=make(game:GetService("SoundService"),"Sound","Undertow",{Volume=.42,Looped=true})
    if musicId>0 then song.SoundId="rbxassetid://"..musicId end
    local boss,meg,mark,original,clockAt,leapt,shadow,started,roared
    local shoal={}
    local function release()
        abyssLight.Enabled=false
        if not original then return end
        local cam=workspace.CurrentCamera
        if cam then cam.CameraType=original.kind cam.FieldOfView=original.fov cam.CFrame=original.cf end
        if original.hud and original.hud.Parent then original.hud.Enabled=original.enabled end
        player:SetAttribute("BossCamera",false)
        original=nil
        film.Enabled=false
    end
    local function shot(cam,pos,u)
        if not original then
            local hud=pg:FindFirstChild("DayCounter")
            original={kind=cam.CameraType,fov=cam.FieldOfView,cf=cam.CFrame,hud=hud,enabled=hud and hud.Enabled}
            if hud then hud.Enabled=false end
            player:SetAttribute("BossCamera",true)
            film.Enabled=true
            chart.Visible=false
        end
        cam.CameraType=Enum.CameraType.Scriptable
        local atSea=A.origin(deck)
        local sink=boss.mode=="sink"
        local eye,aim
        if boss.beast then
            local side=boss.radius-32
            if sink then
                local from=boss.dir
                eye=atSea+boss.at+from*34+v(12*from.Z,9+u*6,-12*from.X)
                aim=v(pos.X,math.max(0,pos.Y),pos.Z)
            elseif u<.26 then
                eye=atSea+v(15-30*u,18-u*26,14)
                aim=atSea+v(14-u*40,1,-boss.radius)
            elseif u<.735 then
                eye=atSea+v(-28,6+math.min(6,10*u),27-side)
                aim=atSea+v(-21,math.max(7,pos.Y-5),-39-side)
            else
                eye=atSea+v(15-(10*u-7.35)*6,6,-4-side)
                aim=pos+v(0,1.8,0)
            end
        elseif sink then
            eye=pos+v(19+u*6,6+u*5,21)
            aim=pos
        elseif u<.26 then
            eye=atSea+v(11,16+u*12,20)
            aim=atSea+v(-8+u*20,0,0)
        elseif u<.5 then
            eye=pos+v(10,-1,18)
            aim=pos+v(2,0,0)
        elseif u<.71 then
            eye=atSea+(pos-atSea).Unit*math.max(13,boss.radius-24)+v(0,3.5,0)
            aim=pos+v(0,2,0)
        else
            eye=atSea+v(4,9+u,0)
            aim=pos
        end
        if boss.beast and not sink then
            local shake=math.max(0,1-math.abs(u-.41)*12)
            eye=eye+v(.21*math.cos(u*130),.39*math.sin(u*156),0)*shake
        elseif not sink and u>.75 then
            local impulse=math.max(0,1-(u-.75)*17)
            eye=eye+v(0,math.sin((u-.75)*110)*.34*impulse*impulse,0)
        end
        cam.CFrame=CFrame.lookAt(eye,aim)
        cam.FieldOfView=sink and 55 or u<.71 and 64 or 73-14*(u-.71)
        if boss.beast then
            abyssLight.Enabled=true
            abyssLight.Brightness=-.045+.13*math.max(0,1-math.abs(u-(sink and .31 or .4))*21)
            local narrow=cam.ViewportSize.X<cam.ViewportSize.Y*1.35
            cam.FieldOfView=(sink and 56 or u<.26 and 58 or u<.735 and 39 or 52)+(narrow and 19 or 0)
        end
        title.Visible=u>(sink and .18 or .773)
        local name=boss.beast and "SEA BEAST" or "MEGALODON"
        title.Text=name..(sink and " DERROTADO" or "")
        title.TextColor3=boss.beast and hex("63FFDF") or gold
        title.TextSize=sink and 40 or 59
        subtitle.Text=sink and "A TRIPULAÇÃO SOBREVIVEU" or boss.beast and "A SERPENTE DO ABISMO" or "TERROR DAS PROFUNDEZAS"
        if boss.beast and not sink and u>.57 and not roared then
            roared=true
            view.sound("impact_water.mp3",.36,.62,4)
        end
        if not sink and u>(boss.beast and .38 or .75) and not leapt then
            leapt=true
            view.sound("impact_water.mp3",.63,.74,3)
            view.splash(v(pos.X,0,pos.Z),30,false,true,true)
        end
    end
    local function surge(pt,volt)
        local p=make(workspace,"Part","Foam",{Shape=Enum.PartType.Ball,Material=Enum.Material.Neon,Color=hex(volt and "53F5FF" or "E6FFFF"),
            Size=v(1,1,1),Transparency=.46,Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,Position=pt})
        tween:Create(p,TweenInfo.new(.53),{Size=v(20,volt and 17 or .3,20),Transparency=1}):Play()
        debris:AddItem(p,.56)
        view.sound(volt and "volume_slider.ogg" or "impact_water.mp3",volt and .62 or .7,.56,2)
        if not volt then view.splash(pt,21,false) end
    end
    function V.receive(op,a,b,c)
        if op=="apex" then
            boss=a
            if meg and boss and (meg.kind=="SeaBeast")~=(boss.beast==true) then meg.model:Destroy() meg=nil end
            if boss and not meg then
                meg=boss.beast and Beast.actor(A,make,hex,view,player) or rig("Meg")
                shadow=make(meg.model,"Part","PassingShadow",{Anchored=true,CanCollide=false,CanQuery=false,CanTouch=false,
                    CastShadow=false,Size=v(10,.12,29),Color=hex("06213D"),Transparency=1})
                make(shadow,"SpecialMesh","Penumbra",{MeshType=Enum.MeshType.Sphere})
                leapt,started,roared=false,false,false
            end
            if not boss and meg then meg.model:Destroy() meg=nil end
            local cut=boss and (boss.mode=="intro" or boss.mode=="sink")
            if not cut then release() end
            bar.Visible=boss and not cut or false
            if bar.Visible then
                warning.Text=""
                local name=boss.beast and "SEA BEAST" or "MEGALODON"
                status.Text=string.format("%s   •   %s       %d / %d",name,({"I","II","III"})[boss.phase],boss.hp,boss.max)
                hp.BackgroundColor3=hex(({"FFB239","F96E3A","FA364C"})[boss.phase])
                hp.Size=px(352*boss.hp/boss.max,11)
            elseif not boss or boss.mode=="sink" then song:Stop() end
        elseif op=="shoal" then
            for i,entry in ipairs(a) do
                local r=shoal[i]
                if not r or r.kind~=entry.kind then
                    if r then r.model:Destroy() end
                    r=rig(entry.kind)
                    shoal[i]=r
                end
                r.entry=entry
            end
            for i=#shoal,#a+1,-1 do shoal[i].model:Destroy() shoal[i]=nil end
        elseif op=="chart" then
            mark=a
            if a then draw(a) else chart.Visible=false end
        elseif op=="surge" or op=="pulse" then surge(a,op=="pulse")
        elseif op=="bolt" then
            view.sound("action_jump_land.mp3",.68,.71)
            local bolt=make(workspace,"Part","Dart",{Size=v(.19,.19,5),Color=gold,Material=Enum.Material.Neon,Anchored=true,
                CanCollide=false,CanQuery=false,CanTouch=false,CFrame=CFrame.lookAt(b,c)})
            tween:Create(bolt,TweenInfo.new(.22),{Position=c}):Play()
            debris:AddItem(bolt,.23)
        elseif op=="treasure" then
            task.delay(.32,function()
                local chest=Kit.coffer(b)
                chest.Parent=workspace
                chest:PivotTo(cf(a-v(0,2,0)))
                for _,p in ipairs(chest:GetChildren()) do
                    tween:Create(p,TweenInfo.new(.55),{Position=p.Position+v(0,2,0)}):Play()
                end
                task.delay(.6,function() if chest.Parent then chest.WorldPivot=cf(a) Kit.openChest(chest) end end)
                view.splash(a,17,true)
                view.sound("volume_slider.ogg",1.26,.62)
            end)
        end
    end
    local function update(cam,t)
        if boss then
            local offset,dir,clip,sec=A.track(boss,t)
            local pos=offset+A.origin(deck)
            local u=math.clamp((t-boss.t)/boss.duration,0,1)
            if boss.mode=="intro" or boss.mode=="sink" then
                if t-boss.t<boss.duration+.5 and not player:GetAttribute("TravelCamera") then shot(cam,pos,u)
                else release() end
            end
            if boss.mode=="intro" and u<.51 then
                shadow.CFrame=cf(pos.X,-.35,pos.Z)*CFrame.Angles(0,math.pi/2,0)
                shadow.Transparency=.48+.52*math.clamp((u-.29)*5,0,1)
            else shadow.Transparency=1 end
            if musicId>0 and not started and boss.mode~="sink" and (boss.mode~="intro" or u>.75) then
                started=true
                song:Play()
            end
            if boss.mode=="circle" and boss.hurt and t-boss.hurt<.4 then clip,sec="recoil",t-boss.hurt end
            if boss.beast then
                meg.pose(boss,t,A.origin(deck),pos,dir,sec)
                if bar.Visible and boss.impact then
                    local danger=t-boss.t<boss.impact
                    local solo=boss.victim==player.UserId
                    warning.TextColor3=solo and hex("FF9076") or gold
                    if boss.mode=="tide" and A.crest(boss,t-boss.t)>-boss.radius then
                        warning.Text="MARÉ ALTA  •  Pule a onda!"
                    elseif not danger then
                        warning.Text="Ataque a cabeça!"
                    elseif boss.mode=="vents" then
                        warning.Text="GEISERES  •  Saia dos círculos!"
                    elseif solo then
                        warning.Text=boss.mode=="fang" and "MORDIDA  •  Saia da marca!" or "JATO  •  Desvie!"
                    else
                        warning.Text=boss.mode=="fang" and "Mordida" or "Jato abissal"
                    end
                end
            else
                meg.pose(facing(pos,dir),clip,sec)
            end
        end
        if clockAt and t-clockAt<1/30-.001 then return end
        clockAt=t
        for _,r in ipairs(shoal) do
            local e=r.entry
            local goal=facing(e.pos,e.dir)
            r.root=r.root and r.root:Lerp(goal,.35) or goal
            r.pose(r.root,e.mode,t-e.since)
        end
    end
    local last=0
    local function frame()
        local cam=workspace.CurrentCamera
        if not cam then return end
        local t=workspace:GetServerTimeNow()
        if boss or #shoal>0 then update(cam,t) end
        if t-last<.12 then return end
        last=t
        local size=cam.ViewportSize
        local scale=math.clamp(math.min(size.X/530,size.Y/470),.58,1)
        chartScale.Scale=scale
        titleScale.Scale=scale
        barScale.Scale=scale
        bar.Position=at(.5,0,0,54*scale+3)
        local bag=ui.bag
        if not bag then return end
        local free=ui.screen.Enabled and not ui.open and not ui.block
        local y=cam.CFrame.Position.Y
        local depth=math.clamp(-y/15,0,1)
        water.Enabled=depth>0 and not film.Enabled
        if water.Enabled then
            water.TintColor=Color3.new(.93-.44*depth,1-.23*depth,1-.05*depth)
            water.Brightness=-depth*.14
            water.Contrast=.08*depth
        end
        local head=player.Character and player.Character:FindFirstChild("Head")
        if torch and torch.Parent~=head then torch:Destroy() torch=nil end
        local lit=head and head.Position.Y<.2 and B.total(bag,"Beacon")>0
        if lit and not torch then
            torch=make(head,"PointLight","DiverLight",{Range=21,Brightness=2.1,Color=hex("AFFFEF")})
        end
        if torch then torch.Enabled=lit==true end
        mask.Enabled=cam.CFrame.Position.Y<0 and B.total(bag,"Mask")>0 and not film.Enabled
        button.Visible=free and mark and B.total(bag,"Chart")>0 or false
        if not button.Visible then chart.Visible=false end
        compass.Visible=free and not boss and B.total(bag,"Compass")>0
        if compass.Visible then
            local dir=cam.CFrame.LookVector
            local heading=math.deg(math.atan2(dir.X,-dir.Z))
            local label=({"N","NE","L","SE","S","SO","O","NO"})[math.floor(heading/45+.5)%8+1]
            if button.Visible then
                local delta=mark.mark-cam.CFrame.Position
                local yaw=(math.deg(math.atan2(delta.X,-delta.Z))-heading+180)%360-180
                label=label.."    •    X  "..(math.abs(yaw)<12 and "↑" or yaw>0 and "→" or "←")
            end
            compass.Text=label
        end
    end
    run:BindToRenderStep("DeepSea",Enum.RenderPriority.Camera.Value+3,function()
        local ok,err=pcall(frame)
        if not ok then release() run:UnbindFromRenderStep("DeepSea") warn(err) end
    end)
    return V
end
