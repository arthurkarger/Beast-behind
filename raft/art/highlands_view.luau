-- The render reads the shipped Roblox transforms, including the same ground query.
local coast=require("../src/Coast")
local kit=require("../src/IslandForms")
local tide=require("../src/TideKit")
local coffers=require("../src/Coffers")
local function rows(name,asset,x,y,z,yaw,scale)
    for _,r in ipairs(asset) do print(name,x,y,z,yaw or 0,scale or 1,table.unpack(r)) end
end
for i,map in ipairs({require("../src/Needles"),require("../src/Sundial")}) do
    local name=i==1 and "Needles" or "Sundial"
    rows(name,map.ground,0,0,0)
    rows(name,map.art,0,0,0)
    local function put(key,x,z,yaw,scale)
        rows(name,tide[key] or kit[key],x,coast.height(map.ground,x,z)-.035,z,yaw,scale)
    end
    put(table.unpack(map.landmark))
    put(table.unpack(map.grotto))
    for _,group in ipairs({"Palm","Breadfruit","Slate","Basalt","flowers","FanFern","BeachGrass"}) do
        for j,r in ipairs(map[group]) do
            local key=group=="Palm" and ({"BentPalm","RoyalPalm","Palm"})[(j-1)%3+1]
                or group=="flowers" and "Hibiscus" or group
            put(key,r[1],r[2],r[4],r[3])
        end
    end
    local x,z=map.grotto[2],map.grotto[3]
    for j=1,12 do
        local top=coast.height(map.ground,x,z)+12.2*j/12
        local base=coast.height(map.ground,x-16+j*1.85,z+10.6)
        if top>base then
            rows(name,{{"Trail","box","B48257",0,(top+base-2)*.5,0,2.07,top-base+2,4.6,1,0,0,0,1,0,0,0,1}},x-16+j*1.85,0,z+10.6)
        end
    end
end
for j=1,5 do rows("Coffers",coffers.rows(j),(3-j)*5.4,0,0,-18) end
