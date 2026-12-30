Vector3={new=function(x,y,z) return {X=x,Y=y,Z=z} end}
local M=dofile("src/Scavenge.luau")
local C=dofile("src/DeckClips.luau")
local rules=dofile("src/Seamanship.luau")
local B=dofile("src/BuildRules.luau")
local uv=dofile("src/CoastalUV.luau")
local rig=dofile("src/RunnerRig.luau")
local total=0
for k,rows in pairs(C) do
    local last,marker=-1,false
    for _,r in ipairs(rows) do
        assert(r[1]>last and #r==32,k)
        last=r[1]
        if last==rows.hit then marker=true end
        for j=5,29,4 do
            local len=0
            for n=j,j+3 do len=len+(r[n]/1e4)^2 end
            assert(math.abs(1-len)<.00025,k)
        end
    end
    assert(marker,k)
    total=total+1
end
assert(total==67 and #rig.pivots==7 and #rig.shapes>=40)
for _,name in ipairs({"idle","walk","run","swim","perch","lie","gasp","hold","pull","scuttle"}) do
    local clip=C[name]
    for j=2,32 do assert(math.abs(math.abs(clip[1][j])-math.abs(clip[#clip][j]))<2,name) end
end
for _,name in ipairs({"PalmCove","RockyHaven","EmeraldIsle"}) do
    local area=0
    for _,face in ipairs(uv[name]) do
        local up=(face[8]-face[3])*(face[11]-face[1])-(face[6]-face[1])*(face[13]-face[3])
        assert(up>0,name)
        area=area+up/2
        for i=4,14,5 do assert(face[i]>0 and face[i]<1 and face[i+1]>0 and face[i+1]<1) end
    end
    assert(area>5000)
end
for _,name in ipairs(M.recipeList) do
    local bag=M.deposit(M.bag(),M.recipes[name])
    assert(bag and B.spend(bag,M.recipes[name]))
end
local air,max,hp=rules.air(nil,25,true,false)
assert(air==1 and max==26 and hp==0)
air,max,hp=rules.air(air,2,true,false)
assert(air==0 and hp==6)
assert(rules.air(air,10,false,true)==65 and rules.air(65,0,true,false)==26)
assert(rules.sink(0)>1.7 and rules.sink(80)==0)
local early,loss=rules.storm(2,0)
local late,big=rules.storm(44,0)
local _,reduced=rules.storm(44,6)
assert(early>late and big>loss and reduced<big)
assert(M.tier(22).chase>M.tier(21).chase and M.tier(80).gap>M.tier(800).gap)
local rng={NextInteger=function() return 2 end}
local drops=dofile("src/WatersConfig.luau")
assert(drops.treasure(rng,3).Chart and drops.treasure(rng,2).Bandage and not drops.treasure(rng,1).Iron)
print("OK: 67 clips, loop continuity, 7 crab bones, UVs, recipes, air, storms, high days and chests")
