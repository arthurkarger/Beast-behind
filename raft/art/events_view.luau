-- Capture actual transforms from the headless scene used by tests/events.lua.
local function record(kind,parts,j)
    for _,p in ipairs(parts) do
        local alpha=p.Transparency or 0
        if p.ClassName~="Part" or alpha>.99 then continue end
        local f=p.CFrame
        local a,b,c=f.x,f.y,f.z
        local pos,d=f.Position,p.Size
        local tag=p.Material=="Neon" and "Glow" or p.Name
        print(kind,j,alpha,tag,p.Shape or "box",p.Color,pos.X,pos.Y,pos.Z,d.X,d.Y,d.Z,
            a.X,b.X,c.X,a.Y,b.Y,c.Y,a.Z,b.Z,c.Z)
    end
end
local map=dofile("src/Caldera.luau")
for _,group in ipairs({map.land,map.art}) do
    for _,r in ipairs(group) do print("volcano",-1,0,table.unpack(r)) end
end
for _,r in ipairs(dofile("src/SalvageKit.luau").Sunbrand) do print("sabre",-1,0,table.unpack(r)) end
