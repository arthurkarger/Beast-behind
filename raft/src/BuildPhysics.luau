-- Invisible anchored shapes share the same stable reference frame as Deck.
-- The model art is parented to Hull on each client, like the original planks.
return function(B,deck,players,rootOf,api)
    local cf,rot,v=CFrame.new,CFrame.Angles,Vector3.new
    local world=deck.CFrame*cf(0,deck.Size.Y/2,0)
    local folder=Instance.new("Folder")
    folder.Name="StructureCollision"
    folder.Parent=deck.Parent
    function api.position(p)
        local root=rootOf(p)
        if root then return world:PointToObjectSpace(root.Position) end
    end
    function api.extent(n) deck:SetAttribute("ReachFromCenter",n) end
    local function shapes(q,open,fn)
        local k=q.k
        local frame=world*cf(B.xyz(q))*rot(0,-math.pi*q.r/2,0)
        local function box(x,y,z,w,h,d,slope)
            return fn(frame*cf(x,y,z)*rot(slope or 0,0,0),v(w,h,d))
        end
        if k=="Wall" then return box(0,4,0,7.95,8,.45)
        elseif k=="Half" then return box(0,2,0,7.95,4,.45)
        elseif k=="Fence" then return box(0,1.45,0,7.95,2.9,.38)
        elseif k=="Post" then return box(0,4,0,.78,8,.78)
        elseif k=="Chest" then return box(0,1.45,0,4.4,2.9,3.2)
        elseif k=="Frame" then
            return box(-3.27,3.45,0,1.46,6.9,.56) or box(3.27,3.45,0,1.46,6.9,.56)
                or box(0,7.45,0,8,1.1,.56)
        elseif k=="Door" then
            return fn(frame*B.hinge(open and 1 or 0)*cf(0,3.4,0),v(4.98,6.8,.35))
        elseif k=="Stairs" then return box(0,3.74,0,5.9,.38,11.31,math.pi/4)
        elseif k=="Roof" then return box(0,1.82,0,8,.35,math.sqrt(80),math.atan(.5))
        else return box(0,-.3,0,8,.6,8) end
    end
    function api.occupied(q,open)
        return shapes(q,open,function(frame,size)
            for _,p in ipairs(players:GetPlayers()) do
                local root=rootOf(p)
                if root then
                    local d=frame:PointToObjectSpace(root.Position)
                    if math.abs(d.X)<size.X/2+.94 and math.abs(d.Z)<size.Z/2+.94
                        and math.abs(d.Y)<size.Y/2+2.25 then return true end
                end
            end
            return false
        end)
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
            p.Parent=model
            model.PrimaryPart=p
        end)
        q.model=model
        model.Parent=folder
    end
    function api.rotate(q)
        shapes(q,q.open,function(frame) q.model.PrimaryPart.CFrame=frame end)
    end
    function api.destroy(q) q.model:Destroy() end
end
