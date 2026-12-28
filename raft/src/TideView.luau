-- Local optics. The terrain, reef collisions and dive limits stay server-side.
local players=game:GetService("Players")
local touch=game:GetService("UserInputService").TouchEnabled
local cf,v,rot=CFrame.new,Vector3.new,CFrame.Angles
local clamp,sin,cos=math.clamp,math.sin,math.cos
local function piece(parent,name,color)
    local p=Instance.new("Part")
    p.Name,p.Color,p.Material=name,Color3.fromHex(color),Enum.Material.SmoothPlastic
    p.Size=v(1,1,1)
    p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
    p.Transparency=1
    p.Parent=parent
    return p
end
local function stroke(parent,name,color)
    local p=piece(parent,name,color)
    local mesh=Instance.new("SpecialMesh")
    mesh.MeshType=Enum.MeshType.Sphere
    mesh.Parent=p
    return {p=p,mesh=mesh}
end

-- Reuse a small grid in world space. Only the strip crossing the far edge
-- needs to be reseeded when the camera moves to the next cell.
local function seabed(folder)
    local side=touch and 5 or 7
    local half=math.floor(side/2)
    local cells={}
    local lastX,lastZ
    for i=1,side*side do
        local m={}
        for j,col in ipairs({"A3AD82","E9CB96","618F83","507A75","268576","54AD68"}) do
            m[j]=piece(folder,"Lagoon",col)
        end
        cells[i]=m
    end
    return function(eye)
        local x,z=math.floor(eye.X/19),math.floor(eye.Z/19)
        if lastX==x and lastZ==z then return end
        lastX,lastZ=x,z
        for i=x-half,x+half do
            for j=z-half,z+half do
                local m=cells[(i%side)*side+(j%side)+1]
                if m.x~=i or m.z~=j then
                    m.x,m.z=i,j
                    local rng=Random.new(317+827*i+13117*j)
                    local pivot=cf(19*i+rng:NextNumber(4,15),-16,19*j+rng:NextNumber(4,15))*rot(0,rng:NextNumber(-.61,.61),0)
                    local length=rng:NextNumber(4,12)
                    local tall=rng:NextNumber(.46,1.8)
                    for k,p in ipairs(m) do
                        if k<3 then
                            p.Size=v(length/k,.36,.78+k*.35)
                            p.CFrame=pivot*cf(1.26*k,-.09,k*1.89)*rot(0,.08*k,0)
                        elseif k<5 then
                            p.Size=v(2.42-(k-3),tall*(5-k)*.53,1.32)
                            p.CFrame=pivot*cf(1.35*(k-3),.06,.11*k)*rot(.94*k,.13,-.17)
                        else
                            p.Size=v(.32,tall+.36,.49)
                            p.CFrame=pivot*cf(-1.4+(k-5.5)*.62,.35*tall,.7)*rot(.4,5.5-k,0)
                        end
                        p.Transparency=0
                    end
                end
            end
        end
    end
end

-- A few soft rays share the same origin and disappear in deep shadow.
local function shafts(folder)
    local holder=piece(folder,"Shafts","FFFFFF")
    holder.CFrame=cf(0,0,0)
    local beams={}
    for j=1,(touch and 5 or 9) do
        local a,b=Instance.new("Attachment"),Instance.new("Attachment")
        a.Parent,b.Parent=holder,holder
        local light=Instance.new("Beam")
        light.Name="Sunshaft"
        light.Attachment0,light.Attachment1=a,b
        light.FaceCamera=true
        light.Width0,light.Width1=.36+j%3*.4,1.6+j%4
        light.LightInfluence,light.LightEmission=0,.8
        light.Color=ColorSequence.new(Color3.fromHex("9AF7F6"))
        light.Segments=6
        light.Parent=holder
        beams[j]={a,b,light}
    end
    local level
    return function(t,center,brightness)
        local q=math.floor(brightness*10+.5)
        local fade
        if q~=level then
            local key=NumberSequenceKeypoint.new
            fade=NumberSequence.new({key(0,1),key(.17,1-.008*q),key(.55,1-.004*q),key(1,1)})
            level=q
        end
        for j,row in ipairs(beams) do
            if fade then row[3].Transparency=fade row[3].Enabled=q>0 end
            if q>0 then
                local x=sin(j*13.1)*25+1.38*sin(t*.29+j)
                local z=cos(j*7.3)*24+2*sin(j*6.3)
                row[1].Position=center+v(x,-.68,z)
                row[2].Position=center+v(x+4.2+sin(t*.34+j),-15.82,z+2.8)
            end
        end
    end
