local players=game:GetService("Players")
local tween=game:GetService("TweenService")
local audio=game:GetService("SoundService")
local gui=players.LocalPlayer:WaitForChild("PlayerGui")
local px,at,mid=UDim2.fromOffset,UDim2.new,Vector2.new(.5,.5)
local color=Color3.fromHex
local ink,cream,gold,coral,aqua=color("13253B"),color("FFF9E9"),color("FFCA40"),color("FF7055"),color("39E4D4")
local function make(parent,class,name,props)
    local n=Instance.new(class)
    n.Name=name
    for k,v in pairs(props) do n[k]=v end
    n.Parent=parent
    return n
end
local function animate(n,values,duration)
    tween:Create(n,TweenInfo.new(duration,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),values):Play()
end
local function box(p,name,x,y,w,h,c,r)
    local n=make(p,"Frame",name,{Position=px(x,y),Size=px(w,h),BackgroundTransparency=c and 0 or 1,
        BorderSizePixel=0,BackgroundColor3=c or ink})
    if r then make(n,"UICorner","Round",{CornerRadius=UDim.new(0,r)}) end
    return n
end
local function label(p,s,x,y,w,h,sz,c,stroke)
    local n=make(p,"TextLabel",s,{Position=px(x,y),Size=px(w,h),Text=s,TextSize=sz,TextColor3=c,
        Font=Enum.Font.FredokaOne,BackgroundTransparency=1})
    if stroke then make(n,"UIStroke","Outline",{Thickness=stroke,Color=ink,LineJoinMode=Enum.LineJoinMode.Round}) end
    return n
