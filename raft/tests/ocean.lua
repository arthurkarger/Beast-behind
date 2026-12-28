-- Exercise the server script with a recording Terrain double (Lua 5.3+).
math.clamp = math.clamp or function(x,a,b) return math.min(b,math.max(a,x)) end
local motion = dofile("src/Motion.luau")
local function triple(x,y,z) return {x,y,z} end
local cleared,filled=false,false
local terrain = {}
local floor=false
function terrain:SetMaterialColor(mat,tint)
    assert(mat=="Sand" and tint=="C7B889")
end
function terrain:FillBlock(center,size,what)
    if what=="Sand" then
        assert(not floor and not filled and center[2]+size[2]/2==-16)
        floor=true
        return
    end
    assert(floor and not filled and what=="Water","only a single water volume is allowed")
    assert(center[2]+size[2]*0.5==0 and center[2]-size[2]*0.5 == -16)
    assert(size[1]>=1100 and size[3]>=1100)
    filled=true
end
local env=setmetatable({
    Enum={Material=setmetatable({}, {__index=function(_,k) return k end})},
    Color3={fromRGB=triple,fromHex=function(c) return c end}, Vector3={new=triple}, CFrame={new=triple}, Region3={new=triple},
    workspace={Terrain=terrain,WaitForChild=function(self) return self end,
        FindFirstChild=function() return {Destroy=function() cleared=true end} end},
    game={GetService=function(self) return self end,WaitForChild=function(_,k) return k end},
    require=function(k) assert(k=="Motion") return motion end,
    task={wait=function() return false end},
},{__index=_G})
assert(loadfile("src/Ocean.server.luau","t",env))()
assert(cleared and terrain.WaterWaveSize==motion.size and terrain.WaterWaveSpeed==0)
assert(filled and terrain.WaterTransparency==0.39 and terrain.WaterReflectance<0.1)
print("Single water volume above the sand bank, unchanged wave size, Studio preview removed")
