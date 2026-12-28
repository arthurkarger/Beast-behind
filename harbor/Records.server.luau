local P=game:GetService("Players")
local db=game:GetService("DataStoreService"):GetOrderedDataStore("HarborTop1")
local remote=game.ReplicatedStorage.Top
local rows={}
P.PlayerAdded:Connect(function(p)
    task.delay(4,function() if p.Parent then remote:FireClient(p,rows) end end)
end)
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
