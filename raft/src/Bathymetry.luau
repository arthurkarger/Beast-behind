-- World coordinates never change with the observer or the raft. No RNG cursor.
local B={size=64,bottom=-132,top=-8}
local noise,abs,max,min,floor,clamp=math.noise,math.abs,math.max,math.min,math.floor,math.clamp
local function fade(u)
    u=clamp(u,0,1)
    return u*u*(3-2*u)
end
local function hash(i,j,n)
    local a=bit32.bxor((i*32371+j*11939+n*971)%2147483647,(i*719-j*11071+n*5113)%2147483647)
    a=bit32.bxor(a,bit32.rshift(a,16))*40503%4294967296
    a=bit32.bxor(a,bit32.rshift(a,13))*48271%4294967296
    return bit32.bxor(a,bit32.rshift(a,16))/4294967296
end
B.hash=hash
-- Keep a shallow shelf under the moving dive banks and original wreck. The
-- outside of the shelf meanders so its slope does not trace the sailing course.
function B.field(x,z)
    local d=math.sqrt(x*x+max(0,z-8,-142-z)^2)
    local shelf=fade((d-48)/(85+31*noise(x/62,z/62,1.72)))
    local ridges=noise(x/58,z/58,18.3)
    local basin=fade(.43+1.27*noise(x/170,z/170,42.81))
    local cut=fade(1-abs(noise(x/98,z/98,7.6))*5.1)
    local relief=noise(x/22,z/22,8.43)
    local depth=clamp(33+46*basin+19*cut+19*ridges+4.1*relief,21,105)
    local deep=fade((depth-60)/24)*shelf
    local kelp=fade(.27+1.56*noise(x/91,z/91,27.6))*(1-deep)
    local reef=fade(.5-1.55*ridges+.32*relief)*(1-deep-kelp)
    return -16-(depth-16)*shelf,reef,kelp,deep,shelf
end
-- Limestone galleries: a sinuous flooded tube opens into the next downslope.
-- The continuous field is evaluated at voxel centres, including across seams.
function B.column(x,z)
    local y,r,_,d,s=B.field(x,z)
    local ridge=abs(noise(x/84,z/84,19.37))
    local tunnel=fade((s-.7)/.28)*fade((noise(x/110,z/110,83.61)+.06)*5)
    local radius=(8.4-58*ridge)*tunnel
    local axis=-59+18*noise(x/123,z/123,7.18)
    local rock=d+.67*r+.76*noise(x/16,z/16,33.92)
    return y,radius,axis,rock
end
function B.voxel(y,h,r,axis,rock)
    local wall=h-y
    if r>0 then wall=min(wall,abs(y-axis)-r) end
    local fill=clamp(.5+wall*.25,0,1)
    if fill==0 then return 0,"Air" end
    if wall<h-y or rock>1.04 then return fill,"Slate" end
    if h-y>6 or rock>.73 then return fill,"Sandstone" end
    return fill,"Sand"
end
-- Priority thinning across a jittered grid. All competitors are evaluated
-- even if they belong to another client chunk, in any load order.
local function candidate(i,j)
    return (i+.03+.94*hash(i,j,1))*8,(j+.03+.94*hash(i,j,2))*8,hash(i,j,3)
end
function B.sample(i,j)
    local x,z,rank=candidate(i,j)
    for a=i-1,i+1 do for b=j-1,j+1 do
        if i~=a or j~=b then
            local u,w,other=candidate(a,b)
            if (u-x)^2+(w-z)^2<6.6^2 and (other<rank or (other==rank and (a<i or (a==i and b<j)))) then return end
        end
    end end
    local y,r,k,d,s=B.field(x,z)
    local patch=noise(x/29,z/29,5.33)
    local weight=.35+.5*r+.54*k+.18*d+.42*patch
    if hash(i,j,4)>clamp(weight,.18,.97) then return end
    local u=hash(i,j,5)
    local kind
    if u<.115 and s>.16 then kind=u<.039 and "Pearl" or u<.075 and "CopperOre" or "IronOre"
    elseif u<.24+.38*d then kind=hash(i,j,7)<.5 and "Basalt" or "Shale"
    elseif u<.24+.38*d+.69*k then kind=hash(i,j,8)<.52 and "Kelp" or "Ribbon"
    elseif u<.28+.38*d+.69*k+.65*r then
        kind=({"Staghorn","Fan","Flute"})[1+floor(hash(i,j,9)*3)]
    elseif d>.52 then kind="Lantern"
    else kind=u<.78 and "Grass" or "Scallop" end
    local scale=(.66+.56*hash(i,j,10))
    if kind=="Basalt" or kind=="Shale" then scale=scale*(.71+.63*d+.18*r) end
    if kind=="Kelp" or kind=="Ribbon" then scale=scale*(.8+.38*k) end
    return {x=x,z=z,y=y,i=i,j=j,key=(i+0)..":"..(j+0),kind=kind,scale=scale,yaw=hash(i,j,6)*6.283185,shade=hash(i,j,11)}
end
function B.window(out,x,z,unit,radius,weight)
    local a,b=floor(x/unit),floor(z/unit)
    for i=a-radius,a+radius do for j=b-radius,b+radius do
        local key=(i+0)..":"..(j+0)
        local score=(i-a)^2+(j-b)^2+weight
        if not out[key] or out[key].score>score then out[key]={i=i,j=j,score=score,key=key} end
    end end
end
B.loot={Pearl=1,IronOre=2,CopperOre=2}
local ray
function B.ground(a)
    if not ray then
        ray=RaycastParams.new()
        ray.IgnoreWater=true
        ray.RespectCanCollide=true
    end
    local v=Vector3.new
    local h=workspace:Raycast(v(a.x,-.2,a.z),v(0,B.bottom,0),ray)
    if h and h.Instance~=workspace.Terrain and h.Instance.Parent and h.Instance.Parent:FindFirstChildOfClass("Humanoid") then
        ray.FilterDescendantsInstances={h.Instance.Parent}
        h=workspace:Raycast(v(a.x,-.2,a.z),v(0,B.bottom,0),ray)
        ray.FilterDescendantsInstances={}
    end
    if not h or h.Instance~=workspace.Terrain or h.Normal.Y<.72 or h.Position.Y> -10 then return end
    return h.Position,h.Normal
end
return B
