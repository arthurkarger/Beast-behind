local B=dofile("src/Bathymetry.luau")
local kit=dofile("src/PelagicKit.luau")
local seen,kinds,zones,tiles={},{},{},{}
local minimum,depth,n,hollows=99,0,0,0
local first
for i=-50,49 do for j=-50,49 do
    local a=B.sample(i,j)
    if a then
        assert(kit[a.kind] and a.x>=8*i and a.x<8*i+8 and a.z>=8*j and a.z<8*j+8)
        local b=B.sample(i,j)
        assert(a.kind==b.kind and a.x==b.x and a.z==b.z and a.scale==b.scale)
        for u=i-1,i+1 do for w=j-1,j+1 do
            local p=seen[(u+0)..":"..(w+0)]
            if p then minimum=math.min(minimum,math.sqrt((p.x-a.x)^2+(p.z-a.z)^2)) end
        end end
        n+=1
        kinds[a.kind]=(kinds[a.kind] or 0)+1
        seen[a.key]=a
        local cell=math.floor(i/10)..":"..math.floor(j/10)
        tiles[cell]=(tiles[cell] or 0)+1
        if not first and a.kind=="Pearl" then first=a end
    end
    local h,r,k,d=B.field(i*8,j*8)
    for m,f in ipairs({1-r-k-d,r,k,d}) do if f>.56 then zones[m]=(zones[m] or 0)+1 end end
    depth=math.min(depth,h)
    local y,rad,axis,stone=B.column(i*8,j*8)
    if y>axis+9 and rad>=5 then
        assert(B.voxel(axis,y,rad,axis,stone)==0 and B.voxel(axis-11,y,rad,axis,stone)==1)
        hollows+=1
    end
end end
local low,high=100,0
for a=-5,4 do for b=-5,4 do
    local count=tiles[a..":"..b] or 0
    low,high=math.min(low,count),math.max(high,count)
end end
assert(n>2500 and n<5500 and minimum>=6.6 and depth<=-90 and low>=7 and high<75 and hollows>24)
for i=1,4 do assert(zones[i]>300) end
for _,name in ipairs({"Staghorn","Flute","Kelp","Lantern","Pearl","Fan","Ribbon","Grass","Basalt","Shale","CopperOre","IronOre","Scallop"}) do assert(kinds[name]>12,name) end
for _,key in ipairs({"Whale","Gull","Dolphin","Turtle","Ray","Tang","Wrasse","Lanternfish","Kelp","Ribbon","Grass"}) do
    local model=kit[key]
    assert(#model.poses==12)
    local changes=0
    for _,part in ipairs(model.parts) do
        assert(model.poses[1][part[19]] and #part==20 and part[7]>0 and part[8]>0 and part[9]>0)
    end
    for j,pose in ipairs(model.poses) do
        for i,bone in ipairs(pose) do
            local len=0
            for k=4,7 do len+=bone[k]^2 end
            assert(math.abs(len-1)<.00002)
            if math.abs(bone[4]-model.poses[1][i][4])+math.abs(bone[5]-model.poses[1][i][5])+math.abs(bone[6]-model.poses[1][i][6])>.02 then changes+=1 end
        end
    end
    assert(changes>=7,key)
end
local v={X=first.x,Y=first.y,Z=first.z}
setmetatable(v,{__sub=function() return {Magnitude=1.4} end})
B.ground=function() return v end
local won=0
local api=setmetatable({progress=function() won+=1 end},{__index=function() return function() end end})
local logic=dofile("src/Diving.luau")(B,{deposit=function(b) if b.space then return b end end},api)
local user={bag={},selected=1,manual=0}
logic.take(1,user,10,v,first.i,first.j)
assert(won==0)
user.bag.space=true
logic.take(1,user,11,v,first.i+12,first.j)
logic.take(1,user,12,v,0/0,first.j)
assert(won==0)
logic.take(1,user,12,v,first.i,first.j)
logic.take(2,{bag={space=true},selected=1,manual=0},13,v,first.i,first.j)
assert(won==1)
logic.tick(109)
logic.take(1,user,110,v,first.i,first.j)
assert(won==2)
print("Habitat: four biomes, eleven Blender rigs, loot race, regeneration, 100 tiles",low,high,"samples",n,"spacing",minimum,"floor",depth,"cavity columns",hollows)
