-- Client-only equipment, animation overlays and feedback. No hit decisions.
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local player=game:GetService("Players").LocalPlayer
local M=require(Rep:WaitForChild("Scavenge"))
local Kit=require(Rep:WaitForChild("Kit"))
local Motion=require(Rep:WaitForChild("Motion"))
local cf,rot,v,rgb=CFrame.new,CFrame.Angles,Vector3.new,Color3.fromRGB
local sin,pi=math.sin,math.pi
local function clock() return workspace:GetServerTimeNow() end
local function clamp(n) return math.clamp(n,0,1) end
local function ease(n) n=clamp(n) return n*n*(3-2*n) end
local folder=Instance.new("Folder")
folder.Name="SalvageProps"
folder.Parent=workspace
local deck=workspace:WaitForChild("Raft"):WaitForChild("Deck")
M.deck=deck
local center=M.flat(deck.Position)
local start=Motion.start(workspace.Terrain)
local view={rigs={},floats={}}
local gear,applied,openings={},{},{}
local function sound(file,speed,gain,duration)
    local s=Instance.new("Sound")
    s.SoundId="rbxasset://sounds/"..file
    s.PlaybackSpeed,s.Volume=speed,gain
    s.Parent=game:GetService("SoundService")
    s:Play()
    game:GetService("Debris"):AddItem(s,duration or 1.2)
    return s
end
local function ball(size,col)
    local p=Instance.new("Part")
    p.Shape=Enum.PartType.Ball
    p.Size=v(size,size,size)
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    p.Color,p.Material,p.Transparency=col,Enum.Material.Neon,1
    p.Parent=folder
    return p
end
local pool,index={},0
for i=1,36 do pool[i]={p=ball(.2,rgb(255,255,255))} end
local function splash(pos,count,gold)
    for i=1,count do
        index=index%#pool+1
        local d=pool[index]
        local a=i*2.4+math.random()
        d.t,d.pos,d.speed=clock(),pos,v(sin(a)*3,4+math.random()*4,math.cos(a)*3)
        d.life=gold and .46 or .37
        d.p.Color=gold and rgb(255,198,70) or (i%2==0 and rgb(112,237,255) or rgb(255,255,255))
        d.p.Transparency=0
    end
end
function view.buildEffect(pos,removing)
    if (workspace.CurrentCamera.CFrame.Position-pos).Magnitude>65 then return end
    splash(pos+v(0,.7,0),9,true)
    sound("action_jump_land.mp3",removing and .82 or 1.32,.34)
end
function view.chime() sound("volume_slider.ogg",.76,.26) end
local swings={}
function view.impact(p,tool,left,where)
    if not p then return end
    swings[p]=clock()
    local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
    if not root then return end
    if p==player then
        if tool=="Cup" then sound("impact_water.mp3",1.25,.32)
        elseif tool=="Bandage" then sound("volume_slider.ogg",1.38,.24)
        elseif tool=="Spear" then sound("action_falling.ogg",2,.27,.26)
        else sound("action_jump_land.mp3",tool=="Pick" and 1.72 or tool=="Hammer" and 1.37 or .91,.43) end
    end
    local at=where or root.Position+root.CFrame.LookVector*2
    if (workspace.CurrentCamera.CFrame.Position-at).Magnitude<52 then splash(at,left==0 and 13 or 5,tool~="Cup") end
end
local fin,tail,aim,heading,mode,pose
function view.shark(pos,dir,state)
    if not pos then
        if fin then fin:Destroy() tail:Destroy() end
        fin,tail,pose,aim=nil,nil,nil,nil
        return
    end
    if not fin then fin=Kit.prop("Shark",folder) tail=Kit.prop("SharkTail",folder) end
    if state~=mode and (state=="attack" or state=="warning") then splash(center+pos,14,false) end
    aim,heading,mode=pos,dir,state
