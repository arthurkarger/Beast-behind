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
-- Local anticipation and the server use identical timing. Only the server
-- owns the actual chain, weapon, reach, damage and contact marker.
function S.swing(last,key,t,wet)
    local spec=S.weapons[key]
    local ranged=spec.range>20
    local index=1
    if not ranged and last and key==last.key and t<=last.expires then index=last.index%3+1 end
    local rate=ranged and 1 or index==3 and 1.18 or .92
    local nextTime=t+spec.cooldown*rate
    return {key=key,index=index,ready=nextTime,expires=nextTime+.57,ranged=ranged,
        clip=(wet and "dive" or "deck")..key..index,wet=wet}
end

-- Project the victim's body onto the weapon line. The extra width belongs
-- to the arc of the swing. Long shots have a fixed tolerance in studs.
function S.contact(origin,dir,at,radius,attack)
    local delta=at-origin
    local along=delta:Dot(dir)
    local dist=delta.Magnitude
    local range=S.weapons[attack.key].range
    if along<=0 or dist>range+radius then return end
    local arc=attack.key=="CoralBlade" and .55 or attack.index==2 and .42 or .30
    local width=attack.ranged and .52 or math.min(4.4,.85+along*arc)
    local lateral=math.sqrt(math.max(0,delta:Dot(delta)-along*along))
    if lateral>radius+width then return end
    local point=at-delta.Unit*math.min(radius,dist*.75)
    return dist-radius+lateral*.36,point
end
function S.damage(base,hp,index)
    return math.min(hp,index==3 and math.floor(base*1.25+.75) or base)
end
return S