end

return function(motion,parent)
    local player=players.LocalPlayer
    local deep=Instance.new("Folder")
    deep.Name="Lagoa"
    local wake,drops={},{}
    for j=1,(touch and 14 or 22) do
        wake[j]=stroke(parent,"Wake",j%3==0 and "7BEBE9" or "D2FFFC")
    end
    for j=1,11 do drops[j]=stroke(parent,"Dive",j%3==0 and "7CE9FF" or "E0FDFF") end
    local nextFrame,travel,elapsed=0,0,0
    local prior,above,splash,paint,rays,impact
    return function(t,eye,center)
        if t<nextFrame then return end
        local dt=clamp(t-elapsed,0,.1)
        nextFrame,elapsed=t+(touch and 1/25 or 1/35),t
        local speed=clamp(motion.throttle or 1,0,1)
        travel=(travel+dt*speed*.48)%1
        local h=motion.surface(t,eye.X,eye.Z)
        local wet=clamp((h-eye.Y+.06)*.84,0,1)
        motion.dive=(motion.dive or 0)+(wet-(motion.dive or 0))*(1-math.exp(-14*dt))
        if eye.Y<4 then
            if not paint then paint,rays=seabed(deep),shafts(deep) end
            paint(eye)
            rays(t,center,wet*(motion.sunlight or 1))
            if not deep.Parent then deep.Parent=workspace end
        elseif deep.Parent and eye.Y>6 then deep.Parent=nil end

        local char=player.Character
        local root=char and char:FindFirstChild("HumanoidRootPart")
        if root~=prior then prior,above=root,false end
        if root then
            local p=root.Position
            if p.Y>2 then above=true end
            if above and p.Y<.56 then
                above=false
                if root.AssemblyLinearVelocity.Y<1 then
                    splash,impact=t,v(p.X,0,p.Z)
                end
            end
        end
        if splash then
            local u=clamp((t-splash)*1.68,0,1)
            for j,d in ipairs(drops) do
                local a=j*2.4
                local radius=.7+(1.7+.6*sin(j))*u
                local x,z=impact.X+radius*cos(a),impact.Z+radius*sin(a)
                local y=motion.surface(t,x,z)+.08+u*(1-u)*(5.8+2.9*sin(j*7))
                d.mesh.Scale=v(.24,.42+.19*cos(j),.24)*(1-.72*u)
                d.p.CFrame=cf(x,y,z)*rot(-a,(u-.5)*1.9,0)
                d.p.Transparency=u^4
            end
            if u>=1 then splash=nil end
        end
        for j,d in ipairs(wake) do
            if speed<.04 or wet>.52 then
                if d.p.Transparency~=1 then d.p.Transparency=1 end
            else
                local side=j%2==0 and 1 or -1
                local u=(travel+j*.61803)%1
                local x=center.X+side*(8.98+u*u*3.4+.29*sin(j+t*1.7))
                local z=center.Z-7.9+u*25
                local y=motion.surface(t,x,z)
                local slope=(motion.surface(t,x,z+1)-motion.surface(t,x,z-1))*.5
                d.mesh.Scale=v(.24+.18*sin(j*8)^2,.105,1.53+.9*cos(j*5))
                d.p.CFrame=cf(x,y+.049,z)*rot(0,side*u*.23,-slope)
                d.p.Transparency=1-.82*speed*sin(math.pi*u)^.57
            end
        end
    end
end
