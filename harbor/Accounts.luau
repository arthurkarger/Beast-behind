-- One account service and one receipt callback per Place.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Market=game:GetService("MarketplaceService")
local Stores=game:GetService("DataStoreService")
local Book=require(Rep:WaitForChild("Logbook"))
-- Opening an unpublished place in Studio can throw even on GetDataStore.
local okStores,db,legacy,archive=pcall(function()
    return Stores:GetDataStore("DontSinkCrew_v1"),Stores:GetDataStore("RaftDays_v1"),Stores:GetDataStore("HarborStats1")
end)
local sandbox=game:GetService("RunService"):IsStudio()
local localBooks={}
local checked={}
local A,active,pending,products={},{},0,{}
local request=Instance.new("RemoteEvent")
request.Name="HarborAccount"
local function reflect(p,d)
    if not p.Parent then return end
    for _,key in ipairs({"days","runs","best","kills","bosses","credits","donations","coins"}) do
        p:SetAttribute("Log_"..key,d[key])
    end
    local title=d.title
    if not title or not Book.available(d,title) then
        for i=7,1,-1 do if Book.available(d,i) then title=i break end end
    end
    p:SetAttribute("CrewTitle",Book.titles[title] or "Tripulação")
    p:SetAttribute("Trim",d.trim or 1)
    p:SetAttribute("HasLogbook",true)
end
local function update(p,fn)
    if sandbox then
        local d=fn(localBooks[p.UserId])
        if d then localBooks[p.UserId]=d reflect(p,d) end
        return d
    end
    if not okStores then return end
    pending+=1
    local good,d
    for i=1,3 do
        good,d=pcall(function() return db:UpdateAsync(tostring(p.UserId),fn) end)
        if good then break end
        task.wait(i)
    end
    pending-=1
    if good and d then reflect(p,d) return d end
    if not good then warn("Diário indisponível",p.UserId,d) end
end
local function save(p,r)
    if not r.snap or r.busy or not r.dirty then return end
    r.busy=true
    task.spawn(function()
        repeat
            local copy=table.clone(r.snap)
            r.dirty=false
            local ok=update(p,function(d) return Book.commit(d,copy) end)
            if not ok then r.dirty=true break end
        until not r.dirty
        r.busy=false
    end)
end
local function pass(p,key,justBought)
    if not checked[key] or not active[p] or p:GetAttribute("Pass"..key) then return end
    for attempt=1,3 do
        local ok,owns=pcall(function() return Market:UserOwnsGamePassAsync(p.UserId,Book.passes[key]) end)
        if ok and (owns or not justBought) then
            if owns and p.Parent and active[p] and not p:GetAttribute("Pass"..key) then
                p:SetAttribute("Pass"..key,true)
                local r=active[p]
                if key=="Backpack" and r and r.expand then r.expand() end
            end
            return
        end
        task.wait(attempt*2)
    end
end
Market.PromptGamePassPurchaseFinished:Connect(function(p,id,bought)
    if bought then for k,v in pairs(Book.passes) do if v==id then pass(p,k,true) end end end
end)
local function attach(p)
    if active[p] then return end
    local r={next=0}
    active[p]=r
    if sandbox then
        update(p,Book.profile)
        return
    end
    for k in pairs(Book.passes) do task.spawn(pass,p,k) end
    task.spawn(function()
        local ok,best=pcall(function() return legacy:GetAsync(tostring(p.UserId)) end)
        local got,history=pcall(function() return archive:GetAsync(tostring(p.UserId)) end)
        if active[p]~=r then return end
        update(p,function(old)
            local d=Book.profile(old)
            if got and not d.imported then
                if history then
                    d.runs+=history.matches or 0
                    d.days+=history.totalDays or 0
                    d.best=math.max(d.best,history.best or 0)
                end
                d.imported=true
            end
            if ok then d.best=math.max(d.best,tonumber(best) or 0) end
            return d
        end)
    end)
end
function A.start(p,s,expand,canRevive,revive)
    attach(p)
    local r=active[p]
    r.expand,r.canRevive,r.revive=expand,canRevive,revive
    r.snap={id=game:GetService("HttpService"):GenerateGUID(false),days=0,kills=0,bosses=0,coins=0}
    r.dirty=true
    if p:GetAttribute("PassBackpack") then expand() end
    save(p,r)
end
function A.day(p,s)
    local r=active[p]
    if r and r.snap then
        local delta=math.max(0,s.days-r.snap.days)
        r.snap.coins+=delta*(p:GetAttribute("PassVIP") and 12 or 10)
        r.snap.days,r.snap.best=math.max(r.snap.days,s.days),s.best
        r.dirty=true
        save(p,r)
    end
end
-- Like the day bonus, this is part of the cumulative per-voyage snapshot.
function A.bounty(p,n)
    local r=active[p]
    if r and r.snap then
        r.snap.coins+=n
        r.dirty=true
        save(p,r)
    end
