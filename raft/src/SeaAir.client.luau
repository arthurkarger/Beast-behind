-- Small, local, fixed-size effects. No attachments or welds to the walkable deck.
local Players=game:GetService("Players")
local tags=game:GetService("CollectionService")
local Rep=game:GetService("ReplicatedStorage")
local M=require(Rep:WaitForChild("Motion"))
local deck=workspace:WaitForChild("Raft"):WaitForChild("Deck")
local hull=deck.Parent:WaitForChild("Hull")
local mobile=game:GetService("UserInputService").TouchEnabled
local v,cf,rot=Vector3.new,CFrame.new,CFrame.Angles
local sin,cos,clamp=math.sin,math.cos,math.clamp
local art=Instance.new("Folder")
art.Name="Salt"
art.Parent=workspace
local function object(name:string,size:Vector3,color:string): Part
    local p=Instance.new("Part")
    p.Name,p.Color,p.Material=name,Color3.fromHex(color),Enum.Material.Neon
    p.Size,p.Transparency=size,1
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    p.Parent=art
    return p
end
local glints,feet,lights,dust={},{},{},{}
for j=1,mobile and 19 or 32 do
    glints[j]=object("Glint",v(.53+.27*(j%6),.025,.084),"FFF5BC")
end
for j=1,mobile and 15 or 27 do
    local p=object("Print",v(.77,.034,1.06),"A9865F")
    p.Material=Enum.Material.Sand
    feet[j]=p
end
for j=1,mobile and 2 or 4 do
    local p=object("Refraction",v(.1,.1,.1),"AEFFED")
    local light=Instance.new("PointLight")
    light.Range,light.Color,light.Shadows,light.Brightness=11,Color3.fromHex("73F5F0"),false,0
    light.Parent=p
    lights[j]={p,light}
end
for j=1,mobile and 21 or 39 do
    local p=object("Plankton",v(.048,.048,.048),"B6F5EB")
    dust[j]=p
end
local wind: {[BasePart]: any}={}
local steps: {[Player]: any}={}
local function track(p)
    wind[p]={base=p.CFrame,socket=p:GetAttribute("Socket"),offset=p:GetAttribute("Hanging")}
end
for _,p in ipairs(tags:GetTagged("TradeWind")) do track(p) end
tags:GetInstanceAddedSignal("TradeWind"):Connect(track)
tags:GetInstanceRemovedSignal("TradeWind"):Connect(function(p) wind[p]=nil end)
local function breeze(eye:Vector3,t:number)
    local force=.47+.87*(M.storm or 0)+.22*sin(t*.79)
    local base=hull:GetPivot()*cf(0,1.35,0)
    for p,h in pairs(wind) do
        if p.Parent and (eye-p.Position).Magnitude<92 then
            local phase=sin(t*2.73+.44*h.base.X+.22*h.base.Z)
            if h.socket then
                p.CFrame=base*h.socket*rot(.074*force*sin(t*2.7),0,.12*force*cos(2.3*t))*h.offset
            elseif p.Name=="Frond" or p.Name=="Leaflet" or p.Name=="Tuft" then
                if not M.reduced or (eye-p.Position).Magnitude<34 then
                    p.CFrame=h.base*rot(.038*phase*force,0,.042*force*sin(2.45*t+.19*h.base.X))
                end
            elseif p.Name=="Rigging" then p.CFrame=h.base*rot(.007*phase*force,.008*sin(t*4)*force,0)
            elseif p.Name=="Lantern" then p.CFrame=h.base*rot(.093*phase*force,0,.13*sin(t*2.2)*force)
            else
                local y=p.Size.Y*.5
                p.CFrame=h.base*cf(0,y,0)*rot(force*(.085+.055*phase),.048*force*phase,0)*cf(0,-y,0)
            end
        end
    end
