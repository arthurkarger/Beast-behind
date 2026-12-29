-- One solid server island from first sight to the cutscene. Only the raft travels.
return function(server,rep,env,rng,config)
    local layouts=require(server:WaitForChild("IslandLayouts"))
    local shapes=require(rep:WaitForChild("IslandForms"))
    local tide=require(rep:WaitForChild("TideKit"))
    local seamanship=require(rep:WaitForChild("Seamanship"))
    local Kit=require(rep:WaitForChild("Kit"))
    local coast=require(rep:WaitForChild("Coast"))
    local cf,turn=CFrame.new,CFrame.Angles
    local deck=env.deck
    local tween=game:GetService("TweenService")
    local function reveal(m)
        local hinge=m:GetPivot()*cf(0,1.65,-1.4)
        local target=hinge*turn(-1.72,0,0)
        for _,p in ipairs(m:GetChildren()) do
            if p.Name:sub(1,3)=="Lid" then
                tween:Create(p,TweenInfo.new(.42,Enum.EasingStyle.Back,Enum.EasingDirection.Out),
                    {CFrame=target*hinge:ToObjectSpace(p.CFrame)}):Play()
            end
        end
    end
    local function collect(c,m,k,guaranteed)
        local chest=k=="TideChest"
        local loot=config.reward(rng,k)
        if chest then
            if env.depths and rng:NextInteger(1,3)==1 then loot.Chart=1 end
            loot.TomatoSeed,loot.CarrotSeed,loot.MelonSeed=2,2,1
            local roll=rng:NextInteger(1,100)
            local rank=math.max(guaranteed or 1,roll>94 and 3 or roll>70 and 2 or 1)
            for key,n in pairs(seamanship.loot(rng,rank)) do loot[key]=(loot[key] or 0)+n end
            m:FindFirstChild("Coffer"):SetAttribute("Label",({"Baú","Baú raro","Baú épico"})[rank])
            local gem=({"16BFAB","358AED","C555EF"})[rank]
            for _,part in ipairs(m:GetChildren()) do
                if part.Name=="Lid" or part.Name=="Coffer" or part.Name=="LidJewel" then part.Color=Color3.fromHex(gem) end
            end
        end
        -- One client selector arbitrates deck, water and shore input.
        local point=m:FindFirstChild("Coffer") or m:FindFirstChild("Stem") or m:FindFirstChild("Binding") or m:FindFirstChild("Fruit")
        point:SetAttribute("Item",k)
        point:AddTag("ShorePickup")
        c.targets[point]=function(player)
            if not c.started or not m:IsDescendantOf(c.folder) then return end
            if not env.collect(player,point.Position,k,loot) then return end
            c.targets[point]=nil
            point:RemoveTag("ShorePickup")
            if chest then
                task.delay(.22,function() if m.Parent then reveal(m) end end)
            else m:Destroy() end
        end
    end
    local function resource(c,m,k)
        local tree=k=="Palm" or k=="Breadfruit"
        local point=m:FindFirstChild(tree and "Trunk" or "Rock")
        local tool=tree and "Axe" or "Pick"
        local hits=tree and env.balance.woodHits or env.balance.stoneHits
        local loot=tree and {Wood=rng:NextInteger(3,5),Leaf=2,[k=="Palm" and "Coconut" or "Mango"]=1} or {Stone=rng:NextInteger(2,4)}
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
            local chest=Kit.prop("TideChest",nil)
            local at=cf(deck.Position.X+south.X+5,-15.95,deck.Position.Z+south.Z+14)
            chest:PivotTo(at)
            chest.Parent=c.folder
            collect(c,chest,"TideChest",3)
            deck:SetAttribute("IslandReach",math.abs(south.Z)+38)
            c.own(function() c.targets={} deck:SetAttribute("IslandReach",nil) end)
            return
        end
        local name=c.variant
        local map=layouts[name]
        local x,z=coast.berth(env.rules,env.layout)
        z=z-map.landing
        local startZ=deck.Position.Z
        local origin=cf(deck.Position.X+x,0,startZ+z-coast.distance)
        local land=Kit.prop(name,nil)
        land.Name="Landfall_"..c.day
        c.own(function()
            c.targets,c.nodes={},{}
            c.docked=false
            deck:SetAttribute("IslandReach",nil)
            deck:SetAttribute("Course",nil)
            env.resetCourse()
            deck:SetAttribute("BerthX",nil)
            deck:SetAttribute("BerthZ",nil)
            env.layout.coast=nil
            land:Destroy()
        end)
        deck:SetAttribute("BerthX",x)
        deck:SetAttribute("BerthZ",z)
        env.layout.coast={x=x,z=z,span=coast.distance}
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
        coast.foundation(shapes[name],block)
        local landmark=map.landmark
        for i,row in ipairs(map.shelf) do
            local sx,sz,w,d,rise,angle=table.unpack(row)
            local h=assert(coast.height(shapes[name],sx,sz))
            local surface=h+rise
            block("Ledge",sx,sz,w,d,h-2.2,surface-.32,angle,i%2==0 and "65585A" or "806C5C")
            block("Turf",sx,sz,w+.12,d+.12,surface-.33,surface,angle,
                name=="RockyHaven" and "8D9882" or i%2==0 and "82BB44" or "6CAD43")
        end
        local solid={Trunk=true,Rock=true,Cap=true,Board=true,Canvas=true,Tower=true,
            Roof=true,Pier=true,Lintel=true,Glow=true}
        local function place(k,row,scale,yaw)
            local height=assert(coast.ground(shapes[name],map.shelf,row[1],row[2]),k.." outside shore")
            if k=="TideChest" then
                -- Bury the foot of the chest into the sloping sand.
                local a=math.rad(yaw)
                for _,dx in ipairs({-1.9,1.9}) do for _,dz in ipairs({-1.26,1.26}) do
                    local floor=coast.ground(shapes[name],map.shelf,row[1]+dx*math.cos(a)+dz*math.sin(a),row[2]-dx*math.sin(a)+dz*math.cos(a))
                    height=math.min(height,floor or height)
                end end
            end
            local m=tide[k] and Kit.habitat(k,tide[k],nil) or Kit.prop(k,nil)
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
                local spray=Instance.new("ParticleEmitter")
                spray.Texture="rbxasset://textures/particles/smoke_main.dds"
                spray.Rate,spray.Speed,spray.Lifetime=5,NumberRange.new(1,3),NumberRange.new(.25,.62)
                spray.Size=NumberSequence.new(.5,1.6)
                spray.Transparency=NumberSequence.new(.47,1)
                spray.Parent=piece
            end
        end
        local floor=coast.ground(shapes[name],map.shelf,cx,cz)
        -- Follow the southern wall up to the lookout. The last step meets the lip.
        for i=1,12 do
            local x0,z0=cx-16+i*1.85,cz+10.6
            local top=floor+12.2*i/12
            local h=coast.height(shapes[name],x0,z0)
            if h and top>h then block("Trail",x0,z0,2.07,4.6,h-2,top,0,i%2==0 and "B48257" or "C4976D") end
        end
        collect(c,place("TideChest",{cx+1,cz},nil,-90),"TideChest",2)
        c.land,c.runnerSpawns=land,{}
        for i,row in ipairs(map.runners) do
            local h=assert(coast.ground(shapes[name],map.shelf,row[1],row[2]))
            c.runnerSpawns[i]=(origin*cf(row[1],h,row[2])).Position
        end
        local caches=shuffle(map.chests)
        for i=1,rng:NextInteger(1,2) do
            local row=caches[i]
            collect(c,place("TideChest",row,nil,row[3]),"TideChest")
        end
        local sites=shuffle(map.sites)
        if env.depths then env.depths.island(c,name,origin,sites[#sites],map,coast,shapes[name]) end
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
            deck:SetAttribute("IslandReach",math.sqrt(x*x+(z-offset)^2)+170)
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
