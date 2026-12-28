local P=game:GetService("Players")
local T=game:GetService("TeleportService")
local R=game:GetService("ReplicatedStorage")
local studio=game:GetService("RunService"):IsStudio()
local sea=114663547468277
local remote=R:WaitForChild("Port")
local rooms=require(script.Parent:WaitForChild("Rooms")).new()
local inside,pending,nextRequest,syncAt={},{},{},{}
local pads={}
for i=1,5 do pads[i]=workspace:WaitForChild("Pier"..i):WaitForChild("Pad") end

local function clock() return workspace:GetServerTimeNow() end
local function send(p,...)
    if p.Parent==P then remote:FireClient(p,...) end
end
local function update() remote:FireAllClients("rooms",rooms:snapshot()) end
local function rootOf(p)
    local ch=p.Character
    local hum=ch and ch:FindFirstChildOfClass("Humanoid")
    return hum and hum.Health>0 and ch:FindFirstChild("HumanoidRootPart")
end
local function move(p,cf)
    local root=rootOf(p)
    if root then
        root.AssemblyLinearVelocity=Vector3.zero
        root.AssemblyAngularVelocity=Vector3.zero
        p.Character:PivotTo(cf)
    end
end
local function disembark(p,reason)
    local room=rooms.member[p]
    if not room or not rooms:remove(p,reason~=nil) then return end
    inside[p]=nil
    move(p,pads[room.id].CFrame*CFrame.new(0,4,10))
    if reason then send(p,"error",reason) end
    update()
end
local function active(r) return rooms.piers[r.id]==r end
local function abort(r,msg)
    if not active(r) then return end
    for _,p in ipairs(table.clone(r.crew)) do disembark(p,msg) end
end
local dispatch
local function failed(p,r,n)
    if rooms.member[p]~=r or not n or r.attempt[p]~=n then return end
    r.attempt[p]=nil
    if n>=3 then disembark(p,"Travel failed. Try boarding again.") return end
    send(p,"progress","Retrying voyage  •  "..(n+1).."/3")
    task.delay(n*2,function()
        if rooms.member[p]==r and p.Parent==P then dispatch(r,{p},n+1) end
    end)
end
dispatch=function(r,group,n)
    for _,p in ipairs(group) do r.attempt[p]=n end
    local ok,why=pcall(function()
        local opt=Instance.new("TeleportOptions")
        if r.code then opt.ReservedServerAccessCode=r.code else opt.ReservedServerId=r.trip end
        opt:SetTeleportData({trip=r.trip,pier=r.id,attempt=n})
        T:TeleportAsync(sea,group,opt)
    end)
    if not ok then
        warn("Voyage dispatch failed",why)
        for _,p in ipairs(group) do failed(p,r,n) end
    end
end
T.TeleportInitFailed:Connect(function(p,_,_,place,opt)
    local r=rooms.member[p]
    if place~=sea or not r or r.state~="Teleporting" or not opt then return end
    local data=opt:GetTeleportData()
    if data and data.trip==r.trip then failed(p,r,data.attempt) end
end)

local function launch(r)
    if not r then return end
    update()
    task.spawn(function()
        if studio then
            task.wait(2)
            abort(r,"Studio preview. Use Roblox for a live trip.")
            return
        end
        local ok,err=pcall(function()
            r.trip=game:GetService("HttpService"):GenerateGUID(false)
            local id=r.trip
            if not pcall(function() Instance.new("TeleportOptions").ReservedServerId=id end) then
                r.code,id=T:ReserveServerAsync(sea)
            end
            local tickets=game:GetService("MemoryStoreService"):GetHashMap("HarborPass1")
            for retry=1,3 do
                if not active(r) then return end
                local ids={}
                for _,p in ipairs(r.crew) do table.insert(ids,p.UserId) end
                local saved=pcall(function() tickets:SetAsync(id,ids,150) end)
                if saved then
                    if not active(r) then return end
                    for _,p in ipairs(r.crew) do send(p,"progress","Joining your crew...") end
                    dispatch(r,table.clone(r.crew),1)
                    return
                end
                task.wait(retry)
            end
            error("Could not save boarding list")
        end)
        if not ok then
            warn("Boarding stopped",err)
            abort(r,"Could not reserve a voyage. Try again.")
        end
    end)
