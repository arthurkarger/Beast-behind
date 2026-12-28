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
local predator=require(Rep:WaitForChild("SharkView"))(folder,Motion,M,splash,sound)
view.shark,view.biteFX=predator.receive,predator.contact
local animator=require(Rep:WaitForChild("DeckMotion"))
local runners=require(Rep:WaitForChild("RunnerView"))(folder,splash,sound)
view.runners=runners.receive
function view.breaker(hull)
    sound("impact_water.mp3",.59,.6)
    splash(deck.Position+v(6,1,3),15,false)
    splash(deck.Position+v(-6,1,-3),15,false)
    if hull<=35 then sound("action_jump_land.mp3",.46,.65) end
end
local attacks={Spear="spear",IronSpear="spear",Harpoon="harpoon",Pick="pick",Axe="axe",Hammer="hammer",Cup="gather",Bandage="bandage",Revive="revive"}
local meals={}
local function clearMeal(p)
    if meals[p] then meals[p].model:Destroy() meals[p]=nil end
end
function view.action(p,key,stamp,prop)
    if not p then return end
    animator.action(p,key,stamp)
    clearMeal(p)
    if key=="drink" or key=="eat" then
        local drink=key=="drink"
        local item=drink and "FreshCup" or prop=="Coconut" and "Coconut" or "Mango"
        local fish=prop and string.match(prop,"^Grilled(.+)$")
        if fish and M.species[fish] then item=fish end
        local model=Kit.prop(item,folder)
        model:ScaleTo(drink and .72 or fish and .38 or .54)
        meals[p]={ch=p.Character,model=model,drink=drink,start=stamp}
    end
    if key~="death" and key~="hurt" then
        task.delay(math.max(0,stamp+animator.hit(key)-clock()),function()
            local ch=p.Character
            local arm=ch and ch:FindFirstChild("Right Arm")
            if arm and (workspace.CurrentCamera.CFrame.Position-arm.Position).Magnitude<38 then
                if key=="drink" then sound("impact_water.mp3",1.8,.16)
                elseif key=="eat" then sound("action_footsteps_plastic.mp3",1.78,.18,.22)
                elseif key=="plant" or key=="harvest" or key=="station" then
                    sound("action_jump_land.mp3",1.65,.21)
                    splash(arm.CFrame*v(0,-.84,0),4,true)
                end
            end
        end)
    end
end
function view.impact(p,tool,left,where,stamp)
    if not p then return end
    local key=attacks[tool]
    if not key then return end
    local t=stamp or clock()
    animator.action(p,key,t)
    task.delay(math.max(0,t+animator.hit(key)-clock()),function()
        if not p.Parent then return end
        local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
        if not root or root.Anchored then return end
        local at=where or root.Position+root.CFrame.LookVector*2
        if (workspace.CurrentCamera.CFrame.Position-at).Magnitude>65 then return end
        local weapon=key=="spear" or key=="harpoon"
        if weapon and where and left~=nil then predator.hit() end
        if key=="harpoon" and where then
            local start=root.Position+root.CFrame.LookVector*1.5
            local distance=(where-start).Magnitude
            if distance>.1 then
                local line=Instance.new("Part")
                line.Anchored,line.CanCollide,line.CanQuery,line.CanTouch,line.CastShadow=true,false,false,false,false
                line.Color=Color3.fromHex("9AF8F4")
                line.Material=Enum.Material.Neon
                line.Size=v(.056,.056,distance)
                line.CFrame=CFrame.lookAt((where+start)*.5,where)
                line.Parent=folder
                game:GetService("TweenService"):Create(line,TweenInfo.new(.18),{Transparency=1}):Play()
                game:GetService("Debris"):AddItem(line,.22)
            end
        end
        if p==player then
            if tool=="Cup" then sound("impact_water.mp3",1.25,.32)
            elseif tool=="Bandage" or tool=="Revive" then sound("volume_slider.ogg",1.38,.24)
            elseif weapon then sound("action_falling.ogg",key=="harpoon" and 2.45 or 2,.27,.26)
            else sound("action_jump_land.mp3",tool=="Pick" and 1.72 or tool=="Hammer" and 1.37 or .91,.43) end
        end
        if where or not weapon then splash(at,left==0 and 13 or 5,tool~="Cup") end
    end)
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
local angler=require(Rep:WaitForChild("AnglerView"))(M,Motion,Kit,folder,splash,sound,player)
local function dropGear(p)
    local g=gear[p]
    if not g then return end
    angler.clear(g)
    g.grip:Destroy()
    if g.hook then g.hook:Destroy() end
    gear[p]=nil
