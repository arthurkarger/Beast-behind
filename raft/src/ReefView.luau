-- Deck-local replicas. Only depletion, replenishment and relocation cross the network.
local Rep=game:GetService("ReplicatedStorage")
local Kit=require(Rep:WaitForChild("Kit"))
local Motion=require(Rep:WaitForChild("Motion"))
local R=require(Rep:WaitForChild("Reef"))
local banks=require(Rep:WaitForChild("TideKit"))
local clips=require(Rep:WaitForChild("ReefKit")).clips
local cf,v,sin,cos=CFrame.new,Vector3.new,math.sin,math.cos
local ledges={"Shoal","Terrace","Spur"}
local gardens,loops={},{}
for i,name in ipairs(ledges) do gardens[i]=require(Rep:WaitForChild("Reef"..name)) end
for key,clip in pairs(clips) do
    loops[key]={}
    for j,segment in ipairs(clip) do
        local poses,scale={},segment.frames[1][8] and {} or nil
        for f,a in ipairs(segment.frames) do
            if scale then scale[f]=a[8]/10000 end
            poses[f]=cf(a[1]/10000,a[2]/10000,a[3]/10000,a[4]/10000,a[5]/10000,a[6]/10000,a[7]/10000)
        end
        loops[key][j]={name=segment.name,parent=segment.parent,poses=poses,scale=scale}
    end
