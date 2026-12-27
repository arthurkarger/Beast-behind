-- Exercise the server script with a recording Terrain double (Lua 5.3+).
math.clamp = math.clamp or function(x,a,b) return math.min(b,math.max(a,x)) end
local motion = dofile("src/Motion.luau")
local function triple(x,y,z) return {x,y,z} end
local fills,colors,bank,cleared = {},{},nil,false
local terrain = {}
function terrain:SetMaterialColor(material,color) colors[material]=color end
function terrain:FillBlock(center,size,what)
    fills[what]={top=center[2]+size[2]/2,base=center[2]-size[2]/2}
end
function terrain:WriteVoxelChannels(region,res,channels)
    assert(not bank and res==4)
    for i,n in ipairs({72,8,72}) do
        assert(region[1][i]%4==0 and region[2][i]-region[1][i]==n*res)
    end
    assert(region[1][2]==-36 and region[2][2]==-4)
    bank=channels
end
local env=setmetatable({
    Enum={Material=setmetatable({}, {__index=function(_,k) return k end})},
    Color3={fromRGB=triple}, Vector3={new=triple}, CFrame={new=triple}, Region3={new=triple},
    workspace={Terrain=terrain,WaitForChild=function(self) return self end,
        FindFirstChild=function() return {Destroy=function() cleared=true end} end},
    game={GetService=function(self) return self end,WaitForChild=function(_,k) return k end},
    require=function(k) assert(k=="Motion") return motion end,
    task={wait=function() return false end},
},{__index=_G})
assert(loadfile("src/Ocean.server.luau","t",env))()
assert(cleared and terrain.WaterWaveSize==motion.size and terrain.WaterWaveSpeed==0)
assert(fills.Water.top==0 and fills.Water.base==fills.Basalt.top and fills.Basalt.top==-32)
assert(terrain.WaterTransparency>0.5 and terrain.WaterReflectance<0.35)
local shallow,deep,nearSand,channels=32,0,0,0
for i=1,72 do
    for k=1,72 do
        local depth,last,top=36,1,nil
        for j=1,8 do
            local solid=bank.SolidOccupancy[i][j][k]
            local water=bank.LiquidOccupancy[i][j][k]
            local material=bank.SolidMaterial[i][j][k]
            assert(solid>=0 and solid<=last and water==(solid<1 and 1 or 0))
            if solid>0 then
                assert(colors[material])
                top=material
            else
                assert(material=='Air')
            end
            depth=depth-4*solid
            last=solid
        end
        assert(depth>=7.49 and depth<=32)
        if i==1 or i==72 or k==1 or k==72 then
            assert(depth==32 and top=="Basalt","edge discontinuity")
        end
        local x,z=4*i-146,4*k-146-4.5
        if x*x+z*z <= 38^2 and math.max(math.abs(x),math.abs(z))>8 then
            if top=="Sand" then nearSand=nearSand+1 end
            if depth>18 then channels=channels+1 end
        end
        shallow=math.min(shallow,depth)
        deep=math.max(deep,depth)
    end
end
assert(nearSand>15 and channels>8)
print(("5,184 fluid columns. Depth %.1f to %.1f studs. Nearby sand cells %d, channel cells %d."):format(
    shallow,deep,nearSand,channels))
