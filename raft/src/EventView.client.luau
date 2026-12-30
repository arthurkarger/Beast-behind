-- One local pool per active event. Nothing replicated every frame, no projectiles with physics.
local rep=game:GetService("ReplicatedStorage")
local run=game:GetService("RunService")
local mobile=game:GetService("UserInputService").TouchEnabled
local deck=workspace:WaitForChild("Raft"):WaitForChild("Deck")
local D=require(rep:WaitForChild("DayConfig"))
local P=require(rep:WaitForChild("SeaPulse"))
local M=require(rep:WaitForChild("Motion"))
local v,cf,rot=Vector3.new,CFrame.new,CFrame.Angles
local sin,cos,pi,clamp=math.sin,math.cos,math.pi,math.clamp
local state,id,seed,day,nextFrame,group
local pool,used,lastCue,sounds={},0,{},{}
local function reset()
    if group then group:Destroy() group=nil end
    pool,lastCue,sounds,used={}, {}, {},0
    M.ash,M.surge=0,nil
    state=D.read(rep:GetAttribute("Voyage"))
    local data=string.split(rep:GetAttribute("Waters") or "","|")
    id,day,seed,nextFrame=data[2],tonumber(data[1]),tonumber(data[4]),0
    if not state or state.film or state.day~=day or not seed then return end
    group=Instance.new("Folder")
    group.Name="Marés_"..id
    group.Parent=workspace
end
local function sound(name,key,age,asset,speed,volume)
    if age<0 or age>.27 or lastCue[name]==key then return end
    lastCue[name]=key
    local s=sounds[name]
    if not s then
        s=Instance.new("Sound")
        s.SoundId="rbxasset://sounds/"..asset
        s.Parent=group
        sounds[name]=s
    end
    s.Volume,s.PlaybackSpeed,s.TimePosition=volume,speed,0
    s:Play()
end
local colors={}
local function draw(pose,size,tone,alpha,form,mat)
    used+=1
    local p=pool[used]
    if not p then
        p=Instance.new("Part")
        p.Name="SeaFX"
        p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
        pool[used]=p
    end
    if not colors[tone] then colors[tone]=Color3.fromHex(tone) end
    p.Shape=form or Enum.PartType.Block
    p.Size,p.CFrame,p.Color,p.Transparency=size,pose,colors[tone],clamp(alpha or 0,0,1)
    p.Material=mat or Enum.Material.Neon
    if not p.Parent then p.Parent=group end
    return p
end
local ball,disc=Enum.PartType.Ball,Enum.PartType.Cylinder
local function circle(at,radius,tone,alpha)
    draw(cf(at)*rot(0,0,pi/2),v(.12,radius*2,radius*2),tone,alpha,disc)
end
local function flame(t,mouth,heat)
    local p=draw(cf(mouth+v(0,7,0)),v(1,1,1),"FF9229",1)
    local light=p:FindFirstChild("Glow")
    if not light then
        light=Instance.new("PointLight")
        light.Name,light.Color,light.Range="Glow",Color3.fromHex("FF6125"),56
        light.Parent=p
        -- Soft ash behind the hot ejecta. Only one emitter exists for this event.
        local smoke=Instance.new("ParticleEmitter")
        smoke.Name="Ash"
        smoke.Texture="rbxasset://textures/particles/smoke_main.dds"
        smoke.Lifetime,smoke.Speed=NumberRange.new(2.7,4.2),NumberRange.new(13,18)
        smoke.Acceleration=v(5,1,0)
        smoke.SpreadAngle=Vector2.new(14,14)
        smoke.Size=NumberSequence.new(11,42)
        smoke.Transparency=NumberSequence.new(.32,1)
        smoke.Rotation,smoke.RotSpeed=NumberRange.new(0,360),NumberRange.new(-22,22)
        smoke.Color=ColorSequence.new(Color3.fromHex("843C31"),Color3.fromHex("463F55"))
        smoke.Parent=p
    end
    local smoke=p:FindFirstChild("Ash")
    smoke.Rate=(mobile and 4 or 7)+heat*6
    light.Brightness=1.4+heat*5
    -- Warm underside, then a drifting column of cooled ash.
    for i=1,(mobile and 8 or 14) do
        local u=(t*.146+i*.618)%1
        local w=(5+u*14)*(1+.36*heat)
        local pt=mouth+v(u*u*38+5*sin(i*5+u),6+u*(49+heat*39),6*cos(i*4+u))
        draw(cf(pt),v(w,w*.74,w),u<.19 and heat>.4 and "F67432" or (i%2==0 and "514054" or "312B41"),
            .55+.45*u,ball,Enum.Material.SmoothPlastic)
    end
    for i=1,(mobile and 14 or 29) do
        local u=(t*(.58+i%3*.07)+i*.716)%1
        local a=i*2.4
        local r=2+u*(7+heat*22)
        local scale=(1-u)*(.9+heat*(1+i%4))
        local h=7+u*(1-u)*(28+heat*(87+i%5*20))
        local pt=mouth+v(r*sin(a),h,r*cos(a))
        draw(cf(pt)*rot(u*5,a,u*2),v(scale,scale*2.1,scale),i%3==1 and "FFD137" or "FF5219",u^3)
    end
