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
local projection,origin,clouds,nextRain,source
local drops,frames,bolts,banks={},{},{},{}
local thunder,lightning,pulse,angle,index
local function removeProjection()
    if projection then projection:Destroy() projection=nil end
end
local function changed()
    local oldDay=day
    if clouds then clouds:Destroy() clouds=nil end
    drops,frames,bolts,banks={},{},{},{}
    local meta=string.split(rep:GetAttribute("Waters") or "","|")
    day,id,intensity,seed,arrival,duration=tonumber(meta[1]),meta[2],tonumber(meta[3]),tonumber(meta[4]),tonumber(meta[5]),tonumber(meta[6])
    if day~=oldDay or id~="island" then removeProjection() source=nil end
    Motion.discovery=id
    Motion.storm,Motion.fog,Motion.flash,Motion.throttle=0,0,0,1
    Motion.coast=false
    nextRain,thunder,lightning,pulse,angle,index=0,nil,21,nil,0,0
    volume(wind,0)
    roll:Stop()
    rumble:Stop()
end
rep:GetAttributeChangedSignal("Waters"):Connect(changed)
changed()
local function approach(now,film,t)
    local left=arrival==0 and duration or arrival-now
    local distance,speed=coast.approach(left,duration)
    if film and arrival>0 then speed=smooth(t/1.6) end
    Motion.throttle=speed
    Motion.coast=true
    -- The server hands the original model from storage to the active folder
    -- only at rest. Never translate real colliders, prompts or characters.
    if not projection and left>0 then
        source=rep:FindFirstChild("Landfall_"..day)
        if not source or #source:GetDescendants()~=(source:GetAttribute("Parts") or -1) then return end
        origin=source:GetAttribute("Center")
        if not origin then return end
        projection=source:Clone()
        projection.Name="DistantCoast"
        projection.WorldPivot=cf(origin)
        for _,p in ipairs(projection:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide,p.CanQuery,p.CanTouch=false,false,false
            elseif p:IsA("ProximityPrompt") then p:Destroy() end
        end
    end
    if projection then
        if not source or source.Parent~=rep or left< -2 then removeProjection() return end
        projection:PivotTo(cf(origin-v(0,0,distance)))
        if not projection.Parent then projection.Parent=workspace end
    end
end
local function part(name,size,color)
    local p=Instance.new("Part")
    p.Name=name
    p.Size=size
    p.Color=Color3.fromHex(color)
    p.Material=Enum.Material.SmoothPlastic
    p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
    p.Transparency=1
    p.Parent=clouds
    return p
end
local function pool()
    clouds=Instance.new("Folder")
    clouds.Name="Squall"
    local rng=Random.new(seed)
    for i=1,8 do
        local a=i*math.pi*.25
        local base=rot(0,a,0)*cf(0,rng:NextNumber(24,37),-85)
        for j=-1,1 do
            local w=j==0 and 46 or 31
            local p=part("Cloud",v(w,j==0 and 14 or 8,rng:NextNumber(16,21)),j==0 and "506078" or "647692")
            banks[#banks+1]={p,base*cf(j*21,math.abs(j)*-3,j*4)*rot(0,.16*j,.05*j)}
        end
    end
    for i=1,(touch and 46 or 78) do
        drops[i]=part("Rain",v(.065,1.2+i%4*.27,.065),"B4E9FF")
    end
    for i=1,4 do
        local p=part("Fork",v(.47,8.85,.44),"D8EEFF")
        p.Material=Enum.Material.Neon
        bolts[i]=p
    end
    clouds.Parent=workspace
end
local function squall(t,eye,level,film)
    if not clouds then pool() end
    local anchor=cf(eye.X,math.max(0,eye.Y-8),eye.Z)*rot(0,.046*math.sin(t*.24),0)
    for _,b in ipairs(banks) do
        b[1].Transparency=1-.96*math.min(1,level*1.55)
        b[1].CFrame=anchor*b[2]
    end
    local rain=math.clamp((level-.21)*1.36,0,1)
    local speed=32+intensity*14
    for i,p in ipairs(drops) do
        local y=(i*7.37-t*speed)%24
        local x=(i*17.29+seed)%36-18
        local z=(i*11.91+seed)%37-18
        frames[i]=cf(eye.X+x-y*.17,eye.Y+y-11,eye.Z+z)*rot(.05,0,.17)
        p.Transparency=eye.Y>.1 and 1-.62*rain or 1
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
    if id~="storm" and id~="fog" then return end
    local incoming=info.film and day>info.day
    local a=info.film and (incoming and .22*smooth((t-3)/2) or 1-smooth((t-1)/1.86))
        or .22+.78*smooth(t/24)
    local level=a*intensity
    if id=="storm" then
        Motion.storm=level
        squall(t,camera.CFrame.Position,level,info.film)
        wind.PlaybackSpeed=.69+.18*math.sin(t*.64)
        volume(wind,.24*level)
    else
        Motion.fog=level
        wind.PlaybackSpeed=.39+.08*math.sin(seed+t*.17)
        volume(wind,level*(.048+.021*math.sin(t*.37)))
    end
end
return update
