-- Exercise the actual server handlers. No Roblox connection or real purchases.
local function signal()
    local s={}
    function s:Connect(f) self.fire=f end
    return s
end
local p={UserId=43,Parent=true}
function p:SetAttribute(k,v) self[k]=v end
function p:GetAttribute(k) return self[k] end
local players={PlayerAdded=signal(),PlayerRemoving=signal()}
function players:GetPlayers() return {p} end
function players:GetPlayerByUserId(id) if id==43 then return p end end
local rep={SetAttribute=p.SetAttribute,WaitForChild=function(_,name) return name end}
local market={PromptGamePassPurchaseFinished=signal()}
local L=dofile("../harbor/Logbook.luau")
package.loaded.Logbook=L
local owner=false
function market:UserOwnsGamePassAsync(user,pass)
    return pass==L.passes.Backpack and owner
end
function market:GetDeveloperProductsAsync()
    return {IsFinished=true,GetCurrentPage=function()
        return {{Name="Revive",DeveloperProductId=301,ProductId=999},{Name="Donation",ProductId=302}}
    end}
end
function market:GetProductInfoAsync(id) return {IsForSale=true,Name=id==301 and "Revive" or "Donation"} end
local saved,fail,delay=false,false,nil
local stores={}
function stores:GetDataStore(name)
    return {
        GetAsync=function() if name=="RaftDays_v1" then return 12 end return {matches=2,totalDays=17,best=13} end,
        UpdateAsync=function(_,id,fn)
            assert(id=="43" and name=="DontSinkCrew_v1")
            if fail then error("offline") end
            local nextValue=fn(saved or nil)
            if not nextValue then return nil end
            saved=nextValue
            if delay then delay() delay=nil end
            return saved
        end}
end
local seq=0 mockClock=1
local services={Players=players,ReplicatedStorage=rep,DataStoreService=stores,MarketplaceService=market,
    RunService={IsStudio=function() return false end},HttpService={GenerateGUID=function() seq+=1 return "id"..seq end}}
game={GetService=function(_,k) return assert(services[k],k) end,BindToClose=function(_,f) services.close=f end}
local event
Instance={new=function(name) assert(name=="RemoteEvent") event={OnServerEvent=signal()} return event end}
task={spawn=function(f,...) return f(...) end,wait=function(n) mockClock+=n return false end}
warn=function() end
Enum={InfoType={Product=1},ProductPurchaseDecision={NotProcessedYet=0,PurchaseGranted=1}}
local A=dofile("../harbor/Accounts.luau")
assert(event.Parent==rep and rep.ReviveId==301 and rep.DonationId==302)
assert(p.Log_best==13 and p.Log_days==17 and p.Log_runs==2 and not p.PassBackpack)
local expanded,down,revived=0,false,0
A.start(p,{},function() expanded+=1 end,function() return down end,function() revived+=1 down=false end)
assert(expanded==0 and p.Log_runs==3)
market.PromptGamePassPurchaseFinished.fire(p,L.passes.Backpack,true)
assert(expanded==0)
owner=true
market.PromptGamePassPurchaseFinished.fire(p,L.passes.Backpack,true)
assert(expanded==1 and p.PassBackpack)
for j=1,2 do A.day(p,{days=18,best=18}) end
A.kill(p,false)
A.kill(p,true)
assert(p.Log_best==18 and p.Log_days==35 and p.Log_bosses==1 and p.Log_kills==1)
local receipt={PlayerId=43,ProductId=301,PurchaseId="rev1"}
local function offer() return market.ProcessReceipt(receipt) end
fail=true
assert(offer()==0)
fail=false
assert(offer()==1 and offer()==1 and p.Log_credits==1)
local function action(op,i)
    mockClock+=1
    event.OnServerEvent.fire(p,op,i)
end
action("revive")
assert(p.Log_credits==1 and revived==0)
down=true
delay=function() down=false end
action("revive")
assert(revived==0 and p.Log_credits==1)
down=true
action("revive")
assert(revived==1 and p.Log_credits==0 and offer()==1 and p.Log_credits==0)
receipt.ProductId,receipt.PurchaseId=302,"don1"
assert(offer()==1 and p.Log_donations==1)
receipt.ProductId=2134483461
assert(offer()==0)
action("trim",2)
action("title",6)
assert(p.Trim==1 and p.CrewTitle==L.titles[7])
action("title",2)
assert(p.CrewTitle==L.titles[2])
players.PlayerRemoving.fire(p)
players.PlayerAdded.fire(p)
assert(p.Log_days==35 and p.Log_runs==3 and p.Log_best==18)
services.close()
print("OK: account migration, server ownership checks, double receipts, outage retry, rescue race and title validation")
