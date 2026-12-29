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
                row[1].Position=v(center.X+x,-.68,center.Z+z)
                row[2].Position=v(center.X+x+6+sin(t*.34+j),math.min(-17,center.Y-16),center.Z+z+5)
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
    local prior,above,splash,rays,impact
    return function(t,eye,center)
        if t<nextFrame then return end
        local dt=clamp(t-elapsed,0,.1)
        nextFrame,elapsed=t+(touch and 1/25 or 1/35),t
        local speed=clamp(motion.throttle or 1,0,1)
        travel=(travel+dt*speed*.48)%1
        local h=motion.surface(t,eye.X,eye.Z)
        local wet=clamp((h-eye.Y+.06)*.84,0,1)
        motion.dive=(motion.dive or 0)+(wet-(motion.dive or 0))*(1-math.exp(-14*dt))
        motion.pressure=clamp((-eye.Y-5)/78,0,1)
        if eye.Y<4 then
            if not rays then rays=shafts(deep) end
            rays(t,eye,wet*(motion.sunlight or 1)*(1-motion.pressure)^2)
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
