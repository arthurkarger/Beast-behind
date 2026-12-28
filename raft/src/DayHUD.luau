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
local hud=group(screen,"Day",254,74,40)
local hudScale=scale(hud)
local track=box(hud,"Track",28,52,200,10,ink,5)
local progress=box(track,"Elapsed",3,3,1,4,aqua,3)
local title=label(hud,"DAY 01",48,9,91,42,26,cream,2.8)
box(hud,"Timer shadow",144,16,87,34,color("091B30"),17)
box(hud,"Timer",144,13,87,34,ink,17)
local clock=label(hud,"05:00",144,13,87,34,21,gold)
local icons={}
for i=1,5 do
    local holder=box(hud,"Period"..i,0,0,42,42)
    holder.AnchorPoint=mid
    holder.Position=px(29,30)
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
label(banner,"RETURN TO THE RAFT!",4,6,390,42,29,gold,3)
label(banner,"We set sail soon!",4,48,390,28,19,cream,2)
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
label(reveal,"YOU SURVIVED ANOTHER DAY",5,12,540,36,24,cream,3)
local dayText=label(reveal,"DAY 02",5,42,540,101,76,gold,5)
box(reveal,"Wake",197,146,156,6,aqua,3)
local wash=box(cinema,"Passage",0,0,1,1,ink)
wash.Size=at(1,0,1,0)
wash.BackgroundTransparency=1
local zoom=1
local function resize()
    local size=screen.AbsoluteSize
    zoom=math.clamp(math.min((size.X-125)/254,size.Y/395),.61,1.12)
    hudScale.Scale=zoom
    hud.Position=at(.5,0,0,40*zoom)
    bannerScale.Scale=math.min(zoom,(size.X-12)/398)
    banner.Position=at(.5,0,0,113*zoom)
    last.Position=at(.5,0,0,107*zoom)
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
local function name(n) return string.format("DAY %02d",n) end
local H={}
local previous,phase,seconds,announced,film,lastT
hud.GroupTransparency=1
function H.active(D,info,t,remaining)
    if previous~=info.day or film then
        H.finish()
        previous=info.day
        seconds,announced=nil,false
        title.Text=name(previous)
        title.TextSize=previous>=1000 and 17 or previous>=100 and 21 or 26
        hud.Visible=true
        hudScale.Scale=zoom*.78
        animate(hudScale,{Scale=zoom},.35)
        animate(hud,{GroupTransparency=0},.26)
    end
    local index=D.phase(t,info.length)
    if phase~=index then
        if phase then icons[phase].node.Visible=false end
        phase=index
        local icon=icons[index]
        icon.node.Visible=true
        icon.zoom.Scale=.44
        icon.node.Rotation=-27
        animate(icon.zoom,{Scale=1},.26)
        animate(icon.node,{Rotation=0},.25)
    end
    progress.Size=px(math.max(1,194*math.min(t/info.length,1)),4)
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
    progress.BackgroundColor3=last.Visible and coral or seconds<=D.warning and gold or aqua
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
        lastT=t-.35
        cinema.Enabled=true
        last.Visible,banner.Visible=false,false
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