end
function view.leave(p)
    clearMeal(p)
    angler.forget(p)
    view.rigs[p]=nil animator.forget(p)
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
    if r.action=="equip" and (not prev or r.t~=prev.t) then
        if not r.rod and (r.tool or r.equipped) then animator.action(p,"equip",r.t)
        elseif not r.rod and prev and (prev.tool or prev.equipped) then animator.action(p,"stow",r.t) end
    end
    if r.rod and r.phase=="idle" and prev and prev.rod and prev.phase~="idle" then
        local g=gear[p]
        if g and g.hook and prev.phase~="land" then g.returnAt,g.returnFrom=clock(),g.hook:GetPivot().Position end
    end
    if r.phase=="float" and prev and prev.phase=="fly" then splash(r.to,10,false) end
    if p~=player or (prev and prev.phase==r.phase and r.action~="equip") then return end
    if charging then charging:Stop() charging=nil end
    if reeling then reeling:Stop() reeling=nil end
    if r.phase=="bite" then sound("volume_slider.ogg",1.45,.48)
    elseif r.phase=="fight" then sound("impact_water.mp3",1.2,.45)
    elseif r.phase=="land" then
        sound("impact_water.mp3",.97,.43)
        task.delay(.82,function() sound("volume_slider.ogg",M.species[r.key].tier==5 and 1.72 or 1.21,.44) end)
    elseif r.phase=="fishing" then sound("action_falling.ogg",2.4,.24,.42)
    elseif r.phase=="charge" then
        charging=sound("action_footsteps_plastic.mp3",1.45,.16,1.05)
    elseif r.phase=="fly" then task.delay(math.max(0,r.t+.1-clock()),function() sound("action_falling.ogg",2.42,.27,.35) end)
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
-- the sampled Blender channels after Animator, before the physics step.
Run.PreAnimation:Connect(function()
    for motor,base in pairs(applied) do
        if motor.Parent then motor.Transform=base end
        applied[motor]=nil
    end
end)
Run.PreSimulation:Connect(function(dt)
    local t=clock()
    for p,r in pairs(view.rigs) do
        local ch=p.Character
        local torso=ch and ch:FindFirstChild("Torso")
        local hum=ch and ch:FindFirstChildOfClass("Humanoid")
        if torso and hum then animator.pose(p,r,torso,hum,applied,t,dt,deck,angler) end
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
    local meal=meals[p]
    if meal then
        local age=t-meal.start
        if arm and meal.ch==ch and root and age<(meal.drink and .63 or .56) then
            dropGear(p)
            local tilt=meal.drink and .95*math.sin(clamp(age/.61)*pi) or 0
            meal.model:PivotTo(cf(arm.CFrame*v(0,-.82,-.1))*root.CFrame.Rotation*rot(tilt,0,0))
            return
        end
        clearMeal(p)
    end
    if r.tool and arm and root and hum and hum.Health>0 then
        local g=gear[p]
        if not g or g.tool~=r.tool then
            dropGear(p)
            g={grip=Kit.prop(r.tool,folder),tool=r.tool}
            gear[p]=g
        end
        local orient,action=animator.tool(p)
        local spear=r.tool=="Spear" or r.tool=="IronSpear" or r.tool=="Harpoon"
        local hand=arm.CFrame*cf(0,-arm.Size.Y*.41,-.16)
        local frame=cf(hand.Position)*root.CFrame.Rotation
        if r.phase=="fill" then g.grip:PivotTo(frame*cf(0,.31,0)) return end
        if spear and not action then orient=rot(-1.44,0,.09) end
        g.grip:PivotTo(frame*(orient or rot(-.33,0,.1)))
        return
    end
    if not arm or not root or not hum or hum.Health<=0 or not r.equipped
        or hum:GetState()==Enum.HumanoidStateType.Swimming then dropGear(p) return end
    if gear[p] and (gear[p].tool or gear[p].rod~=r.rod) then dropGear(p) end
    local g=gear[p] or equip(p,r.rod)
    if r.rod then return angler.draw(p,r,g,arm,root,t,wave) end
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
        local release=r.t+.1
        local u=clamp((t-release)/(r.duration-.1))
        if not g.origin or t<=release then g.origin=socket.Position end
        point=g.origin:Lerp(r.to,u)+v(0,4*r.height*u*(1-u),0)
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
    predator.update(t,dt,center,wave)
    runners.draw(t)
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
