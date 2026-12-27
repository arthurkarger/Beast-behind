-- One Blender export drives world props, equipment and inventory renders.
local forms=require(script.Parent:WaitForChild("Forms"))
local Kit={}
local cf,v=CFrame.new,Vector3.new
local templates,spares={},{}
local function build(name)
    local model=Instance.new("Model")
    model.Name=name
    for _,r in ipairs(forms[name]) do
        local p=Instance.new("Part")
        p.Name=r[1]
        if r[2]=="tube" then p.Shape=Enum.PartType.Cylinder end
        p.Material=r[2]=="stud" and Enum.Material.Plastic or Enum.Material.SmoothPlastic
        p.TopSurface=r[2]=="stud" and Enum.SurfaceType.Studs or Enum.SurfaceType.Smooth
        p.BottomSurface=Enum.SurfaceType.Smooth
        p.Size=v(r[7],r[8],r[9])
        p.CFrame=cf(r[4],r[5],r[6],table.unpack(r,10,18))
        p.Color=Color3.fromHex(r[3])
        p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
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
function Kit.icon(frame,key)
    local model
    if key=="Hook" then
        model=copy("Grip")
        local hook=copy("Hook")
        hook:PivotTo(cf(0,.62,0))
        hook.Parent=model
        model:PivotTo(CFrame.Angles(0,0,math.rad(-33)))
    else
        model=copy(key.."1")
        model:PivotTo(CFrame.Angles(0,math.rad(30),0))
    end
    local box,size=model:GetBoundingBox()
    local cam=Instance.new("Camera")
    cam.FieldOfView=34
    local direction=key=="Hook" and v(.22,.24,1) or v(.15,1.12,1)
    cam.CFrame=CFrame.lookAt(box.Position+direction.Unit*(size.Magnitude*1.64),box.Position)
    cam.Parent=frame
    frame.Ambient=Color3.fromRGB(196,207,225)
    frame.LightDirection=v(-1,-2,-1)
    frame.CurrentCamera=cam
    model.Parent=frame
end
return Kit