end
local function swim(t,dt)
    if not aim then return end
    local frequency=mode=="patrol" and 4.5 or mode=="recover" and 3 or 9
    local height=mode=="attack" and .15 or mode=="warning" and -.48 or mode=="recover" and -2.1 or -1.05
    local pt=aim+v(0,height+.11*sin(t*3),0)
    local goal=CFrame.lookAt(pt,pt+heading)
    pose=pose and pose:Lerp(goal,1-math.exp(-15*dt)) or goal
    local base=cf(center)*pose*rot(.035*sin(t*3),.055*sin(t*frequency),.058*sin(t*frequency*.5))
    fin:PivotTo(base)
    fin.Jaw.CFrame=base*cf(0,-.92,-2.55)*rot(mode=="warning" and -.42 or .087,0,0)
    tail:PivotTo(base*cf(0,0,2.93)*rot(0,.42*sin(t*frequency-.58),0))
end
function view.buildError() sound("volume_slider.ogg",.6,.19) end
local trail={}
for i=1,11 do trail[i]=ball(i==11 and .58 or .135,i==11 and rgb(255,189,55) or rgb(255,255,245)) end
function view.aim(from,to)
    for i,p in ipairs(trail) do
        if from then
            local u=i/#trail
            p.Position=from:Lerp(to,u)+v(0,4*(2.8+(M.flat(from)-to).Magnitude*.116)*u*(1-u)+.13,0)
            p.Transparency=.08
        elseif p.Transparency~=1 then p.Transparency=1 end
    end
end
function view.add(f)
    local old=view.floats[f.id]
    if old then old.f=f return end
    local prop=Kit.prop(f.k..f.variant,folder)
    prop:PivotTo(cf(M.drift(f,clock())))
    view.floats[f.id]={f=f,m=prop}
end
function view.gone(id)
    local entry=view.floats[id]
    if entry then Kit.recycle(entry.m) view.floats[id]=nil end
end
local function dropGear(p)
    local g=gear[p]
    if not g then return end
    g.grip:Destroy()
    if g.hook then g.hook:Destroy() end
    gear[p]=nil
end
function view.leave(p)
    view.rigs[p]=nil swings[p]=nil
    dropGear(p)
end
local function equip(p,rod)
    local grip=Kit.prop(rod and "Rod" or "Grip",folder)
    local hook=Kit.prop(rod and "Bobber" or "Hook",folder)
    local a=Instance.new("Attachment")
    a.Parent=rod and grip.Tip or grip.Axle
    local b=Instance.new("Attachment")
    b.Parent=rod and hook.Pin or hook.Shank
    local rope=Instance.new("Beam")
    rope.Attachment0,rope.Attachment1=a,b
    rope.Width0,rope.Width1=rod and .029 or .085,rod and .022 or .07
    rope.FaceCamera=true
    rope.Segments=8
    rope.Color=ColorSequence.new(rgb(255,209,129),rgb(201,138,63))
    rope.Enabled=false
    rope.Parent=a
    gear[p]={grip=grip,hook=hook,rope=rope,rod=rod}
    return gear[p]
end
local charging,reeling
function view.rig(p,r)
    if not p then return end
    local prev=view.rigs[p]
    view.rigs[p]=r
    if r.rod and r.phase=="idle" and prev and prev.rod and prev.phase~="idle" then
        local g=gear[p]
        if g and g.hook then g.returnAt,g.returnFrom=clock(),g.hook:GetPivot().Position end
    end
    if r.phase=="float" and prev and prev.phase=="fly" then splash(r.to,10,false) end
    if p~=player or (prev and prev.phase==r.phase and r.action~="equip") then return end
    if charging then charging:Stop() charging=nil end
    if reeling then reeling:Stop() reeling=nil end
    if r.phase=="bite" then sound("volume_slider.ogg",1.45,.48)
    elseif r.phase=="fishing" then sound("action_falling.ogg",2.4,.24,.42)
    elseif r.phase=="charge" then
        charging=sound("action_footsteps_plastic.mp3",1.45,.16,1.05)
    elseif r.phase=="fly" then sound("action_falling.ogg",2.42,.27,.35)
    elseif r.phase=="float" then sound("impact_water.mp3",1.37,.4)
    elseif r.phase=="reel" then reeling=sound("action_swim.mp3",1.54,.22,3.1)
    elseif r.action=="equip" and r.equipped then sound("action_jump_land.mp3",1.86,.27) end
