-- Pure channel sampler. The offline viewer calls the same functions.
local Rig={}
function Rig.sample(clip,t,out)
    local keys=clip.keys
    t=clip.loop and t%1 or math.clamp(t,0,1)
    local i=1
    while i<#keys-1 and keys[i+1][1]<t do i+=1 end
    local a,b=keys[i],keys[i+1]
    local prev=keys[i-1] or (clip.loop and keys[#keys-1] or a)
    local nextKey=keys[i+2] or (clip.loop and keys[2] or b)
    local u=(t-a[1])/(b[1]-a[1])
    local v=1-u
    for j=2,17 do
        -- Clamped Hermite tangents prevent overshoot at contact/extrema.
        local d=b[j]-a[j]
        local l,r=a[j]-prev[j],nextKey[j]-b[j]
        local m=l*d>0 and 2*l*d/(l+d) or 0
        local n=r*d>0 and 2*r*d/(r+d) or 0
        out[j]=a[j]+u*u*(3-2*u)*d+u*v*(v*m-u*n)
    end
end
function Rig.blend(out,other,w)
    for j=2,17 do out[j]+=(other[j]-out[j])*w end
end
function Rig.mirror(out)
    for j=9,15,2 do out[j],out[j+1]=out[j+1],out[j] end
    out[3],out[4],out[8],out[17]=-out[3],-out[4],-out[8],-out[17]
end
-- R6 leg centers in root space. Bound the upper rear corners against
-- the back of the shirt while the hip descends. Keep the lower edge clear.
function Rig.leg(row,side,air,low)
    local i=side==1 and 13 or 14
    local angle=math.rad(row[i])
    local c,s=math.cos(angle),math.sin(angle)
    local pitch,yaw,roll=math.rad(row[2]),math.rad(row[3]),math.rad(row[4])
    local cp,sp,cy,sy=math.cos(pitch),math.sin(pitch),math.cos(yaw),math.sin(yaw)
    local sr,cr=math.sin(roll),math.cos(roll)
    local x=0.51*side+row[17]*0.65
    local waistY=row[5]-cp*cr+sp*sy*sr
    local z=row[6]-sp*cr-cp*sy*sr
    local floorY=c+0.5*math.abs(s)-3
    local y=floorY+row[i+2]
    if air then y=waistY-c+row[i+2] end
    if low then
        local by,bz=-sp*cy,cp*cy
        local inset=0.425-0.5*(math.abs(sy)+math.abs(bz*c-by*s))
            -sy*(x-row[17])-by*(y+c-waistY)
        z+=math.min(0,inset/math.max(.35,bz))
    end
    return x,y,z-s,angle
end
return Rig
