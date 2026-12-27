local M = require("../src/shared/Motion")
assert(M.Hunter.run == M.Normal.run * 1.15)
assert(M.speed(M.Hunter,false,true)==10 and M.speed(M.Normal,true,true)==4.5)
assert(M.state("Vaulting",false,0,false,16,true)=="Vaulting")
assert(M.state(nil,false,0,true,5,false)=="Falling")
assert(M.state(nil,true,0,false,0,true)=="Idle")
assert(M.state(nil,true,0,true,0,false)=="Crouching")
for _,fps in {30,60,120} do
    local v,a = 0,0
    for i=1,fps do
        v = M.approach(v,16,M.Normal,1/fps)
        a += (1-a)*M.alpha(8,1/fps)
    end
    assert(v==16 and math.abs(a-(1-math.exp(-8)))<1e-6)
end
local x, speed = 0,16
for i=0,100 do
    local u,h=M.vaultCurve(i/100)
    assert(u>=x and u<=1 and h>=0 and h<=1)
    if u>0.12 and u<0.88 then assert(h>0.99) end
    x=u
    local s=M.slideSpeed(16,i/100)
    assert(s<=speed and s>=0)
    speed=s
end
assert(x==1 and M.impact(5)==0 and M.impact(80)==1)
print("Movement tests passed",M.Version)
