local Physics=game:GetService("PhysicsService")
local H=require(game.ReplicatedStorage.Movement.Hacking)
local V,CF,rgb=Vector3.new,CFrame.new,Color3.fromRGB
local dark,steel,edge,amber=rgb(31,37,43),rgb(78,88,93),rgb(142,150,144),rgb(242,170,56)
local function part(parent,name,size,at,color,solid)
    local p=Instance.new("Part")
    p.Name=name
    p.Anchored=true
    p.Size=size
    p.CFrame=at
    p.Color=color
    p.Material=Enum.Material.Metal
    p.CanCollide=solid==true
    p.CanTouch=false
    p.TopSurface=Enum.SurfaceType.Smooth
    p.BottomSurface=Enum.SurfaceType.Smooth
    p.Parent=parent
    return p
end
local function station(folder,id,base)
    local m=Instance.new("Model")
    m.Name="Terminal"..id
    local function piece(name,x,y,z,w,h,d,col,solid)
        return part(m,name,V(w,h,d),base*CF(x,y,z),col,solid)
    end
    local desk=piece("Desk",0,2.21,0,13.8,0.22,4,steel,true)
    m.PrimaryPart=desk
    m:SetAttribute("Origin",base)
    m:SetAttribute("Number",id)
    m:SetAttribute("Progress",0)
    m:SetAttribute("Users",0)
    m:SetAttribute("State","Ready")
    piece("Apron",0,1.91,1.84,13.7,0.38,0.25,dark,true)
    piece("Rack",0,1.06,-1.38,13.6,2.12,1.1,dark,true)
    for _,s in {-1,1} do
        piece("Frame",s*6.6,1.05,0,0.49,2.1,3.98,steel,true)
        piece("Trim",s*6.59,1.91,2,0.5,0.38,0.06,amber)
        piece("Cabinet",s*4.7,3.03,-1,2,1.42,1.7,dark,true)
        for j=1,4 do piece("Vent",s*4.7,2.66+j*0.19,-0.13,1.54,0.065,0.05,steel) end
        piece("Wire",s*3.2,2.46,-0.8,1.3,0.09,0.09,dark)
    end
    for slot=1,3 do
        local x=(slot-2)*H.SlotSpacing
        piece("Keyboard",x,2.36,1.42,3.63,0.08,0.97,dark)
        for row=0,2 do
            piece("Keys",x,2.42,1.12+row*0.26,3.34,0.055,0.17,edge)
        end
        piece("Space",x,2.42,1.86,1.24,0.055,0.14,edge)
        piece("Cable",x,2.35,0.39,0.085,0.06,1.14,dark)
        piece("Lamp"..slot,x,1.92,2,1.35,0.09,0.06,amber).Material=Enum.Material.Neon
    end
    piece("Foot",0,2.57,-1,2,0.5,1.5,edge)
    piece("Monitor",0,4.27,-1,5.3,3.08,1.45,dark,true)
    local screen=piece("Display",0,4.32,-0.253,4.94,2.59,0.06,rgb(17,60,105))
    screen.Material=Enum.Material.Neon
    local surface=Instance.new("SurfaceGui")
    surface.Name="Glass"
    surface.Face=Enum.NormalId.Back
    surface.CanvasSize=Vector2.new(510,270)
    surface.Parent=screen
    local label=Instance.new("TextLabel")
    label.Name="Output"
    label.Size=UDim2.fromScale(0.91,0.9)
    label.Position=UDim2.fromScale(0.05,0.05)
    label.BackgroundTransparency=1
    label.TextColor3=rgb(230,250,255)
    label.Font=Enum.Font.Code
    label.TextSize=26
    label.TextXAlignment=Enum.TextXAlignment.Left
    label.Text="BB  //  0"..id
    label.Parent=surface
    m.Parent=folder
    return m
end
return function()
    for _,name in {"Standing","LowBody","LowBeam","Clearance"} do Physics:RegisterCollisionGroup(name) end
    for _,a in {"Standing","LowBody"} do
        for _,b in {"Standing","LowBody"} do Physics:CollisionGroupSetCollidable(a,b,false) end
    end
    for _,name in {"Standing","LowBody","Default","Clearance"} do
        Physics:CollisionGroupSetCollidable("Clearance",name,false)
    end
    Physics:CollisionGroupSetCollidable("LowBody","LowBeam",false)
    local folder=Instance.new("Folder")
    folder.Name="TestFloor"
    local floor=part(folder,"Baseplate",V(512,16,512),CF(0,-8,0),rgb(163,162,165),true)
    floor.Material=Enum.Material.Plastic
    floor.TopSurface=Enum.SurfaceType.Studs
    local spawn=Instance.new("SpawnLocation")
    spawn.Name="Spawn"
    spawn.Size=V(12,0.2,12)
    spawn.Position=V(0,0.1,0)
    spawn.Anchored=true
    spawn.Neutral=true
    spawn.Duration=0
    spawn.Parent=folder
    local list={}
    for i=1,H.Count do
        local angle=(i-1)*2*math.pi/H.Count
        list[i]=station(folder,i,CFrame.Angles(0,angle,0)*CF(0,0,-34))
    end
    folder:SetAttribute("Completed",0)
    folder.Parent=workspace
    return folder,list
end
