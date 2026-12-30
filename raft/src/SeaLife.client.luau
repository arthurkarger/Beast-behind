-- Synchronized surface visits and resident shoals. No remote creature ticks.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local B=require(Rep:WaitForChild("Bathymetry"))
local Art=require(Rep:WaitForChild("Pelagic"))
local Bed=require(Rep:WaitForChild("Benthos"))
local Motion=require(Rep:WaitForChild("Motion"))
local M=require(Rep:WaitForChild("Scavenge"))
local deck=workspace:WaitForChild("Raft"):WaitForChild("Deck")
local hull=deck.Parent:WaitForChild("Hull")
local touch=game:GetService("UserInputService").TouchEnabled
local v,cf,rot=Vector3.new,CFrame.new,CFrame.Angles
local sin,cos,clamp=math.sin,math.cos,math.clamp
local flock=Instance.new("Folder")
flock.Name="Pelagic"
flock.Parent=workspace
local actors,divers={},{}
local low=false
local function smooth(x) x=clamp(x,0,1) return x*x*(3-2*x) end
local function actor(id,name,scale,lod)
    local a=actors[id]
    if a and (a.name~=name or a.level~=lod) then Art.free(a.model) a=nil end
    if not a then
        a={name=name,level=lod,model=Art.get(name,lod,flock,scale,.5)}
        actors[id]=a
    end
    a.used=true
    return a
end
local spray={}
for i=1,4 do
    local at=Instance.new("Attachment")
    at.Name="Blow"
    at.Parent=workspace.Terrain
    local fx=Instance.new("ParticleEmitter")
    fx.Texture="rbxasset://textures/particles/smoke_main.dds"
    fx.Color=ColorSequence.new(Color3.fromRGB(215,255,254))
    fx.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.31),NumberSequenceKeypoint.new(1,1)})
    fx.LightEmission,fx.Rate=.29,0
    fx.Size=NumberSequence.new(i==1 and 1.75 or .43,i==1 and 4 or .15)
    fx.Acceleration=v(1,-17,1)
    fx.Speed=NumberRange.new(i==1 and 16 or 4,i==1 and 24 or 10)
    fx.Lifetime=NumberRange.new(.36,i==1 and 1.6 or .82)
    fx.SpreadAngle=Vector2.new(i==1 and 14 or 47,i==1 and 14 or 47)
    fx.Parent=at
    spray[i]=fx
end
local function burst(i,p)
    local e=spray[i]
    e.Parent.WorldPosition=p
    e:Emit(low and 5 or i==1 and 25 or 13)
end
local function gull(t,c)
    local u=t%68
    local a=t*.219
    local island=deck:GetAttribute("BerthX")
    local kind=deck:GetAttribute("BerthKind")
    local shore=island and (not kind or kind=="Needles" or kind=="Sundial")
    local phase=shore and .56 or 1
    local circle=shore and v(island+41,0,(deck:GetAttribute("BerthZ") or 0)-math.max(0,deck.Position.Z+137.5)) or v(0,0,0)
    local rest=smooth((u-19)/7)*smooth((40-u)/7)
    if (Motion.storm or 0)>.3 then rest=0 end
    local target=hull:GetPivot()*cf(-4,1.77,7.54)
    if M.layout and (M.layout.edge[M.rules.edge(-1,0,0,2)] or M.layout.tile[M.rules.key(-1,1,0)] or M.layout.inside[M.rules.key(-1,0,0)]) then rest=0 end
    local function path(k)
        local p=c+circle+v(cos(k)*34,14+3*sin(k*2.15)+(shore and 16 or 0),sin(k)*26)
        return p:Lerp(target.Position,rest)
    end
    local p=path(a)
    local ahead=path(a+.012)+v(0,0,.36*rest)
    local base=CFrame.lookAt(p,ahead)*rot(0,0,-.24*(1-rest))
    local bird=actor("bird","Gull",1,2)
    Art.pose(bird.model,base,t*2.1,.12+(1-rest)*(.45+.4*sin(t*2)))
    Motion.gullAt=p
    if not low then
        local q=c+circle+v(46*cos(a*phase+2),24+3*sin(a)+(shore and 19 or 0),39*sin(a*phase+2))
        Art.pose(actor("wing","Gull",.88,1).model,CFrame.lookAt(q,q+v(-sin(a*phase+2),0,cos(a*phase+2))),t*1.91,.68)
    end
end
local function surface(t,eye)
    local c=v(deck.Position.X,0,deck.Position.Z)
    Motion.gullAt,Motion.whaleAt=nil,nil
    if (c-eye).Magnitude>174 or eye.Y< -16 then return end
    gull(t,c)
    local reach=math.max(16,(deck:GetAttribute("ReachFromCenter") or 0)+7)
    for i=1,low and 1 or 2 do
        local u=(t-i*1.37)%81
        if u<32 then
            local function swim(s)
                local hop=clamp((s%8-2.4)/1.52,0,1)
                local leap=4*hop*(1-hop)
                return c+v(-reach-4*i+2.2*sin(s*.74+i),-1.75+4.43*leap+.31*sin(4*s)-9*(1-smooth(s/3)*smooth((32-s)/3)),(16-s)*2.4+6*cos(s*.38)+i*3)
            end
            local p=swim(u)
            local d=actor("pod"..i,"Dolphin",1.12,2)
            if d.above~=nil and d.above~=(p.Y>0) then burst(1+i,p) Motion.splashAt=p Motion.splashTime=t end
            d.above=p.Y>0
            Art.pose(d.model,CFrame.lookAt(p,swim(u+.06)),u*.99)
        end
    end
    local age=t%137
    if age<37 then
        local lift=smooth((age-3)/10)*smooth((34-age)/11)
        local p=c+v(-math.max(76,reach+21)+6*sin(age*.18),-14.5+14.1*lift,62-age*3.73)
        local w=actor("whale","Whale",4.42,2)
        Art.pose(w.model,cf(p)*rot(.23*cos((age-3)*.126),-.15,0),age*.24)
        Motion.whaleAt=p
        if age>13 and age<16 and not w.blow then
            burst(1,p+v(0,3.78,-2.76))
            burst(4,p+v(0,1,-9))
            w.blow=true
        end
    end