end
function view.earned(p,key,variant)
    local root=p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local base=root.CFrame*cf(1.65,-.75,-2.1)
    if M.items[key] and M.items[key].cooks then
        local fish=Kit.prop(key,folder)
        fish:PivotTo(base)
        game:GetService("Debris"):AddItem(fish,1.05)
        local tween=game:GetService("TweenService")
        for _,part in ipairs(fish:GetChildren()) do
            tween:Create(part,TweenInfo.new(.95,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{
                CFrame=part.CFrame+v(0,3,0),Transparency=1}):Play()
        end
    end
    if key=="Barrel" or key=="Crate" then
        local barrel=Kit.prop(key..variant,folder)
        barrel:PivotTo(base)
        local lid={}
        for _,part in ipairs(barrel:GetChildren()) do
            part.Transparency=0
            if part.Name:sub(1,3)=="Lid" then lid[part]=base:ToObjectSpace(part.CFrame) end
        end
        table.insert(openings,{t=clock(),m=barrel,lid=lid,cf=base})
        if p==player then sound("action_jump_land.mp3",.73,.5) end
    end
    splash(base.Position,key=="TideChest" and 16 or 7,true)
    if key=="TideChest" and p==player then sound("volume_slider.ogg",.92,.34) end
    if p==player then sound("volume_slider.ogg",key=="Barrel" and 1.18 or 1.6,.32) end
end
-- Undo only the overlay before Animator evaluates the next frame. Apply
-- an upper-arm pose after Animator, leaving locomotion and swimming intact.
Run.PreAnimation:Connect(function()
    for motor,base in pairs(applied) do
        if motor.Parent then motor.Transform=base end
        applied[motor]=nil
    end
end)
Run.PreSimulation:Connect(function()
    local t=clock()
    for p,r in pairs(view.rigs) do
        local ch=p.Character
        local torso=ch and ch:FindFirstChild("Torso")
        local motor=torso and torso:FindFirstChild("Right Shoulder")
        local hum=ch and ch:FindFirstChildOfClass("Humanoid")
        if (r.equipped or r.tool or (swings[p] and t-swings[p]<.5)) and motor and hum and hum.Health>0 and hum:GetState()~=Enum.HumanoidStateType.Swimming then
            local age=math.max(0,t-r.t)
            local angle=.44+.024*sin(3*t)
            if swings[p] and t-swings[p]<.48 then
                angle=.88+1.26*sin((t-swings[p])/.48*pi)
            elseif r.tool then angle=.7
            elseif r.rod then angle=r.phase=="bite" and 1.24+.08*sin(age*17) or r.phase=="fishing" and 1.13 or .77
            elseif r.phase=="charge" then angle=.44+1.95*ease(age/.42)
            elseif r.phase=="fly" then angle=2.39-1.37*ease(age/.22)+.19*ease((age-.22)/.3)
            elseif r.phase=="float" then angle=1.21+.04*sin(t*4)
            elseif r.phase=="reel" then angle=1.12+.32*sin(age*13)
            elseif r.action=="equip" then angle=angle*ease(age/.24)
            elseif r.action=="finish" then angle=angle+(.69+.24*sin(9*age))*(1-ease(age/.44)) end
            local base=motor.Transform
            applied[motor]=base
            local axis=motor.C0.Rotation
            local pose=axis:Inverse()*rot(angle,0,.15)*axis
            motor.Transform=base:Lerp(pose,r.phase=="idle" and .75 or .98)
        end
    end
end)
local function water(t,pos)
    return v(pos.X,Motion.surface(t,pos.X,pos.Z)+.1,pos.Z)
end
local function drawGear(p,r,t,wave,dt,cargo)
    local ch=p.Character
    local arm=ch and (ch:FindFirstChild("Right Arm") or ch:FindFirstChild("RightHand"))
    local root=ch and ch:FindFirstChild("HumanoidRootPart")
    local hum=ch and ch:FindFirstChildOfClass("Humanoid")
    if r.tool and arm and root and hum and hum.Health>0 then
        local g=gear[p]
        if not g or g.tool~=r.tool then
            dropGear(p)
            g={grip=Kit.prop(r.tool,folder),tool=r.tool}
            gear[p]=g
        end
        local swing=swings[p] and sin(clamp((t-swings[p])/.48)*pi) or 0
        local spear=r.tool=="Spear"
        local hand=arm.CFrame*cf(0,-arm.Size.Y*.41,-.16)
        local frame=cf(hand.Position)*root.CFrame.Rotation
        g.grip:PivotTo(frame*cf(0,0,spear and -1.9*swing or 0)*rot(spear and -1.49 or -.33-1.08*swing,0,.1))
        return
    end
    if not arm or not root or not hum or hum.Health<=0 or not r.equipped
        or hum:GetState()==Enum.HumanoidStateType.Swimming then dropGear(p) return end
    if gear[p] and (gear[p].tool or gear[p].rod~=r.rod) then dropGear(p) end
    local g=gear[p] or equip(p,r.rod)
    if r.rod then
        local casting=r.phase=="fishing" or r.phase=="bite"
        local u=casting and clamp((t-r.t)/r.duration) or 0
        local point=arm.CFrame*cf(0,-arm.Size.Y*.42,-.16)
        local face=casting and r.to+v(0,0,deck.Position.Z-r.baseZ) or point.Position+root.CFrame.LookVector
        local aim=M.flat(face-point.Position)
        if aim.Magnitude<.01 then aim=v(0,0,-1) end
        local pitch=casting and -.6+1.72*ease(u*2.6) or .62
        if r.phase=="bite" then pitch=pitch+.055*sin(t*15) end
        local pose=CFrame.lookAt(point.Position,point.Position+aim)*rot(-pitch,0,0)
        g.grip:PivotTo(pose)
        local tip=g.grip.Tip.Position
        local bob=tip+v(0,-.87,0)
        if casting then
            bob=tip:Lerp(water(wave,face),u)+v(0,11*u*(1-u),0)
            if u==1 and not g.landed then splash(bob,8,false) g.landed=true end
            if r.phase=="bite" then bob=bob+v(0,.17*sin(t*19)-.18,0) end
        else
            g.landed=false
            if g.returnAt then
                local u=clamp((t-g.returnAt)/.38)
                bob=g.returnFrom:Lerp(bob,ease(u))+v(0,8*u*(1-u),0)
                if u==1 then g.returnAt=nil end
            end
        end
        g.hook:PivotTo(cf(bob))
        g.rope.Enabled=true
        return
    end
    local hand=arm.CFrame*cf(0,-arm.Size.Y*.41,-.18)*rot(-1.23,.22,0)
    g.grip:PivotTo(hand)
    local socket=hand*cf(0,.615,0)
    local phase=r.phase
    g.rope.Enabled=(phase=="fly" or phase=="float" or phase=="reel")
    if not g.rope.Enabled then
        g.hook:PivotTo(socket)
        g.pos,g.origin=nil,nil
        return
    end
    local point
    if phase=="fly" then
        local u=clamp((t-r.t)/r.duration)
        if not g.origin then g.origin=socket.Position end
        point=M.flight(r,t)+(g.origin-r.from)*(1-u)
    elseif phase=="float" then
        point=water(wave,M.float(r,t))
    else
        local dest=M.flat(root.Position)
        local target=r.point
        local delta=dest-target
        if delta.Magnitude>.01 then
            target=target+delta.Unit*math.min(delta.Magnitude,M.reelSpeed*math.clamp(t-(r.sample or t),0,.16))
        end
        local d=target-center
        local lip=1-ease((math.max(math.abs(d.X),math.abs(d.Z))-9)/2)
        local reach=1-ease((target-dest).Magnitude/3)
        point=water(wave,target):Lerp(target+v(0,2,0),lip):Lerp(socket.Position,reach)
        if lip<.1 and t>(g.spray or 0) then
            g.spray=t+.11
            splash(point,3,false)
        end
    end
    if phase~="fly" then g.origin=nil end
    if phase=="reel" and g.pos then point=g.pos:Lerp(point,1-math.exp(-26*dt)) end
    g.pos=point
    local spin=phase=="fly" and (t-r.t)*8 or .16*sin(t*4)
    g.hook:PivotTo(cf(point)*rot(.21,spin,-1.24))
    local sag=math.min(1.8,(hand.Position-point).Magnitude*.055)
    if phase=="reel" then sag=sag*.25 end
    g.rope.Attachment0.Axis=g.grip.Axle.CFrame:VectorToObjectSpace(v(0,-1,0))
    g.rope.Attachment1.Axis=g.hook.Shank.CFrame:VectorToObjectSpace(v(0,1,0))
    g.rope.CurveSize0,g.rope.CurveSize1=sag,sag
    for i,id in ipairs(r.cargo or {}) do
        cargo[id]=point+v((i-1)*.48,.12+(i-1)*.21,(i-1)*.58)
    end
end
local accumulator=0
local cargo={}
function view.update(t,dt)
    center=M.flat(deck.Position)
    local wave=time()-start
    swim(t,dt)
    table.clear(cargo)
    for p,r in pairs(view.rigs) do drawGear(p,r,t,wave,dt,cargo) end
    accumulator=accumulator+dt
    local tickProps=accumulator>=1/30-.0002
    if tickProps then accumulator=math.max(0,accumulator-1/30)%(1/30) end
    for id,entry in pairs(view.floats) do
        if tickProps or cargo[id] then
            local f=entry.f
            local pos=cargo[id] or water(wave,M.drift(f,t))
            if f.k=="Barrel" or f.k=="Crate" then pos=pos+v(0,.44,0) end
            if cargo[id] and entry.pos then
                pos=entry.pos:Lerp(pos,1-math.exp(-18*dt))
            end
            entry.pos=pos
            local yaw=f.seed+sin(wave*.66+f.seed)*.22+wave*.054
            local base=cf(pos)*rot(.09*sin(wave*1.6+f.seed),yaw,.1*sin(wave*1.3-f.seed))
            entry.m:PivotTo(base)
            local fade=cargo[id] and 0 or clamp((math.abs(pos.Z-center.Z)-53)/8)
            if not cargo[id] and (Motion.fog or 0)>.01 and workspace.CurrentCamera then
                local distance=(pos-workspace.CurrentCamera.CFrame.Position).Magnitude
                fade=math.max(fade,clamp((distance-32)/15)*Motion.fog)
            end
            if fade~=entry.fade then
                for _,part in ipairs(entry.m:GetChildren()) do part.Transparency=fade end
                entry.fade=fade
            end
        end
    end
    for i=#openings,1,-1 do
        local a=openings[i]
        local u=clamp((t-a.t)/.68)
        local base=a.cf*cf(0,.37*sin(u*pi),0)
        a.m:PivotTo(base)
        local hinge=base*cf(0,1.14,-.8)*rot(-2.08*ease(u*2.6),0,0)*cf(0,-1.14,.8)
        for part,offset in pairs(a.lid) do part.CFrame=hinge*offset end
        if u>.67 then
            for _,part in ipairs(a.m:GetChildren()) do part.Transparency=ease((u-.67)/.33) end
        end
        if u>=1 then a.m:Destroy() table.remove(openings,i) end
    end
    for _,d in ipairs(pool) do
        if d.t then
            local age=math.max(0,t-d.t)
            if age>=d.life then d.p.Transparency=1 d.t=nil
            else
                d.p.Position=d.pos+d.speed*age-v(0,17*age*age,0)
                local size=.22*(1-(age/d.life)^2)
                d.p.Size=v(size,size,size)
            end
        end
    end
end
return view
