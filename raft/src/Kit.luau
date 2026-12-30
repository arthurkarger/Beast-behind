-- Blender models for world props and equipment. Icons use their own 2D layers.
local forms=require(script.Parent:WaitForChild("Forms"))
local reef=require(script.Parent:WaitForChild("ReefKit"))
local structures=require(script.Parent:WaitForChild("Structures"))
local coast=require(script.Parent:WaitForChild("IslandForms"))
local angling=require(script.Parent:WaitForChild("AnglingModels"))
local species=require(script.Parent:WaitForChild("Scavenge")).species
local salvage=require(script.Parent:WaitForChild("SalvageKit"))
local coffers=require(script.Parent:WaitForChild("Coffers"))
local Kit={}
local cf,v=CFrame.new,Vector3.new
local templates,spares={},{}
local surfaces={}
for mat,names in pairs({
    Sand={"sand","Sand","dune"},Grass={"grass","grove","moss","Moss","Grass","Rimstone"},
    LeafyGrass={"Crown","Tuft","Frond","Leaf","Leaflet","Sprig","Vine","Bough"},
    Slate={"stone","Strata","Outcrop","Stalactite","Rock","Rubble","Arch","KeelStone","Facet","Vault","LipRock"},
    Wood={"Trunk","Fork","Branch","Ring","Root","Shaft","Timber","Pier","Brace","Pole","Mast","Ribs","Keel","Spar"},
    WoodPlanks={"Trail","Board","Cargo","Coffer","Lid","LidTop","Rim","Plank","Rail","Beam"},
    Metal={"LidBand","LidWing","Blade","Bolt","GripMetal","Collar","Gilt","Barrel","Reel","Latch"},
    Fabric={"Canvas","Sail","Pennant","Roll","Rope","Binding","Pillow"},
    Neon={"Crystal","Foam","CutStone"},Glass={"LidJewel"}
}) do
    for _,name in ipairs(names) do surfaces[name]=Enum.Material[mat] end
end
local function build(name,rows)
    local model=Instance.new("Model")
    model.Name=name
    for _,r in ipairs(rows or species[name] and angling.fish(species[name]) or angling[name] or forms[name] or structures[name] or reef[name] or coast[name] or salvage[name]) do
        local p=Instance.new(r[2]=="wedge" and "WedgePart" or "Part")
        p.Name=r[1]
        if r[2]=="tube" then p.Shape=Enum.PartType.Cylinder end
        p.Material=r[2]=="stud" and Enum.Material.Plastic or Enum.Material.SmoothPlastic
        p.Material=surfaces[p.Name] or p.Material
        if p.Name=="Falls" then p.Material=Enum.Material.Ice p.Transparency=.22 end
        p.TopSurface=r[2]=="stud" and Enum.SurfaceType.Studs or Enum.SurfaceType.Smooth
        p.BottomSurface=Enum.SurfaceType.Smooth
        p.Size=v(r[7],r[8],r[9])
        p.CFrame=cf(r[4],r[5],r[6],table.unpack(r,10,18))
        if r[2]=="oval" then
            local mesh=Instance.new("SpecialMesh")
            mesh.MeshType=Enum.MeshType.Sphere
            mesh.Scale=v(1,1,1)
            mesh.Parent=p
        end
        p.Color=Color3.fromHex(r[3])
        p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
        if p.Name=="Pane" then p.Transparency=.68 end
        if p.Name=="Bell" then p.Transparency=.39 end
        if p.Name=="Glow" or p.Name=="Fleck" or p.Name=="Wick" then p.Material=Enum.Material.Neon end
        p.Parent=model
    end
    model.WorldPivot=cf()
    return model
end
-- There is just one of each ledge. Keep its rows, not a second set of instances.
function Kit.habitat(name,rows,parent)
    local m=build(name,rows)
    m.Parent=parent
    return m
end
local function copy(name)
    if not templates[name] then
        local rank=tonumber(name:match("^Cache(%d)$")) or (name=="Chest" and 0)
        templates[name]=build(name,rank and coffers.rows(rank) or nil)
    end
    return templates[name]:Clone()
end
function Kit.prop(name,parent)
    local m=spares[name] and table.remove(spares[name]) or nil
    m=m or copy(name)
    m.Parent=parent
    return m
end
Kit.chestLabels=coffers.labels
function Kit.coffer(rank)
    local chest=copy("Cache"..rank)
    local point=chest:FindFirstChild("Coffer")
    point:SetAttribute("Label",coffers.labels[rank])
    return chest
end
function Kit.openChest(chest)
    local point=chest:FindFirstChild("Coffer")
    point:RemoveTag("ShorePickup")
    local scale=chest:GetScale()
    local hinge=chest:GetPivot()*cf(0,1.66*scale,1.36*scale)
    local turn=hinge*CFrame.Angles(1.76,0,0)
    local tween=game:GetService("TweenService")
    local timing=TweenInfo.new(.44,Enum.EasingStyle.Back,Enum.EasingDirection.Out)
    for _,p in ipairs(chest:GetChildren()) do
        if p.Name:sub(1,3)=="Lid" then
            tween:Create(p,timing,{CFrame=turn*hinge:ToObjectSpace(p.CFrame)}):Play()
        elseif p.Name=="Treasure" then
            local glint=Instance.new("PointLight")
            glint.Range,glint.Brightness,glint.Color=9,0,p.Color
            glint.Parent=p
            tween:Create(glint,TweenInfo.new(.37,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,0,true),{Brightness=2}):Play()
        end
    end
    game:GetService("Debris"):AddItem(chest,3.2)
end
function Kit.recycle(model)
    local name=model.Name
    spares[name]=spares[name] or {}
    if #spares[name]>=4 then model:Destroy() return end
    model.Parent=nil
    table.insert(spares[name],model)
end
return Kit
