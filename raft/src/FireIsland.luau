-- The terrain and loot live for one voyage day. Only the blast animation is local.
local map=require(script.Parent:WaitForChild("Caldera"))
local v,cf,rot=Vector3.new,CFrame.new,CFrame.Angles
return function(c,env,origin,site,part,lamp,mark,salvage,kit,P)
    local deck=env.deck
    local originPoint=origin.Position
    local function at(r) return originPoint+v(r[1],r[2],r[3]) end
    local terrain=kit.habitat("Monte Brasa",map.land,nil)
    terrain:PivotTo(origin)
    for _,p in ipairs(terrain:GetChildren()) do
        p.CanCollide,p.CanQuery,p.CastShadow=true,true,true
        if p.Name=="Scoria" then p.Material=Enum.Material.Basalt end
    end
    terrain.Parent=site
    local art=kit.habitat("Fundição",map.art,nil)
    art:PivotTo(origin)
    local solid={Reef=true,Basalt=true,Trunk=true,Pylon=true,Lintel=true,Cap=true}
    for _,p in ipairs(art:GetChildren()) do
        local block=solid[p.Name]==true
        p.CanCollide,p.CanQuery,p.CastShadow=block,block,block or p.Name=="Frond"
        if p.Name=="Basalt" or p.Name=="Pylon" then p.Material=Enum.Material.Basalt end
        if p.Name=="Frond" then p:AddTag("TradeWind") end
    end
    art.Parent=site
    c.land,c.large,c.runnerSpawns,c.nodes=site,true,{},{}
    for i,r in ipairs(map.guards) do c.runnerSpawns[i]=at(r) end
    local lake=part("Lava",cf(179,73.2,0)*rot(0,0,math.pi/2),v(.35,22,22),"FFBC25","Neon")
    lake.Shape=Enum.PartType.Cylinder
    lamp(lake,"FF6821",35)
    deck:SetAttribute("Mouth",lake.Position)
    for i,r in ipairs(map.drops) do deck:SetAttribute("Fall"..i,at(r)) end
    c.own(function()
        deck:SetAttribute("Mouth",nil)
        for i=1,#map.drops do deck:SetAttribute("Fall"..i,nil) end
        c.nodes,c.runnerSpawns,c.land,c.mountain={},nil,nil,nil
    end)
    for i,r in ipairs(map.cache) do
        local pose=cf(r[1],r[2]+.15,r[3])*rot(0,math.pi/2,0)
        salvage(pose,({"Fundição","Afloramento","Vidro vulcânico"})[i],
            ({ {IronOre=2},{CopperOre=3},{Glass=2} })[i],"FFAA41")
    end

    local function cluster(r,hot)
        local group=Instance.new("Model")
        group.Name=hot and "Núcleo de magma" or "Veio de obsidiana"
        local pose=cf(r[1],r[2],r[3])
        local function shard(name,frame,size,tone,mat)
            local p=part(name,pose*frame,size,tone,mat)
            p.Parent=group
            return p
        end
        local center
        for j=-1,1 do
            local h=j==0 and 3.65 or 2.32
            local axis=cf(j*1.04,h*.37,0)*rot(.13*j,.5+j,-j*.37)
            local p=shard("Rock",axis,v(1.38,h,1.25),hot and "84352C" or "211B37","Slate")
            shard("Vein",axis*cf(0,h*.44,0),v(1.36,.54,1.24),hot and "FF9B21" or "9871EA","Neon")
            shard("Facet",axis*cf(0,h*.59,0)*rot(0,0,.77),v(.94,.94,1),hot and "FFDE73" or "504778","Glass")
            if j==0 then center=p end
        end
        group.Parent=site
        if hot then
            lamp(center,"FF8B27",11)
            mark(center,"Núcleo de magma","MagmaCore",function(player)
                if env.collect(player,center.Position,"MagmaCore",{MagmaCore=1}) then
                    c.targets[center]=nil
                    group:Destroy()
                end
            end)
        else
            local hits=3
            center:SetAttribute("Tool","Pick")
            center:SetAttribute("Hits",hits)
            center:AddTag("HarvestNode")
            c.nodes[center]=function(player)
                if not c.started or not group.Parent or hits<=0 then return end
                if not env.work(player,center,"Pick",hits,{Obsidian=2}) then return end
                hits-=1
                center:SetAttribute("Hits",hits)
                if hits==0 then c.nodes[center]=nil group:Destroy() end
            end
        end
    end
    for _,r in ipairs(map.veins) do cluster(r,false) end
    local lava={}
    for _,r in ipairs(map.flows) do
        table.insert(lava,{at(r),originPoint+v(r[4],r[5],r[6]),r[7]})
    end
    local sent,cooled={},{}
    function c.mountain(t)
        local elapsed=t-c.started
        -- Share the hazard cooldown across adjacent segments and impacts.
        env.heat(lava,lake.Position,t)
        for wave=1,3 do
            local age=elapsed-P.launch(c.seed,wave)
            if age>=-P.warning and age<0 and not sent[wave] then
                sent[wave]=true
                env.notice("O vulcão está tremendo! Saia dos círculos de fogo.")
            end
            for slot=1,3 do
                local dt=elapsed-P.impact(c.seed,wave,slot)
                local i=P.drop(c.seed,wave,slot)
                if dt>=0 and dt<P.hot then
                    env.hazard(at(map.drops[i]),P.impactRadius,dt<.42 and 23 or 9,t)
                elseif dt>=P.hot and not cooled[i] then
                    cooled[i]=true
                    cluster(map.drops[i],true)
                    if slot==1 then env.notice("A lava esfriou • procure os cristais dourados") end
                end
            end
        end
    end
end
