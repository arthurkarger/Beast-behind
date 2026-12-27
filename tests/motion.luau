local M = require("../src/shared/Motion")
assert(math.abs(M.Hunter.run/M.Normal.run-1.15)<1e-8)
assert(M.speed(M.Hunter,false,true)==14 and M.speed(M.Normal,true,true)==8)
assert(M.speed(M.Normal,false,false)==12 and M.speed(M.Normal,true,false)==22)
assert(M.state(false,30,false,0,false,nil,false)=="Jumping")
assert(M.state(false,-30,false,22,true,nil,false)=="Falling")
assert(M.state(false,-10,false,22,true,true,false)=="Vaulting")
assert(M.state(true,0,true,22,true,nil,false)=="Crouching")
assert(M.state(true,0,false,22,true,nil,true)=="Landing")
assert(M.canJump(true,false,true,true) and M.canJump(true,false,false,false))
assert(not M.canJump(true,false,true,false) and not M.canJump(false,false,false,true))
assert(not M.canJump(true,true,false,true))
for _,fps in {30,60,120} do
    local v,a = 0,0
    for i=1,fps do
        v=M.approach(v,22,M.Normal,1/fps)
        a += (1-a)*M.alpha(8,1/fps)
        if i>=fps*0.125 then assert(v==22) end
    end
    assert(math.abs(a-(1-math.exp(-8)))<1e-6)
    for _=1,math.ceil(fps/10) do v=M.approach(v,0,M.Normal,1/fps) end
    assert(v==0)
end
local g=196.2
for _,speed in {12,14,22,25.3} do
    for _,h in {1.85,2.1,2.45,2.55,2.75,3.1} do
        local distance=speed*0.22
        local power,flight=M.arc(distance,1,speed,h,g)
        assert(power and power<=M.JumpPower)
        for _,edge in {-1.1,1.1} do
            local t=(distance+edge)/speed
            assert(power*t-0.5*g*t*t>h)
        end
        assert(speed*flight>distance+1.1)
    end
end
assert(not M.arc(4,1,22,5,g))
assert(not M.arc(0.5,1,22,2,g))
assert(not M.arc(7,1,5,2,g))
assert(M.impact(5)==0 and M.impact(80)==1)
print("Movement tests passed",M.Version)
