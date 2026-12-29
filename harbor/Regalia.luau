local data=require(script.Parent:WaitForChild("RegaliaData"))
local C=Color3.fromHex
local finishes={
    {Paint="148D8C",Highlight="42E6D1",Wood="CB8049"},
    {Paint="D84538",Highlight="FF9864",Wood="9D543A"},
    {Paint="4748A7",Highlight="AA99FF",Wood="70515A"},
}
local base={Teak="844625",Oak="C78047",Brass="F9BC44",Line="E7B975",Ink="102A43",Ivory="FFF0CF",
    Coral="DF5444",Glass="BCFFFF",Thread="D6BC96"}
local material={Teak="Wood",Oak="Wood",Brass="Metal",Glass="Neon",Line="Fabric",Thread="Fabric",Ivory="Fabric",Paint="Fabric"}
local R={}
function R.attach(key,parent,frame,index)
    local model=Instance.new("Model")
    model.Name=key
    local finish=finishes[index or 1]
    for _,a in ipairs(data[key]) do
        local part=Instance.new("Part")
        part.Name=a[1]
        part.Size=Vector3.new(a[5],a[6],a[7])
        local rel=frame*CFrame.new(a[2],a[3],a[4])*CFrame.Angles(0,0,a[8])
        part.Anchored=key=="Rig"
        part.Massless,part.CanTouch,part.CanQuery,part.CanCollide=true,false,false,false
        part.CastShadow=false
        part.Material=Enum.Material[material[a[1]] or "SmoothPlastic"]
        part.Color=C(finish[a[1]] or base[a[1]])
        part.CFrame=part.Anchored and rel or parent.CFrame*rel
        if not part.Anchored then
            local weld=Instance.new("Weld")
            weld.Part0,weld.Part1,weld.C0=parent,part,rel
            weld.Parent=part
        end
        part.Parent=model
    end
    model.Parent=parent
    return model
end
function R.hull(hull)
    local trim,planks=hull:WaitForChild("Beams"),hull:WaitForChild("Planks")
    local original={}
    local function remember(piece)
        if piece.Name=="Teak trim" or piece.Name:match("^Plank_") then
            original[piece]={piece.Color,piece.Material}
        end
    end
    for _,group in ipairs({trim,planks}) do
        for _,piece in ipairs(group:GetChildren()) do remember(piece) end
    end
    local rig
    local function paint()
        local index=hull:GetAttribute("CrewFinish")
        local style=finishes[index]
        if rig then rig:Destroy() rig=nil end
        for piece,old in pairs(original) do
            if not style then piece.Color,piece.Material=old[1],old[2]
            elseif piece.Name=="Teak trim" then piece.Color=C(style.Paint)
            else
                piece.Color=old[1]:Lerp(C(style.Wood),.68)
                piece.Material=Enum.Material.Wood
            end
        end
        if style then
            rig=R.attach("Rig",hull,hull:GetPivot()*CFrame.new(6.9,1.35,6.9),index)
        end
    end
    hull:GetAttributeChangedSignal("CrewFinish"):Connect(paint)
    paint()
end
return R
