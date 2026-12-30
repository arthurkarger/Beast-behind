-- Each client builds the same cosmetic rig from three server-owned slot IDs.
-- Only local, massless parts follow the existing R6 animation joints.
local kit=require(script.Parent:WaitForChild("ArmorKit"))
local A={}
local cf,rot,v,hex=CFrame.new,CFrame.Angles,Vector3.new,Color3.fromHex
local function inlay(part,pattern)
    for _,face in ipairs({Enum.NormalId.Front,Enum.NormalId.Back}) do
        local gui=Instance.new("SurfaceGui")
        gui.Name="Inlay"
        gui.Face=face
        gui.CanvasSize=Vector2.new(512,256)
        gui.LightInfluence=.88
        gui.MaxDistance=52
        gui.Active=false
        for _,r in ipairs(pattern) do
            local f=Instance.new("Frame")
            f.AnchorPoint=Vector2.new(.5,.5)
            f.Position=UDim2.fromScale(r[1]/1000,r[2]/1000)
            f.Size=UDim2.fromScale(r[3]/1000,r[4]/1000)
            f.Rotation=r[5]
            f.BackgroundColor3=hex(r[6])
            f.BackgroundTransparency=.1
            f.BorderSizePixel=0
            f.Parent=gui
        end
        gui.Parent=part
    end
end
-- Pivot offsets are authored for the six R6 parts. Some universes supply
-- segmented limbs instead. Split those at the elbow, waist and knee.
local classic={"Head","Torso","Left Arm","Right Arm","Left Leg","Right Leg"}
local segmented={"Head","UpperTorso","LowerTorso","LeftUpperArm","LeftLowerArm","RightUpperArm",
    "RightLowerArm","LeftUpperLeg","LeftLowerLeg","RightUpperLeg","RightLowerLeg","LeftFoot","RightFoot"}
local function bind(ch,row)
    local bone,y=row[1],row[7]
    local limb=ch:FindFirstChild(bone)
    if limb then return limb,y,1,1,1 end
    local side=bone:match("^%a+")
    local joint,center,w,h,depth
    if bone=="Torso" then
        if y<-.44 then joint,center,h="LowerTorso",-.75,.5
        else joint,center,h="UpperTorso",.25,1.6 end
        w,depth=2,1
    elseif bone:find("Arm") then
        joint,center=side..(y<0 and "LowerArm" or "UpperArm"),y<0 and -.47 or .48
        w,h,depth=1,1,1
    elseif row[2]=="Toe" or row[2]=="Sabaton" then
        joint,center,w,h,depth=side.."Foot",-.8,1,.4,1
    else
        joint,center=side..(y>.26 and "UpperLeg" or "LowerLeg"),y>.26 and .55 or -.23
        w,h,depth=1,1.05,1
    end
    limb=ch:FindFirstChild(joint)
    if not limb then return end
    local size=limb.Size
    local sy=math.clamp(size.Y/h,.75,1.3)
    return limb,(y-center)*sy,math.clamp(size.X/w,.82,1.3),sy,math.clamp(size.Z/depth,.84,1.35)
end
local function piece(ch,key,preview)
    local model=Instance.new("Model")
    model.Name=key
    for _,r in ipairs(kit.parts[key]) do
        local limb,y,sx,sy,sz=bind(ch,r)
        if limb then
            local p=Instance.new(r[3]=="wedge" and "WedgePart" or "Part")
            p.Name=r[2]
            p.Material=Enum.Material[r[4]]
            p.Color=hex(r[5])
            p.Size=v(r[9]*sx,r[10]*sy,r[11]*sz)
            p.TopSurface,p.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
            p.Massless,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
            p.CastShadow=false
            local off=cf(r[6]*sx,y,r[8]*sz)*rot(math.rad(r[12]),math.rad(r[13]),math.rad(r[14]))
            p.CFrame=limb.CFrame*off
            if preview then
                p.Anchored=true
                -- ViewportFrames omit SurfaceGuis. Project the same strokes
                -- onto the visible front face only while this page is open.
                for j,stroke in ipairs(kit.prints[r[15]] or {}) do
                    local mark=Instance.new("Part")
                    mark.Name="Engraving"
                    mark.Anchored,mark.CanCollide=true,false
                    mark.Color=hex(stroke[6])
                    mark.Size=v(stroke[3]*p.Size.X/1000,stroke[4]*p.Size.Y/1000,.006)
                    mark.CFrame=p.CFrame*cf((stroke[1]/1000-.5)*p.Size.X,(.5-stroke[2]/1000)*p.Size.Y,
                        -.5*p.Size.Z-.004-j*.0002)*rot(0,0,-math.rad(stroke[5]))
                    mark.Parent=model
                end
            else
                if kit.prints[r[15]] then inlay(p,kit.prints[r[15]]) end
                local weld=Instance.new("Weld")
                weld.Part0,weld.Part1,weld.C0=limb,p,off
                weld.Parent=p
            end
            p.Parent=model
        end
    end
    model.Parent=ch
    return model