end
local function mountain(t)
    local mouth=deck:GetAttribute("Mouth")
    if not mouth then return end
    local heat=P.heat(t,seed)
    M.ash=.23+.69*heat
    flame(t,mouth,heat)
    for wave=1,3 do
        local age=t-P.launch(seed,wave)
        sound("warning",wave,age+P.warning,"action_jump_land.mp3",.32,.49)
        sound("launch",wave,age,"impact_water.mp3",.23,.68)
        if age>=-P.warning and age<14 then
            for slot=1,3 do
                local dt=t-P.impact(seed,wave,slot)
                local at=deck:GetAttribute("Fall"..P.drop(seed,wave,slot))
                if not at or dt>=P.hot then continue end
                local radius=P.impactRadius
                local u=1+dt/P.flight
                if dt<0 then
                    -- Vertical stakes also read through steep ground on a slope.
                    circle(at+v(0,.37,0),radius,"F73114",.68)
                    for j=1,10 do
                        local a=j*pi/5
                        local pos=at+v(cos(a)*radius,1,sin(a)*radius)
                        draw(cf(pos)*rot(0,-a,0),v(.32,3.9+sin(t*5)*.6,1.1),"FFB525",.23)
                    end
                    if u>=0 then
                        local pos=P.arc(mouth,at,u,slot)
                        draw(cf(pos)*rot(u*8,slot,u*4),v(4.8,4.5,4.6),"572842",0,nil,Enum.Material.Basalt)
                        draw(cf(pos)*rot(-u*7,slot,u*6),v(4.9,4.9,4.9),"FF5518",.11)
                        for k=1,7 do
                            local size=4.7-k*.52
                            local prev=P.arc(mouth,at,math.max(0,u-k*.013),slot)
                            draw(cf(prev),v(size,size,size),k<=3 and "FFCB33" or "F94412",k*.095,ball)
                        end
                    end
                else
                    local q=dt/P.hot
                    sound("impact",wave*3+slot,dt,"action_jump_land.mp3",.52,.73)
                    circle(at+v(0,.32,0),radius,q<.6 and "FF5222" or "C44724",.24+q*.32)
                    for j=1,12 do
                        local a=j*pi/6
                        local b=math.min(dt*.62,1)
                        local r=1+(radius-1)*b
                        local pos=at+v(r*cos(a),.6+4*b*(1-b)*(6+j%4),r*sin(a))
                        draw(cf(pos)*rot(q*8,-a,q*4),v(.94,2.8-1.7*b,1.33),j%2==0 and "FFBE32" or "FF4B12",q*.51)
                    end
                end
            end
        end
    end
end
local function breaker(t,now)
    local strike=deck:GetAttribute("BreakerAt")
    if not strike then return end
    local left=strike-now
    if left<0 or left>6 then return end
    sound("breaker",strike,6-left,"impact_water.mp3",.5,.37)
    local side=math.floor(strike)%2==0 and 1 or -1
    local u=1-left/6
    local center=deck.Position
    for i=-9,9 do
        local h=(.8+u*4.3)*(.9+.14*sin(t*3+i*.6))*(1-(i/11)^2)
        local x=center.X+side*(6+left*10+i*i*.083)
        local z=center.Z+i*2.55
        draw(cf(x,h*.28-.39,z)*rot(0,0,-.44*side),v(4.1,h*1.4,3.68),"197997",.3,ball,Enum.Material.SmoothPlastic)
        draw(cf(x-side*.98,h-.69,z),v(2.3,.49+h*.21,3.61),"BAF3F9",.28,ball)
    end
