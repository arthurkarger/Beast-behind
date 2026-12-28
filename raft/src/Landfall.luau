-- One solid server island from first sight to the cutscene. Only the raft travels.
return function(server,rep,env,rng,config)
    local layouts=require(server:WaitForChild("IslandLayouts"))
    local shapes=require(rep:WaitForChild("IslandForms"))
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
    local function collect(c,m,k)
        local chest=k=="TideChest"
        local loot=config.reward(rng,k)
        -- One client selector arbitrates deck, water and shore input.
        local point=m:FindFirstChild("Coffer") or m:FindFirstChild("Stem") or m:FindFirstChild("Binding") or m:FindFirstChild("Fruit")
        point:SetAttribute("Item",k)
        point:AddTag("ShorePickup")
        c.targets[point]=function(player)
            if not c.started or not m:IsDescendantOf(c.folder) then return end
            if not env.collect(player,point.Position,k,loot) then return end
            c.targets[point]=nil
            point:RemoveTag("ShorePickup")
            if chest then reveal(m) else m:Destroy() end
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
        c.targets={}
        local name=c.variant
        local map=layouts[name]
        local x,z=coast.berth(env.rules,env.layout)
        z=z-map.landing
        local startZ=deck.Position.Z
        local origin=cf(deck.Position.X+x,0,startZ+z-coast.distance)
        local land=Kit.prop(name,nil)
        land.Name="Landfall_"..c.day
        c.own(function()
            c.targets={}
            c.docked=false
            deck:SetAttribute("IslandReach",nil)
            deck:SetAttribute("Course",nil)
            env.resetCourse()
            env.layout.coast=nil
            land:Destroy()
        end)
        env.layout.coast={x=x,z=z,span=coast.distance}
        for _,p in ipairs(land:GetChildren()) do
            p.CanCollide,p.CanQuery,p.CastShadow=true,true,true
        end
        land:PivotTo(origin)
        local function place(k,row,scale,yaw)
            local height=assert(coast.height(shapes[name],row[1],row[2]),k.." outside shore")
            local m=Kit.prop(k,nil)
            if scale then m:ScaleTo(scale) end
            m:PivotTo(origin*cf(row[1],height-.035,row[2])*turn(0,math.rad(yaw),0))
            for _,p in ipairs(m:GetChildren()) do
                p.CastShadow=true
                if p.Name=="Trunk" or p.Name=="Rock" or p.Name=="Cap" then
                    p.CanCollide,p.CanQuery=true,true
                end
            end
            m.Parent=land
            return m
        end
        for _,k in ipairs({"Palm","Breadfruit","Basalt","Slate","FanFern"}) do
            for _,row in ipairs(map[k]) do
                local fern=k=="FanFern"
                place(k,row,row[3] or rng:NextNumber(.7,1.12),row[4] or rng:NextInteger(1,360))
                if fern and rng:NextNumber()<.83 then
                    place("BeachGrass",{row[1]+1.86,row[2]+1.8},rng:NextNumber(.66,1.1),rng:NextInteger(1,360))
                end
            end
        end
        local caches=shuffle(map.chests)
        for i=1,rng:NextInteger(1,2) do
            local row=caches[i]
            collect(c,place("TideChest",row,nil,row[3]),"TideChest")
        end
        local sites=shuffle(map.sites)
        for i=1,rng:NextInteger(#sites-6,#sites-2) do
            local k=({"Coconut","Mango","Kindling","Flax","Coconut","Mango"})[i]
                or rng:NextNumber()<.5 and "Kindling" or "Flax"
            collect(c,place(k,sites[i],nil,rng:NextInteger(1,360)),k)
        end
        land:SetAttribute("Center",origin.Position)
        land.Parent=c.folder
        local function rescue(offset)
            deck:SetAttribute("IslandReach",math.sqrt(x*x+(z-offset)^2)+118)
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
