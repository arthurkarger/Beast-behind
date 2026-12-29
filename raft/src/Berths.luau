return function(B,s,api,deck)
    local occupied,seated={},{}
    local A={}
    local function world() return deck.CFrame*CFrame.new(0,deck.Size.Y/2,0) end
    function A.leave(p)
        local q=seated[p]
        if not q then return end
        occupied[q.slot],seated[p]=nil,nil
        if q.root.Parent and q.root.Parent:GetAttribute("Bunk") then
            q.root.Parent:SetAttribute("Bunk",nil)
            if not api.avatar(p) then return end
            q.root.CFrame=world()*q.stand
            q.root.Anchored=false
            q.root.AssemblyLinearVelocity=deck.AssemblyLinearVelocity
        end
    end
    function A.enter(p,root,id)
        local old=world():ToObjectSpace(root.CFrame)
        local here=old.Position
        if here.Y%8<1.7 or here.Y%8>5.1 then return end
        local slot,frame,clip=B.rest(s,here)
        if not slot or slot~=id or seated[p] or occupied[slot] then return end
        occupied[slot]=p
        seated[p]={slot=slot,root=root,stand=old,at=frame}
        root.Anchored=true
        root.CFrame=world()*frame
        root.Parent:SetAttribute("Bunk",clip)
    end
    function A.step(cancel)
        for p,q in pairs(seated) do
            if cancel or api.avatar(p)~=q.root or not q.root.Parent:GetAttribute("Bunk")
                or B.rest(s,q.stand.Position)~=q.slot then A.leave(p)
            else q.root.CFrame=world()*q.at end
        end
    end
    return A
end
