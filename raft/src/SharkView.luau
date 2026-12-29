-- Local reproduction of the Blender hierarchy. The server only sends motion,
-- state changes and confirmed hits. Bones and effects never participate in physics.
local data=require(script.Parent:WaitForChild("SharkRig"))
local cf,rot,v=CFrame.new,CFrame.Angles,Vector3.new
local function clamp(x) return math.clamp(x,0,1) end
local function clock() return workspace:GetServerTimeNow() end
local clips,offsets={},{}
for i,j in ipairs(data.joints) do offsets[i]=cf(j[3],j[4],j[5]) end
for name,frames in pairs(data.clips) do
    local clip={}
    clips[name]=clip
    for i,f in ipairs(frames) do
        local pose={}
        for j=1,#offsets do
            local k=j*4
            local mul=j==1 and .0001 or 0
            pose[j]=cf(f[1]*mul,f[2]*mul,f[3]*mul,f[k]*.0001,f[k+1]*.0001,f[k+2]*.0001,f[k+3]*.0001)
        end
        clip[i]=pose
    end
end
return function(folder,Motion,M,splash,sound)
    local S={}
    local pieces,poses,joints,parts,world,wood={},{},{},{},{},{}
    local model,dir,goal,mode,since,stamp,velocity,pose,angular,vertical
    local recoil,bite,lastFoam,lastShow=-10,-10,0,0
    local zero=v(0,0,0)
    local function part(label,shape,c,size)
        local p=Instance.new(shape=="wedge" and "WedgePart" or "Part")
        p.Anchored,p.CanQuery,p.CanTouch,p.CanCollide,p.CastShadow=true,false,false,false,false
        p.Material=Enum.Material.SmoothPlastic
        p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
        if shape=="tube" then p.Shape=Enum.PartType.Cylinder end
        p.Name,p.Size,p.Color=label,size,Color3.fromHex(c)
        p.Parent=model
        return p
    end
    local function build()
        model=Instance.new("Model")
        model.Name="Reef shark"
        for i,r in ipairs(data.shapes) do
            parts[i]=part(r[2],r[3],r[4],v(r[8],r[9],r[10]))
            pieces[i]=cf(r[5],r[6],r[7],table.unpack(r,11,19))
        end
        for i=1,10 do
            local p=part("Splinter","box",i%2==0 and "FFA951" or "AB5829",v(.1,.09,.24+i*.025))
            p.Transparency=1
            wood[i]={part=p}
        end
        model.Parent=folder
    end
    function S.receive(pt,heading,state,started,t)
        if not pt then
            if model then model:Destroy() end
            model,goal,pose,dir=nil,nil,nil,nil
            table.clear(parts) table.clear(poses) table.clear(wood)
            return
        end
        if not model then build() end
        if goal and t>stamp then
            local dt=t-stamp
            velocity=(pt-goal)*(1/dt)
            vertical=velocity.Y
            angular=math.atan2(dir.X*heading.Z-dir.Z*heading.X,dir:Dot(heading))/dt
        else velocity,vertical,angular=zero,0,0 end
        if state=="latch" then velocity=zero end
        if state=="strike" then velocity=heading*M.balance.shark.dash end
        goal,dir,mode,since,stamp=pt,heading,state,started,t
    end
    function S.hit() recoil=clock() end
    function S.contact(at,isWood)
        if not goal then return end
        local t=clock()
        local center=M.flat(M.deck.Position)
        local location=center+at
        if not isWood then bite=t end
        local distance=(workspace.CurrentCamera.CFrame.Position-location).Magnitude
        if distance>65 then return end
        local gain=.5*clamp(1-distance/65)
        sound("impact_water.mp3",isWood and .91 or .68,gain)
        splash(location,isWood and 11 or 15,false,true)
        if not isWood then return end
        sound("action_jump_land.mp3",.66,gain*.9)
        for i,d in ipairs(wood) do
            local a=2.4*i
            d.at,d.birth=at+v(0,1,0),t
            d.velocity=v(math.cos(a)*4,4+i%5,math.sin(a)*4)
            d.part.Transparency=0
        end
    end
    local function animation(t)
        local age=math.max(0,t-since)
        if t-recoil<.38 then return "recoil",clamp((t-recoil)/.38) end
        if mode=="latch" then return "chew",(age/M.balance.shark.chewTime)%1 end
        if mode=="strike" then return "lunge",clamp(age/.48) end
        if t-bite<.24 then return "lunge",.35+.65*clamp((t-bite)/.24) end
        if mode=="windup" then return "load",clamp(age/.54) end
        if mode=="flee" then return "escape",(age/1.2)%1 end
        if mode=="align" then return "rise",age%1 end
        if mode=="recover" then return "dive",clamp(age/1.38) end
        if math.abs(angular)>.84 then return angular>0 and "port" or "starboard",(t*.9375)%1 end
        if mode=="chase" or mode=="approach" then return "pursuit",(t*1.25)%1 end
        if vertical>1.1 then return "rise",t%1 end
        if vertical< -1.1 then return "dive",(t/1.2)%1 end
        return "cruise",(t*30/44)%1
    end
    function S.update(t,dt,center,wave)
        if not goal then return end
        if t-lastShow<1/61 and mode~="strike" then return end
        dt=math.min(.1,math.max(dt,t-lastShow))
        lastShow=t
        local predicted=goal+velocity*math.clamp(t-stamp,0,.075)
        local sample=CFrame.lookAt(predicted,predicted+dir)
        local rate=(mode=="strike" or mode=="latch") and 41 or 19
        pose=pose and pose:Lerp(sample,1-math.exp(-dt*rate)) or sample
        local pt=center+pose.Position
        local crest=Motion.surface(wave,pt.X,pt.Z)
        local base=cf(center)*pose
        if mode~="latch" then base=base+v(0,crest*.32*clamp(1+pt.Y*.38),0) end
        local clipName,u=animation(t)
        local clip=clips[clipName]
        local f=u*(#clip-1)
        local i=math.min(#clip-1,math.floor(f)+1)
        local blend=1-math.exp(-dt*(mode=="latch" and 52 or mode=="strike" and 44 or 21))
        for j,joint in ipairs(data.joints) do
            local q=clip[i][j]:Lerp(clip[i+1][j],f-i+1)
            poses[j]=poses[j] and poses[j]:Lerp(q,blend) or q
            joints[j]=(j==1 and base or joints[joint[2]])*offsets[j]*poses[j]
        end
        for n,r in ipairs(data.shapes) do world[n]=joints[r[1]]*pieces[n] end
        workspace:BulkMoveTo(parts,world,Enum.BulkMoveMode.FireCFrameChanged)
        if pt.Y+2.25>crest and t>lastFoam and mode~="latch" then
            lastFoam=t+(mode=="strike" and .09 or .26)
            splash(v(pt.X,crest-.05,pt.Z),mode=="strike" and 5 or 2,false)
        end
        for j,d in ipairs(wood) do
            if d.birth then
                local age=t-d.birth
                if age>.52 then
                    d.part.Transparency,d.birth=1,nil
                else
                    d.part.CFrame=cf(center+d.at+d.velocity*age-v(0,19*age*age,0))*rot(j+age*13,j*age,-age*7)
                    d.part.Transparency=clamp((age-.33)*5.3)
                end
            end
        end
    end
    return S
end
