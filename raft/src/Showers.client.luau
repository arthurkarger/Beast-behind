-- Ordinary rain has its own clock, independent of the event of the day.
local Rep=game:GetService("ReplicatedStorage")
local Players=game:GetService("Players")
local M=require(Rep:WaitForChild("Scavenge"))
local Motion=require(Rep:WaitForChild("Motion"))
local began=Motion.start(workspace.Terrain)
local mobile=game:GetService("UserInputService").TouchEnabled
local cf,v,rot=CFrame.new,Vector3.new,CFrame.Angles
local start,duration,peak
local function read()
    local a=string.split(Rep:GetAttribute("Shower") or "","|")
    start,duration,peak=tonumber(a[1]),tonumber(a[2]),tonumber(a[3])
end
Rep:GetAttributeChangedSignal("Shower"):Connect(read)
read()
local sound=Instance.new("Sound")
sound.Name="Rain on water"
sound.SoundId="rbxassetid://9112854613"
sound.Volume,sound.Looped=0,true
sound.Parent=game:GetService("SoundService")
local eq=Instance.new("EqualizerSoundEffect")
eq.Parent=sound
local params=RaycastParams.new()
params.RespectCanCollide=true
local folder=Instance.new("Folder")
folder.Name="Showers"
local drops,clouds={},{}
local function sprite(name,color,size)
    local p=Instance.new("Part")
    p.Name,p.Size,p.Color=name,size,Color3.fromHex(color)
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    p.Material=Enum.Material.SmoothPlastic
    p.Transparency=1
    p.Parent=folder
    return p
end
local function init()
    local rng=Random.new(719)
    for i=1,(mobile and 72 or 132) do
        local p=sprite("Rain","D8F6FF",v(.054,rng:NextNumber(.75,1.47),.054))
        local ripple
        if i%3==1 then
            ripple=sprite("Ripple","D4FAFF",v(.03,.5,.5))
            ripple.Shape=Enum.PartType.Cylinder
        end
        drops[i]={p=p,ring=ripple,speed=rng:NextNumber(1.4,2.1),offset=rng:NextNumber(0,1)}
    end
    for i=1,7 do
        local base=rot(0,i*math.pi*2/7,0)*cf(0,31+i%3*5,-75)
        for j=-1,1 do
            local p=sprite("Cloud",j==0 and "9FBACA" or "B8CED9",v(j==0 and 39 or 22,j==0 and 12 or 7,18))
            clouds[#clouds+1]={p,base*cf(17*j,math.abs(j)*-2,2*j)}
        end
    end
end
local step,check,covered=0,0,false
local rng=Random.new()
local deck=workspace:WaitForChild("Raft"):WaitForChild("Deck")
game:GetService("RunService").Heartbeat:Connect(function()
    local t=workspace:GetServerTimeNow()
    if t<step then return end
    step=t+1/(mobile and 24 or 30)-.001
    local cam=workspace.CurrentCamera
    local level=M.rainLevel(t,start,duration,peak)
    if (Motion.storm or 0)>0 then level=0 end
    Motion.rain=level
    if not cam or level==0 then
        if folder.Parent then folder.Parent=nil sound:Stop() end
        return
    end
    if not folder.Parent then
        if not drops[1] then init() end
        folder.Parent=workspace
        sound:Play()
    end
    local eye=cam.CFrame.Position
    local character=Players.LocalPlayer.Character
    local head=character and character:FindFirstChild("Head")
    local focus=head and head.Position or eye
    if t>=check then
        check=t+.23
        local characters={}
        for _,p in ipairs(Players:GetPlayers()) do
            if p.Character then characters[#characters+1]=p.Character end
        end
        params.FilterDescendantsInstances=characters
        covered=workspace:Raycast(focus,v(0,180,0),params)~=nil
    end
    local muffled=covered or eye.Y<0
    eq.HighGain,eq.MidGain=muffled and -19 or 0,muffled and -8 or 0
    sound.Volume=sound.Volume+((muffled and .1 or .42)*level-sound.Volume)*.18
    local sky=cf(eye.X,0,eye.Z)*rot(0,(t-start)*.011,0)
    for _,a in ipairs(clouds) do
        a[1].CFrame,a[1].Transparency=sky*a[2],1-level*.9
    end
    local z=deck.Position.Z
    for i,a in ipairs(drops) do
        local age=((t-start)*a.speed+a.offset)%1
        if not a.age or age<a.age or a.start~=start then
            a.start=start
            local spread=i%3==1 and 12 or 28
            local x=focus.X+rng:NextNumber(-spread,spread)
            local dz=focus.Z+rng:NextNumber(-spread,spread)
            local hit=workspace:Raycast(v(x,focus.Y+45,dz),v(0,-90,0),params)
            a.hit=hit and hit.Position or v(x,0,dz)
            a.sea=not hit or hit.Material==Enum.Material.Water
            a.deckZ=hit and hit.Instance:IsDescendantOf(deck.Parent) and z or nil
        end
        a.age=age
        local pt=a.hit
        if a.deckZ then pt=pt+v(0,0,z-a.deckZ)
        elseif a.sea then pt=v(pt.X,Motion.surface(time()-began,pt.X,pt.Z),pt.Z) end
        local height=(.78-age)*34
        if height>0 then a.p.CFrame=cf(pt+v(-.086*height,height+.62,0))*rot(0,0,.086) end
        a.p.Transparency=height>0 and eye.Y>0 and 1-.76*level or 1
        if a.ring then
            local f=(age-.78)/.22
            a.ring.Transparency=f>=0 and 1-level*(1-f)*.82 or 1
            if f>=0 then
                local width=.19+f*.77
                a.ring.Size=v(.042,width,width)
                a.ring.CFrame=cf(pt+v(0,.09,0))*rot(0,0,math.pi/2)
            end
        end
    end
end)
