"""Compare the shipped catalog with MarketplaceService in an isolated Roblox session."""
from after_publish import call, ROOT, SURVIVAL
import re, time, sys, urllib.error

def inspect(version):
    assert re.fullmatch("[1-9][0-9]*",version)
    prefix=f"{ROOT}/places/{SURVIVAL}/"
    base=f"{prefix}versions/{version}/"
    script="""
local m=game:GetService("MarketplaceService")
local b=require(game:GetService("ReplicatedStorage"):WaitForChild("Logbook",5))
local rows={}
local function inspect(k,id,kind)
    local ok,info=pcall(function() return m:GetProductInfoAsync(id,kind) end)
    if not ok then table.insert(rows,k.." unavailable") return end
    table.insert(rows,table.concat({k,tostring(id),info.Name,tostring(info.PriceInRobux),tostring(info.IsForSale),tostring(b.offer(k,id,info))}," | "))
end
inspect("Revive",b.reviveId,Enum.InfoType.Product)
for k,id in pairs(b.passes) do inspect(k,id,Enum.InfoType.GamePass) end
return table.concat(rows," / ")
"""
    task=call(base+"luau-execution-session-tasks",{"script":script,"timeout":"20s"},"POST")
    for _ in range(12):
        if task['state']=='COMPLETE':
            print("Catalog check",ascii(task['output']['results'])[:640])
            return
        if task['state'] in ('FAILED','CANCELLED'):
            print('Catalog probe',task['state'])
            return
        path=task['path']
        pattern=r'luau-execution-(?:sessions/[a-zA-Z0-9_-]+/tasks|session-tasks)/[a-zA-Z0-9_-]+'
        assert any(re.fullmatch(re.escape(x)+pattern,path) for x in (prefix,base))
        time.sleep(3)
        task=call(path)
    print("Catalog probe pending")

if __name__=='__main__':
    try:
        inspect(sys.argv[1])
    except Exception as exc:
        print("Catalog probe unavailable",type(exc).__name__,getattr(exc,'code',''))
