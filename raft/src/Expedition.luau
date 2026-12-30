-- A player is down until revived or a new voyage starts. Keep the server's
-- inventory intact across character replacement. No automatic respawn.
return function(players,api,M,B,deck,life,abort,idle,now)
    local E={over=false}
    local cfg=M.balance
    local users=api.users
    local storage
    local ok,data=pcall(function()
        if game:GetService("RunService"):IsStudio() then return nil end
        return game:GetService("DataStoreService"):GetDataStore("RaftDays_v1")
    end)
    if ok then storage=data else warn("Recordes locais",data) end
    local function score(p,s)
        if p.Parent then api.send(p,"score",s.days,s.best,E.over,s.down==true,s.saved==true) end
    end
    local function persist(p,s)
        local days=s.days
        s.best=math.max(s.best,days)
        if not storage or p.UserId<=0 or s.best<=s.written or s.saving then return end
        s.saving=true
        local high=s.best
        task.spawn(function()
            local success,result
            for i=1,3 do
                success,result=pcall(function()
                    return storage:UpdateAsync(tostring(p.UserId),function(old)
                        return math.max(tonumber(old) or 0,high)
                    end)
                end)
                if success then break end
                task.wait(i)
            end
            s.saving=false
            s.saved=success
            if success then
                s.written=result
                s.best=math.max(s.best,result)
                if s.best>result then persist(p,s) end
            else warn("Não foi possível salvar o recorde",result) end
            score(p,s)
        end)
    end
    local function spawn(p,s,revive)
        if s.loading or not p.Parent then return end
        s.loading=true
        s.revive=revive
        task.spawn(function()
            -- A published place may inherit a different rig setting from its universe.
            -- Explicitly request R6 both on arrival and revival, without changing the lobby.
            local old=p.Character
            local success,reason=pcall(function()
                p:LoadCharacterWithAvatarRulesAsync({AvatarBodyRules={AvatarType=Enum.GameAvatarType.R6}})
            end)
            if not success and users[p]==s and p.Parent and p.Character==old then
                success,reason=pcall(function() p:LoadCharacterAsync() end)
            end
            s.loading=false
            if not success and users[p]==s then
                warn("Falha ao carregar personagem",reason)
                if not s.down and not E.over then task.delay(2,function()
                    if users[p]==s and not s.down and not E.over then spawn(p,s,revive) end
                end) end
            end
        end)
    end
    local function marker(p,s)
        if s.marker then s.marker:Destroy() end
        s.marker=nil
        if not s.down or E.over then return end
        local part=Instance.new("Part")
        part.Name="Rescue"
        part.Size=Vector3.new(1.45,.44,1.45)
        part.Anchored,part.CanCollide,part.CanQuery,part.CanTouch=true,false,false,false
        part.Color=Color3.fromHex("FF674E")
        part.Material=Enum.Material.Neon
        part.Position=s.at
        part:SetAttribute("Crew",p.UserId)
        part:AddTag("Rescue")
        part.Parent=workspace
        s.marker=part
    end
    local function check(expired)
        if E.over or not next(users) then return end
        for _,s in pairs(users) do if not s.down then return end end
        if api.accounts and (deck:GetAttribute("Integrity") or 100)>0 and not expired then
            if E.deadline then return end
            local deadline=now()+35
            E.deadline=deadline
            for p in pairs(users) do p:SetAttribute("RescueUntil",deadline) end
            task.delay(35,function()
                if E.deadline==deadline then check(true) end
            end)
            return
        end
        E.deadline=nil
        E.over=true
        if api.accounts then
            for p in pairs(users) do p:SetAttribute("RescueUntil",nil) end
        end
        for p,s in pairs(users) do
            marker(p,s)
            persist(p,s)
            score(p,s)
        end
    end
    function E.attach(p,s)
        s.days,s.best,s.written=0,0,0
        s.down=E.over
        if E.deadline and not E.over then
            E.deadline=nil
            for other in pairs(users) do other:SetAttribute("RescueUntil",nil) end
        end
        local function bind(ch)
            local h=ch:WaitForChild("Humanoid",10)
            if not h or users[p]~=s or ch~=p.Character then return end
            s.chain=nil
            h.BreakJointsOnDeath=false
            local lastHP=h.Health
            h.HealthChanged:Connect(function(hp)
                if hp<lastHP and hp>0 and p.Character==ch and not s.revive then api.perform(p,"hurt") end
                lastHP=hp
            end)
            if s.revive then
                if s.revive=="paid" then
                    local shield=Instance.new("ForceField")
                    shield.Name="Resgate"
                    shield.Parent=ch
                    h.Health=h.MaxHealth
                    task.delay(5,function() shield:Destroy() end)
                else
                    h.Health=math.min(cfg.revive,h.MaxHealth)
                end
                s.revive=nil
                ch:PivotTo(deck.CFrame*CFrame.new(0,5,0))
            end
            h.Died:Connect(function()
                if p.Character~=ch or users[p]~=s or s.down or E.over then return end
                s.down=true
                s.chain=nil
                if api.accounts then
                    s.knockdown=(s.knockdown or 0)+1
                    p:SetAttribute("Knockdown",s.knockdown)
                end
                api.perform(p,"death")
                local bodyRoot=h.RootPart or ch:FindFirstChild("HumanoidRootPart")
                if bodyRoot then bodyRoot.Anchored=true end
                for _,body in ipairs(ch:GetChildren()) do
                    if body:IsA("BasePart") then body.CanCollide=false end
                end
                s.chest=nil
                abort(p,s,now())
                local at=ch:GetPivot().Position
                s.at=Vector3.new(at.X,math.max(at.Y,1.1),at.Z)
                if M.onDeck(s.at,M.flat(deck.Position)) or at.Y< -12 then
                    s.localPoint=deck.CFrame:PointToObjectSpace(s.at)
                    if at.Y< -12 then s.localPoint=Vector3.new(0,2,0) end
                end
                marker(p,s)
                score(p,s)
                check()
            end)
        end
        p.CharacterAdded:Connect(bind)
        if p.Character then task.spawn(bind,p.Character) elseif not s.down then spawn(p,s) end
        if storage and p.UserId>0 then task.spawn(function()
            local success,value=pcall(function() return storage:GetAsync(tostring(p.UserId)) end)
            if users[p]~=s then return end
            s.saved=success
            if success then
                s.written=math.max(s.written,tonumber(value) or 0)
                s.best=math.max(s.best,s.written)
            end
            score(p,s)
        end) end
    end
    function E.leave(p,s)
        if s.marker then s.marker:Destroy() end
        persist(p,s)
        users[p]=nil
        check()
    end
    function E.complete()
        for p,s in pairs(users) do
            if not s.down then
                s.days=s.days+1
                if api.progress then api.progress(p,s,"sail") end
                if api.accounts then api.accounts.day(p,s) end
                persist(p,s)
            elseif s.marker then
                s.localPoint=Vector3.new(0,2,0)
            end
        end
    end
    function E.follow()
        for p,s in pairs(users) do
            if s.marker and s.localPoint then
                local at=deck.CFrame:PointToWorldSpace(s.localPoint)
                s.marker.Position=at
                local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
                if root and root.Anchored and (root.Position-at).Magnitude>.005 then
                    root.CFrame=CFrame.new(at)*root.CFrame.Rotation
                end
            end
        end
    end
    function E.recover(p,s,paid)
        if E.over or s.loading or not s.down or not p.Parent or users[p]~=s then return false end
        if E.deadline then
            E.deadline=nil
            for other in pairs(users) do other:SetAttribute("RescueUntil",nil) end
        end
        s.down,s.localPoint=false,nil
        marker(p,s)
        life.reset(s,true)
        if paid then s.food,s.water=50,50 end
        life.sync(p,s)
        score(p,s)
        spawn(p,s,paid and "paid" or true)
        return true
    end
    function E.help(p,s,part,root,t)
        if typeof(part)~="Instance" or t<s.manual then return end
        for other,u in pairs(users) do
            if u.marker==part and u.down and other~=p and not u.loading and (root.Position-part.Position).Magnitude<=cfg.reviveRange then
                local rest=B.spend(s.bag,{Bandage=1})
                if not rest then return api.send(p,"note","Precisa de uma bandagem") end
                s.manual=t+cfg.toolDelay
                s.bag=rest
                api.pack(p,s)
                idle(p,s,t)
                api.all("impact",p,"Revive")
                if E.recover(other,u) and api.progress then api.progress(p,s,"rescue") end
                return
            end
        end
    end
    function E.restart(t)
        E.over=false
        for p,s in pairs(users) do
            s.gear={}
            s.prizes=nil
            if p.SetAttribute then p:SetAttribute("Outfit","||") end
            api.send(p,"gear",s.gear)
            s.days,s.down,s.localPoint,s.selected,s.bag=0,false,nil,1,M.bag()
            s.manual,s.deadline=t,t
            s.chest=nil
            marker(p,s)
            life.reset(s,false)
            idle(p,s,t,"equip")
            api.pack(p,s)
            life.sync(p,s)
            score(p,s)
            spawn(p,s)
        end
    end
    E.score=score
    return E
end
