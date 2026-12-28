-- Server-only. Build one anchored model offstage, then enable its actual
-- contacts and prompts by parenting it to the day folder on arrival.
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
        local prompt=Instance.new("ProximityPrompt")
        prompt.KeyboardKeyCode=Enum.KeyCode.F
        prompt.ActionText=chest and "Abrir" or "Coletar"
        prompt.ObjectText=chest and "Tesouro" or k=="Kindling" and "Madeira" or "Fibra"
        prompt.MaxActivationDistance=8
        prompt.HoldDuration=chest and .55 or .18
        prompt.RequiresLineOfSight=false
        local point=m:FindFirstChild("Coffer") or m:FindFirstChild("Stem") or m:FindFirstChild("Binding")
        prompt.Parent=point
        local taken=false
        c.own(prompt.Triggered:Connect(function(player)
            if taken or not c.docked or not m:IsDescendantOf(c.folder) then return end
            if not env.collect(player,point.Position,k,loot) then return end
            taken=true
            prompt.Enabled=false
            if chest then reveal(m) else m:Destroy() end
        end))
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
        local name=c.variant
        local map=layouts[name]
        local x,z=coast.berth(env.rules,env.layout)
        z=z-map.landing
        local origin=cf(deck.Position.X+x,0,deck.Position.Z+z)
        local land=Kit.prop(name,nil)
        land.Name="Landfall_"..c.day
        c.own(function()
            c.docked=false
            deck:SetAttribute("IslandReach",nil)
            env.layout.coast=nil
            land:Destroy()
        end)
        env.layout.coast={x=x,z=z}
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
            local k=i==1 and "Kindling" or i==2 and "Flax" or rng:NextNumber()<.5 and "Kindling" or "Flax"
            collect(c,place(k,sites[i],nil,rng:NextInteger(1,360)),k)
        end
        land:SetAttribute("Center",origin.Position)
        land:SetAttribute("Parts",#land:GetDescendants())
        land.Parent=rep
        function c.dock()
            if c.docked then return end
            deck:SetAttribute("IslandReach",math.sqrt(x*x+z*z)+118)
            land.Parent=c.folder
            c.docked=true
            env.clearLanding(land,origin.Position,function(px,pz)
                return coast.height(shapes[name],px,pz)
            end)
        end
    end
end
