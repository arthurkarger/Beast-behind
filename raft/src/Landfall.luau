-- One solid server island from first sight to the cutscene. Only the raft travels.
return function(server,rep,env,rng,config)
    local layouts=require(server:WaitForChild("IslandLayouts"))
    local shapes=require(rep:WaitForChild("IslandForms"))
    local tide=require(rep:WaitForChild("TideKit"))
    local Kit=require(rep:WaitForChild("Kit"))
    local coast=require(rep:WaitForChild("Coast"))
    local cf,turn=CFrame.new,CFrame.Angles
    local deck=env.deck
    local function collect(c,m,k,goods)
        local chest=k=="TideChest"
        local loot=goods or config.reward(rng,k)
        -- Seeds used to come solely from guaranteed caches.
        if k=="Flax" then
            loot[({"CarrotSeed","MelonSeed","TomatoSeed"})[rng:NextInteger(1,3)]]=2
        end
        -- One client selector arbitrates deck, water and shore input.
        local point=m:FindFirstChild("Coffer") or m:FindFirstChild("Stem") or m:FindFirstChild("Binding") or m:FindFirstChild("Fruit")
        point:SetAttribute("Item",k)
        point:AddTag("ShorePickup")
        c.targets[point]=function(player)
            if not c.started or not m:IsDescendantOf(c.folder) then return end
            if not env.collect(player,point.Position,k,loot) then return end
            c.targets[point]=nil
            if chest then
                Kit.openChest(m)
            else
                point:RemoveTag("ShorePickup")
                m:Destroy()
            end
        end
    end
    local function foam(piece)
        local spray=Instance.new("ParticleEmitter")
        spray.Texture="rbxasset://textures/particles/smoke_main.dds"
        spray.Rate,spray.Speed,spray.Lifetime=5,NumberRange.new(1,3),NumberRange.new(.25,.62)
        spray.Size=NumberSequence.new(.5,1.6)
        spray.Transparency=NumberSequence.new(.47,1)
        spray.Parent=piece
    end
    local function resource(c,m,k)
        local tree=k=="Palm" or k=="Breadfruit"
        local point=m:FindFirstChild(tree and "Trunk" or "Rock")
        local tool=tree and "Axe" or "Pick"
        local hits=tree and env.balance.woodHits or env.balance.stoneHits
        local loot=tree and {Wood=rng:NextInteger(3,5),Leaf=2,[k=="Palm" and "Coconut" or "Mango"]=1} or {Stone=rng:NextInteger(2,4)}
        if c.large and not tree then loot[k=="Slate" and "IronOre" or "CopperOre"]=2 end
        point:SetAttribute("Tool",tool)
        point:SetAttribute("Hits",hits)
        point:AddTag("HarvestNode")
        c.nodes[point]=function(p)
            if not c.started or not m:IsDescendantOf(c.folder) then return end
            if not env.work(p,point,tool,hits,loot) then return end
            hits=hits-1
            point:SetAttribute("Hits",hits)
            if hits==0 then
                c.nodes[point]=nil
                point:RemoveTag("HarvestNode")
                m:Destroy()
            else
                point.Color=point.Color:Lerp(Color3.fromHex("6C4C39"),.24)
            end
        end
    end
    local function shuffle(list)
        local a={}
        for i,v in ipairs(list) do
            local j=rng:NextInteger(1,i)
            a[i]=a[j]
            a[j]=v
        end
        return a
    end
    return function(c)
        c.targets,c.nodes={},{}
        if c.def and c.def.id=="wreck" then
            local anchors=require(rep:WaitForChild("Reef")).anchors(env.rules,env.layout)
            local south=anchors[3]
            if env.depths then env.depths.wreck(c,env,south) end
            deck:SetAttribute("IslandReach",math.abs(south.Z)+38)
            c.own(function() c.targets={} deck:SetAttribute("IslandReach",nil) end)
            return
        end
        local name=c.variant
        local map=layouts[name] or require(server:WaitForChild(name))
        local shape=map.ground or shapes[name]
        c.large=map.large
        local x,z=coast.berth(env.rules,env.layout)
        z=z-map.landing
        local startZ=deck.Position.Z
        local origin=cf(deck.Position.X+x,0,startZ+z-coast.distance)
        local land=map.large and Kit.habitat(name,shape,nil) or Kit.prop(name,nil)
        land.Name="Landfall_"..c.day
        c.own(function()
            c.targets,c.nodes={},{}
            c.docked=false
            deck:SetAttribute("IslandReach",nil)
            deck:SetAttribute("Course",nil)
            env.resetCourse()
            deck:SetAttribute("BerthKind",nil)
            deck:SetAttribute("BerthX",nil)
            deck:SetAttribute("BerthZ",nil)
            env.layout.coast=nil
            land:Destroy()
        end)
        deck:SetAttribute("BerthX",x)
        deck:SetAttribute("BerthZ",z)
        local kind=map.large and name or nil
        deck:SetAttribute("BerthKind",kind)
        env.layout.coast=env.rules.berth(x,z,kind)
        for _,p in ipairs(land:GetChildren()) do
            p.CanCollide,p.CanQuery,p.CastShadow=true,true,true
        end
        land:PivotTo(origin)
        local function block(label,x0,z0,w,d,bottom,top,yaw,tint)
            if label=="Beachrock" then bottom=-114 end
            local part=Instance.new("Part")
            part.Name=label
            part.Anchored,part.CanTouch,part.CastShadow=true,false,top>0
            part.Size=Vector3.new(w,top-bottom,d)
            part.Color=Color3.fromHex(tint)
            part.Material=label=="Turf" and Enum.Material.Grass or label=="Trail" and Enum.Material.WoodPlanks or Enum.Material.Slate
            part.CFrame=origin*cf(x0,(top+bottom)*.5,z0)*turn(0,math.rad(yaw),0)
            part.Parent=land
        end
        if map.large then
            -- Chart, submerged apron and visible outline use the same baked contours.
            for _,row in ipairs(map.foot) do
                local j,lo,hi=table.unpack(row)
                block("Shale",(lo+hi)/2,j,hi-lo+2,8.6,-22,-2,0,"295775")
                block("Beachrock",(lo+hi)/2,j,hi-lo+8,9,-24,-12,0,"3E777D")
            end
            local scenery=Kit.habitat("Headland",map.art,nil)
            scenery:PivotTo(origin)
            for _,p in ipairs(scenery:GetChildren()) do
                local solid=p.Name=="Strata" or p.Name=="Vault" or p.Name=="Pier" or p.Name=="Arch"
                    or p.Name=="Lintel" or p.Name=="Rimstone" or p.Name=="Trunk"
                p.CanCollide,p.CanQuery,p.CastShadow=solid,solid,solid or p.Name=="Crown"
                if p.Name=="Foam" then foam(p) end
                if p.Name=="Canvas" or p.Name=="Vine" then p:AddTag("TradeWind") end
            end
            scenery.Parent=land
        else coast.foundation(shape,block) end
        local landmark=map.landmark
        for i,row in ipairs(map.shelf) do
            local sx,sz,w,d,rise,angle=table.unpack(row)
            local h=assert(coast.height(shape,sx,sz))
            local surface=h+rise
            block("Ledge",sx,sz,w,d,h-2.2,surface-.32,angle,i%2==0 and "65585A" or "806C5C")
            block("Turf",sx,sz,w+.12,d+.12,surface-.33,surface,angle,
                name=="RockyHaven" and "8D9882" or i%2==0 and "82BB44" or "6CAD43")
        end
        local solid={Trunk=true,Rock=true,Cap=true,Board=true,Canvas=true,Tower=true,
            Roof=true,Pier=true,Lintel=true,Glow=true}
        local function place(k,row,scale,yaw)
            local height=assert(coast.ground(shape,map.shelf,row[1],row[2]),k.." outside shore")
            if k=="TideChest" then
                -- Bury the foot of the chest into the sloping sand.
                local a=math.rad(yaw)
                for _,dx in ipairs({-1.9,1.9}) do for _,dz in ipairs({-1.26,1.26}) do
                    local floor=coast.ground(shape,map.shelf,row[1]+dx*math.cos(a)+dz*math.sin(a),row[2]-dx*math.sin(a)+dz*math.cos(a))
                    height=math.min(height,floor or height)
                end end
            end
            local m=k=="TideChest" and Kit.coffer(c.cacheRank)
                or tide[k] and Kit.habitat(k,tide[k],nil) or Kit.prop(k,nil)
            if scale then m:ScaleTo(scale) end
            m:PivotTo(origin*cf(row[1],height-.035,row[2])*turn(0,math.rad(yaw),0))
            for _,p in ipairs(m:GetChildren()) do
                p.CastShadow=true
                if p.Name=="Frond" or p.Name=="Tuft" or p.Name=="Leaflet" then p:AddTag("TradeWind") end
                if solid[p.Name] then
                    p.CanCollide,p.CanQuery=true,true
                end
            end
            m.Parent=land
            return m
        end
        local mark=place(landmark[1],{landmark[2],landmark[3]},nil,landmark[4])
        if landmark[1]=="Beacon" then
            local lamp=Instance.new("PointLight")
            lamp.Brightness,lamp.Range,lamp.Color=1.36,21,Color3.fromHex("FFBB68")
            lamp.Parent=mark:FindFirstChild("Glow")
        end
        for _,row in ipairs(map.flowers) do place("Hibiscus",row,row[3],row[4]) end
        for _,k in ipairs({"Palm","Breadfruit","Basalt","Slate","FanFern"}) do
            for i,row in ipairs(map[k]) do
                local fern=k=="FanFern"
                local asset=k
                if k=="Palm" then asset=({"BentPalm","RoyalPalm","Palm"})[(i-1)%3+1] end
                local prop=place(asset,row,row[3] or 1,row[4] or 0)
                if not fern then resource(c,prop,k) end
            end
        end
        for _,row in ipairs(map.BeachGrass) do place("BeachGrass",row,row[3],row[4]) end
        local cave=map.grotto
        local cx,cz=cave[2],cave[3]
        local grotto=place(cave[1],{cx,cz},nil,0)
        for _,piece in ipairs(grotto:GetChildren()) do
            if piece.Name=="Strata" or piece.Name=="Vault" or piece.Name=="Rimstone" or piece.Name=="LipRock" or piece.Name=="Outcrop" then
                piece.CanCollide,piece.CanQuery=true,true
            elseif piece.Name=="Foam" then
                foam(piece)
            end
        end
        local floor=coast.ground(shape,map.shelf,cx,cz)
        -- Follow the southern wall up to the lookout. The last step meets the lip.
        for i=1,12 do
            local x0,z0=cx-16+i*1.85,cz+10.6
            local top=floor+12.2*i/12
            local h=coast.height(shape,x0,z0)
            if h and top>h then block("Trail",x0,z0,2.07,4.6,h-2,top,0,i%2==0 and "B48257" or "C4976D") end
        end
        c.land,c.runnerSpawns=land,{}
        for i,row in ipairs(map.runners) do
            local h=assert(coast.ground(shape,map.shelf,row[1],row[2]))
            c.runnerSpawns[i]=(origin*cf(row[1],h,row[2])).Position
        end
        c.cacheRank=config.chest(rng,c.large and "highland" or "coast")
        if c.cacheRank then
            local pick=rng:NextInteger(1,#map.chests+1)
            local row=map.chests[pick] or {cx+1,cz,-90}
            collect(c,place("TideChest",row,nil,row[3]),"TideChest",config.treasure(rng,c.cacheRank))
        end
        local sites=shuffle(map.sites)
        if env.depths then env.depths.island(c,name,origin,sites[#sites],map,coast,shape) end
        for i=1,rng:NextInteger(#sites-6,#sites-2) do
            local k=({"Coconut","Mango","Kindling","Flax","Coconut","Mango"})[i]
                or rng:NextNumber()<.5 and "Kindling" or "Flax"
            collect(c,place(k,sites[i],nil,rng:NextInteger(1,360)),k)
        end
        land:SetAttribute("Center",origin.Position)
        land:SetAttribute("CoastName",name)
        land.Parent=c.folder
        land:AddTag("IslandSurface")
        local function rescue(offset)
            deck:SetAttribute("IslandReach",math.sqrt(x*x+(z-offset)^2)+(map.large and map.width+map.half*.5 or 170))
        end
        rescue(coast.distance)
        function c.sail()
            deck:SetAttribute("Course",coast.encode(c.arrival,c.duration,startZ))
        end
        function c.dock()
            if c.docked then return end
            c.docked=true
            c.sail()
            rescue(0)
        end
    end
end