end

local function onPad(root,i)
    local pad=pads[i]
    local v=pad.CFrame:PointToObjectSpace(root.Position)
    return math.abs(v.X)<=pad.Size.X/2 and math.abs(v.Z)<=pad.Size.Z/2 and v.Y>=0 and v.Y<=9
end
local function enter(p,i,serial,fromList)
    local r=rooms.piers[i]
    local root=rootOf(p)
    if not r or pending[p] or rooms.member[p] or not root then return end
    if fromList and (root.Position.Magnitude>95 or root.Position.Y<1) then return end
    local friendOf
    if r.private and r.serial==serial and #r.crew<r.cap and r.state~="Teleporting" then
        local captain=r.crew[1]
        pending[p]=true
        local ok,friend=pcall(function() return p:IsFriendsWithAsync(captain.UserId) end)
        pending[p]=nil
        root=rootOf(p)
        if p.Parent~=P or not root or (not fromList and not onPad(root,i)) then return end
        if not ok then send(p,"error","Could not check friendship. Try again.") return end
        if friend then friendOf=captain end
    end
    local joined,msg=rooms:enter(p,i,serial,clock(),friendOf)
    if not joined then send(p,"error",msg) return end
    inside[p]=i
    if fromList then
        local slot=#joined.crew-1
        move(p,pads[i].CFrame*CFrame.new((slot%3-1)*3.6,4,math.floor(slot/3)*4-2))
    end
    update()
end

remote.OnServerEvent:Connect(function(p,op,a,b,c)
    local t=clock()
    if op=="sync" then
        if t>=(syncAt[p] or 0) then
            syncAt[p]=t+1
            send(p,"rooms",rooms:snapshot())
        end
        return
    end
    if type(op)~="string" or t<(nextRequest[p] or 0) then return end
    nextRequest[p]=t+.12
    if op=="pier" and type(a)=="number" and a%1==0 and a>=1 and a<=5 and type(b)=="number" then
        enter(p,a,b,true)
    elseif op=="leave" then disembark(p)
    elseif op=="start" then launch(rooms:start(p,t))
    elseif op=="create" and rooms:configure(p,a,b,c,t) then update() end
end)
P.PlayerRemoving:Connect(function(p)
    inside[p],pending[p],nextRequest[p],syncAt[p]=nil,nil,nil,nil
    if rooms:remove(p,true) then update() end
end)
local function protect(p)
    local function shield(ch)
        local f=Instance.new("ForceField")
        f.Visible=false
        f.Parent=ch
        local room=rooms.member[p]
        if room and room.state~="Teleporting" then disembark(p) end
    end
    p.CharacterAdded:Connect(shield)
    if p.Character then shield(p.Character) end
end
P.PlayerAdded:Connect(protect)
for _,p in ipairs(P:GetPlayers()) do protect(p) end
while task.wait(.14) do
    rooms:step(clock(),launch,abort)
    for _,p in ipairs(P:GetPlayers()) do
        local root=rootOf(p)
        local zone
        if root then
            if root.Position.Y<1 or root.Position.Magnitude>100 then
                move(p,CFrame.new(0,7,4))
            else
                for i=1,5 do if onPad(root,i) then zone=i break end end
            end
            local r=rooms.member[p]
            if r and r.state~="Teleporting" and (root.Position-pads[r.id].Position).Magnitude>13 then
                disembark(p)
            elseif zone~=inside[p] then
                inside[p]=zone
                if zone and not r then task.spawn(enter,p,zone,rooms.piers[zone].serial,false) end
            end
        end
    end
end
