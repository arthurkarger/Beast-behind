-- Clips are sampled in Blender in model space. Pool by species and LOD, with
-- a global cap so a long swim across many habitats cannot fill every bucket.
local data=require(script.Parent:WaitForChild("PelagicKit"))
local Art={spares=0,live=0}
local cache,pools={},{}
local cf,v=CFrame.new,Vector3.new
-- Share four UV meshes and one atlas across all near LODs. The native material
-- and coloured markings remain available on memory-limited / restricted clients.
local skins={}
local function import()
    local assets=game:GetService("AssetService")
    local src=require(script.Parent:WaitForChild("Washes"))
    local size=Vector2.new(64,64)
    local image=assert(assets:CreateEditableImage({Size=size}))
    local bytes=buffer.create(64*64*4)
    for i,x in ipairs(src.pixels) do
        buffer.writeu32(bytes,4*(i-1),4278190080+65793*x)
    end
    image:WritePixelsBuffer(Vector2.zero,size,bytes)
    skins.atlas=image
    for name,source in pairs(src.unit) do
        local mesh=assert(assets:CreateEditableMesh())
        local verts={}
        for j,p in ipairs(source[1]) do verts[j]=mesh:AddVertex(v(table.unpack(p))) end
        for i,f in ipairs(source[2]) do
            local id=mesh:AddTriangle(verts[f[1]],verts[f[2]],verts[f[3]])
            mesh:SetFaceUVs(id,{mesh:AddUV(Vector2.new(f[4],f[5])),mesh:AddUV(Vector2.new(f[6],f[7])),mesh:AddUV(Vector2.new(f[8],f[9]))})
            if i%90==0 then task.wait() end
        end
        local part=assets:CreateMeshPartAsync(Content.fromObject(mesh),{CollisionFidelity=Enum.CollisionFidelity.Box})
        part.TextureContent=Content.fromObject(image)
        skins[name]={mesh=mesh,part=part}
    end
    Art.textured=true
end
task.defer(function()
    local ok=pcall(import)
    if not ok then Art.textured=false end
end)

local function template(name)
    if cache[name] then return cache[name] end
    local kit=data[name]
    for _,pose in ipairs(kit.poses) do
        for i,m in ipairs(pose) do pose[i]=cf(table.unpack(m)) end
    end
    cache[name]=kit
    return kit
end
function Art.get(name,level,parent,scale,variation)
    local key=name..level..(Art.textured and level==2 and "uv" or "")
    local pool=pools[key] or {}
    pools[key]=pool
    local thing=table.remove(pool)
    if thing then Art.spares-=1
    else
        local kit=template(name)
        local folder=Instance.new("Folder")
        folder.Name=name
        thing={folder=folder,poses=kit.poses,links={},pool=pool,frame={}}
        for _,row in ipairs(kit.parts) do
            if row[20]<=level then
                local kind=row[2]
                local skin=level==2 and Art.textured and skins[kind]
                local p=skin and skin.part:Clone() or Instance.new(kind=="wedge" and "WedgePart" or "Part")
                p.Name=row[1]
                if not skin and kind=="oval" then
                    local mesh=Instance.new("SpecialMesh")
                    mesh.MeshType=Enum.MeshType.Sphere
                    mesh.Parent=p
                elseif not skin and kind=="tube" then p.Shape=Enum.PartType.Cylinder end
                p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
                p.Material=Enum.Material[row[1]]
                p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
                p.Parent=folder
                local m=cf(row[4],row[5],row[6],table.unpack(row,10,18))
                table.insert(thing.links,{part=p,base=m,dim=v(row[7],row[8],row[9]),bone=row[19],tone=Color3.fromHex(row[3])})
            end
        end
    end
    thing.scale=scale
    thing.folder.Parent=parent
    for _,link in ipairs(thing.links) do
        link.offset=link.base.Rotation+link.base.Position*scale
        link.part.Size=link.dim*scale
        local f=variation or .5
        link.part.Color=link.tone:Lerp(f>.5 and Color3.fromRGB(227,198,121) or Color3.fromRGB(12,67,108),math.abs(f-.5)*.37)
    end
    Art.live+=1
    return thing
end
function Art.free(thing)
    thing.folder.Parent=nil
    if #thing.pool<5 and Art.spares<28 then
        Art.spares+=1
        table.insert(thing.pool,thing)
    else thing.folder:Destroy() end
    Art.live-=1
end
local parts,frames={},{}
function Art.pose(thing,base,cycle,effort)
    local bank,pose=thing.poses,thing.frame
    if #bank>0 then
        local index=cycle%1*#bank
        local i=math.floor(index)
        for j,a in ipairs(bank[i+1]) do
            local d=a:Lerp(bank[(i+1)%#bank+1][j],index-i)
            if effort then d=CFrame.identity:Lerp(d,effort) end
            pose[j]=base*(d.Rotation+d.Position*thing.scale)
        end
    end
    for _,link in ipairs(thing.links) do
        parts[#parts+1]=link.part
        frames[#frames+1]=(pose[link.bone] or base)*link.offset
    end
end
function Art.flush()
    if #parts==0 then return end
    workspace:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged)
    table.clear(parts)
    table.clear(frames)
end
return Art
