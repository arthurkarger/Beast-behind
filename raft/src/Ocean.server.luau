-- A thin horizon extends beyond the fog. The swimmable columns beneath it
-- follow the union of all explorers, including separate crews and late joins.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local sea=workspace.Terrain
local Motion=require(Rep:WaitForChild("Motion"))
local B=require(Rep:WaitForChild("Bathymetry"))
local deck=workspace:WaitForChild("Raft"):WaitForChild("Deck")
local v,cf,mat=Vector3.new,CFrame.new,Enum.Material
sea.WaterColor=Color3.fromRGB(7,105,173)
sea.WaterTransparency,sea.WaterReflectance=.39,.065
sea.WaterWaveSize,sea.WaterWaveSpeed=Motion.size,0
sea:SetMaterialColor(mat.Sand,Color3.fromHex("C7B889"))
sea:SetMaterialColor(mat.Sandstone,Color3.fromHex("968768"))
sea:SetMaterialColor(mat.Slate,Color3.fromHex("45566A"))
local function slab(c,size,lo,hi,m)
    sea:FillBlock(cf((c.i+.5)*size,(hi+lo)/2,(c.j+.5)*size),v(size,hi-lo,size),m)
end
local channels={SolidMaterial={},LiquidOccupancy={},SolidOccupancy={}}
local n,h=B.size/4,(B.top-B.bottom)/4
for _,grid in pairs(channels) do
    for ix=1,n do
        grid[ix]={}
        for iy=1,h do grid[ix][iy]=table.create(n) end
    end
end
local function bed(c)
    local x,z=c.i*B.size,c.j*B.size
    for ix=1,n do
        local solids,occ,liquid=channels.SolidMaterial[ix],channels.SolidOccupancy[ix],channels.LiquidOccupancy[ix]
        for iz=1,n do
            local height,radius,axis,rock=B.column(x+ix*4-2,z+iz*4-2)
            for iy=1,h do
                local amount,material=B.voxel(B.bottom+iy*4-2,height,radius,axis,rock)
                solids[iy][iz],occ[iy][iz],liquid[iy][iz]=mat[material],amount,amount<1 and 1 or 0
            end
        end
    end
    sea:WriteVoxelChannels(Region3.new(v(x,B.bottom,z),v(x+B.size,B.top,z+B.size)),4,channels)
end
local water,floor={},{}
local function refresh()
    local shallow,deep={},{}
    local function include(p)
        B.window(shallow,p.X,p.Z,256,2,0)
        B.window(deep,p.X,p.Z,B.size,2,0)
    end
    include(deck.Position)
    for _,player in ipairs(Players:GetPlayers()) do
        local ch=player.Character
        local root=ch and ch:FindFirstChild("HumanoidRootPart")
        if root then
            local p=root.Position
            -- Emergency recovery only for falling through the entire terrain.
            if p.Y<B.bottom-6 and not root.Anchored then
                root.AssemblyLinearVelocity=v(0,0,0)
                ch:PivotTo(deck.CFrame*cf(0,5,0))
            else include(p) end
        end
    end
    local queue={}
    local function plan(live,want,layer)
        for key,c in pairs(want) do
            if live[key] then live[key].expires=nil
            else c.layer=layer table.insert(queue,c) end
        end
        for key,c in pairs(live) do
            if not want[key] then
                c.expires=c.expires or time()+2
                if time()>=c.expires then c.score=20 table.insert(queue,c) end
            end
        end
    end
    plan(water,shallow,true)
    plan(floor,deep,false)
    table.sort(queue,function(a,b)
        if a.score==b.score then return a.layer and not b.layer end
        return a.score<b.score
    end)
    return queue
end
local preview=workspace:FindFirstChild("StudioSea")
local deadline=0
local queue,index
while true do
    if time()>=deadline then queue,index=refresh(),1 deadline=time()+.35 end
    local start=os.clock()
    while queue[index] do
        local c=queue[index]
        local live=c.layer and water or floor
        if c.layer then slab(c,256,B.top,0,c.expires and mat.Air or mat.Water)
        elseif c.expires then slab(c,B.size,B.bottom,B.top,mat.Air)
        else bed(c) end
        if c.expires then live[c.key]=nil else live[c.key]=c end
        index+=1
        if os.clock()-start>.003 then break end
    end
    if preview and water["0:0"] then preview:Destroy() preview=nil end
    task.wait(queue[index] and 0 or .12)
end
