-- luau raft/art/shelf.luau > /tmp/shelf.tsv
local B=require("../src/Bathymetry")
local top,cx,cz=-1,0,0
for i=-48,48,2 do for j=-48,48,2 do
    local y,r,k,d,s=B.field(i*8,j*8)
    if s>.3 and r>.24 and k>.17 then
        local n,flora,score=0,0,0
        for u=i-3,i+3 do for w=j-2,j+2 do
            local a=B.sample(u,w)
            if a and math.abs(a.y-y)<6 then
                n+=1
                if a.kind=="Kelp" or a.kind=="Ribbon" then flora+=1 end
                if a.kind=="Fan" or a.kind=="Staghorn" or a.kind=="Flute" then score+=1 end
            end
        end end
        score+=math.min(flora,5)*1.27-math.abs(n-23)*.28
        if score>top then top,cx,cz=score,i,j end
    end
end end
local level=B.field(cx*8,cz*8)
for x=-72,72,2 do for z=-72,72,2 do
    local h,r,k,d=B.field(x+cx*8,z+cz*8)
    print("terrain",x,-z,h-level,r,k,d)
end end
for i=-7,6 do for j=-7,6 do
    local a=B.sample(i+cx,j+cz)
    if a then
        local x=(B.field(a.x+.5,a.z)-B.field(a.x-.5,a.z))
        local z=(B.field(a.x,a.z+.5)-B.field(a.x,a.z-.5))
        if 1/math.sqrt(1+x*x+z*z)>.72 then print(a.kind,a.x-cx*8,cz*8-a.z,a.y-level,a.scale,a.yaw,a.shade) end
    end
end end
