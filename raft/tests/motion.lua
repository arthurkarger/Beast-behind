-- Run from the raft directory with a Lua 5.3+ interpreter.
math.clamp = math.clamp or function(n,lo,hi) return math.min(math.max(n,lo),hi) end
math.atan2 = math.atan2 or math.atan
local M = dofile("src/Motion.luau")
local high, low, minRoll, maxRoll = 0,0,0,0
for i=0,60*300 do
    local t = 31073558.123 + i/60
    local y,p,r = M.heave(t)
    local edge = 8*(math.abs(p)+math.abs(r))
    high, low = math.max(high, y+edge), math.min(low, y-edge)
    minRoll,maxRoll=math.min(minRoll,r),math.max(maxRoll,r)
    assert(math.abs(y)+edge < 0.16, "deck deviated too far")
    local x,h,z,a,op = M.wake(t,0.33,-1,0.25)
    local x2,h2,z2,a2,op2 = M.wake(t+1/60,0.33,-1,0.25)
    assert(x < -8 and h >= 0 and math.abs(a)<0.5 and op>=0 and op<=1)
    if z2 < z then
        assert(op < 0.02 and op2 < 0.06, "wake popped into existence")
    else
        assert(math.abs((z2-z)*60-28/4.2)<0.0001)
    end
    local _,_,z3,b = M.crest(t,0.5,15,7)
    local _,_,z4,c = M.crest(t+1/60,0.5,15,7)
    assert(b>=0 and b<=1 and math.abs(z3)<=72)
    if z4 < z3 then assert(b < 0.01 and c < 0.01) end
end
assert(minRoll<0 and maxRoll>0)
print(("5 minutes / 60 Hz. Worst corner displacement %.3f to %.3f studs"):format(low,high))
for _,side in ipairs({-1,1}) do
    for _,lane in ipairs({-0.38,0.74}) do
        for i=0,420 do
            local x,h,z,yaw,k=M.wake(i/100,0,side,lane)
            assert(k>=0 and k<=1 and h>0.065 and h<0.107)
            if math.abs(z)<6.8 then assert(side*x>8.2) end
            if z>15 then assert(side*x>9.25 and yaw*side>0) end
            if i==0 or i==420 then assert(k==0) end
        end
    end
end
print("Wake clears both sides of the deck, opens astern and fades before wrapping")

local seen={0,0}
for i=0,30*180 do
    local t=31073558.123 + i/30
    for j=1,9 do
        local x,y,z,_,alpha=M.flotsam(t,j,9)
        local _,_,nextZ,_,nextAlpha=M.flotsam(t+1/30,j,9)
        assert(math.abs(x)>12.6 and math.abs(y)<0.2)
        assert(alpha>=0 and alpha<=1)
        if nextZ<z then
            assert(alpha==0 and nextAlpha==0, "visible flotsam wrap")
        else
            assert(math.abs(nextZ-z-200/900)<1e-5)
        end
    end
    local x,y,z,yaw,bank,lift,tip=M.gull(t,0,53,16,0)
    local nx,_,nz=M.gull(t+1/30,0,53,16,0)
    assert(y>13 and y<19 and math.abs(bank)<0.44)
    assert(lift<1 and lift>-0.4 and tip<0)
    assert(-(nx-x)*math.sin(yaw)-(nz-z)*math.cos(yaw)>0, "gull facing backwards")
    for g=1,2 do
        local x,z,heading,k=M.school(t,g,0,0)
        local nx,nz,_,nk=M.school(t+1/30,g,0,0)
        assert(k>=0 and k<=1)
        if k>0 then
            assert((nx-x)*math.cos(heading)-(nz-z)*math.sin(heading)>0)
            seen[g]=seen[g]+1
        end
        if math.abs(nx-x)>1 then assert(k==0 and nk<0.02) end
    end
end
for _,ticks in ipairs(seen) do assert(ticks>2600 and ticks<2800) end
print("3 minutes / 30 Hz. Drift lanes, gull heading and both school passes OK")
