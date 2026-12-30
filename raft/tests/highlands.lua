-- Deterministic coverage of every boundary in presence and rarity tables.
Vector3={new=function(x,y,z) return {X=x,Y=y,Z=z} end}
local C=dofile("src/WatersConfig.luau")
local K=dofile("src/Coffers.luau")
local B=dofile("src/BuildRules.luau")
local M=dofile("src/Scavenge.luau")
local coast=dofile("src/Coast.luau")
local cases={
    coast={26,82,15,3,0,0},highland={62,0,40,43,15,2},
    reef={18,64,28,8,0,0},ghost={40,15,44,32,9,0},
    volcano={40,12,46,34,8,0},whirlpool={32,40,46,13,1,0},wreck={100,0,0,78,20,2},
}
local function fixed(first,later)
    local used=false
    return {NextInteger=function(_,a,b)
        local n=used and later or first
        used=true
        return math.clamp(n,a,b)
    end}
end
for place,bounds in pairs(cases) do
    local seen={0,0,0,0,0,0}
    for presence=1,100 do
        for tier=1,100 do
            local n=C.chest(fixed(presence,tier),place) or 0
            seen[n+1]+=1
        end
    end
    assert(seen[1]==(100-bounds[1])*100)
    for i=2,6 do assert(seen[i]==bounds[i]*bounds[1],place) end
end
local large=0
for i=1,100 do
    local key=C.island(fixed(i,5))
    assert(table.find(C.variations.island,key))
    if C.large[key] then large+=1 end
end
assert(large==30)
for rank=0,5 do
    local coffer,lids=0,0
    for _,part in ipairs(K.rows(rank)) do
        if part[1]=="Coffer" then coffer+=1 end
        if part[1]:sub(1,3)=="Lid" then lids+=1 end
        assert(#part==18 and math.min(part[7],part[8],part[9])>0)
    end
    assert(coffer==1 and lids>=9)
    if rank==0 then continue end
    for i=1,5 do
        local loot=C.treasure(fixed(i,i),rank)
        assert(M.deposit(M.bag(),loot))
        local n=0
        for k,qty in pairs(loot) do
            assert(k:sub(1,4)~="Apex" and qty>0)
            n+=qty
            if rank==1 then assert(({Wood=true,Leaf=true,Mango=true,Coconut=true,Scrap=true,Plastic=true})[k]) end
        end
        if rank==1 then assert(n<=3) end
    end
end
for name,map in pairs({Needles=dofile("src/Needles.luau"),Sundial=dofile("src/Sundial.luau")}) do
    local limits=B.berth(0,0,name)
    assert(limits.last>=map.width and limits.half>=map.half)
    local area=0
    for _,row in ipairs(map.ground) do
        assert(#row==18 and row[2]=="wedge" and math.abs(row[13])>.75)
        area+=row[8]*row[9]*math.abs(row[13])*.5
    end
    assert(area>64000 and #map.runners==6)
    for _,row in ipairs(map.art) do
        assert(#row==18 and math.min(row[7],row[8],row[9])>0)
        for j=10,16,3 do
            assert(math.abs(row[j]^2+row[j+1]^2+row[j+2]^2-1)<.00001)
        end
    end
    for _,group in ipairs({"Palm","Breadfruit","Basalt","Slate","runners","sites","chests","FanFern","flowers","BeachGrass"}) do
        for _,point in ipairs(map[group]) do
            local x,z=point[1],point[2]
            local y=coast.height(map.ground,x,z)
            assert(y and y>.7 and x<limits.last and math.abs(z)<limits.half,name.." "..group)
            if group=="chests" then
                local gap=math.huge
                for _,home in ipairs(map.runners) do gap=math.min(gap,math.sqrt((x-home[1])^2+(z-home[2])^2)) end
                assert(gap<=26)
                for _,u in ipairs({-2,2}) do for _,v in ipairs({-1.4,1.4}) do
                    local a=math.rad(point[3])
                    local floor=coast.height(map.ground,x+math.cos(a)*u+math.sin(a)*v,z-math.sin(a)*u+math.cos(a)*v)
                    assert(floor and math.abs(y-floor)<.6)
                end end
            end
        end
    end
    print(name,"area",math.floor(area),"terrain wedges",#map.ground,"scenery",#map.art)
end
print("OK: 70000 cache rolls, 5 tiers, 30/70 island split, chest clearance, harvest nodes and landing bounds")
