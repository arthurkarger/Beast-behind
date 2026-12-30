-- Exercise the real shoreline builder with all three event variants.
local C=dofile("src/Coast.luau")
local layouts=dofile("src/IslandLayouts.luau")
local forms=dofile("src/IslandForms.luau")
local tide=dofile("src/TideKit.luau")
local items=dofile("src/Structures.luau")
local B=dofile("src/BuildRules.luau")
local function v(x,y,z) return {X=x,Y=y,Z=z} end
Vector3={new=v}
local CF={}
function CF.__mul(a,b)
    return setmetatable({Position=v(a.Position.X+b.Position.X,a.Position.Y+b.Position.Y,a.Position.Z+b.Position.Z),
        yaw=a.yaw+b.yaw},CF)
end
local function cf(x,y,z) return setmetatable({Position=v(x,y,z),yaw=0},CF) end
CFrame={new=cf,Angles=function(_,yaw) local c=cf(0,0,0) c.yaw=yaw return c end}
Color3={fromHex=function(s) return s end}
local function ignore() end
NumberRange={new=ignore} NumberSequence={new=ignore} Enum={Material={SmoothPlastic=1,Grass=2,Slate=3}}
local blocks,models={},{}
local function instance(class)
    local p={SetAttribute=ignore,AddTag=ignore}
    if class=="Part" then table.insert(blocks,p) end
    return p
end
Instance={new=instance}
local kit={}
function kit.prop(key)
    local model={key=key,size=1,children={},AddTag=ignore,SetAttribute=ignore}
    for _,r in ipairs(assert(tide[key] or forms[key] or items[key],key)) do
        local p=instance("ModelPart")
        p.Name=r[1]
        table.insert(model.children,p)
    end
    function model:GetChildren() return self.children end
    function model:FindFirstChild(n) for _,p in ipairs(self.children) do if p.Name==n then return p end end end
    function model:ScaleTo(s) self.size=s end
    function model:PivotTo(at) self.at=at end
    function model:Destroy() self.dead=true end
    table.insert(models,model)
    return model
end
function kit.habitat(key,rows) assert(rows==tide[key]) return kit.prop(key) end
local modules={Seamanship=dofile("src/Seamanship.luau"),IslandLayouts=layouts,IslandForms=forms,Kit=kit,Coast=C,TideKit=tide}
local service={WaitForChild=function(_,k) return assert(modules[k]) end}
local env=setmetatable({require=function(m) return m end,game={GetService=ignore}},{__index=_G})
local rng={NextInteger=function(_,a,b) return b end,NextNumber=function() return .7 end}
local deck={Position=v(0,1,4.5),SetAttribute=ignore}
local build=assert(loadfile("src/Landfall.luau","t",env))()(service,service,
    {deck=deck,layout=B.new(),rules=B,balance={woodHits=3,stoneHits=2},resetCourse=ignore},rng,dofile("src/WatersConfig.luau"))
for name,map in pairs(layouts) do
    blocks,models={},{}
    local cleanup
    local event={day=2,variant=name,folder={},own=function(f) cleanup=f end,arrival=100,duration=36}
    build(event)
    event.dock()
    assert(event.docked)
    local function count(t) local n=0 for _ in pairs(t) do n=n+1 end return n end
    assert(count(event.nodes)==#map.Palm+#map.Breadfruit+#map.Basalt+#map.Slate)
    assert(count(event.targets)==#map.sites-2 and not event.cacheRank)
    local mark=map.landmark
    assert(models[2].key==mark[1] and models[2].at.Position.Y>=2)
    for _,group in ipairs({map.sites,map.chests,map.flowers,map.Palm,map.Breadfruit,map.FanFern,map.Basalt,map.Slate}) do
        for _,row in ipairs(group) do
            assert(C.ground(forms[name],map.shelf,row[1],row[2])>=C.height(forms[name],row[1],row[2]))
        end
    end
    for _,p in ipairs(blocks) do
        assert(p.Size.Y>0 and p.Parent==models[1])
        if p.Name=="Shale" then assert(p.CFrame.Position.Y-p.Size.Y*.5< -16) end
    end
    if arg and arg[1]=="preview" then
        local f=assert(io.open("../"..name..".txt","w"))
        local origin=models[1].at.Position
        for _,m in ipairs(models) do
            local p=m.at.Position
            f:write(m.key," ",p.X-origin.X," ",p.Y," ",p.Z-origin.Z," ",m.at.yaw," ",m.size,"\n")
        end
        for _,b in ipairs(blocks) do
            local p=b.CFrame.Position
            f:write(b.Color," ",p.X-origin.X," ",p.Y," ",p.Z-origin.Z," ",b.CFrame.yaw," ",b.Size.X," ",b.Size.Y," ",b.Size.Z,"\n")
        end
        f:close()
    end
    cleanup()
    assert(models[1].dead and not next(event.nodes) and not next(event.targets))
end
for _,model in pairs(tide) do
    for _,row in ipairs(model) do
        assert(#row==18 and row[7]>0 and row[8]>0 and row[9]>0)
        for i=10,16,3 do
            for j=i,16,3 do
                local dot=row[i]*row[j]+row[i+1]*row[j+1]+row[i+2]*row[j+2]
                assert(math.abs(dot-(i==j and 1 or 0))<.0001)
            end
        end
    end
end
for i,name in ipairs({"WestBank","NorthBank","SouthBank"}) do
    local banks=0
    for _,r in ipairs(tide[name]) do
        if r[1]=="Bank" then
            banks=banks+1
            assert(-4.5-i*.66+r[5]-r[8]*.5< -16)
        elseif r[1]=="Arch" then
            assert(-4.5-i*.66+r[5]-r[8]*.5> -10)
        end
    end
    assert(banks>=10)
end
print("OK: all islands, landmarks, terrain grounding, harvest counts, dock and cleanup, Blender transforms")
