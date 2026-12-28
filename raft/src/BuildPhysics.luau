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
    -- One solid seabed per ledge, outside the build raycast folder.
    local beds={}
    function api.reefBeds(centers)
        for i,c in ipairs(centers) do
            local frame=cf(deck.Position.X+c.X,c.Y-8,deck.Position.Z+c.Z)
            if not beds[i] then
                local p=Instance.new("Part")
                p.Name="ReefBed"
                p.Size=Vector3.new(9.35,16,7.95)
                p.CFrame,p.Transparency,p.CanTouch,p.CastShadow=frame,1,false,false
                attach(p,frame)
                p.Parent=deck.Parent
                beds[i]=p
            else beds[i].DeckJoint.C0=deck.CFrame:ToObjectSpace(frame) end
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
