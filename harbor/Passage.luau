local T=game:GetService("TeleportService")
local studio=game:GetService("RunService"):IsStudio()
local lobby=8505391483
local A={}
local returning={}
local run=game.JobId
local db=game:GetService("DataStoreService")
local stats,top
if not studio then
    stats=db:GetDataStore("HarborStats1")
    top=db:GetOrderedDataStore("HarborTop1")
end
local function retry(fn)
    for i=1,3 do
        local ok,v=pcall(fn)
        if ok then return v end
        warn(v)
        task.wait(i)
    end
end
local function back(p,denied)
    if returning[p] or not p.Parent then return end
    local token={}
    returning[p]=token
    p:SetAttribute("Returning",true)
    p:SetAttribute("TravelError",false)
    task.spawn(function()
        for i=1,3 do
            if not p.Parent or returning[p]~=token then return end
            token.fail=false
            token.n=i
            local opt=Instance.new("TeleportOptions")
            pcall(function() opt.ForcePublicServer=true end)
            opt:SetTeleportData({attempt=i})
            local ok=pcall(function() T:TeleportAsync(lobby,{p},opt) end)
            if ok then
                for _=1,60 do
                    task.wait(.2)
                    if not p.Parent then return end
                    if token.fail then break end
                end
                if not token.fail then break end
            end
            task.wait(i)
        end
        returning[p]=nil
        if p.Parent then
            p:SetAttribute("Returning",false)
            p:SetAttribute("TravelError",true)
            if denied then p:Kick("Entre novamente pelo porto.") end
        end
    end)
end
T.TeleportInitFailed:Connect(function(p,_,_,place,options)
    local t=returning[p]
    if t and place==lobby and options and (options:GetTeleportData() or {}).attempt==t.n then t.fail=true end
end)
game.Players.PlayerRemoving:Connect(function(p) returning[p]=nil end)
function A.allow(p)
    if studio then return true end
    local ok,join=pcall(function() return p:GetJoinData() end)
    if ok and join and join.SourcePlaceId==lobby and game.PrivateServerId~="" and game.PrivateServerOwnerId==0 then
        local ids=retry(function()
            return game:GetService("MemoryStoreService"):GetHashMap("HarborPass1"):GetAsync(game.PrivateServerId)
        end)
        if type(ids)=="table" and table.find(ids,p.UserId) then return true end
    end
    if p.Parent then back(p,true) end
    return false
end
A.back=back
local active=0
function A.finish(p,s)
    if s.counted or studio then return end
    s.counted=true
    active+=1
    task.spawn(function()
        local key=tostring(p.UserId)
        local value=retry(function()
            return stats:UpdateAsync(key,function(old)
                old=old or {best=0,matches=0,totalDays=0,recent={}}
                if not table.find(old.recent,run) then
                    table.insert(old.recent,run)
                    if #old.recent>24 then table.remove(old.recent,1) end
                    old.matches+=1
                    old.totalDays+=s.days
                end
                old.best=math.max(old.best,s.days,s.best)
                return old
            end)
        end)
        if value and value.best>0 then
            retry(function()
                return top:UpdateAsync(key,function(best) return math.max(best or 0,value.best) end)
            end)
        elseif not value then warn("Failed to save voyage",key) end
        active-=1
    end)
end
function A.bind(users)
    game:BindToClose(function()
        for p,s in pairs(users) do A.finish(p,s) end
        local untilTime=os.clock()+25
        while active>0 and os.clock()<untilTime do task.wait(.2) end
    end)
end
return A
