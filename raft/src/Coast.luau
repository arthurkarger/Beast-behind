-- Shared arrival math. The solid island never translates. A local optical
-- projection represents the remaining sea distance in the raft's frame.
local C={}
function C.approach(left,duration)
    local ramp=math.min(10,duration*.4)
    if left<=0 then return 0,0 end
    left=math.min(left,duration)
    local speed=142/(duration-ramp*.5)
    if left>=ramp then return speed*(left-ramp*.5),1 end
    return speed*left*left/(2*ramp),left/ramp
end
-- Match a Blender shoreline prism in its own axes, including the diagonal edge.
function C.height(rows,x,z)
    local h
    for _,r in ipairs(rows) do
        local a,b=x-r[4],z-r[6]
        if r[2]=="wedge" then
            local u,v=a*r[11]/r[8],b*r[18]/r[9]
            if math.abs(u)<=.50001 and math.abs(v)<=.50001 and u<=v+.00001 then
                h=math.max(h or 0,r[5]+r[7]*.5)
            end
        elseif math.abs(a)<=r[7]*.5 and math.abs(b)<=r[9]*.5 then
            h=math.max(h or 0,r[5]+r[8]*.5)
        end
    end
    return h
end
function C.berth(B,layout)
    local edge,along=8,0
    for _,q in pairs(layout.tile) do
        if q.h==0 then
            local x,_,z=B.xyz(q)
            if x+4>edge or (x+4==edge and math.abs(z)<math.abs(along)) then edge,along=x+4,z end
        end
    end
    return edge+9,along
end
return C
