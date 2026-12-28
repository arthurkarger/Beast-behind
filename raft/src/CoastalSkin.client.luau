-- Optional high-detail Blender mesh. The solid native terrain stays visible on
-- clients without Mesh & Image APIs or without enough editable asset memory.
local asset=game:GetService("AssetService")
local tags=game:GetService("CollectionService")
local shapes=require(game:GetService("ReplicatedStorage"):WaitForChild("CoastalUV"))
local palette={"F4D69B","BCC974","83C855","61AB56","899399","96B761"}
local atlas,unavailable
local function texture()
    if atlas then return atlas end
    local size=Vector2.new(384,256)
    local img=assert(asset:CreateEditableImage({Size=size}))
    local pixels=buffer.create(384*256*4)
    local colors={}
    for i,hex in ipairs(palette) do colors[i]=Color3.fromHex(hex) end
    local function byte(s) return math.clamp(math.floor(255*s+.5),0,255) end
    for y=0,255 do
        for x=0,383 do
            local i=math.floor(x/128)+3*math.floor(y/128)+1
            local col=colors[i]
            local n=math.noise(x*.051,y*.058,i*.6)
            local band=math.noise(x*.14,(y+n*11)*.48,i*.31)
            local shade=1+math.floor(n*4+.5)*.047+(band>.31 and .077 or band<-.37 and -.094 or 0)
            if i==5 then shade=shade+math.floor(math.noise(x*.04,y*.33,1.9)*3)*.055 end
            local at=(y*384+x)*4
            buffer.writeu8(pixels,at,byte(col.R*shade))
            buffer.writeu8(pixels,at+1,byte(col.G*shade))
            buffer.writeu8(pixels,at+2,byte(col.B*shade))
            buffer.writeu8(pixels,at+3,255)
        end
        if y%32==31 then task.wait() end
    end
    img:WritePixelsBuffer(Vector2.zero,size,pixels)
    atlas=img
    return atlas
end
local function skin(land)
    if unavailable or not land.Parent then return end
    local rows=shapes[land:GetAttribute("CoastName")]
    if not rows then return end
    local mesh,part
    local ok,problem=pcall(function()
        local image=texture()
        mesh=assert(asset:CreateEditableMesh())
        local low,high=Vector3.new(200,200,200),Vector3.new(-200,-200,-200)
        for _,row in ipairs(rows) do
            local ids,uv={},{}
            for j=1,15,5 do
                local pos=Vector3.new(row[j],row[j+1],row[j+2])
                low,high=low:Min(pos),high:Max(pos)
                table.insert(ids,mesh:AddVertex(pos))
                table.insert(uv,mesh:AddUV(Vector2.new(row[j+3],row[j+4])))
            end
            mesh:SetFaceUVs(mesh:AddTriangle(ids[1],ids[2],ids[3]),uv)
        end
        part=asset:CreateMeshPartAsync(Content.fromObject(mesh))
        part.Name="Coastal grain"
        part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery=true,false,false,false
        part.TextureContent=Content.fromObject(image)
        part.Color=Color3.new(1,1,1)
        part.Material=Enum.Material.SmoothPlastic
        part.CFrame=CFrame.new(land:GetAttribute("Center")+(low+high)*.5+Vector3.new(0,.026,0))
        if not land.Parent then part:Destroy() mesh:Destroy() return end
        part.Parent=land
        land.Destroying:Connect(function() mesh:Destroy() end)
    end)
    if not ok then
        if part then part:Destroy() end
        if mesh then mesh:Destroy() end
        unavailable=true
        warn("DON'T SINK! • usando a costa com materiais nativos",problem)
    end
end
local function added(land)
    task.spawn(skin,land)
end
tags:GetInstanceAddedSignal("IslandSurface"):Connect(added)
for _,land in ipairs(tags:GetTagged("IslandSurface")) do added(land) end
