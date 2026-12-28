-- Catch dropped joints, wrong frame rates and non-unit Blender rotations before release.
local clips=dofile("src/AnglerClips.luau")
local durations={equip=27,idle=150,windup=39,cast=33,wait=180,bite=24,strike=21,fight=60,
    reel=48,land=51,show=90,stow=27,escape=42,cancel=26,collect=240}
for name,n in pairs(durations) do
    local frames=assert(clips[name],name)
    assert(frames[1][1]==0 and frames[#frames][1]==n)
    local last=-1
    for _,row in ipairs(frames) do
        assert(#row==48 and row[1]>last)
        last=row[1]
        for j=5,45,4 do
            local len=0
            for k=0,3 do len=len+(row[j+k]/1e4)^2 end
            assert(math.abs(1-len)<.00023,name.." invalid rotation")
        end
    end
end
for _,name in ipairs({"idle","wait","reel","fight"}) do
    local a=clips[name]
    for j=2,48 do assert(math.abs(math.abs(a[1][j])-math.abs(a[#a][j]))<2,name) end
end
local function offset(name,channel)
    local first=5+4*(channel-1)
    local maximum=0
    for _,row in ipairs(clips[name]) do
        for j=first,first+2 do maximum=math.max(maximum,math.abs(row[j])) end
    end
    assert(maximum>750,name.." missing channel "..channel)
end
for _,i in ipairs({1,2,3,4,5,6,7,8}) do offset("cast",i) end
offset("reel",9)
offset("land",10)
offset("show",11)
offset("collect",3)
print("OK: 15 Blender clips, 11 channels, cast, crank, fish and tail animation")
