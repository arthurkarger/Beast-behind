-- Run from raft with Lua 5.3+. Pure motion tests, independent of Studio.
math.clamp = math.clamp or function(x,a,b) return math.min(b,math.max(a,x)) end
math.atan2 = math.atan2 or math.atan
local M = dofile("src/Motion.luau")
local abs, sin, cos = math.abs,math.sin,math.cos
local peak,lo,hi,closest = 0,0,0,math.huge
local sky,clear,fish,silent,slow,fast = 0,0,0,0,math.huge,0
-- Reference at WaterWaveSize=0.277 in adf8331, sampled for 600 seconds.
local dt=1/30
local last={}
for frame=0,30*600 do
    local t=frame*dt
    local clock=31073558.123+t
    local h,p,r=M.heave(t,0,4.5)
    peak=math.max(peak,abs(h)+8.2*(abs(p)+abs(r)))
    lo,hi=math.min(lo,h),math.max(hi,h)
    assert(peak<0.370 and abs(p)<0.0243 and abs(r)<0.0188)
    local flock=0
    for i=1,3 do
        local x,y,z,yaw,pitch,bank,_,_,alpha=M.gull(t,i)
        assert(alpha>=0 and alpha<=1 and y>6)
        local nx,_,nz,_,_,_,_,_,na=M.gull(t+dt,i)
        assert(abs(na-alpha)<0.025,"bird popped in or out")
        if alpha>0 then
            assert(-(nx-x)*sin(yaw)-(nz-z)*cos(yaw)>0,"backward flight")
            assert(abs(pitch)<0.27 and abs(bank)<0.44)
            flock=flock+1
        end
    end
    if flock>0 then sky=sky+1 else clear=clear+1 end
    local visible=0
    for i=1,4 do
        local dx,dz,yaw,k=M.flotsam(clock,i)
        assert(abs(dx)>11.8 and k>=0 and k<=1)
        local a,b,c=M.float(t-0.055,dx,dz+4.5,1.1)
        assert(abs(a-M.surface(t,dx,dz+4.5))<0.05)
        assert(abs(b)<0.0751 and abs(c)<0.0751)
        local prev=last[i]
        if prev then
            assert(abs(k-prev.k)<0.015,"debris popped")
            if k>0 and prev.k>0 then
                local speed=(dz-prev.z)/dt
                assert(speed>3.8 and speed<6.1 and abs(dx-prev.x)<0.06)
                slow,fast=math.min(slow,speed),math.max(fast,speed)
            end
        end
        last[i]={x=dx,z=dz,k=k}
        if k>0 then
            visible=visible+1
            for j=1,i-1 do
                local other=last[j]
                if other.k>0 then
                    local d=math.sqrt((dx-other.x)^2+(dz-other.z)^2)
                    closest=math.min(closest,d)
                    assert(d>5,"debris intersects")
                end
            end
        end
        local x,z,axis,depth,f=M.school(clock,i)
        assert(depth>0.54 and f>=0 and f<=1)
        if f>0.1 then
            local x2,z2=M.school(clock+dt,i)
            assert((x2-x)*cos(axis)-(z2-z)*sin(axis)>0)
            fish=fish+1
        end
    end
    if visible<3 then silent=silent+1 end
end
assert(lo< -0.152 and hi>0.152 and abs(peak-.369252)<.00001)
assert(sky>0 and clear>sky*0.65 and fish>0 and silent>0)
assert(fast-slow>1)
print(("10 min: hull center %.3f..%.3f, corner max %.3f studs"):format(lo,hi,peak))
print(("Drift %.2f..%.2f studs/s, closest pair %.1f studs, empty sky %.1f%%"):format(
    slow,fast,closest,100*clear/(clear+sky)))