end
local function gulls(t)
    local x,z=deck:GetAttribute("BerthX"),deck:GetAttribute("BerthZ")
    if not x or not z then return end
    local center=deck.Position+v(x+26,28,z-11)
    for i=1,5 do
        local a=t*.21+i*.43
        local base=cf(center+v(20*cos(a),i+3*sin(t*.71+i),20*sin(a)))*rot(0,-a,0)
        for _,s in ipairs({-1,1}) do
            local wing=base*rot(0,0,s*(.26+.47*sin(5*t+i*1.7)))
            draw(wing*cf(s*.69,0,0),v(1.49,.13,.58),"FFF7DF",0,nil,Enum.Material.SmoothPlastic)
            draw(wing*cf(s*1.56,-.16,.1)*rot(0,0,-s*.46),v(.65,.12,.39),"233045",0,nil,Enum.Material.SmoothPlastic)
        end
    end
end
local function water(t)
    local x,z=deck:GetAttribute("BerthX"),deck:GetAttribute("BerthZ")
    local center=deck.Position
    if id=="wreck" then
        local at=deck:GetAttribute("WreckSite")
        if not at then return end
        for i=1,22 do
            local u=(i*.613+t*.22)%1
            local w=.14+u*.24
            draw(cf(at+v(1.7*cos(i+t),-at.Y*u,2*sin(i*7))),v(w,w,w),"A3FAF6",.52,ball)
        end
    elseif id=="ghost" and x and z then
        for i=1,24 do
            local a=i*2.4+.21*t
            local u=(t*.24+i*.168)%1
            local pos=center+v(x+11+10*sin(a),1+u*11,z+18*cos(a))
            draw(cf(pos)*rot(.22,a,.16),v(.13,.42+u,.16),"68FFE7",.9-.77*sin(pi*u),ball)
        end
    elseif id=="whirlpool" then
        M.surge=P.tide(t,seed)
        local at=deck:GetAttribute("Vortex")
        if not at then return end
        local speed=t*.78+.42*sin((t+seed%29)*pi/15)
        for i=1,33 do
            local u=i/33
            local a=5.8*u+speed+i%3*2*pi/3
            local radius=2+14*u
            local pos=at+v(radius*cos(a),.19+.38*u*M.surge,radius*sin(a))
            draw(cf(pos)*rot(0,-a+.24,0),v(.44+1.32*u,.15,1.8+6*u),"7FEEFF",.48+.3*u,ball)
        end
    elseif id=="luminous" or id=="bloom" then
        local bloom=id=="bloom"
        local t0=t*.31
        for i=1,(mobile and 15 or 30) do
            local a=i*2.4+t0*.2
            local r=14+i%8*3.7
            local pos=center+v(cos(a)*r,-1.2-(i%5)+.6*sin(t+i),sin(a)*r)
            local w=.7+.36*math.sin(t*1.7+i)
            draw(cf(pos)*rot(0,-a,0),v(w*.78,.27,w*2),bloom and "E19BFF" or "40FFDA",.32,ball)
        end
    end
end
local function update()
    if not group then return end
    local now=workspace:GetServerTimeNow()
    if now<nextFrame then return end
    nextFrame=now+1/(mobile and 24 or 35)-.001
    local t=D.time(state,now)
    local old=used
    used=0
    if id=="volcano" then mountain(t)
    elseif id=="storm" then breaker(t,now)
    elseif id=="island" then gulls(t)
    else water(t) end
    for i=used+1,old do pool[i].Transparency=1 end
end
rep:GetAttributeChangedSignal("Waters"):Connect(reset)
rep:GetAttributeChangedSignal("Voyage"):Connect(reset)
reset()
local conn=run.Heartbeat:Connect(update)
script.Destroying:Connect(function()
    conn:Disconnect()
    if group then group:Destroy() end
    M.ash,M.surge=0,nil
end)