end
function A.preview(frame,set)
    local rig=Instance.new("Model")
    rig.Name="R6"
    for _,d in ipairs({{"Head",0,1.5,1.12,1.1},{"Torso",0,0,2,2},{"Left Arm",-1.5,0,1,2},
        {"Right Arm",1.5,0,1,2},{"Left Leg",-.5,-2,1,2},{"Right Leg",.5,-2,1,2}}) do
        local p=Instance.new("Part")
        p.Anchored,p.Name=true,d[1]
        p.Size,p.Position=v(d[4],d[5],1),v(d[2],d[3],0)
        p.Color=hex("19304B")
        p.Parent=rig
    end
    for _,row in ipairs(set) do piece(rig,row[1],true) end
    rig.Parent=frame
    return rig
end
function A.watch(players)
    local function bind(p)
        local current,hidden={},{}
        local active
        local function update()
            local ch=p.Character
            if not ch or ch~=active then return end
            local bones=ch:FindFirstChild("Torso") and classic or segmented
            for _,name in ipairs(bones) do
                if not ch:FindFirstChild(name) then return end
            end
            local slots=string.split(p:GetAttribute("Outfit") or "||","|")
            for i=1,3 do
                local old=current[i]
                if old and (old.Name~=slots[i] or old.Parent~=ch) then
                    old:Destroy()
                    current[i]=nil
                end
                if not current[i] and kit.parts[slots[i]] then current[i]=piece(ch,slots[i]) end
            end
            for _,accessory in ipairs(ch:GetChildren()) do
                if not accessory:IsA("Accessory") then continue end
                local h=accessory:FindFirstChild("Handle")
                if not h then continue end
                local covered=current[1] and (h:FindFirstChild("HatAttachment") or h:FindFirstChild("HairAttachment"))
                    or current[2] and (h:FindFirstChild("BodyFrontAttachment") or h:FindFirstChild("BodyBackAttachment"))
                    or current[3] and h:FindFirstChild("WaistCenterAttachment")
                if covered and hidden[h]==nil then
                    hidden[h]=h.Transparency
                    h.Transparency=1
                elseif not covered and hidden[h]~=nil then
                    h.Transparency,hidden[h]=hidden[h],nil
                end
            end
        end
        local function spawn(ch)
            if ch~=p.Character or active==ch then return end
            current,hidden,active={},setmetatable({},{__mode="k"}),ch
            ch.ChildAdded:Connect(function(a)
                if ch~=active then return end
                if a:IsA("Accessory") or a:IsA("BasePart") then task.defer(update) end
            end)
            if ch.ChildRemoved then
                ch.ChildRemoved:Connect(function(a)
                    if ch~=active or not a:IsA("BasePart") then return end
                    for _,model in pairs(current) do model:Destroy() end
                    table.clear(current)
                    task.defer(update)
                end)
            end
            update()
        end
        p.CharacterAdded:Connect(spawn)
        p:GetAttributeChangedSignal("Outfit"):Connect(update)
        if p.Character then task.spawn(spawn,p.Character) end
    end
    players.PlayerAdded:Connect(bind)
    for _,p in ipairs(players:GetPlayers()) do bind(p) end
end
return A
