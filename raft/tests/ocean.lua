-- Execute the actual stream loop with an instrumented Terrain. Exercise two
-- unrelated windows, regroup and dive. This is not a native physics benchmark.
local B=dofile("src/Bathymetry.luau")
local function v(x,y,z) return {X=x,Y=y,Z=z} end
local clock,dead,done,columns,water,freed=0,false,false,0,0,0
local function root() return {Position=v(0,0,0)} end
local a,b,deck=root(),root(),root()
local function diver(r) return {Character={FindFirstChild=function() return r end,PivotTo=function() dead=true end}} end
local users={diver(a),diver(b)}
local made,wet={},{}
local function count(t) local n=0 for _ in pairs(t) do n+=1 end return n end
local function id(p,n) return (math.floor(p.X/n)+0)..":"..(math.floor(p.Z/n)+0) end
local sea={}
function sea:SetMaterialColor() end
function sea:FillBlock(at,size,m)
    if size.X==256 then
        assert(at.Y+size.Y/2==0 and at.Y-size.Y/2==B.top)
        wet[id(at,256)]=m=="Water" or nil
        water=math.max(water,count(wet))
    else
        assert(size.X==B.size and m=="Air")
        local k=id(at,B.size)
        assert(made[k])
        made[k]=nil
        freed+=1
    end
end
function sea:WriteVoxelChannels(region,res,g)
    assert(res==4 and region.Y==B.bottom)
    local key=id(region,B.size)
    assert(not made[key])
    made[key]=true
    columns=math.max(columns,count(made))
    for i=1,16,5 do for j=1,16,5 do
        assert(g.SolidOccupancy[i][1][j]==1 and g.LiquidOccupancy[i][31][j]==1)
        for k=1,31 do
            local a=g.SolidOccupancy[i][k][j]
            assert(a>=0 and a<=1 and g.LiquidOccupancy[i][k][j]==(a<1 and 1 or 0))
            assert((a==0)==(g.SolidMaterial[i][k][j]=="Air"))
        end
    end end
end
local peak=0
local env={
    workspace={Terrain=sea,WaitForChild=function(self,k) if k=="Deck" then return deck end return self end,
        FindFirstChild=function() return {Destroy=function() done=true end} end},
    game={GetService=function(self) return self end,GetPlayers=function() return users end,WaitForChild=function(_,k) return k end},
    require=function(key) if key=="Bathymetry" then return B end return dofile("src/Motion.luau") end,
    Vector3={new=v},Region3={new=function(lo,hi) return lo end},CFrame={new=v},Color3={fromRGB=v,fromHex=function(s) return s end},
    Enum={Material=setmetatable({},{__index=function(_,k) return k end})},
    time=function() return clock end,
    task={wait=function(dt)
        clock+=math.max(dt,1/60)
        if clock>2 then
            for _,r in ipairs({deck,a,b}) do
                assert(made[id(r.Position,B.size)] and wet[id(r.Position,256)],"missing diver water or bed "..clock.." "..id(r.Position,64).." "..id(r.Position,256).." "..tostring(made[id(r.Position,64)]))
            end
        end
        local d=math.clamp((clock-3)*15,0,930)
        if clock>68 then d=math.max(0,930-(clock-68)*15) end
        peak=math.max(peak,d)
        a.Position=v(d,math.max(-88,B.field(d,60)+5),60)
        b.Position=v(-d,math.max(-87,B.field(-d,-58)+5),-58)
        if clock>132 then users={} end
        if clock>142 then error("finished stream") end
    end}
}
local ok,msg=pcall(loadfile("src/Ocean.server.luau","t",env))
assert(not ok and string.find(msg,"finished stream"),tostring(msg))
assert(not dead and peak==930 and done and freed>180)
assert(count(made)==25 and count(wet)==25)
assert(columns<=110 and water<=100)
print("Stream: two divers 1860 studs apart, peak bed / surface chunks",columns,water,"freed",freed,"idle",count(made),count(wet))
