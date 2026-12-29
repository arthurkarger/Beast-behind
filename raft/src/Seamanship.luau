-- Pure rules shared by the simulation and tests. Gear is passive while in the bag.
local S={}
function S.air(remaining,dt,submerged,tank)
    local capacity=tank and 65 or 26
    local old=math.min(remaining or capacity,capacity)
    if not submerged then return math.min(capacity,old+dt*10),capacity,0 end
    return math.max(0,old-dt),capacity,math.max(0,dt-old)*6
end
function S.storm(day,armor)
    local pressure=math.min(1.6,math.log(1+day/15))
    return 34-pressure*6,math.ceil((12+pressure*5)*(1-math.min(.36,armor*.06)))
end
function S.sink(hull)
    return 1.85*math.max(0,1-hull/80)^2
end
function S.loot(rng,rank)
    local prize={Wood=2,Rope=1}
    if rank>=2 then prize.Iron=1 prize.Bandage=1 end
    if rank>=3 then prize.Copper=2 prize.Glass=2 prize.Iron=2 end
    if rng:NextInteger(1,4)==1 then prize.Water=1 end
    return prize
end
S.weapons={Fang={range=16,damage=5,cooldown=.66},DepthGun={range=58,damage=3,cooldown=1.1},CoralBlade={range=14,damage=4,cooldown=.55},Spear={range=12,damage=1,cooldown=.45},IronSpear={range=14,damage=2,cooldown=.58},
    Harpoon={range=43,damage=2,cooldown=1.25}}
return S