end
function A.kill(p,boss)
    local r=active[p]
    if r and r.snap then
        local k=boss and "bosses" or "kills"
        r.snap[k]+=1
        r.dirty=true
        if boss then save(p,r) end
    end
end
local function redeem(p,r,death)
    if not r or not r.canRevive or r.spending or not r.canRevive() then return end
    local function eligible()
        return active[p]==r and p.Parent and r.canRevive() and death==p:GetAttribute("Knockdown")
    end
    if not eligible() then return end
    r.spending=true
    local token=game:GetService("HttpService"):GenerateGUID(false)
    local d=update(p,function(old)
        local a=Book.profile(old)
        if a.lastSpend==token then return a end
        if a.credits<1 or not eligible() then return nil end
        a.credits-=1
        a.lastSpend=token
        return a
    end)
    if d and d.lastSpend==token then
        local ok,started=false,false
        if eligible() then ok,started=pcall(r.revive) end
        if not ok or not started then
            update(p,function(old)
                if old.lastSpend==token then old.credits+=1 old.lastSpend=nil end
                return old
            end)
        end
    end
    r.spending=false
end
request.OnServerEvent:Connect(function(p,op,i)
    local r=active[p]
    if not r or r.next>os.clock() then return end
    r.next=os.clock()+.8
    if op=="revive" then
        redeem(p,r,p:GetAttribute("Knockdown"))
        return
    end
    if op=="buyRevive" then
        if not r.canRevive or not r.canRevive() or r.spending or not products.Revive
            or not p:GetAttribute("HasLogbook") or (p:GetAttribute("Log_credits") or 0)>0 then return end
        r.intent=p:GetAttribute("Knockdown")
        request:FireClient(p,"prompt",products.Revive,r.intent)
        return
    end
    if typeof(i)~="number" or i%1~=0 or i<1 or i>7 then return end
    if op=="trim" and i<=3 and p:GetAttribute("PassRaft") then
        update(p,function(old) local d=Book.profile(old) d.trim=i return d end)
    elseif op=="title" then
        update(p,function(old)
            local d=Book.profile(old)
            if Book.available(d,i) then d.title=i end
            return d
        end)
    end
end)
request.Parent=Rep
Market.ProcessReceipt=function(receipt)
    local waitFor=Enum.ProductPurchaseDecision.NotProcessedYet
    local p=Players:GetPlayerByUserId(receipt.PlayerId)
    if not p or sandbox or not okStores then return waitFor end
    -- An already-paid receipt stays valid when the product goes off sale.
    if receipt.ProductId~=Book.reviveId or not receipt.PurchaseId then return waitFor end
    local r=active[p]
    local death=r and r.intent
    local nonce=game:GetService("HttpService"):GenerateGUID(false)
    local id=tostring(receipt.PurchaseId)
    local d=update(p,function(old) return Book.grant(old,id,"Revive",nonce) end)
    if not d or not d.receipts[id] then return waitFor end
    if d.receipts[id]==nonce and death and active[p]==r and r.intent==death then
        r.intent=nil
        task.spawn(redeem,p,r,death)
    end
    return Enum.ProductPurchaseDecision.PurchaseGranted
end
-- A mismatch blocks the listing. Independent checks keep a single outage local.
local function inspect(key,id,kind)
    for attempt=1,5 do
        local ok,info=pcall(function() return Market:GetProductInfoAsync(id,kind) end)
        if ok and Book.matches(key,id,info) then
            if key~="Revive" then
                checked[key]=true
                for p in pairs(active) do task.spawn(pass,p,key) end
            end
            if Book.offer(key,id,info) and (key~="Revive" or okStores) then
                if key=="Revive" then products.Revive=id end
                Rep:SetAttribute(key.."Id",id)
            end
            return
        end
        task.wait(attempt*2)
    end
    warn("Confira o catálogo do Roblox",key,id)
end
if not sandbox then
    for key,id in pairs(Book.passes) do task.spawn(inspect,key,id,Enum.InfoType.GamePass) end
    task.spawn(inspect,"Revive",Book.reviveId,Enum.InfoType.Product)
end
Players.PlayerAdded:Connect(attach)
for _,p in ipairs(Players:GetPlayers()) do attach(p) end
Players.PlayerRemoving:Connect(function(p)
    local r=active[p]
    if r then save(p,r) end
    active[p]=nil
end)
game:BindToClose(function()
    for p,r in pairs(active) do save(p,r) end
    local deadline=os.clock()+25
    while pending>0 and os.clock()<deadline do task.wait(.15) end
end)
task.spawn(function()
    while task.wait(50) do
        for p,r in pairs(active) do save(p,r) end
        if not sandbox then
            for key,id in pairs(Book.passes) do
                if not checked[key] then task.spawn(inspect,key,id,Enum.InfoType.GamePass) end
            end
            if not products.Revive then task.spawn(inspect,"Revive",Book.reviveId,Enum.InfoType.Product) end
        end
    end
end)
return A
