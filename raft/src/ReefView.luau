-- Deck-local replicas. Only depletion, replenishment and relocation cross the network.
local Rep=game:GetService("ReplicatedStorage")
local Kit=require(Rep:WaitForChild("Kit"))
local Motion=require(Rep:WaitForChild("Motion"))
local R=require(Rep:WaitForChild("Reef"))
local clips=require(Rep:WaitForChild("ReefKit")).clips
local cf,v,sin,cos=CFrame.new,Vector3.new,math.sin,math.cos
local loops={}
for key,clip in pairs(clips) do
    loops[key]={}
    for j,segment in ipairs(clip) do
        local poses={}
        for f,a in ipairs(segment.frames) do
            poses[f]=cf(a[1]/10000,a[2]/10000,a[3]/10000,a[4]/10000,a[5]/10000,a[6]/10000,a[7]/10000)
        end
        loops[key][j]={name=segment.name,parent=segment.parent,poses=poses}
    end
end
return function(M,deck,ui)
    local scene=Instance.new("Folder")
    scene.Name="Recifes"
    scene.Parent=workspace
    local centers,rocks,ores,life,states=nil,{},{},{},{}
    local last,nextPose,previous=nil,0,nil
    local V={}
    local function animal(name)
        local parts={Kit.prop(name,scene)}
        for j,joint in ipairs(loops[name]) do parts[j+1]=Kit.prop(joint.name,scene) end
        local pose={}
        return function(base,phase)
            parts[1]:PivotTo(base)
            pose[1]=base
            for j,joint in ipairs(loops[name]) do
                local frames=joint.poses
                local u=phase%1*#frames
                local f=math.floor(u)
                local offset=frames[f+1]:Lerp(frames[(f+1)%#frames+1],u-f)
                pose[j+1]=pose[joint.parent]*offset
                parts[j+1]:PivotTo(pose[j+1])
            end
        end
    end
    local function load(i)
        local coral=Kit.prop("Shoal",scene)
        rocks[i]=coral
        if i~=1 then
            local tint=i==2 and Color3.fromHex("6E38D5") or Color3.fromHex("FFAE00")
            for _,p in ipairs(coral:GetChildren()) do
                if p.Name=="Staghorn" or p.Name=="Fan" or p.Name=="Lip" then
                    p.Color=p.Color:Lerp(tint,.55)
                end
            end
        end
        -- A trail of bubbles makes the submerged ledge visible from the deck.
        local fish={}
        for j=1,3 do
            local m=Kit.prop(j==3 and "Puffer" or "Clown",scene)
            m:ScaleTo(.61+j*.075)
            fish[j]=m
        end
        local bubbles={}
        for j=1,5 do
            local b=Instance.new("Part")
            b.Name="Bubbles"
            b.Anchored,b.CanCollide,b.CanTouch,b.CanQuery,b.CastShadow=true,false,false,false,false
            b.Shape=Enum.PartType.Ball
            b.Material=Enum.Material.SmoothPlastic
            b.Color=Color3.fromHex("B7FBFF")
            local d=.16+.063*(j%3)
            b.Size=v(d,d,d)
            b.Transparency=.23
            b.Parent=scene
            bubbles[j]=b
        end
        life[i]={swim=animal(i==3 and "Manta" or "Turtle"),pulse=animal("Jelly"),fish=fish,bubbles=bubbles}
    end
    local function place(center)
        for i,c in ipairs(centers) do rocks[i]:PivotTo(cf(c+center)) end
        for id,m in pairs(ores) do
            local at=R.node(centers,id)
            m:PivotTo(cf(center+v(at.X,at.Y-R.offsets[(id-1)%3+1].Y,at.Z)))
        end
        last=center
    end
    function V.deposit(id,node)
        if not centers then return end
        states[id]=node
        local at,k=R.node(centers,id)
        if node[1]==0 then
            if ores[id] then Kit.recycle(ores[id]) ores[id]=nil end
        else
            if not ores[id] then ores[id]=Kit.prop(k,scene) end
            local m=ores[id]
            m:ScaleTo(R.ore[k] and node[1]==1 and .78 or 1)
            m:PivotTo(cf(M.flat(deck.Position)+v(at.X,at.Y-R.offsets[(id-1)%3+1].Y,at.Z)))
        end
    end
    function V.show(points,nodes)
        centers=points
        Motion.reefs=points
        for i=1,#points do if not life[i] then load(i) end end
        for id,node in ipairs(nodes) do V.deposit(id,node) end
        place(M.flat(deck.Position))
    end
    function V.targets(pos,offer)
        if not centers or pos.Y>.4 then return end
        local center=M.flat(deck.Position)
        local pick=ui.tool=="Pick"
        local closeOre=false
        for id in pairs(ores) do
            local at,k=R.node(centers,id)
            if R.ore[k] and pos.Y>=at.Y-1.5 and (pos-center-at).Magnitude<=R.range-.1 then closeOre=true break end
        end
        for id in pairs(ores) do
            local at,k=R.node(centers,id)
            local ore=R.ore[k]
            if pos.Y>=at.Y-1.5 and (pos-center-at).Magnitude<=R.range-.1 and (ore or not pick or not closeOre) then
                local label=M.items[k].name
                if ore then label=pick and ore.."  "..states[id][1] or "Picareta" end
                offer("dig",id,center+at,ore and 1.48 or .77,label,states[id][2])
            end
        end
    end
    function V.update(t,center)
        if not centers or t<nextPose then return end
        local blend=1-math.exp(-math.min(.1,t-(previous or t))*3)
        previous=t
        nextPose=t+(ui.mobile and 1/24 or 1/32)
        if last~=center then place(center) end
        local cam=workspace.CurrentCamera
        for i,c in ipairs(centers) do
            local base=c+center
            if not cam or (cam.CFrame.Position-base).Magnitude<98 then
                local a=life[i]
                local p=R.swim(c,i,t)
                local ahead=R.swim(c,i,t+.13)
                -- Bank towards the outer water when the shark enters the school.
                local predator=M.layout and M.layout.predator
                local escape=v(0,0,0)
                if predator then
                    local away=M.flat(p)-predator
                    if away.Magnitude<13 then
                        local speed=math.clamp((13-away.Magnitude)/8,0,1)
                        escape=away*(speed*3/math.max(away.Magnitude,.5))
                    end
                end
                a.shift=(a.shift or escape):Lerp(escape,blend)
                local shift=a.shift
                p,ahead=p+shift,ahead+shift+escape*.072
                a.swim(CFrame.lookAt(center+p,center+ahead)*CFrame.Angles(0,0,.11*sin(t*.65+i)),t*(i==3 and .46 or .59)+i*.27)
                a.pulse(cf(center+R.jelly(c,i,t))*CFrame.Angles(.09*sin(t),t*.3,.12*cos(t*.95)),t*.71+i*.34)
                for j,fish in ipairs(a.fish) do
                    local h=t*.84+i+j*.49
                    local at=base+shift*.51+v(3.53*sin(h),2.45+.36*cos(h*3+j),3.45*cos(h))
                    fish:PivotTo(cf(at)*CFrame.Angles(0,h+.14*sin(t*8+j),.1))
                end
                for j,b in ipairs(a.bubbles) do
                    local u=(t*.43+j*.2)%1
                    b.Position=base+v(-1.62+.58*sin(t*2+j),1+(-c.Y-.37)*u,-1.34+.58*cos(t*3+j))
                    b.Transparency=.19+.78*u^29
                end
            end
        end
    end
    return V
end
