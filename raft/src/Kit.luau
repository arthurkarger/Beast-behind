-- Blender models for world props and equipment. Icons use their own 2D layers.
local forms=require(script.Parent:WaitForChild("Forms"))
local reef=require(script.Parent:WaitForChild("ReefKit"))
local structures=require(script.Parent:WaitForChild("Structures"))
local coast=require(script.Parent:WaitForChild("IslandForms"))
local angling=require(script.Parent:WaitForChild("AnglingModels"))
local species=require(script.Parent:WaitForChild("Scavenge")).species
local Kit={}
local cf,v=CFrame.new,Vector3.new
local templates,spares={},{}
local function build(name)
    local model=Instance.new("Model")
    model.Name=name
    for _,r in ipairs(species[name] and angling.fish(species[name]) or angling[name] or forms[name] or structures[name] or reef[name] or coast[name]) do
        local p=Instance.new(r[2]=="wedge" and "WedgePart" or "Part")
        p.Name=r[1]
        if r[2]=="tube" then p.Shape=Enum.PartType.Cylinder end
        p.Material=r[2]=="stud" and Enum.Material.Plastic or Enum.Material.SmoothPlastic
        p.TopSurface=r[2]=="stud" and Enum.SurfaceType.Studs or Enum.SurfaceType.Smooth
        p.BottomSurface=Enum.SurfaceType.Smooth
        p.Size=v(r[7],r[8],r[9])
        p.CFrame=cf(r[4],r[5],r[6],table.unpack(r,10,18))
        p.Color=Color3.fromHex(r[3])
        p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
        if p.Name=="Pane" then p.Transparency=.68 end
        if p.Name=="Bell" then p.Transparency=.26 end
        if p.Name=="Glow" or p.Name=="Wick" then p.Material=Enum.Material.Neon end
        p.Parent=model
    end
    model.WorldPivot=cf()
    return model
end
local function copy(name)
    if not templates[name] then templates[name]=build(name) end
    return templates[name]:Clone()
end
function Kit.prop(name,parent)
    local m=spares[name] and table.remove(spares[name]) or nil
    m=m or copy(name)
    m.Parent=parent
    return m
end
function Kit.recycle(model)
    local name=model.Name
    spares[name]=spares[name] or {}
    if #spares[name]>=4 then model:Destroy() return end
    model.Parent=nil
    table.insert(spares[name],model)
end
return Kit
