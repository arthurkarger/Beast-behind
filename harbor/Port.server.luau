local P=game:GetService("Players")
local T=game:GetService("TeleportService")
local R=game:GetService("ReplicatedStorage")
local M=game:GetService("MemoryStoreService"):GetHashMap("HarborPass1")
local sea=114663547468277
local remote=R.Port
local clock=function() return workspace:GetServerTimeNow() end
local rooms,member,nextRequest,inside,pending={},{},{},{},{}
local function reset(i)
    rooms[i]={id=i,state="Available",crew={},capacity=5}
end
for i=1,5 do reset(i) end
local function send(p,...)
    if p.Parent==P then remote:FireClient(p,...) end
end
local function update(target)
    local list={}
    for i,r in ipairs(rooms) do
        local ids={}
        for _,p in ipairs(r.crew) do table.insert(ids,p.UserId) end
        list[i]={state=r.state,ids=ids,cap=r.capacity,ends=r.ends,private=r.private}
    end
    if target then send(target,"rooms",list) else remote:FireAllClients("rooms",list) end
end
local function remove(p,msg)
    local r=member[p]
    if not r then return end
    local pos=table.find(r.crew,p)
    table.remove(r.crew,pos)
    member[p]=nil
    if #r.crew==0 then reset(r.id) end
    if msg then send(p,"error",msg) end
    update()
end
local function active(r) return rooms[r.id]==r end
local function abort(r)
    if not active(r) then return end
    for _,p in ipairs(table.clone(r.crew)) do remove(p,"Boarding failed. Re-enter the pier.") end
end
local dispatch
local function failed(p,r,attempt)
    if member[p]~=r or r.attempt[p]~=attempt then return end
    r.attempt[p]=nil
    if attempt>=3 then remove(p,"Travel failed. Re-enter the pier.") return end
    task.delay(attempt*2,function()
        if member[p]==r then dispatch(r,{p},attempt+1) end
    end)
end
dispatch=function(r,group,n)
    local options=Instance.new("TeleportOptions")
    if r.code then options.ReservedServerAccessCode=r.code else options.ReservedServerId=r.trip end
    options:SetTeleportData({pier=r.id,attempt=n,trip=r.trip})
    for _,p in ipairs(group) do r.attempt[p]=n end
    local ok=pcall(function() T:TeleportAsync(sea,group,options) end)
    if not ok then for _,p in ipairs(group) do failed(p,r,n) end end
end
T.TeleportInitFailed:Connect(function(p,_,_,place,opt)
    local r=member[p]
    if place~=sea or not r or r.state~="Teleporting" or not opt then return end
    local data=opt:GetTeleportData()
    if data and data.trip==r.trip then failed(p,r,data.attempt) end
end)
local function embark(r)
    if r.state~="Countdown" and r.state~="Waiting" then return end
    r.state,r.ends,r.limit,r.attempt="Teleporting",nil,clock()+48,{}
    r.trip=game:GetService("HttpService"):GenerateGUID(false)
    update()
    task.spawn(function()
        local ok,code,id=true,nil,r.trip
        local modern=pcall(function() Instance.new("TeleportOptions").ReservedServerId=r.trip end)
        if not modern then ok,code,id=pcall(function() return T:ReserveServerAsync(sea) end) end
        if not active(r) then return end
        if not ok or not id then abort(r) return end
        local ids={}
        for _,p in ipairs(r.crew) do table.insert(ids,p.UserId) end
        if not pcall(function() M:SetAsync(id,ids,115) end) then abort(r) return end
        if not active(r) then return end
        r.code=code
        dispatch(r,table.clone(r.crew),1)
    end)
end
local function enter(p,i)
    local r=rooms[i]
    if member[p] or pending[p] then return end
    if r.state=="Available" then
        r.state="Configuring"
        r.limit=clock()+40
    elseif r.state=="Countdown" or r.state=="Waiting" then
        if #r.crew>=r.capacity then send(p,"error","Party full") return end
        if r.private then
            local leader=r.crew[1]
            pending[p]=true
            local ok,friend=pcall(function() return p:IsFriendsWithAsync(leader.UserId) end)
            pending[p]=nil
            if not active(r) or leader~=r.crew[1] or inside[p]~=i or member[p] or p.Parent~=P
                or r.state=="Teleporting" or #r.crew>=r.capacity then return end
            if not ok or not friend then send(p,"error","Friends only") return end
        end
    else return end
    table.insert(r.crew,p)
    member[p]=r
    update()
end
remote.OnServerEvent:Connect(function(p,op,count,private,auto)
    local t=clock()
    if type(op)~="string" or t<(nextRequest[p] or 0) then return end
    nextRequest[p]=t+.22
    if op=="sync" then nextRequest[p]=t+1 update(p) return end
    local r=member[p]
    if not r or r.state=="Teleporting" then return end
    if op=="leave" then remove(p) return end
    if r.crew[1]~=p then return end
    if op=="start" then embark(r)
    elseif op=="create" and r.state=="Configuring" and type(count)=="number" and count%1==0
        and count>=1 and count<=5 and type(private)=="boolean" and type(auto)=="boolean" then
        r.capacity,r.private=count,private
        r.state=auto and "Countdown" or "Waiting"
        r.ends=auto and t+20 or nil
        r.limit=nil
        update()
    end
end)
P.PlayerRemoving:Connect(function(p)
    inside[p],nextRequest[p],pending[p]=nil,nil,nil
    remove(p)
end)
local function protect(p)
    local function shield(ch)
        local f=Instance.new("ForceField")
        f.Visible=false
        f.Parent=ch
        local hum=ch:WaitForChild("Humanoid",10)
        if hum then hum.HealthChanged:Connect(function(h) if h<hum.MaxHealth then hum.Health=hum.MaxHealth end end) end
    end
    p.CharacterAdded:Connect(shield)
    if p.Character then task.spawn(shield,p.Character) end
end
P.PlayerAdded:Connect(protect)
for _,p in ipairs(P:GetPlayers()) do protect(p) end
local pads={}
for i=1,5 do pads[i]=workspace["Pier"..i].Pad end
while task.wait(.15) do
    local t=clock()
    for i,r in ipairs(rooms) do
        if r.ends and r.ends<=t then embark(r)
        elseif r.limit and r.limit<=t then
            if r.state=="Configuring" then remove(r.crew[1],"Setup expired") else abort(r) end
        end
    end
    for _,p in ipairs(P:GetPlayers()) do
        local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
        local zone
        if root then
            if root.Position.Y<1 then
                root.AssemblyLinearVelocity=Vector3.zero
                p.Character:PivotTo(CFrame.new(0,8,0))
            end
            for i,pad in ipairs(pads) do
                local v=pad.CFrame:PointToObjectSpace(root.Position)
                if math.abs(v.X)<6 and math.abs(v.Z)<6 and math.abs(v.Y)<8 then zone=i break end
            end
        end
        if zone~=inside[p] then
            inside[p]=zone
            if zone and not member[p] then task.spawn(enter,p,zone) end
        end
    end
end
