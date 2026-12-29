-- Invisible anchored shapes share the same stable reference frame as Deck.
-- The model art is parented to Hull on each client, like the original planks.
return function(B,deck,players,rootOf,api)
    local cf=CFrame.new
    local function base() return deck.CFrame*cf(0,deck.Size.Y/2,0) end
    local function attach(p,frame)
        local joint=Instance.new("Weld")
        joint.Name="DeckJoint"
        joint.Part0,joint.Part1=deck,p
        joint.C0=deck.CFrame:ToObjectSpace(frame)
        p.Massless,p.Anchored=true,false
        joint.Parent=p
    end
    local spawn=deck.Parent:WaitForChild("Spawn")
    attach(spawn,spawn.CFrame)
    local folder=Instance.new("Folder")
    folder.Name="StructureCollision"
    folder.Parent=deck.Parent
    function api.position(p)
        local root=rootOf(p)
        if root then return base():PointToObjectSpace(root.Position) end
    end
    function api.extent(n) deck:SetAttribute("ReachFromCenter",n) end
    -- The banks are modeled once. Only the load-bearing faces need
    -- server collision. Keep them outside the construction raycast folder.
    local rep=game:GetService("ReplicatedStorage")
    local reef=require(rep:WaitForChild("Reef"))
    local banks=require(rep:WaitForChild("TideKit"))
    local kit=require(rep:WaitForChild("Structures"))
    local beds={}
    function api.reefBeds(centers)
        for i,c in ipairs(centers) do
            local baseFrame=cf(deck.Position.X+c.X,c.Y,deck.Position.Z+c.Z)
            if not beds[i] then
                beds[i]={}
                local function solid(offset,size)
                    local p=Instance.new("Part")
                    p.Name="ReefBed"
                    p.Size=size
                    p.CFrame,p.Transparency,p.CanTouch,p.CastShadow=baseFrame*offset,1,false,false
                    attach(p,p.CFrame)
                    p.Parent=deck.Parent
                    table.insert(beds[i],{p.DeckJoint,offset})
                end
                local origin=cf(reef.grotto(Vector3.zero,i))
                local depth=16+origin.Position.Y+c.Y
                solid(origin*cf(0,-depth*.5-.055,0),Vector3.new(7.6,depth-.11,5.6))
                for _,r in ipairs(kit["Grotto"..i]) do
                    if r[1]=="Vault" or r[1]=="Rock" then
                        solid(origin*cf(r[4],r[5],r[6],table.unpack(r,10,18)),Vector3.new(r[7],r[8],r[9]))
                    end
                end
                solid(cf(0,-1.58,0),Vector3.new(9.35,3.16,7.95))
                for _,r in ipairs(banks[reef.banks[i]]) do
                    if r[1]=="Bank" or r[1]=="Arch" or r[1]=="Keel" or r[1]=="Spar" then
                        local cap=r[1]=="Arch" and .21 or r[1]=="Bank" and .14 or 0
                        solid(cf(r[4],r[5]+cap*.5,r[6],table.unpack(r,10,18)),Vector3.new(r[7],r[8]+cap,r[9]))
                    end
                end
            else
                local relative=deck.CFrame:ToObjectSpace(baseFrame)
                for _,bed in ipairs(beds[i]) do bed[1].C0=relative*bed[2] end
            end
        end
    end
    local function shapes(q,open,fn)
        return B.shapes(base(),q,open,fn)
    end
    function api.occupied(q,open)
        return B.occupied(base(),q,open,players,api.avatar)
    end
    function api.standing(q)
        if B.types[q.k][3]~="tile" and q.k~="Stairs" then return false end
        local x,y,z=B.xyz(q)
        for _,p in ipairs(players:GetPlayers()) do
            local at=api.position(p)
            if at and math.abs(at.X-x)<4 and math.abs(at.Z-z)<4 and at.Y>y and
                at.Y-y<(q.k=="Stairs" and 12 or 6) then return true end
        end
        return false
    end
    function api.create(q)
        local model=Instance.new("Model")
        model.Name=q.k..q.id
        model:SetAttribute("BuildId",q.id)
        shapes(q,false,function(frame,size)
            local p=Instance.new("Part")
            p.Anchored,p.CanTouch,p.CastShadow,p.Transparency=true,false,false,1
            p.Size,p.CFrame=size,frame
            attach(p,frame)
            p.Parent=model
            model.PrimaryPart=p
        end)
        q.model=model
        model.Parent=folder
    end
    function api.rotate(q)
        shapes(q,q.open,function(frame) q.model.PrimaryPart.DeckJoint.C0=deck.CFrame:ToObjectSpace(frame) end)
    end
    function api.destroy(q) q.model:Destroy() end
end
