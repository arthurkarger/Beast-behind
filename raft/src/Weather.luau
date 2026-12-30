-- Shared server clock, local presentation. No replicated per-frame movement.
local rep=game:GetService("ReplicatedStorage")
local Motion=require(rep:WaitForChild("Motion"))
local coast=require(rep:WaitForChild("Coast"))
local sound=game:GetService("SoundService")
local touch=game:GetService("UserInputService").TouchEnabled
local cf,v,rot=CFrame.new,Vector3.new,CFrame.Angles
local function smooth(x) x=math.clamp(x,0,1) return x*x*(3-2*x) end
local function loop(file,speed,repeating)
    local s=Instance.new("Sound")
    s.SoundId="rbxasset://sounds/"..file
    s.Volume,s.Looped,s.PlaybackSpeed=0,repeating,speed
    s.Parent=sound
    return s
end
local wind=loop("action_falling.ogg",.67,true)
local rumble=loop("action_jump_land.mp3",.34,false)
local roll=loop("impact_water.mp3",.29,false)
local function volume(s,n)
    s.Volume=n
    if n>.002 then
        if not s.IsPlaying then s:Play() end
    elseif s.IsPlaying then s:Stop() end
end
local day,id,intensity,seed,arrival,duration
local deck=workspace:WaitForChild("Raft"):WaitForChild("Deck")
local lightField,particles,poses
local function biomes(t: number,level: number)
    local swirl=id=="whirlpool"
    local eye=if swirl then deck:GetAttribute("Vortex") else deck.Position
    if not eye then return end
    if not lightField then
        lightField=Instance.new("Folder")
        lightField.Name="LuminousCurrent"
        particles,poses={},{}
        for i=1,(touch and 45 or 84) do
            local p=Instance.new("Part")
            p.Name=swirl and "Foam" or "Plankton"
            p.Material=Enum.Material.Neon
            p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
            p.Color=Color3.fromHex(swirl and (i%3==0 and "478DD7" or "C8FFFF") or ({"2CFFDF","81CFFF","6DEAF8"})[i%3+1])
            local d=.13+i%6*.044
            p.Size=swirl and v(d*1.7,.15,1.36+d*3) or v(d*1.8,d,d)
            p.Parent=lightField
            particles[i]=p
        end
        lightField.Parent=workspace
    end
    local phase=time()-Motion.start(workspace.Terrain)
    for i,p in ipairs(particles) do
        local radius: number
        local angle: number
        if swirl then
            local u=(i/#particles-t*.108)%1
            radius,angle=1.2+16*u,t*1.82+u*6.1+(i%3)*2.094
            p.Transparency=.13+.65*math.abs(2*u-1)^4
        else
            local wave=i%4
            angle=i*2.4+.043*t
            radius=11+wave*8+3.7*math.sin(angle*3+t*.84+wave*.72)
            p.Transparency=1-level*(.61+.32*math.sin(t*1.65+i))
        end
        local x,z=eye.X+radius*math.cos(angle),eye.Z+radius*math.sin(angle)
        local y=Motion.surface(phase,x,z)
        poses[i]=cf(x,y+(swirl and .11 or .18+.22*math.sin(i+t)),z)*rot(0,-angle,0)
    end
    workspace:BulkMoveTo(particles,poses,Enum.BulkMoveMode.FireCFrameChanged)
end
local squallFolder,nextRain
local drops,frames,bolts={},{},{}
local thunder,lightning,pulse,angle,index
local function changed()
    if lightField then lightField:Destroy() lightField,particles,poses=nil,nil,nil end
    if squallFolder then squallFolder:Destroy() squallFolder=nil end
    drops,frames,bolts={},{},{}
    local meta=string.split(rep:GetAttribute("Waters") or "","|")
    day,id,intensity,seed,arrival,duration=tonumber(meta[1]),meta[2],tonumber(meta[3]),tonumber(meta[4]),tonumber(meta[5]),tonumber(meta[6])
    Motion.discovery=(id=="island" and (meta[7]=="Needles" or meta[7]=="Sundial")) and meta[7] or id
    Motion.storm,Motion.fog,Motion.flash,Motion.throttle=0,0,0,1
    Motion.coast=false
    Motion.glow=0
    nextRain,thunder,lightning,pulse,angle,index=0,nil,21,nil,0,0
    volume(wind,0)
    roll:Stop()
    rumble:Stop()
end
rep:GetAttributeChangedSignal("Waters"):Connect(changed)
changed()
local function approach(now,film,t)
    local left=arrival==0 and duration or arrival-now
    local _,speed=coast.approach(left,duration)
    if film and arrival>0 then speed=smooth(t/1.6) end
    Motion.throttle=speed
    Motion.coast=true
end
local function part(name,size,color)
    local p=Instance.new("Part")
    p.Name=name
    p.Size=size
    p.Color=Color3.fromHex(color)
    p.Material=Enum.Material.SmoothPlastic
    p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
    p.Transparency=1
    p.Parent=squallFolder
    return p
end
local function pool()
    squallFolder=Instance.new("Folder")
    squallFolder.Name="Squall"
    for i=1,(touch and 58 or 96) do
        drops[i]=part("Rain",v(.065,1.2+i%4*.27,.065),"B4E9FF")
    end
    for i=1,4 do
        local p=part("Fork",v(.47,8.85,.44),"D8EEFF")
        p.Material=Enum.Material.Neon
        bolts[i]=p
    end
    squallFolder.Parent=workspace
end
local function squall(t,eye,level,film)
    if not squallFolder then pool() end
    local rain=math.clamp((level-.21)*1.36,0,1)
    local speed=39+intensity*19
    for i,p in ipairs(drops) do
        local y=(i*7.37-t*speed)%24
        local x=(i*17.29+seed)%36-18
        local z=(i*11.91+seed)%37-18
        frames[i]=cf(eye.X+x-y*.17,eye.Y+y-11,eye.Z+z)*rot(.05,0,.17)
        p.Transparency=eye.Y>.1 and 1-.78*rain or 1
    end
    workspace:BulkMoveTo(drops,frames,Enum.BulkMoveMode.FireCFrameChanged)
    if not film and t>=lightning then
        pulse,thunder=t,t+1.15
        index=index+1
        lightning=t+16+((seed+index*1237)%173)*.094
        angle=(seed%628)*.01+index*2.4
    end
    if thunder and t>=thunder and not film then
        thunder=nil
        rumble.Volume,roll.Volume=.36*level,.3*level
        rumble:Play()
        roll:Play()
    end
    local flash=pulse and not film and smooth(1-(t-pulse)/.54) or 0
    Motion.flash=flash*level
    for i,p in ipairs(bolts) do
        local side=i%2==0 and 1 or -1
        p.CFrame=cf(eye.X,0,eye.Z)*rot(0,angle,0)*cf((i-2)*.64,36-7.88*i,-88)*rot(0,0,.47*side+.08)
        p.Transparency=1-.87*flash
    end
end
local function update(info,t,now)
    if not id or id=="supply" or now<nextRain then return end
    nextRain=now+1/(touch and id=="island" and 20 or 30)-.001
    local camera=workspace.CurrentCamera
    if not camera then return end
    if id=="island" then approach(now,info.film,t) return end
    if id=="whirlpool" then
        biomes(t,1)
        wind.PlaybackSpeed=.55+(Motion.surge or 0)*.27
        volume(wind,.09+.14*(Motion.surge or 0))
        return
    end
    if id=="volcano" or id=="ghost" then Motion.coast=true Motion.throttle=0 end
    if id~="storm" and id~="fog" and id~="ghost" and id~="luminous" then return end
    local incoming=info.film and day>info.day
    local a=info.film and (incoming and .22*smooth((t-3)/2) or 1-smooth((t-1)/1.86))
        or .22+.78*smooth(t/24)
    local level=a*intensity
    if id=="luminous" then
        Motion.glow=level
        biomes(t,level)
        wind.PlaybackSpeed=.43
        volume(wind,.039*level)
        return
    end
    if id=="ghost" then level*=.65 end
    if id=="fog" then level*=.46+.54*smooth(.5+.65*math.cos((t+seed%17)*.089)) end
    if id=="storm" then level*=.85+.15*math.sin(t*.16+seed%14) end
    if id=="storm" then
        Motion.storm=level
        squall(t,camera.CFrame.Position,level,info.film)
        wind.PlaybackSpeed=.69+.18*math.sin(t*.64)
        volume(wind,.31*level)
    else
        Motion.fog=level
        wind.PlaybackSpeed=.39+.08*math.sin(seed+t*.17)
        volume(wind,level*(.048+.021*math.sin(t*.37)))
    end
end
return update
