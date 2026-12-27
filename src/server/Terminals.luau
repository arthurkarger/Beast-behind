local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local H=require(RS.Movement.Hacking)
local event=RS.TerminalEvent
local function clock() return workspace:GetServerTimeNow() end

return function(folder,models)
    local stations,users,limits={},{},{}
    local serial,completed=0,0
    local rng=Random.new()
    local function interval() return rng:NextNumber(H.IntervalMin,H.IntervalMax) end
    for id,model in ipairs(models) do
        stations[id]={id=id,model=model,origin=model:GetAttribute("Origin"),slots={},count=0,
            progress=0,pause=0,last=clock(),publish=0}
    end
    local function emit(s,now,force)
        local m=s.model
        m:SetAttribute("Users",s.count)
        m:SetAttribute("State",s.done and "Done" or now<s.pause and "Fault" or s.count>0 and "Busy" or "Ready")
        if force or now>=s.publish then
            s.publish=now+H.PublishEvery
            m:SetAttribute("Progress",s.progress)
        end
    end
    local function release(u,now,success)
        local s=u.station
        if users[u.player]~=u then return end
        users[u.player]=nil
        s.slots[u.slot]=nil
        s.model:SetAttribute("Seat"..u.slot,nil)
        if u.active then s.count-=1 end
        if u.char.Parent then
            u.char:SetAttribute("Typing",nil)
            u.char:SetAttribute("Station",nil)
            if success and u.active then u.char:SetAttribute("SignedOff",now) end
        end
        if u.player.Parent then event:FireClient(u.player,"Exit",s.id,u.token) end
        emit(s,now,true)
    end
    local function complete(s,now)
        if s.done then return end
        s.progress,s.done=100,true
        completed+=1
        folder:SetAttribute("Completed",completed)
        for slot=1,#H.Rates do
            local u=s.slots[slot]
            if u then release(u,now,true) end
        end
        emit(s,now,true)
    end
    local function advance(s,now)
        s.progress=H.advance(s.progress,s.count,s.last,now,s.pause)
        s.last=now
        if not s.done and s.progress>=100 then complete(s,now) end
    end
    local function cancel(p)
        local u=users[p]
        if u then
            local now=clock()
            advance(u.station,now)
            release(u,now,false)
        end
    end
    local function valid(u)
        local char=u.char
        return u.player.Character==char and char.Parent and u.root.Parent==char
            and u.hum.Health>0 and char:GetAttribute("Mode")=="Normal"
            and not char:GetAttribute("Low") and u.hum.FloorMaterial~=Enum.Material.Air
            and (u.root.Position-u.goal.Position).Magnitude<=(u.active and H.Range or H.Reach)
            and (not u.active or u.root.CFrame.LookVector:Dot(u.goal.LookVector)>H.Face)
    end
    local function join(player,char,s,now)
        if users[player] or s.done or now<s.pause then return end
        local root=char:FindFirstChild("HumanoidRootPart")
        local hum=char:FindFirstChildOfClass("Humanoid")
        if not root or not hum then return end
        local slot=H.nearest(s.origin,root.Position,s.slots)
        if not slot then return end
        serial+=1
        local u={player=player,char=char,root=root,hum=hum,slot=slot,station=s,
            goal=H.goal(s.origin,slot),expires=now+H.AlignTime,token=serial}
        if not valid(u) then return end
        s.slots[slot],users[player]=u,u
        s.model:SetAttribute("Seat"..slot,true)
        char:SetAttribute("Station",s.id)
        event:FireClient(player,"Enter",s.id,u.token,slot)
    end
    local function result(u,outcome,now)
        local s=u.station
        if s.done or not u.active or users[u.player]~=u or now<s.pause then return end
        u.next=now+interval()
        s.progress=H.resolve(s.progress,outcome)
        event:FireClient(u.player,"Result",s.id,u.token,outcome)
        if outcome=="Miss" then
            s.pause=now+H.Pause
            for _,other in pairs(s.slots) do
                other.check=nil
                other.next=s.pause+interval()
                if other.active then
                    other.char:SetAttribute("Startle",now)
                    event:FireClient(other.player,"Pause",s.id,other.token)
                end
            end
            for _,p in ipairs(Players:GetPlayers()) do
                if p.Character and p.Character:GetAttribute("Mode")=="Hunter" then
                    event:FireClient(p,"Alert",s.id,now)
                end
            end
        end
        if s.progress>=100 then complete(s,now) else emit(s,now,true) end
    end
    event.OnServerEvent:Connect(function(p,char,op,id,token,nonce)
        if not char or char~=p.Character or typeof(id)~="number" or id%1~=0 or not stations[id] then return end
        local now=clock()
        local u=users[p]
        if op=="Leave" then
            if u and u.token==token and u.station.id==id then cancel(p) end
            return
        end
        local b=limits[p] or {at=now,left=6}
        b.left=math.min(6,b.left+(now-b.at)*4)
        b.at=now
        limits[p]=b
        if b.left<1 then return end
        b.left-=1
        if op=="Join" then
            join(p,char,stations[id],now)
        elseif op=="Answer" and u and u.char==char and u.token==token and u.station.id==id
            and u.active and valid(u) and u.check and u.check.id==nonce then
            advance(u.station,now)
            local outcome=H.take(u,nonce,now,p:GetNetworkPing())
            if outcome then result(u,outcome,now) end
        end
    end)
    local last=0
    game:GetService("RunService").Heartbeat:Connect(function()
        local now=clock()
        if now-last<H.Tick then return end
        last=now
        for _,s in ipairs(stations) do
            if not s.done then
                advance(s,now)
                for _,u in pairs(s.slots) do
                    if not valid(u) or (not u.active and now>=u.expires) then
                        release(u,now,false)
                    elseif not u.active then
                        if (u.root.Position-u.goal.Position).Magnitude<0.24 and
                            u.root.CFrame.LookVector:Dot(u.goal.LookVector)>0.98 then
                            u.active=true
                            s.count+=1
                            u.next=math.max(now,s.pause)+interval()
                            u.char:SetAttribute("Typing",now)
                        end
                    elseif now>=s.pause then
                        if u.check then
                            if now>=u.check.start+H.Revolution+H.MaxLatency then
                                u.check=nil
                                result(u,"Miss",now)
                            end
                        elseif now>=u.next then
                            serial+=1
                            u.check={id=serial,start=now+H.Warning,angle=rng:NextInteger(65,350-H.Arc)}
                            event:FireClient(u.player,"Check",s.id,u.token,u.check)
                        end
                    end
                end
                emit(s,now,false)
            end
        end
    end)
    Players.PlayerRemoving:Connect(function(p) cancel(p) limits[p]=nil end)
    return {cancel=cancel}
end