end
local function refuge(p)
    local h=B.field(p.X,p.Z)
    -- Leave clearance over the original shared mining banks.
    if Motion.reefs then
        local at=p-deck.Position
        for _,bank in ipairs(Motion.reefs) do
            if (at.X-bank.X)^2+(at.Z-bank.Z)^2<9^2 then h=math.max(h,bank.Y-1) end
        end
    end
    return v(p.X,clamp(p.Y,h+4,-1.38),p.Z)
end
local function danger(at)
    local avoid=Vector3.zero
    for _,p in ipairs(divers) do
        local away=at-p
        local r=away.Magnitude
        if r<10 then avoid+=away*(1-r*.1)*15/math.max(.24,r) end
    end
    return avoid
end
local function school(t,dt,eye)
    local cx,cz=math.floor(eye.X/48),math.floor(eye.Z/48)
    local slots={}
    for x=cx-1,cx+1 do for z=cz-1,cz+1 do
        local seed=B.hash(x,z,65)*53
        local home=v(x*48+24+7*cos(seed),0,z*48+24+6*sin(seed))
        local h,r,k,d=B.field(home.X,home.Z)
        local yaw=seed+t*(.18+.088*k)
        local y=-4+(math.max(h+8,-38-23*d)+4)*smooth((-eye.Y-10)/32)
        local p=refuge(home+v(13*cos(yaw),y+2*sin(yaw*1.7),10*sin(yaw)))
        local dist=(eye-p).Magnitude
        if dist<58 then table.insert(slots,{p=p,home=home,score=dist-6*(k+r),yaw=yaw,id=x..":"..z,seed=seed,deep=d}) end
    end end
    table.sort(slots,function(a,b) return a.score<b.score end)
    for n=1,math.min(#slots,low and 1 or 2) do
        local s=slots[n]
        local a=s.yaw
        local dir=v(-sin(a),0,cos(a))
        local right=v(dir.Z,0,-dir.X)
        local kind=s.p.Y< -40 and "Lanternfish" or s.seed%2>1 and "Tang" or "Wrasse"
        local peers={}
        for j=1,low and 5 or touch and 8 or 12 do
            local f=actor(s.id.."fish"..j,kind,.66+.4*B.hash(j,n,8),n==1 and 2 or 1)
            local u=t*.64+j*2.4+s.seed
            local target=s.p+right*(sin(u)*(.5+.23*j))+dir*(1.65-j*.54)+v(0,1.06*cos(u*.63+j),0)
            f.pos=f.pos or target
            local sep=Vector3.zero
            for _,p in ipairs(peers) do
                local delta=f.pos-p
                if delta.Magnitude<1.25 then sep+=delta*2.53 end
            end
            local want=dir*3.13+(target-f.pos)*1.42+danger(f.pos)+sep
            f.vel=(f.vel or dir):Lerp(want,1-math.exp(-dt*4))
            f.pos=refuge(f.pos+f.vel*dt)
            peers[j]=f.pos
            local aim=f.vel.Magnitude>.05 and f.vel or dir
            Art.pose(f.model,CFrame.lookAt(f.pos,f.pos+aim)*rot(0,0,.12*sin(u)),t*2.58+j*.37)
        end
        if n==1 then
            local rare=s.deep>.36 and eye.Y< -30
            local key=rare and "Ray" or "Turtle"
            local p=refuge(s.home+v(15*cos(a*.47),rare and -51 or -7+2.2*sin(a*.8),15*sin(a*.47)))
            local m=actor(key..s.id,key,rare and 1.41 or 1,2)
            Art.pose(m.model,CFrame.lookAt(p,p+v(-sin(a*.47),.06,cos(a*.47))),t*(rare and .38 or .58),rare and 1.45 or 1)
        end
    end
end
local elapsed,mean=0,1/60
game:GetService("RunService").Heartbeat:Connect(function(dt)
    if not workspace.CurrentCamera then return end
    mean+=(math.min(.1,dt)-mean)*.025
    if mean>.035 then low=true elseif mean<.026 then low=false end
    Motion.reduced=low
    elapsed+=dt
    if elapsed<1/(low and 16 or touch and 24 or 32) then return end
    dt=math.min(.14,elapsed)
    elapsed=0
    local eye=workspace.CurrentCamera.CFrame.Position
    local t=workspace:GetServerTimeNow()
    table.clear(divers)
    for _,p in ipairs(Players:GetPlayers()) do
        local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
        if root and root.Position.Y<1 then table.insert(divers,root.Position) end
    end
    for _,a in pairs(actors) do a.used=false end
    surface(t,eye)
    if eye.Y<12 then school(t,dt,eye) end
    for id,a in pairs(actors) do if not a.used then Art.free(a.model) actors[id]=nil end end
    Bed.step(eye,t,low,touch)
    Art.flush()
end)
