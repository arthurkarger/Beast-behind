-- Training hall. Negative Z is the approach direction from spawn.
local Physics = game:GetService("PhysicsService")
local Collection = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local V, CF, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local steel, wall, ink = rgb(63,75,82), rgb(153,163,165), rgb(32,43,48)
local amber, mint = rgb(254,174,65), rgb(95,228,197)
local hall = Instance.new("Model")
hall.Name = "Oficina"

local function block(name,size,at,color,material)
    local p=Instance.new("Part")
    p.Name=name
    p.Size=size
    p.CFrame=typeof(at)=="Vector3" and CF(at) or at
    p.Anchored=true
    p.Color=color
    p.Material=material or Enum.Material.Concrete
    p.TopSurface=Enum.SurfaceType.Smooth
    p.Parent=hall
    return p
end

local function trim(size,at,color)
    local p=block("Faixa",size,at,color,Enum.Material.SmoothPlastic)
    p.CanCollide=false
    p.CanTouch=false
    p.CanQuery=false
    return p
end

local function sign(at,label,tint,width)
    local plate=block("Setor",V(width or 15,2.2,0.16),at,ink,Enum.Material.Metal)
    for _,face in {Enum.NormalId.Back,Enum.NormalId.Front} do
        local gui=Instance.new("SurfaceGui")
        gui.Face=face
        gui.CanvasSize=Vector2.new(720,100)
        gui.LightInfluence=0.15
        gui.MaxDistance=95
        gui.Parent=plate
        local text=Instance.new("TextLabel")
        text.Size=UDim2.fromScale(1,1)
        text.Font=Enum.Font.GothamBold
        text.BackgroundTransparency=1
        text.TextColor3=tint
        text.TextSize=64
        text.Text=label
        text.Parent=gui
    end
end

local function vault(x,z,window,h)
    local bar=block("Travessia",V(10,h,1),V(x,h/2,z),steel,Enum.Material.Metal)
    bar:SetAttribute("Window",window)
    Collection:AddTag(bar,"VaultRail")
    trim(V(10.1,0.25,1.06),V(x,h-0.1,z),mint)
    if window then
        for _,side in {-1,1} do
            block("Moldura",V(6,13,1),V(x+8*side,6.5,z),wall)
        end
        block("Verga",V(10,2,1),V(x,12,z),wall)
        sign(V(x,12,z+0.59),"JANELA",mint,9)
    end
    for _,side in {-1,1} do
        trim(V(8,0.03,0.28),V(x,0.02,z+side*4.8),mint)
    end
end

local function passage(x,z,depth,title)
    for _,side in {-1,1} do
        block("Suporte",V(1.5,8,depth),V(x+5*side,4,z),steel)
        trim(V(0.22,0.04,depth+14),V(x+3.8*side,0.02,z),amber)
    end
    local roof=block("Passagem",V(8.5,4.2,depth),V(x,5.9,z),wall)
    roof.CollisionGroup="LowBeam"
    sign(V(x,6.3,z+depth/2+0.1),title,amber,10)
    for _,side in {-1,1} do
        trim(V(8.6,0.3,0.12),V(x,4,z+side*(depth/2+0.06)),amber)
    end
end

local function ramp(x,z,h)
    local length=17
    local angle=math.atan(h/length)
    local slope=CF(x,h/2,z)*CFrame.Angles(angle,0,0)
    block("Rampa",V(11,0.8,math.sqrt(length^2+h^2)),slope*CF(0,-0.4,0),steel)
    block("Plataforma",V(11,h,10),V(x,h/2,z-length/2-5),wall)
    for _,side in {-1,1} do
        trim(V(0.22,0.04,math.sqrt(length^2+h^2)),slope*CF(side*5,0.025,0),amber)
    end
    trim(V(11,0.04,0.45),V(x,h+0.025,z-length/2-9.7),amber)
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
    block("Piso",V(144,2,120),V(0,-1,0),rgb(93,104,108))
    for _,side in {-1,1} do
        block("Perímetro",V(144,18,1),V(0,9,side*59.5),wall)
        block("Perímetro",V(1,18,118),V(side*71.5,9,0),wall)
        for x=-60,60,20 do
            block("Coluna",V(1.4,18,1.1),V(x,9,side*58.5),steel,Enum.Material.Metal)
            local lamp=trim(V(12,0.45,0.5),V(x,14,side*58),rgb(244,248,239))
            lamp.Material=Enum.Material.Neon
        end
    end
    for z=-50,50,10 do
        trim(V(0.25,0.03,5),V(-15,0.02,z),mint)
        trim(V(0.25,0.03,5),V(15,0.02,z),mint)
    end
    vault(0,14,true,2.75)
    vault(0,-5,false,2.1)
    vault(0,-24,true,3.1)
    vault(0,-43,false,2.55)
    vault(-42,-35,true,2.45)
    passage(-52,13,15,"AGACHAR")
    vault(-30,13,false,1.85)
    ramp(33,22,5)
    ramp(53,22,10)
    sign(V(42,11,58.8),"QUEDAS",amber)
    sign(V(0,10,-58.8),"BEAST BEHIND   /   TREINO",mint,28)
    -- Staggered partitions leave two loops, with exits at both ends.
    for _,w in {{25,-29,1,34},{38,-18,1,31},{52,-33,1,34},{45,-48,15,1},
        {60,-17,15,1},{-24,-23,1,24},{-58,-16,19,1},{-34,38,23,1}} do
        block("Divisória",V(w[3],10,w[4]),V(w[1],5,w[2]),wall)
        trim(V(w[3]+0.05,0.45,w[4]+0.05),V(w[1],3.4,w[2]),steel)
    end
    Lighting.ClockTime=14
    Lighting.Brightness=2
    Lighting.OutdoorAmbient=rgb(145,152,163)
    Lighting.Ambient=rgb(111,120,133)
    hall.Parent=workspace
    return hall
end
