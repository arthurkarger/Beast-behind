-- Stationary, server-owned encounters. The starboard berth is reserved for
-- the lifetime of the event, including any expansion built after arrival.
return function(rep,env)
    local kit=require(rep:WaitForChild("Kit"))
    local coast=require(rep:WaitForChild("Coast"))
    local v,cf,rot=Vector3.new,CFrame.new,CFrame.Angles
    local deck=env.deck
    local pulse=require(rep:WaitForChild("SeaPulse"))
    local mountain=require(script.Parent:WaitForChild("FireIsland"))
    local function build(c,kind)
        local x,z=coast.berth(env.rules,env.layout)
        local origin=cf(deck.Position.X+x,0,deck.Position.Z+z)
        local site=Instance.new("Model")
        site.Name=kind
        c.targets=c.targets or {}
        c.own(function()
            c.targets,c.shop,c.eye={},nil,nil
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
        deck:SetAttribute("IslandReach",math.sqrt(x*x+z*z)+(kind=="volcano" and 342 or 58))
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
                if c.started and p.Parent and c.targets[p] then callback(player) end
            end
        end
        -- A salvage site always contains loose goods. Only one socket
        -- can upgrade to a chest and the roll is fixed until the next event.
        local config,rng=env.treasure,env.rng
        local socket,rank,n=0,nil,0
        if kind=="ghost" or kind=="whirlpool" or kind=="volcano" then
            rank=config.chest(rng,kind)
            if rank then socket=kind=="ghost" and 3 or rng:NextInteger(1,3) end
        end
        local function salvage(pose,label,goods,color,after,unlocked)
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
                    if after then
                        local flame=part("Soul",pose*cf((j-2)*.34,j==2 and 1.67 or 1.3,0)*rot(.22,j,.5*(2-j)),
                            v(.46,j==2 and 1.75 or 1.06,.46),j==2 and "FFFDC2" or color,"Neon")
                        flame.Parent=box
                        if j==2 then lamp(flame,color,9) end
                    end
                end
            end
            local item=n==socket and "TideChest" or next(goods)
            mark(p,label,item,function(player)
                if unlocked and not unlocked() then
                    env.hint(player,p.Position,"Apague as duas chamas do navio")
                    return
                end
                if env.collect(player,p.Position,item,goods) then
                    if after then after() end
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
                    wood("Awning post",cf(s*2,4.85,d*3.27),v(.22,7.7,.22),"583C33")
                end
                for j=-1,1 do
                    local pose=cf(s*1.33,8.84,j*2.54)*rot(0,0,-s*.28)
                    part("Canvas",pose,v(2.9,.21,2.54),j==0 and "E55838" or "FFE3A5","Fabric")
                    part("Fringe",cf(s*2.73,8.19,j*2.54),v(.19,.72,2.54),j==0 and "B43B32" or "F3BD6E","Fabric")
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
            -- Striped canopy, pennant, crates and a gold compass rose.
            part("Panel",cf(-2.28,2.08,0),v(.12,1.43,5.27),"165568","Wood")
            for _,s in ipairs({-1,1}) do
                part("Trim",cf(-2.34,2.08+.68*s,0),v(.17,.1,5.4),"F9AA3B","Metal")
                for j=1,2 do
                    local key=cf(-2.37,2.08,s*(.93+j*.54))*rot(math.pi/4,0,0)
                    part("Coin",key,v(.14,.33,.33),"FFD153","Metal")
                end
            end
            for j=0,3 do
                local pose=cf(-2.45,2.11,0)*rot(j*math.pi/2,0,0)*cf(0,.33,0)
                part("Star",pose,v(.11,.63,.14),"FFD460","Metal")
            end
            part("Coin",cf(-2.5,2.11,0)*rot(math.pi/4,0,0),v(.14,.45,.45),"FFAE21","Metal")
            for j=-3,3 do
                local frame=cf(-2.84,7.87,j*1.09)
                part("Fringe",frame*rot(0,0,.18),v(.15,.53,1),j%2==0 and "FFE0A6" or "B9362A","Fabric")
                part("Coin",frame*cf(-.09,-.23,0),v(.18,.21,.2),"FFC340","Metal")
            end
            wood("Mast",cf(2.34,6.18,4.83),v(.24,11.8,.24),"56362B")
            part("Pennant",cf(2.34,11.07,3.37),v(.14,1.48,3.12),"E94534","Fabric")
            part("Coin",cf(2.23,11.04,3.41)*rot(math.pi/4,0,0),v(.16,.75,.75),"FFCE55","Metal")
            for _,s in ipairs({-1,1}) do
                local base=cf(0,1,s*5.27)
                wood("Box",base*cf(0,.72,0),v(2.81,1.36,1.61),"A4512F")
                for _,y in ipairs({.25,1.36}) do wood("Lip",base*cf(0,y,0),v(2.94,.21,1.69),"E5A457") end
                for j=-1,1 do
                    local fruit=part("Fruit",base*cf(j*.71,1.65,j*.17),v(.87,.83,.84),s==1 and "EE683C" or "A1C53D","SmoothPlastic")
                    fruit.Shape=Enum.PartType.Ball
                    part("Leaf",base*cf(j*.71,2.11,j*.17)*rot(.5,0,.5),v(.41,.13,.23),"25815A","LeafyGrass")
                    if s<0 then continue end
                    local bottle=cf(-1.66,3.73,1.1*j)
                    part("Neck",bottle,v(.28,.4,.29),"90DCC8","Glass")
                    part("Cork",bottle*cf(0,.23,0),v(.21,.18,.22),"B66C3B","Wood")
                end
                part("Brow",npc*cf(s*.21,4.73,-.613)*rot(0,0,.16*s),v(.25,.078,.058),"47293A","Fabric")
                part("Braid",npc*cf(s*.64,4.34,.11),v(.24,.98,.56),"5B3027","Fabric")
                part("Epaulette",npc*cf(s*1.4,3.82,-.11),v(.96,.22,1.08),"FFB439","Metal")
                rope(v(-2,8.52,s*3.32),v(-2.94,1.4,s*5.8))
            end
            part("Sash",npc*cf(0,5.2,0),v(1.63,.16,1.63),"B92C28","Fabric")
            part("Buckle",npc*cf(0,2.38,-.62),v(.51,.42,.16),"FFB439","Metal")
            lampPost(cf(-2.67,1,-4.34),"FFD178")
            c.shop={point=torso}
            mark(torso,"Negociar","Trader",function(player) env.visit(player,c) end)
        elseif kind=="ghost" then
            local hull,trim,glow="22253D","649D99","54FFCD"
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
                local mast=cf(11,3.38,s*6)*rot(0,-.92+.16*s,0)
                local high=s==1 and 29 or 24
                wood("Mast",mast*cf(0,high*.5,0),v(.68,high,.68),"352C3E",true)
                for k=1,2 do
                    local top=high-(k==2 and 2.4 or 10)
                    local wide=k==2 and 1.05 or 1.54
                    wood("Yard",mast*cf(0,top,0),v(12*wide,.34,.34),trim)
                    for j=-5,5 do
                        local h=(k==2 and 6.3 or 7.6)+math.cos(j*2.22+s)*1.37
                        local axis=mast*cf(j*wide,top-.2,j*j*.055)*rot(.13,-.09*j,0)
                        local patch=part("Tattered sail",axis*cf(0,-h*.5,0),v(wide+.08,h,.14),
                            math.abs(j)==5 and "38BD9C" or (k==2 and "23676C" or "175357"),"Fabric")
                        patch.Transparency=.14
                        if (j+k)%3~=0 then
                            local rip=part("Tattered sail",axis*cf(0,-h-.6,0)*rot(0,0,.23),v(wide*.44,1.67,.1),glow,"Neon")
                            rip.Transparency=.42
                        end
                    end
                    -- A luminous eclipse inlaid into the curved canvas.
                    for j=0,7 do
                        local a=j*math.pi/4
                        part("Eclipse",mast*cf(0,top-3.5,.42)*rot(.1,0,a)*cf(0,2,0),v(1.7,.24,.25),glow,"Neon")
                    end
                end
                for j=1,3 do
                    part("Pennant",mast*cf(j*1.41,high-.7+j*.16,0)*rot(0,.21*math.sin(j),.07),v(1.51,1.7-j*.37,.12),glow,"Neon")
                end
                for j=1,4 do
                    local pose=cf(dx,3.67,-13+j*2.4)
                    wood("Cathead",pose,v(1.94,.34,.48),"483E4F")
                    part("Cannon",pose*cf(0,.44,0),v(2.72,.68,.68),"172A37","Metal").Shape=Enum.PartType.Cylinder
                    part("Muzzle",pose*cf(s*1.34,.44,0),v(.19,.75,.75),glow,"Neon").Shape=Enum.PartType.Cylinder
                end
                wood("Aft wall",cf(11+s*6.7,6.69,12.1),v(.4,6.6,7.92),hull,true)
                for j=1,3 do
                    local port=cf(11+s*6.96,6.74,7+j*2.46)
                    part("Window",port,v(.24,3.22,1.75),glow,"Neon")
                    wood("Mullion",port,v(.39,.24,1.91),hull)
                    wood("Mullion",port,v(.39,3.4,.16),hull)
                end
                wood("Doorpost",cf(11+s*4.9,6.79,8.25),v(3.5,6.79,.45),trim,true)
                for i=0,3 do
                    local angle=-s*(.31+i*.09)
                    wood("Prow",cf(11+s*(3.93-i*.32),3.64+i*.49,-18.45)*rot(0,-s*.95,angle),
                        v(.64,1.1,9.71),i==3 and trim or hull)
                end
                rope(v(11,25,6),v(dx,9.8,15))
                rope(v(11,21,-6),v(11+s*.46,7,-25))
            end
            wood("Aft",cf(11,6.69,15.8),v(13.5,6.68,.48),hull,true)
            wood("Quarterdeck",cf(11,10.25,12.5),v(15.4,.61,9.35),hull,true)
            wood("Gallery",cf(11,10.66,12.5),v(15.65,.23,9.6),trim)
            wood("Bowsprit",cf(11,5.47,-20)*rot(.32,0,0),v(.52,.52,14.6),trim)
            lampPost(cf(11,10.77,14),glow)
            lampPost(cf(11,3.46,-15),glow)
            -- Breaking both seals releases the third pickup, including a possible coffer.
            local seals=0
            local function unseal()
                seals+=1
                if seals==2 then env.notice("Chamas apagadas • saque do capitão liberado") end
            end
            salvage(cf(11,3.39,-12),"Chama da proa",{Pearl=1},"65FFCC",unseal)
            salvage(cf(16,3.39,0),"Chama do convés",{Coral=2},"63E7FF",unseal)
            salvage(cf(11,3.39,13),"Capitão",{Bandage=1,Pearl=1},"CAA2FF",nil,function() return seals==2 end)
        elseif kind=="volcano" then
            mountain(c,env,origin,site,part,lamp,mark,salvage,kit,pulse)
        elseif kind=="whirlpool" then
            c.tide=pulse.tide
            c.eye=(origin*cf(10,0,0)).Position
            deck:SetAttribute("Vortex",c.eye)
            for j=-1,1 do
                local radius=j==0 and 7 or 12
                local pose=cf(10+math.cos(j*2)*radius,j==0 and -5 or -3,math.sin(j*2)*radius)
                for k=-1,1 do
                    wood("Flotsam",pose*cf(k*.91,-.29,0)*rot(.11,k*.14,.04),v(.85,.34,4.5+k*.56),"945438")
                end
                salvage(pose,j==0 and "Carga do olho" or "Salvado",j==0 and {Iron=1,Glass=1} or {Scrap=2},"4BA0CC")
            end
        elseif kind=="luminous" then
            for j=1,6 do
                local location=cf(4+5*math.sin(j*1.35),-1.8-j%3,(j-3.5)*7)*rot(.21*j,j,.25)
                local bloom=Instance.new("Model")
                bloom.Name="Sea star"
                bloom.Parent=site
                local center=part("Core",location,v(1,1,1),"FFDF87","Neon")
                center.Parent=bloom
                for i=1,5 do
                    local p=part("Petal",location*rot(0,i*math.pi*.4,0)*cf(0,0,.77)*rot(.4,0,0),
                        v(.53,.58,1.54),i%2==0 and "51EED6" or "89B8FF","Neon")
                    p.Parent=bloom
                    local dot=part("Spangle",location*rot(0,i*math.pi*.4,0)*cf(0,.37,.8),v(.28,.28,.28),"FFDC72","Neon")
                    dot.Shape,dot.Parent=Enum.PartType.Ball,bloom
                end
                local rare=j==1+c.seed%6
                if rare then lamp(center,"FFE46B",12) end
                mark(center,rare and "Estrela dourada" or "Estrela","Coral",function(player)
                    if env.collect(player,center.Position,"Coral",{Coral=1,Pearl=rare and 3 or 1}) then
                        c.targets[center]=nil
                        bloom:Destroy()
                    end
                end)
            end
        end
        site.Parent=c.folder
    end
    -- Beyond the bow of the skiff. All three beacons share one
    -- counter. A missed collection (for example a full bag) never consumes one.
    function env.signals(c)
        local count=0
        c.targets=c.targets or {}
        local x,z=coast.berth(env.rules,env.layout)
        local rise=deck.Position
        local side=math.max(x,22)
        for j=1,3 do
            local pose=cf(rise.X+side+(j-1)*6,.08,rise.Z-17-j*10)
            local m=Instance.new("Model")
            m.Name="Boia de sinal"
            local function piece(y,w,h,tone,glow)
                local p=Instance.new("Part")
                p.Name="Beacon"
                p.CFrame,p.Size=pose*cf(0,y,0)*rot(0,0,math.pi/2),v(h,w,w)
                p.Shape=Enum.PartType.Cylinder
                p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
                p.Color,p.Material=Color3.fromHex(tone),glow and Enum.Material.Neon or Enum.Material.Metal
                p.Parent=m
                return p
            end
            piece(.14,3.55,.92,"163E51")
            piece(.62,2.67,.49,"E85930")
            piece(1.61,.68,2,"FDC955")
            piece(2.36,1.63,.2,"133141")
            local p=piece(3,1.14,1.17,"FFD367",true)
            piece(3.69,1.72,.23,"1F384B")
            local light=Instance.new("PointLight")
            light.Range,light.Color,light.Brightness,light.Parent=16,p.Color,1.8,p
            p:SetAttribute("Label","Acender boia")
            p:SetAttribute("Item","Chart")
            p:AddTag("ShorePickup")
            c.targets[p]=function(player)
                if not c.started or not p.Parent or not c.targets[p] then return end
                local last=count==2
                if not env.collect(player,p.Position,last and "Chart" or "Rope",last and {Chart=1} or {Rope=1}) then return end
                count+=1
                p.Color=Color3.fromHex("4BFFE1")
                light.Color=p.Color
                c.targets[p]=nil
                p:RemoveTag("ShorePickup")
                env.notice(last and "Rota iluminada • mapa recuperado" or "Boias acesas • "..count.."/3")
            end
            m.Parent=c.folder
        end
        c.own(function() c.targets={} end)
    end
    return build
end
