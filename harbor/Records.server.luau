local P=game:GetService("Players")
task.spawn(require,script.Parent:WaitForChild("Accounts"))
if game:GetService("RunService"):IsStudio() then return end
local db=game:GetService("DataStoreService"):GetOrderedDataStore("HarborTop1")
local remote=game.ReplicatedStorage.Top
local rows={}
local requested={}
remote.OnServerEvent:Connect(function(p)
    if requested[p] then return end
    requested[p]=true
    remote:FireClient(p,rows)
end)
P.PlayerRemoving:Connect(function(p) requested[p]=nil end)
while true do
    local ok,page=pcall(function() return db:GetSortedAsync(false,10):GetCurrentPage() end)
    if ok then
        local list={}
        for _,row in ipairs(page) do
            local id=tonumber(row.key)
            local found,name=pcall(function() return P:GetNameFromUserIdAsync(id) end)
            table.insert(list,{id,found and name or row.key,row.value})
        end
        rows=list
        remote:FireAllClients(rows)
    end
    task.wait(120)
end
