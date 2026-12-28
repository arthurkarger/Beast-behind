-- Blender bone-space bake. Decode once, blend poses after the default Animator.
local data=require(script.Parent:WaitForChild("AnglerClips"))
local cf,rot,v=CFrame.new,CFrame.Angles,Vector3.new
local sin,pi=math.sin,math.pi
local neutral=cf()
local function sat(x) return math.clamp(x,0,1) end
local names={"RootJoint","Neck","Right Shoulder","Left Shoulder","Right Hip","Left Hip"}
local clips={}
for id,rows in pairs(data) do
    local clip={duration=rows[#rows][1]/60}
    clips[id]=clip
    for i,row in ipairs(rows) do
        local key={time=row[1]/60}
        for j=1,11 do
            local n=j*4+1
            local scale=j==1 and .0001 or 0
            key[j]=cf(row[2]*scale,row[3]*scale,row[4]*scale,
                row[n]*.0001,row[n+1]*.0001,row[n+2]*.0001,row[n+3]*.0001)
        end
        clip[i]=key
    end
end
local function animation(r,t)
    local age=math.max(0,t-r.t)
    local ph=r.phase
    if ph=="fill" then return "collect",age end
    if ph=="windup" then return "windup",age end
    if ph=="fishing" then
        if age<.55 then return "cast",age end
        return "wait",age-.55,true
    end
    if ph=="bite" then return "bite",t-r.hit end
    if ph=="fight" then
        if t<r.start then return "strike",t-r.start+.35 end
        return r.pull and "reel" or "fight",t-r.start,true
    end
    if ph=="land" then
        local u=t-r.landed
        if u<.85 then return "land",u end
        if u<2.35 then return "show",u-.85 end
        return "stow",u-2.35
    end
    if clips[r.action] and age<clips[r.action].duration then return r.action,age end
    return "idle",age,true
end
local function sample(out,r,t,dt)
    local key,u,loop=animation(r,t)
    local clip=clips[key]
    u=loop and u%clip.duration or math.clamp(u,0,clip.duration)
    local n=2
    while clip[n].time<u and n<#clip do n=n+1 end
    local a,b=clip[n-1],clip[n]
    local f=(u-a.time)/(b.time-a.time)
    local blend=1-math.exp(-(key=="cast" and 45 or 26)*dt)
    for j=1,11 do
        local value=a[j]:Lerp(b[j],f)
        out[j]=out[j] and out[j]:Lerp(value,blend) or value
    end
end
return function(M,Motion,Kit,folder,splash,sound,player)
    local A,poses={},{}
    function A.forget(p) poses[p]=nil end
    function A.pose(p,r,torso,hum,applied,t,dt)
        local root=hum.RootPart
        if not root then return end
        local pose=poses[p] or {}
        poses[p]=pose
        sample(pose,r,t,dt)
        local velocity=root.AssemblyLinearVelocity
        local move=math.clamp(math.max(hum.MoveDirection.Magnitude,Vector3.new(velocity.X,0,velocity.Z).Magnitude/9),0,1)
        local facing=neutral
        if r.to then
            local at=r.to+v(0,0,M.deck.Position.Z-r.baseZ)
            local d=root.CFrame:VectorToObjectSpace(at-root.Position)
            facing=rot(0,math.clamp(math.atan2(-d.X,-d.Z),-.91,.91)*sat((t-r.t)*5),0)
        end
        pose.turn=(pose.turn or neutral):Lerp(facing,1-math.exp(-13*dt))
        for i,name in ipairs(names) do
            local motor=(i==1 and root or torso):FindFirstChild(name)
            if motor then
                local base=motor.Transform
                applied[motor]=applied[motor] or base
                local axis=motor.C0.Rotation
                local q=i==1 and pose.turn*pose[i] or pose[i]
                if i>=5 then q=pose.turn:Inverse()*q end
                local weight=i>=5 and (1-move) or 1
                motor.Transform=base:Lerp(axis:Inverse()*q*axis,weight)
            end
        end
    end
    local function effect(parent,name,color,size)
        local part=Instance.new("Part")
        part.Anchored,part.CanCollide,part.CanQuery,part.CanTouch,part.CastShadow=true,false,false,false,false
        part.Name,part.Size,part.Color=name,size,Color3.fromHex(color)
        part.Material=Enum.Material.SmoothPlastic
        part.Parent=parent
        return part
    end
    local function setup(g)
        local m=g.grip
        for _,p in ipairs(m:GetChildren()) do
            if p.Name=="Pole" or p.Name=="Reed" or p.Name=="Tie" then p:Destroy() end
        end
        g.sections={}
        for j=1,9 do
            local width=.19-j*.011
            local part=effect(m,"Bamboo",j%3==1 and "E96232" or j<=5 and "F2A23A" or "FFE19D",v(.63,width,width))
            part.Shape=Enum.PartType.Cylinder
            g.sections[j]=part
        end
        g.marks=Instance.new("Folder")
        g.marks.Name="Ripples"
        g.marks.Parent=folder
        g.shadow=effect(g.marks,"Shoal","174761",v(1.95,.08,.84))
        g.shadow.Shape=Enum.PartType.Ball
        g.bubbles={}
        for j=1,5 do
            local b=effect(g.marks,"Bubble","D6FFFF",v(.1,.1,.1))
            b.Shape=Enum.PartType.Ball
            g.bubbles[j]=b
        end
        g.rope.Color=ColorSequence.new(Color3.fromHex("FFF6CC"),Color3.fromHex("ACEDFF"))
        g.rope.Segments=14
    end
    function A.clear(g)
        if g.marks then g.marks:Destroy() end
        if g.fish then g.fish:Destroy() end
    end
    local function pole(g,arm,root,pose)
        local grip=arm.CFrame*v(0,-.84,0)
        local q=root.CFrame.Rotation*(pose and pose.turn*pose[7] or rot(-.7,0,0))
        local flex=pose and pose[8] or neutral
        local spin=pose and pose[9] or neutral
        local m=g.grip
        local base=cf(grip)*q
        m:PivotTo(base)
        m.Spool.CFrame=base*cf(-.2,.34,.21)*spin
        m.Crank.CFrame=m.Spool.CFrame*cf(-.27,.21,0)
        local tip=grip
        for j,part in ipairs(g.sections) do
            local axis=q*neutral:Lerp(flex,((j-1)/8)^1.7)
            local step=axis.UpVector*.605
            part.CFrame=cf(tip+.5*step)*axis*rot(0,0,pi*.5)
            tip=tip+step
        end
        m.Tip.CFrame=cf(tip)*q
        return tip
    end
    local function shoal(g,point,t,active)
        g.shadow.Transparency=active and .53 or 1
        if active then
            g.shadow.CFrame=cf(point+v(math.cos(t*2)*1.27,-.095,sin(t*2)*1.27))*rot(0,-t*2+pi*.5,0)
        end
        for j,b in ipairs(g.bubbles) do
            b.Transparency=active and .24 or 1
            if active then
                local age=(t*1.8+j*.27)%1
                local size=.08+.115*sin(age*pi)
                b.Size=v(size,size,size)
                b.Position=point+v(sin(j*5)*age,age*(1-age)*1.22,math.cos(j*5)*age)
            end
        end
    end
    function A.draw(p,r,g,arm,root,t,wave)
        if not g.sections then setup(g) end
        local tip=pole(g,arm,root,poses[p])
        local ph,age=r.phase,t-r.t
        local bob,water=tip+v(.12*sin(t*4),-.95,.13*sin(t*3)),nil
        local shadow=false
        if r.to then
            local pt=r.to+v(0,0,M.deck.Position.Z-r.baseZ)
            water=v(pt.X,Motion.surface(wave,pt.X,pt.Z)+.08,pt.Z)
            local u=sat((age-.18)/(r.duration-.18))
            bob=tip:Lerp(water,u)+v(0,r.height*4*u*(1-u)-.92*(1-u),0)
            if u>=1 and not g.landed then
                g.landed=true
                splash(water,10,false)
                if p==player then sound("impact_water.mp3",1.42,.38) end
            end
            local wait=age-r.duration
            if ph=="fishing" and wait>0 then
                shadow=wait>.64
                local dip=math.max(0,sin(4.4*wait-3.2))^10
                bob=bob+v(0,.055*sin(6*t)-.19*dip,0)
            elseif ph=="bite" then
                shadow=true
                bob=water+v(0,-.48+.08*sin(t*25),0)
                if not g.hit then splash(water,11,false) g.hit=true end
            elseif ph=="fight" then
                local pos=M.fishPos(r.key,t-r.start,r.seed)
                bob=water+v((pos-.5)*5,-.2+.23*sin(t*15),sin(5*t)*.62)
                if t>(g.sprayAt or 0) then g.sprayAt=t+.48 splash(bob,4,false) end
            elseif ph=="land" then
                local elapsed=t-r.landed
                local hand=root.Parent:FindFirstChild("Left Arm") or arm
                local destination=hand.CFrame*v(0,-.86,0)+v(0,.52,0)
                local arc=sat((elapsed-.21)/.64)
                local stow=sat((elapsed-2.35)/.45)
                if not g.fish and stow<.98 then
                    g.fish=Kit.prop(r.key,folder)
                    g.tail={}
                    for _,part in ipairs(g.fish:GetChildren()) do
                        if part.Name=="Tail" or part.Name=="Fork" then
                            g.tail[part]=g.fish:GetPivot():ToObjectSpace(part.CFrame)
                        end
                    end
                    splash(water,17,false)
                end
                if g.fish then
                    local point=water:Lerp(destination,arc)+v(0,15*arc*(1-arc),0)
                    local k=M.species[r.key]
                    local size=math.max(.05,(.82+.28*r.kg/k.max)*(1-stow))
                    local pose=poses[p]
                    local pivot=cf(point)*root.CFrame.Rotation*(pose and pose[10] or neutral)
                    if size~=g.lastSize then g.fish:ScaleTo(size) g.lastSize=size end
                    g.fish:PivotTo(pivot)
                    local hinge=cf(-.35*k.length*size,0,0)
                    local tail=pivot*hinge*(pose and pose[11] or neutral)*hinge:Inverse()
                    for part,offset in pairs(g.tail) do
                        part.CFrame=tail*cf(offset.Position*size)*offset.Rotation
                    end
                    if arc==1 and not g.shown then
                        g.shown=true
                        splash(point,M.species[r.key].tier==5 and 26 or 7,true)
                    end
                    bob=point:Lerp(tip+v(0,-.95,0),sat((elapsed-.81)*3))
                end
            end
        else
            g.landed,g.hit,g.shown=false,false,false
            if g.fish then g.fish:Destroy() g.fish,g.tail,g.lastSize=nil,nil,nil end
            if g.returnAt then
                local u=sat((t-g.returnAt)/.36)
                bob=g.returnFrom:Lerp(bob,u)+v(0,8*u*(1-u),0)
                if u==1 then g.returnAt=nil end
            end
        end
        shoal(g,water,t,shadow)
        g.hook:PivotTo(cf(bob)*rot(.14*sin(t*5),0,.11*sin(t*7)))
        local sag=math.min(2.2,(tip-bob).Magnitude*.066)*(ph=="fight" and .13 or 1)
        local rope=g.rope
        rope.Attachment0.Axis=g.grip.Tip.CFrame:VectorToObjectSpace(v(0,-1,0))
        rope.Attachment1.Axis=g.hook.Pin.CFrame:VectorToObjectSpace(v(0,1,0))
        rope.CurveSize0,rope.CurveSize1=sag,sag
        rope.Enabled=true
    end
    return A
end
