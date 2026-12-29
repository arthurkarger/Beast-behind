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
local extras={}
function market:UserOwnsGamePassAsync(user,pass)
    return extras[pass] or pass==L.passes.Backpack and owner
end
local names={[2134673218]="VIP",[2134876804]="Bigger Backpack",[2134533327]="Custom Raft",
    [2134545270]="Donation",[3755197216]="Revive"}
function market:GetProductInfoAsync(id,kind)
    assert(kind==(id==L.reviveId and 1 or 2))
    return {Name=names[id],IsForSale=true,PriceInRobux=17}
end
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
Enum={InfoType={Product=1,GamePass=2},ProductPurchaseDecision={NotProcessedYet=0,PurchaseGranted=1}}
local A=dofile("../harbor/Accounts.luau")
assert(event.Parent==rep and rep.ReviveId==L.reviveId and rep.SupporterId==2134545270 and not rep.DonationId)
assert(p.Log_best==13 and p.Log_days==17 and p.Log_runs==2 and not p.PassBackpack)
local expanded,down,revived=0,false,0
A.start(p,{},function() expanded+=1 end,function() return down end,function() revived+=1 down=false return true end)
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
local receipt={PlayerId=43,ProductId=L.reviveId,PurchaseId="rev1"}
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
assert(offer()==0 and p.Log_donations==0)
receipt.ProductId=2134483461
assert(offer()==0)
action("trim",2)
action("title",6)
assert(p.Trim==1 and p.CrewTitle==L.titles[7])
action("title",2)
assert(p.CrewTitle==L.titles[2])
assert(p.Log_coins==180)
local finished=market.PromptGamePassPurchaseFinished.fire
finished(p,L.passes.Backpack,true)
assert(expanded==1)
finished(p,L.passes.VIP,false)
assert(not p.PassVIP)
for _,key in ipairs({"VIP","Supporter","Raft"}) do
    extras[L.passes[key]]=true
    finished(p,L.passes[key],true)
    assert(p["Pass"..key])
end
action("trim",3)
action("trim",99)
assert(p.Trim==3)
A.day(p,{days=19,best=19})
A.day(p,{days=19,best=19})
assert(p.Log_coins==192)
local prompts=0
function event:FireClient(player,op,id,death)
    assert(player==p and op=="prompt" and id==L.reviveId and death==p.Knockdown)
    prompts+=1
end
action("buyRevive")
assert(prompts==0)
down=true
p.Knockdown=2
action("buyRevive")
assert(prompts==1 and revived==1)
receipt.ProductId,receipt.PurchaseId=L.reviveId,"rev2"
assert(offer()==1 and offer()==1 and p.Log_credits==0 and revived==2)
down=true
p.Knockdown=3
action("buyRevive")
down=false
receipt.PurchaseId="delayed"
assert(offer()==1 and offer()==1 and p.Log_credits==1 and revived==2)
fail=true
A.bounty(p,9)
assert(p.Log_coins==192)
fail=false
A.day(p,{days=19,best=19})
assert(p.Log_coins==201)
players.PlayerRemoving.fire(p)
players.PlayerAdded.fire(p)
assert(p.Log_days==36 and p.Log_runs==3 and p.Log_best==19)
assert(p.Log_credits==1 and p.Log_coins==201 and p.Trim==3)
assert(offer()==1 and p.Log_credits==1 and revived==2)
services.close()
print("OK: account migration, server ownership checks, double receipts, outage retry, rescue race and title validation")
