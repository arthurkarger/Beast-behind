-- Stable collision floor, not the locally animated wooden hull.
return function(raft,players)
    local deck=raft:WaitForChild("Deck")
    local shapes=raft:WaitForChild("StructureCollision")
    local ray=RaycastParams.new()
    local box=OverlapParams.new()
    for _,p in ipairs({ray,box}) do
        p.FilterType=Enum.RaycastFilterType.Include
        p.FilterDescendantsInstances={shapes,deck}
        p.RespectCanCollide=true
    end
    local v,cf=Vector3.new,CFrame.new
    local held={}
    local returned=false
    local function surface(pos,depth)
        local hit=workspace:Raycast(pos,v(0,-depth,0),ray)
        if not hit or hit.Normal.Y<.68 then return end
        local part=hit.Instance
        if part~=deck and (part.Size.X<3 or part.Size.Z<2) then return end
        return hit.Position
    end
    local function safe(pos,height)
        local at=surface(pos,height+1.4)
        if not at or pos.Y-at.Y<height-.85 then return false end
        return true
    end
    local function free(point,height,reserved)
        local center=point+v(0,height+.13,0)
        for _,other in ipairs(reserved) do
            if math.abs(center.Y-other.Y)<5.7 and
                (center.X-other.X)^2+(center.Z-other.Z)^2<3.1^2 then return end
        end
        local size=v(2.8,height+2.5,2.8)
        if #workspace:GetPartBoundsInBox(cf(point+v(0,.16+size.Y/2,0)),size,box)>0 then return end
        for _,offset in ipairs({v(1.35,0,0),v(-1.35,0,0),v(0,0,1.35),v(0,0,-1.35)}) do
            if not surface(point+offset+v(0,.45,0),1) then return end
        end
        return center
    end
    local function landing(height,reserved)
        local platforms={deck}
        for _,model in ipairs(shapes:GetChildren()) do
            local p=model.PrimaryPart
            if p and p.Size.X>=7.9 and p.Size.Z>=7.9 and p.CFrame.UpVector.Y>.99 then
                platforms[#platforms+1]=p
            end
        end
        for _,p in ipairs(platforms) do
            local n=p==deck and 2 or 1
            for i=-n,n do for j=-n,n do
                local pt=p.CFrame:PointToWorldSpace(v(i*3.12,p.Size.Y/2,j*3.12))
                local target=free(pt,height,reserved)
                if target then return target end
            end end
        end
        -- Irregular gaps around chests can fall between the regular samples.
        for _,p in ipairs(platforms) do
            local bound=p.Size.X/2-1.5
            for x=-bound,bound,1 do for z=-bound,bound,1 do
                local target=free(p.CFrame:PointToWorldSpace(v(x,p.Size.Y/2,z)),height,reserved)
                if target then return target end
            end end
        end
    end
    local crew={}
    function crew.hold()
        for _,pl in ipairs(players:GetPlayers()) do
            local ch=pl.Character
            local hum=ch and ch:FindFirstChildOfClass("Humanoid")
            local root=hum and hum.RootPart
            if root and hum.Health>0 and not held[root] then
                if root.Parent:GetAttribute("Bunk") then
                    root.Parent:SetAttribute("Bunk",nil)
                    root.Anchored=false
                end
                local ff=Instance.new("ForceField")
                ff.Visible=false
                ff.Parent=ch
                local record={anchor=root.Anchored,shield=ff,hum=hum,player=pl}
                held[root]=record
                root.Anchored=true
                root.AssemblyLinearVelocity=v(0,0,0)
                root.AssemblyAngularVelocity=v(0,0,0)
                returned=false
            end
        end
    end
    function crew.recall()
        if returned then return end
        returned=true
        local reserved,pending={},{}
        -- Reserve all stationary passengers before placing the first swimmer.
        for root,r in pairs(held) do
            if root.Parent and r.hum.Health>0 and r.player.Character==root.Parent then
                local h=root.Size.Y/2+r.hum.HipHeight
                if r.hum.RigType==Enum.HumanoidRigType.R6 then h=h+2 end
                if safe(root.Position,h) then reserved[#reserved+1]=root.Position
                else pending[#pending+1]={root,h} end
            end
        end
        for _,pair in ipairs(pending) do
            local root,h=pair[1],pair[2]
            local pos=landing(h,reserved)
            if pos then
                root.CFrame=cf(pos)
                reserved[#reserved+1]=pos
            else
                warn("No unobstructed berth for "..root.Parent.Name)
            end
        end
    end
    function crew.translate(delta)
        for root,r in pairs(held) do
            if root.Parent and r.player.Character==root.Parent then root.CFrame=root.CFrame+delta end
        end
    end
    function crew.release()
        for root,r in pairs(held) do
            if root.Parent then root.Anchored=r.anchor end
            r.shield:Destroy()
        end
        held={}
        returned=false
    end
    return crew
end