end
local playerIndex=0
local ray=RaycastParams.new()
ray.RespectCanCollide,ray.IgnoreWater=true,true
local function trace(eye:Vector3,t:number)
    for _,p in ipairs(Players:GetPlayers()) do
        local ch=p.Character
        local root=ch and ch:FindFirstChild("HumanoidRootPart")
        if root and (root.Position-eye).Magnitude<64 then
            local q=steps[p]
            if not q or q.ch~=ch then
                q={ch=ch,next=0,side=1}
                steps[p]=q
            end
            if root.Position.Y<.15 then q.wet=t
            elseif q.wet and root.Position.Y>1.22 then
                if t-q.wet<2.5 then
                    if not q.drops then
                        local e=Instance.new("ParticleEmitter")
                        e.Texture="rbxasset://textures/particles/sparkles_main.dds"
                        e.Color=ColorSequence.new(Color3.fromRGB(131,225,251))
                        e.Size=NumberSequence.new(.17,.03)
                        e.Speed=NumberRange.new(.23,1.38)
                        e.Lifetime=NumberRange.new(.31,.63)
                        e.Acceleration=v(0,-16,0)
                        e.SpreadAngle=Vector2.new(70,70)
                        e.Rate=0
                        e.Parent=ch:FindFirstChild("Torso") or root
                        q.drops=e
                    end
                    q.dry=t+2.4
                end
                q.wet=nil
            end
            if q.dry and t<q.dry and not q.wet then q.drops:Emit(M.reduced and 1 or 2) end
            if root.Position.Y>1.5 and t>=q.next and (not q.last or (q.last-root.Position).Magnitude>2.48) then
                q.next=t+.16
                ray.FilterDescendantsInstances={ch}
                local hit=workspace:Raycast(root.Position+root.CFrame.RightVector*q.side*.51,v(0,-3.65,0),ray)
                if hit and hit.Material==Enum.Material.Sand and hit.Normal.Y>.72 then
                    q.side,q.last=-q.side,root.Position
                    playerIndex=playerIndex%#feet+1
                    local a=feet[playerIndex]
                    local right=root.CFrame.LookVector:Cross(hit.Normal).Unit
                    a.CFrame=CFrame.fromMatrix(hit.Position+.036*hit.Normal,right,hit.Normal)
                    a:SetAttribute("Step",t)
                end
            end
        end
    end
    for _,p in ipairs(feet) do
        local start=p:GetAttribute("Step")
        if start then
            p.Transparency=clamp(.48+(t-start)*.12,0,1)
            if p.Transparency>=1 then p:SetAttribute("Step",nil) end
        end
    end
end
Players.PlayerRemoving:Connect(function(p) steps[p]=nil end)
local function optical(eye:Vector3,t:number)
    local dive=M.dive or 0
    local level=(M.sunlight or 0)*(1-(M.pressure or 0))
    local night=Rep:GetAttribute("OceanNight") or 0
    local direction=rot(0,M.skyYaw or 0,0).LookVector
    local side=direction:Cross(Vector3.yAxis)
    local tint=Color3.fromHex("FFD490"):Lerp(Color3.fromHex("FFFAD5"),level):Lerp(Color3.fromHex("C9E6FF"),night)
    local visible=(1-dive)*(.72*level+.39*night)*(1-(M.fog or 0))*(1-(M.storm or 0))
    for j,p in ipairs(glints) do
        local light=(.5+.5*sin(2.42*t+j*31.73))^2*visible
        if M.reduced and j%2==0 then light=0 end
        p.Transparency=1-light
        if light>.01 then
            local d=16+71*((j*.61803)%1)
            local at=eye+direction*d+side*(.094*d*sin(j*32.418+sin(t*.46+j)*.31))
            p.Color=tint
            p.CFrame=cf(at.X,M.surface(t,at.X,at.Z)+.1,at.Z)*rot(0,M.skyYaw or 0,0)
        end
    end
    for j,p in ipairs(dust) do
        if dive>.12 and (not M.reduced or j%2==1) then
            local off=v((j*13.12+.28*t-eye.X)%24-12,(j*9.37+.18*t-eye.Y)%20-10,(j*7.61+.21*t-eye.Z)%24-12)
            p.Position=eye+off
            p.Transparency=1-.43*dive*clamp((10-off.Magnitude)*.5,0,1)
        else p.Transparency=1 end
    end
    for j,pair in ipairs(lights) do
        local p,l=pair[1],pair[2]
        l.Brightness=0
        if dive>.2 and level>.1 and (not M.reduced or j==1) then
            local a=t*.38+j*2.4
            local o=v(eye.X+cos(a)*11,eye.Y+2,eye.Z+sin(a)*14)
            local hit=workspace:Raycast(o,v(0,-26,0),ray)
            if hit and hit.Instance==workspace.Terrain then
                p.Position=hit.Position+hit.Normal*2.6
                l.Brightness=(.24+.12*cos(t*2.83+j))*level*dive
            end
        end
    end
end
local last,check=0,0
local start=M.start(workspace.Terrain)
game:GetService("RunService").Heartbeat:Connect(function()
    local t=time()-start
    if t<last or not workspace.CurrentCamera then return end
    last=t+(M.reduced and .085 or .047)
    local eye=workspace.CurrentCamera.CFrame.Position
    if t>=check then
        trace(eye,t)
        check=t+.12
    end
    breeze(eye,t)
    optical(eye,t)
end)