end
return function(M,deck,ui)
    local scene=Instance.new("Folder")
    scene.Name="Recifes"
    scene.Parent=workspace
    local centers,rocks,ores,life,states=nil,{},{},{},{}
    local last,nextPose,previous=nil,0,nil
    local V={}
    local function rig(name,parent,habitat)
        local function piece(key)
            if habitat then return Kit.habitat(key,habitat[key],parent) end
            return Kit.prop(key,parent)
        end
        local parts={piece(name)}
        for j,joint in ipairs(loops[name]) do
            parts[j+1]=piece(joint.name)
            -- Vegetation travels with the rock even between sway samples.
            if habitat then parts[j+1].Parent=parts[1] end
        end
        local pose,lastScale={},{}
        local function animate(base,phase)
            if not habitat then parts[1]:PivotTo(base) end
            pose[1]=base
            for j,joint in ipairs(loops[name]) do
                local frames=joint.poses
                local u=phase%1*#frames
                local f=math.floor(u)
                local nextFrame=(f+1)%#frames+1
                local offset=frames[f+1]:Lerp(frames[nextFrame],u-f)
                pose[j+1]=pose[joint.parent]*offset
                local part=parts[j+1]
                if joint.scale then
                    local a,b=joint.scale[f+1],joint.scale[nextFrame]
                    local scale=a+(b-a)*(u-f)
                    if math.abs((lastScale[j] or 0)-scale)>.002 then
                        part:ScaleTo(scale)
                        lastScale[j]=scale
                    end
                end
                part:PivotTo(pose[j+1])
            end
        end
        return animate,parts[1]
    end
    local pocketOffsets={}
    for i=1,3 do pocketOffsets[i]=R.grotto(v(0,0,0),i) end
    local function load(i)
        local name=ledges[i]
        local garden=gardens[i]
        local flora,rock=rig(name,scene,garden)
        rocks[i]=rock
        local bank=R.banks[i]
        Kit.habitat(bank,banks[bank],rock)
        local pocket=Kit.prop("Grotto"..i,rock)
        pocket:PivotTo(cf(pocketOffsets[i]))
        local group=Instance.new("Folder")
        group.Name="Fauna"..i
        group.Parent=scene
        -- A trail of bubbles makes the submerged ledge visible from the deck.
        local fish={}
        for j=1,3 do
            local m=Kit.prop(j==3 and "Puffer" or "Clown",group)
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
            b.Parent=group
            bubbles[j]=b
        end
        life[i]={swim=rig(i==3 and "Manta" or "Turtle",group),pulse=rig("Jelly",group),
            pocket=pocket,fish=fish,bubbles=bubbles,group=group,flora=flora,nextSway=0}
    end
    local function detail(i,a,base,distance)
        -- Hysteresis avoids repeatedly parenting a whole colony at the edge of view.
        local pocket=a.pocket
        local d=workspace.CurrentCamera and (workspace.CurrentCamera.CFrame.Position-base-pocketOffsets[i]).Magnitude or 0
        if d>(ui.mobile and 55 or 79) then
            if pocket.Parent then pocket.Parent=nil end
        elseif not pocket.Parent and d<(ui.mobile and 48 or 72) then
            pocket:PivotTo(cf(R.grotto(base,i)))
            pocket.Parent=rocks[i]
        end
        local range=ui.mobile and 18 or 23
        local close=distance<range+(a.close and 4 or 0)
        if close==a.close then return end
        a.close=close
        if close then
            local key=ledges[i].."Detail"
            if not a.detail then
                a.detail=Kit.habitat(key,gardens[i][key],nil)
                local bank=R.banks[i].."Detail"
                Kit.habitat(bank,banks[bank],a.detail)
            end
            a.detail:PivotTo(cf(base))
            a.detail.Parent=rocks[i]
        elseif a.detail then
            a.detail.Parent=nil
        end
    end
    local function place(center)
        for i,c in ipairs(centers) do
            rocks[i]:PivotTo(cf(c+center))
        end
        for id,m in pairs(ores) do
            local at=R.node(centers,id)
            m:PivotTo(cf(center+v(at.X,at.Y-R.lift(id),at.Z)))
        end
        last=center
    end
    function V.deposit(id,node)
        if not centers then return end
        local old=states[id]
        states[id]=node
        local at,k=R.node(centers,id)
        if k=="Sunken" and ores[id] and (node[1]==0 or not old or node[2]~=old[2]) then
            local chest=ores[id]
            ores[id]=nil
            if node[1]==0 and node[3] then Kit.openChest(chest) else chest:Destroy() end
        end
        if node[1]==0 then
            if ores[id] then Kit.recycle(ores[id]) ores[id]=nil end
        else
            if not ores[id] then
                ores[id]=k=="Sunken" and Kit.coffer(node[3] or 1) or Kit.prop(k,scene)
                ores[id].Parent=scene
            end
            local m=ores[id]
            m:ScaleTo(k=="Sunken" and .66 or R.ore[k] and node[1]==1 and .78 or 1)
            m:PivotTo(cf(M.flat(deck.Position)+v(at.X,at.Y-R.lift(id),at.Z)))
        end
    end
    function V.show(points,nodes)
        centers=points
        Motion.reefs=points
        for i=1,#points do if not life[i] then load(i) end end
        for id,node in ipairs(nodes) do V.deposit(id,node) end
        local center=M.flat(deck.Position)
        place(center)
        for i,c in ipairs(centers) do
            local cam=workspace.CurrentCamera
            local base=center+c
            if life[i].nextSway==0 then life[i].flora(cf(base),i*.27) end
            detail(i,life[i],base,cam and (cam.CFrame.Position-base).Magnitude or 0)
        end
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
                local label=k=="Sunken" and Kit.chestLabels[states[id][3] or 1] or M.items[k].name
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
            local distance=cam and (cam.CFrame.Position-base).Magnitude or 0
            local a=life[i]
            detail(i,a,base,distance)
            if distance<60 and t>=a.nextSway then
                a.flora(cf(base),t*.23+i*.27)
                a.nextSway=t+(a.close and 1/18 or .18)
            end
            if distance<98 then
                if not a.group.Parent then a.group.Parent=scene end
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
                if distance<26 or t>=(a.nextPulse or 0) then
                    a.pulse(cf(center+R.jelly(c,i,t))*CFrame.Angles(.09*sin(t),t*.3,.12*cos(t*.95)),t*.71+i*.34)
                    if Motion.discovery=="bloom" then
                        if not a.extra then
                            a.container=Instance.new("Folder")
                            a.extra=rig("Jelly",a.container)
                        end
                        if not a.container.Parent then a.container.Parent=a.group end
                        a.extra(cf(center+R.jelly(c,i+4,t))*CFrame.Angles(.08*sin(t),-t*.3,.12*cos(t)),t*.71+i*.34+.4)
                    elseif a.container and a.container.Parent then a.container.Parent=nil end
                    a.nextPulse=t+(ui.mobile and 1/12 or 1/16)
                end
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
            elseif a.group.Parent then
                a.group.Parent=nil
            end
        end
    end
    return V
end
