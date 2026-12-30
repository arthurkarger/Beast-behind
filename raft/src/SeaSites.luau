-- Stationary, server-owned encounters. The starboard berth is reserved for
-- the lifetime of the event, including any expansion built after arrival.
return function(rep,env)
    local kit=require(rep:WaitForChild("Kit"))
    local coast=require(rep:WaitForChild("Coast"))
    local v,cf,rot=Vector3.new,CFrame.new,CFrame.Angles
    local deck=env.deck
    local function build(c,kind)
        local x,z=coast.berth(env.rules,env.layout)
        local origin=cf(deck.Position.X+x,0,deck.Position.Z+z)
        local site=Instance.new("Model")
        site.Name=kind
        c.targets=c.targets or {}
        c.own(function()
            c.targets,c.shop,c.vents={},nil,nil
            deck:SetAttribute("IslandReach",nil)
            deck:SetAttribute("BerthX",nil)
            deck:SetAttribute("BerthZ",nil)
            deck:SetAttribute("BerthKind",nil)
            deck:SetAttribute("Vortex",nil)
            env.layout.coast=nil
        end)
        env.layout.coast=env.rules.berth(x,z,kind)
        deck:SetAttribute("BerthKind",kind)
        deck:SetAttribute("BerthX",x)
        deck:SetAttribute("BerthZ",z)
        deck:SetAttribute("IslandReach",math.sqrt(x*x+z*z)+(kind=="volcano" and 85 or 47))
        local function part(name,pose,size,tone,material,solid)
            local p=Instance.new("Part")
            p.Name,p.Size,p.CFrame=name,size,origin*pose
            p.Color,p.Material=Color3.fromHex(tone),Enum.Material[material]
            p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
            p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,solid==true,false,solid==true
            p.CastShadow=solid==true
            p.Parent=site
            if name=="Tattered sail" or name=="Rigging" or name=="Lantern" or name=="Pennant" or name=="Fringe" then
                p:AddTag("TradeWind")
            end
            return p
        end
        local function lamp(p,tone,radius)
            local light=Instance.new("PointLight")
            light.Color,light.Range,light.Brightness=Color3.fromHex(tone),radius,1.45
            light.Parent=p
        end
        local function mark(p,name,kind,callback)
            p:SetAttribute("Item",kind)
            p:SetAttribute("Label",name)
            p:AddTag("ShorePickup")
            c.targets[p]=function(player)
                if c.started and p.Parent then callback(player) end
            end
        end
        -- A salvage site always contains loose goods. Only one socket
        -- can upgrade to a chest and the roll is fixed until the next event.
        local config,rng=env.treasure,env.rng
        local socket,rank,n=0,nil,0
        if kind=="ghost" or kind=="whirlpool" or kind=="volcano" then
            rank=config.chest(rng,kind)
            if rank then socket=rng:NextInteger(1,3) end
        end
        local function salvage(pose,label,goods,color)
            n+=1
            local box,p
            if n==socket then
                box=kit.coffer(rank)
                box:PivotTo(origin*pose)
                box.Parent=site
                p=box:FindFirstChild("Coffer")
                label=kit.chestLabels[rank]
                goods=config.treasure(rng,rank)
            else
                box=Instance.new("Model")
                box.Parent=site
                for j=1,3 do
                    local shard=part("Salvage",pose*cf((j-2)*.53,.31,0)*rot(.2,j*.73,j*.16),
                        v(.72,j==2 and 1.06 or .68,.79),j==2 and color or "7B8D9D",j==2 and "Neon" or "Metal")
                    shard.Parent=box
                    if j==2 then p=shard end
                end
            end
            local item=n==socket and "TideChest" or next(goods)
            mark(p,label,item,function(player)
                if env.collect(player,p.Position,item,goods) then
                    c.targets[p]=nil
                    if item=="TideChest" then kit.openChest(box) else box:Destroy() end
                end
            end)
        end
        local function wood(name,pose,size,tone,solid)
            return part(name,pose,size,tone,"WoodPlanks",solid)
        end
        local function rope(a,b)
            local d=(a-b).Magnitude
            part("Rigging",CFrame.lookAt((a+b)*.5,b),v(.13,.13,d),"756250","Fabric")
        end
        local function lampPost(pose,tone)
            wood("Post",pose*cf(0,1.65,0),v(.26,3.3,.26),"513535")
            for _,h in ipairs({2.58,3.51}) do part("Brass",pose*cf(0,h,0),v(.88,.16,.88),"CF8A46","Metal") end
            lamp(part("Lantern",pose*cf(0,3.04,0),v(.68,.81,.68),tone,"Neon"),tone,11)
        end
        if kind=="merchant" then
            -- Lower step left open to swimmers. The merchant faces the raft (-X).
            wood("Keel",cf(0,-.45,0),v(6.3,2.65,12.2),"744131",true)
            wood("Deck",cf(0,.87,0),v(7,.29,12.8),"D59754",true)
            for _,s in ipairs({-1,1}) do
                wood("Strake",cf(3.32*s,.8,0),v(.34,.97,13.15),"146578")
                wood("Trim",cf(3.32*s,1.32,0),v(.38,.16,13.15),"FFB643")
                for _,d in ipairs({-1,1}) do
                    wood("Bow",cf(s*1.75,.42,d*7.2)*rot(0,-s*d*.93,0),v(.34,1.72,4.16),"904631")
                    wood("Awning post",cf(s*2,4,d*3.27),v(.22,6,.22),"583C33")
                end
                for j=-1,1 do
                    local pose=cf(s*1.33,7,j*2.54)*rot(0,0,-s*.28)
                    part("Canvas",pose,v(2.9,.21,2.54),j==0 and "E55838" or "FFE3A5","Fabric")
                    part("Fringe",cf(s*2.73,6.35,j*2.54),v(.19,.72,2.54),j==0 and "B43B32" or "F3BD6E","Fabric")
                end
            end
            wood("Step",cf(-3.87,.18,0),v(1.65,.4,4.8),"A26842",true)
            lampPost(cf(-2.67,1,4.34),"FFD178")
            local npc=cf(.64,1,0)*rot(0,math.pi/2,0)
            for _,s in ipairs({-1,1}) do
                part("Trousers",npc*cf(.5*s,.96,0),v(.98,1.92,1),"203751","Fabric")
                part("Sleeve",npc*cf(1.42*s,2.96,0)*rot(-.3,0,0),v(.89,1.9,1),"157E80","Fabric")
                part("Hand",npc*cf(1.42*s,1.99,-.36),v(.77,.69,.84),"D89060","SmoothPlastic")
                part("Eye",npc*cf(.2*s,4.53,-.593),v(.085,.17,.055),"201F35","SmoothPlastic")
            end
            local torso=part("Merchant",npc*cf(0,2.94,0),v(2,2,1.09),"107A85","Fabric")
            part("Belt",npc*cf(0,2.4,0),v(2.02,.32,1.17),"6E3B2A","Fabric")
            part("Scarf",npc*cf(0,3.92,0),v(1.76,.36,1.23),"E0522C","Fabric")
            part("Head",npc*cf(0,4.57,0),v(1.19,1.12,1.16),"D89060","SmoothPlastic")
            part("Beard",npc*cf(0,4.16,-.59),v(.94,.43,.2),"563934","Fabric")
            part("Brim",npc*cf(0,5.02,0),v(2.44,.14,2.26),"E8B354","Fabric")
            part("Crown",npc*cf(0,5.31,0),v(1.57,.51,1.55),"D58437","Fabric")
            wood("Counter",cf(-1.56,2.05,0),v(1.39,2.14,5.9),"B76C38",true)
            for i=-1,1 do
                part("Vial",cf(-1.66,3.41,1.1*i),v(.51,.64,.5),({"6AF7E6","FF9B68","FFC041"})[i+2],"Glass")
            end
            c.shop={point=torso}
            mark(torso,"Negociar","Trader",function(player) env.visit(player,c) end)
        elseif kind=="ghost" then
            local hull,trim,glow="343447","77847E","63FFE3"
            wood("Lower deck",cf(11,.9,0),v(15.5,4.6,32),hull,true)
            wood("Deck",cf(11,3.23,0),v(16,.3,32.6),"5B585B",true)
            for i=0,5 do
                wood("Boarding step",cf(-2+i,.15+i*.53,0),v(1.16,.46,5.6),i%2==0 and trim or hull,true)
            end
            for _,s in ipairs({-1,1}) do
                local dx=11+7.86*s
                for j=0,2 do
                    wood("Strake",cf(dx,.64+j*.91,0),v(.53,.51,32.36),j==2 and trim or "493E49")
                end
                for j=-3,3 do
                    if j~=0 or s==1 then
                        local pose=cf(dx,2.21,j*4.56)
                        wood("Porthole",pose,v(.84,1.51,1.66),"24253A")
                        part("Ghost fire",pose,v(.93,.9,.94),glow,"Neon")
                    end
                end
                for _,d in ipairs({-1,1}) do
                    wood("Stem",cf(11+3.95*s,1,18.8*d)*rot(0,-s*d*.95,0),v(.66,5.45,10.1),hull)
                    wood("Rail",cf(dx,4.62,9.32*d),v(.32,.32,13.77),trim)
                    for j=1,4 do wood("Baluster",cf(dx,3.99,j*3.7*d),v(.26,1.42,.26),trim) end
                    rope(v(dx,3.48,13*d),v(11,17,6*d))
                end
                lampPost(cf(dx,3.4,s*14.8),glow)
                local mast=cf(11,3.38,s*6)
                wood("Mast",mast*cf(0,9,0),v(.71,18,.71),"382E38",true)
                wood("Yard",mast*cf(0,14,0),v(13.4,.42,.42),trim)
                for j=-4,4 do
                    local length=6.3+math.cos(j*2.22+s)*1.44
                    local patch=part("Tattered sail",mast*cf(j*1.36,13.84-length*.5,j*j*.06)*rot(.095,-.08*j,0),
                        v(1.46,length,.115),j%3==0 and "5EA5A6" or "528B97","Fabric")
                    patch.Transparency=.23
                end
                part("Pennant",mast*cf(1.71,17.3,0),v(3.47,1.35,.14),glow,"Neon")
            end
            salvage(cf(11,3.39,-12),"Relíquia",{Pearl=1},"65FFCC")
            salvage(cf(11,3.39,12),"Espólios",{Coral=2},"63E7FF")
            salvage(cf(16,3.39,0),"Capitão",{Bandage=1},"CAA2FF")
        elseif kind=="volcano" then
            local function disc(pose,width,height,tone,material,solid)
                local p=part("Caldera",pose*rot(0,0,math.pi/2),v(height,width,width),tone,material,solid)
                p.Shape=Enum.PartType.Cylinder
                return p
            end
            disc(cf(27,-5.22,0),54,11.4,"50434A","Basalt",true)
            disc(cf(26,-2.25,-12),37,7.4,"755849","Ground",true)
            disc(cf(24,-2.6,12),34,7.5,"795547","Ground",true)
            local peak=cf(34,0,0)
            for i=1,6 do
                local radius=17.4-i*1.72
                local h=i*3.35
                disc(peak*cf(0,h-2,0),radius*2,4.1,"493742","Basalt",true)
                for j=1,11 do
                    local a=j*math.pi*2/11+.21*i
                    local ledge=peak*rot(0,a,0)*cf(0,h-1.95,radius-.41)
                    local w=radius*.54
                    part("Scoria",ledge*rot(.17,0,.08*math.sin(j)),v(w,4.4,3.1),
                        ({"4F4149","392F3E","633F41"})[(j+i)%3+1],"Basalt")
                    if (3*j+i)%5==1 then
                        part("Fissure",ledge*cf(0,0,1.59)*rot(.16,0,.25),v(.31,3.7,.27),"FF6625","Neon")
                    end
                end
            end
            lamp(disc(peak*cf(0,20.66,0),11.5,.37,"FF7828","Neon"),"FF5024",22)
            c.vents={}
            for j=1,18 do
                local a=j*math.pi/9
                local land=cf(27,0,0)*rot(0,a,0)*cf(0,0,26+math.sin(j*7.32)*2)
                if math.abs(j-14)>1 then
                    local h=1.1+(j*7%5)*.63
                    part("Coast",land*cf(0,h*.5-3,0)*rot(.13,0,.18),v(6+h,h+6,5.7),"4D4248","Rock",true)
                    if j%3==0 then
                        for k=-1,1 do
                            part("Sulfur",land*cf(k,h+.46,0)*rot(0,.6,k*.42),v(.52,3.54-math.abs(k),.82),"EAB950","Sandstone")
                        end
                    end
                end
            end
            for _,o in ipairs({{12,0},{16,-12},{17,12},{37,18},{38,-19},{51,0}}) do
                local at=cf(o[1],1.44,o[2])
                local p=disc(at,5.7,.18,"F64B21","Neon")
                disc(at*cf(0,.12,0),3.61,.11,"FFB32B","Neon")
                table.insert(c.vents,p.Position)
            end
            salvage(cf(25,1.46,-21),"Fundição",{IronOre=2},"FFA340")
            salvage(cf(26,1.17,21),"Basalto",{Stone=3},"F97641")
            salvage(cf(48,.49,10),"Obsidiana",{Glass=2},"D45AFF")
        elseif kind=="whirlpool" then
            c.eye=(origin*cf(10,0,0)).Position
            deck:SetAttribute("Vortex",c.eye)
            for j=-1,1 do
                salvage(cf(10+math.cos(j*2)*10,-3,math.sin(j*2)*10),"Salvado",{Scrap=2},"4BA0CC")
            end
        elseif kind=="luminous" then
            for j=1,6 do
                local location=cf((j%2)*8,-1.8-j%3,(j-3.5)*7)
                local bloom=Instance.new("Model")
                bloom.Name="Sea star"
                bloom.Parent=site
                local center=part("Core",location,v(1,1,1),"FFDF87","Neon")
                center.Parent=bloom
                for i=1,5 do
                    local p=part("Petal",location*rot(0,i*math.pi*.4,0)*cf(0,0,.77)*rot(.4,0,0),
                        v(.53,.58,1.54),i%2==0 and "51EED6" or "89B8FF","Neon")
                    p.Parent=bloom
                end
                mark(center,"Estrela","Coral",function(player)
                    if env.collect(player,center.Position,"Coral",{Coral=1,Pearl=1}) then
                        c.targets[center]=nil
                        bloom:Destroy()
                    end
                end)
            end
        end
        site.Parent=c.folder
    end
    return build
end