end
local function scale(n) return make(n,"UIScale","Size",{Scale=1}) end
local screen=make(gui,"ScreenGui","DayCounter",{DisplayOrder=3,ResetOnSpawn=false,
    ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
local cinema=make(gui,"ScreenGui","Voyage",{DisplayOrder=12,ResetOnSpawn=false,
    ScreenInsets=Enum.ScreenInsets.None,ClipToDeviceSafeArea=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,Enabled=false})
local function group(p,name,w,h,y)
    return make(p,"CanvasGroup",name,{Size=px(w,h),AnchorPoint=mid,Position=at(.5,0,0,y),
        BackgroundTransparency=1})
end
local hud=group(screen,"Day",238,52,22)
local hudScale=scale(hud)
local title=label(hud,"DIA 01",43,4,91,42,26,cream,2.8)
title.TextScaled=true
make(title,"UITextSizeConstraint","Limit",{MaxTextSize=26})
box(hud,"Timer shadow",138,11,87,34,color("091B30"),17)
box(hud,"Timer",138,8,87,34,ink,17)
local clock=label(hud,"03:30",138,8,87,34,21,gold)
-- Optional local check. Only a double tap on the day opens it.
local inspect=make(hud,"TextButton","CheckPlayback",{Size=px(93,42),Position=px(42,4),
    Text="",AutoButtonColor=false,BackgroundTransparency=1,ZIndex=10})
local readout=label(screen,"",0,0,282,46,14,cream)
readout.Name="MotionReadout"
readout.AnchorPoint=Vector2.new(.5,0)
readout.Position=at(.5,0,0,58)
readout.BackgroundColor3=ink
readout.BackgroundTransparency=.08
readout.Visible=false
make(readout,"UICorner","Round",{CornerRadius=UDim.new(0,10)})
local tapped,untilTime=-1,0
inspect.Activated:Connect(function()
    local t=os.clock()
    if t-tapped>.5 then tapped=t return end
    tapped=-1
    if readout.Visible then untilTime=0 return end
    untilTime=t+8
    readout.Visible=true
    task.spawn(function()
        while os.clock()<untilTime do
            local ch=players.LocalPlayer.Character
            local h=ch and ch:FindFirstChildOfClass("Humanoid")
            local kind=h and h.RigType.Name or "..."
            local status=ch and ch:GetAttribute("DeckCheck")
            local clip=ch and ch:GetAttribute("DeckClip")
            readout.Text=("Survival v%d  •  %s  •  %s\n%s"):format(game.PlaceVersion,kind,clip or "...",status or "Aguardando juntas")
            task.wait(.15)
        end
        readout.Visible=false
    end)
end)
local icons={}
for i=1,5 do
    local holder=box(hud,"Period"..i,0,0,42,42)
    holder.AnchorPoint=mid
    holder.Position=px(23,25)
    local z=scale(holder)
    if i==5 then
        box(holder,"Night",3,3,36,36,ink,18)
        box(holder,"Moon",7,6,27,27,cream,14)
        box(holder,"Shade",15,4,21,21,ink,11)
        box(holder,"Star",27,10,6,6,gold,1).Rotation=45
    else
        local c=({color("FFAB55"),gold,color("FF9537"),coral})[i]
        local y=i==1 and 25 or i==4 and 27 or 21
        for j=0,7 do
            local a=j*math.pi/4
            local x1,y1=21+16*math.sin(a),y-16*math.cos(a)
            if i==2 or i==3 or y1<28 then
                box(holder,"Ray rim",x1-3,y1-5,6,10,ink,3).Rotation=j*45
                box(holder,"Ray",x1-1.5,y1-3.4,3,6.8,c,2).Rotation=j*45
            end
        end
        box(holder,"Disc rim",8,y-13,26,26,ink,13)
        box(holder,"Disc",11,y-10,20,20,c,10)
        box(holder,"Glint",15,y-7,6,4,cream,3).Rotation=-30
        if i==1 or i==4 then
            box(holder,"Line",2,26,38,11,ink,5)
            box(holder,"Water",5,28,32,3,aqua,2)
            box(holder,"Wave",11,33,17,2,cream,1)
        end
    end
    holder.Visible=false
    icons[i]={node=holder,zoom=z}
end
local banner=group(screen,"Return",398,86,114)
local bannerScale=scale(banner)
label(banner,"VOLTE À JANGADA!",4,6,390,42,29,gold,3)
label(banner,"Vamos partir em breve!",4,48,390,28,19,cream,2)
banner.Visible=false
local last=group(screen,"LastSeconds",98,72,100)
local number=label(last,"10",4,4,90,64,47,coral,4)
local lastScale=scale(last)
last.Visible=false
local top=box(cinema,"Top",0,0,1,1,ink)
local bottom=box(cinema,"Bottom",0,0,1,1,ink)
bottom.Position=at(0,0,1,0)
bottom.AnchorPoint=Vector2.new(0,1)
local reveal=group(cinema,"Arrival",550,168,0)
local revealScale=scale(reveal)
label(reveal,"VOCÊ SOBREVIVEU MAIS UM DIA",5,12,540,36,22,cream,3)
local dayText=label(reveal,"DIA 02",5,42,540,101,76,gold,5)
box(reveal,"Wake",197,146,156,6,aqua,3)
local wash=box(cinema,"Passage",0,0,1,1,ink)
wash.Size=at(1,0,1,0)
wash.BackgroundTransparency=1
local zoom=1
local function resize()
    local size=screen.AbsoluteSize
    zoom=math.clamp(math.min((size.X-125)/254,size.Y/395),.61,1.12)
    hudScale.Scale=zoom*.74
    hud.Position=at(.5,0,0,16*zoom+1)
    bannerScale.Scale=math.min(zoom,(size.X-12)/398)
    banner.Position=at(.5,0,0,82*zoom)
    last.Position=at(.5,0,0,76*zoom)
end
screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
resize()
-- Short pitched sample arrangement of our generated six-second bell cue.
-- All voices are made once. No external audio permissions are needed.
local function voice(file,speed,volume)
    return make(audio,"Sound","Dawn",{SoundId="rbxasset://sounds/"..file,
        PlaybackSpeed=speed,Volume=volume})
end
local ping="volume_slider.ogg"
local tick=voice(ping,1.75,.15)
local bell=voice(ping,1.09,.26)
local air=voice("action_falling.ogg",.88,0)
local music={}
for _,note in ipairs({{.04,328},{.38,440},{.76,556},{1.22,660},{1.51,740},{1.62,884},
    {3.91,440},{4.12,556},{4.32,660},{4.48,884}}) do
    music[#music+1]={start=note[1],sound=voice(ping,note[2]/560,.103)}
end
local function play(sound) sound.TimePosition=0 sound:Play() end
local function smooth(n) n=math.clamp(n,0,1) return n*n*(3-2*n) end
local function name(n) return string.format("DIA %02d",n) end
-- Compact discovery callout. Reuse the pack's illustrated layers.
local art=require(game:GetService("ReplicatedStorage"):WaitForChild("Icons"))
local motion=require(game:GetService("ReplicatedStorage"):WaitForChild("Motion"))
local callout=group(screen,"Discovery",398,88,122)
local callScale=scale(callout)
local names={
    luminous={"MAR LUMINOSO","Ache a estrela dourada","70FFE5","Mist",4},
    ghost={"NAVIO FANTASMA","Apague as duas chamas","8DFFE0","Barrel",4},
    whirlpool={"REDEMOINHO","Mergulhe na corrente fraca","96CFFF","Mist",4},
    volcano={"MONTE BRASA","Minere e evite os impactos","FF9A62","Bolt",4},
    wreck={"NAUFRÁGIO","Siga as bolhas no recife sul","FFCE59","Barrel",4.5},
    bloom={"ÁGUAS-VIVAS","Nácar em dobro nas grutas","ABDCFF","Mist",4.5},
    Needles={"AS AGULHAS","Caranguejos blindados","FFDA75","Leaf",4.5},
    Sundial={"ILHA DO SOL","Caranguejos blindados","FFDA75","Leaf",4.5},
    island={"ILHA TROPICAL","Terra à vista!","70F199","Leaf",4.5},
    supply={"SUPRIMENTOS","Mercador e comboios","FFC84F","Barrel",2.2},
    storm={"TEMPESTADE","Martelo antes do impacto","FFDE6A","Bolt",7},
    fog={"NEVOEIRO","Acenda as três boias","A1F6FA","Mist",7},
}
local symbols={
    Bolt={{"13253B",32,22,19,39,3,33},{"13253B",30,34,32,14,4,-9},{"13253B",32,44,16,37,2,31},
        {"FFDA34",32,22,12,32,2,33},{"FFDA34",31,34,26,8,2,-9},{"FFAE23",32,44,9,30,2,31}},
    Mist={}
}
for i=0,2 do
    local x=i==1 and 28 or 35
    table.insert(symbols.Mist,{"13253B",x,17+15*i,51-i*3,14,7,-6})
    table.insert(symbols.Mist,{"A1F6FA",x,17+15*i,44-i*3,7,4,-6})
end
local discovery={}
for k,r in pairs(names) do
    local row=box(callout,k,0,0,398,88)
    local icon=box(row,"Symbol",27,13,64,64)
    for i,p in ipairs(art[r[4]] or symbols[r[4]]) do
        local shape=box(icon,"Detail",p[2]-p[4]/2,p[3]-p[5]/2,p[4],p[5],color(p[1]),p[6])
        shape.ZIndex,shape.Rotation=i,p[7]
    end
    label(row,r[1],78,9,293,37,28,color(r[3]),3.2)
    label(row,r[2],78,45,293,30,19,cream,2.4)
    row.Visible=false
    discovery[k]=row
end
local chime=voice(ping,1.31,.23)
local greeted,showAt
callout.Visible=false
local function notice(D,info,t,remaining)
    if info.day==1 then greeted=nil callout.Visible=false return end
    local id=motion.discovery
    local r=names[id]
    if not r or t<r[5] or remaining<=D.final or (remaining<=D.warning and remaining>D.warning-D.holdWarning) then callout.Visible=false return end
    if greeted~=info.day then
        greeted,showAt=info.day,t
        for k,row in pairs(discovery) do row.Visible=k==id end
        play(chime)
    end
    local age=t-showAt
    callout.Visible=age<3.1
    if not callout.Visible then return end
    local u=smooth(age/.32)
    callout.Position=at(.5,0,0,(62+8*u)*zoom)
    callout.GroupTransparency=1-u*smooth((3.1-age)/.43)
    callScale.Scale=math.min(zoom,(screen.AbsoluteSize.X-8)/398)*(.79+.21*u+.055*math.sin(math.pi*u))
end
local H={}
local previous,phase,seconds,announced,film,lastT
local skip
if string.lower(players.LocalPlayer.Name)=="hindraa3" then
    skip=make(screen,"TextButton","SkipDay",{Size=px(92,40),Text="Pular dia",TextSize=18,
        BackgroundColor3=gold,TextColor3=ink,Font=Enum.Font.FredokaOne,Visible=false})
    make(skip,"UICorner","Round",{CornerRadius=UDim.new(0,14)})
    make(skip,"UIStroke","Border",{Color=ink,Thickness=2,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
    local function place()
        local x=math.floor(82*zoom+5)
        skip.Position=screen.AbsoluteSize.X/2>=x+96 and at(.5,x,0,0) or at(1,-96,0,40)
    end
    place()
    screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
    skip.Activated:Connect(function()
        local remote=game:GetService("ReplicatedStorage"):FindFirstChild("OceanPlay")
        if remote and skip.Visible and previous then remote:FireServer("skipDay",previous) end
    end)
end
hud.GroupTransparency=1
function H.active(D,info,t,remaining)
    if previous~=info.day or film then
        H.finish()
        previous=info.day
        if skip then skip.Visible=true end
        seconds,announced=nil,false
        title.Text=name(previous)
        title.TextSize=previous>=1000 and 17 or previous>=100 and 21 or 26
        hud.Visible=true
        hudScale.Scale=zoom*.74*.78
        animate(hudScale,{Scale=zoom*.74},.35)
        animate(hud,{GroupTransparency=0},.26)
    end
    notice(D,info,t,remaining)
    local index=D.phase(t,info.length)
    if phase~=index then
        if phase then icons[phase].node.Visible=false end
        phase=index
        local icon=icons[index]
        icon.node.Visible=true
        icon.zoom.Scale=.44
        icon.node.Rotation=-27
        animate(icon.zoom,{Scale=.84},.26)
        animate(icon.node,{Rotation=0},.25)
    end
    local left=info.length-t
    local warn=left<=D.warning and left>D.warning-D.holdWarning and left>D.final
    if warn and not announced then
        announced=true
        play(bell)
        banner.GroupTransparency=1
        animate(banner,{GroupTransparency=0},.2)
    end
    if warn and left<D.warning-D.holdWarning+.38 then
        banner.GroupTransparency=smooth((D.warning-D.holdWarning+.38-left)/.38)
    end
    banner.Visible=warn
    if seconds==remaining then return end
    seconds=remaining
    clock.Text=string.format("%02d:%02d",math.floor(seconds/60),seconds%60)
    last.Visible=seconds<=D.final and seconds>0
    clock.TextColor3=last.Visible and coral or gold
    if last.Visible then
        play(tick)
        lastScale.Scale=zoom*1.26
        animate(lastScale,{Scale=zoom},.25)
        number.Text=tostring(seconds)
    end
end
function H.movie(D,info,t)
    if not film then
        film=true
        if skip then skip.Visible=false end
        lastT=t-.35
        cinema.Enabled=true
        last.Visible,banner.Visible,callout.Visible=false,false,false
        animate(hud,{GroupTransparency=1},.24)
        play(air)
        dayText.Text=name(info.day+1)
    end
    for _,note in ipairs(music) do
        if lastT<note.start and t>=note.start and t-note.start<.22 then play(note.sound) end
    end
    lastT=t
    local bars=.069*smooth(t/.55)*smooth((D.timeline-t)/.48)
    top.Size,bottom.Size=at(1,0,bars,0),at(1,0,bars,0)
    local intro=smooth((t-.1)/.24)*smooth((.89-t)/.21)
    local night=smooth((t-2.52)/.34)*smooth((3.61-t)/.35)
    local exit=smooth((t-5.39)/.22)*smooth((D.timeline-t)/.24)
    air.Volume=.13*math.max(intro,night,exit)
    wash.BackgroundColor3=t<2 and color("CF786D") or t<4 and color("0D1F3E") or color("FFDFA3")
    wash.BackgroundTransparency=1-math.max(intro,night,exit)
    local appear=smooth((t-D.reveal)/.36)
    reveal.Visible=t>=D.reveal and t<5.62
    reveal.Position=at(.5,0,.35,24*(1-appear))
    revealScale.Scale=math.min(1.23,(cinema.AbsoluteSize.X-12)/550,cinema.AbsoluteSize.Y/430)*(.77+.23*appear)
    reveal.GroupTransparency=1-appear*smooth((5.59-t)/.28)
end
function H.finish()
    film=false
    cinema.Enabled=false
    air:Stop()
    for _,note in ipairs(music) do note.sound:Stop() end
end
return H
