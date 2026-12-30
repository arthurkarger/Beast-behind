-- Shared paths in deck-relative studs. Only the server selects targets and deals damage.
local A={}
local v,cos,sin=Vector3.new,math.cos,math.sin
function A.encounter(day,last,roll)
    if day<18 or (last and day-last<6) then return false end
    return day-(last or 0)>=(last and 11 or 21) or roll< (last and .18 or .36)
end
function A.hp(n) return 560+math.clamp(n-1,0,4)*270 end
function A.phase(hp,cap) return hp<=cap*.30 and 3 or hp<=cap*.65 and 2 or 1 end
function A.origin(deck) return v(deck.Position.X,0,deck.Position.Z) end
function A.rad(a) return v(cos(a),0,sin(a)) end
function A.orbit(a,r) return A.rad(a)*r+v(0,-3.25+.44*sin(a*3),0) end
local function smooth(u) return u*u*(3-2*u) end
local function intro(b,t)
    local u=t/b.duration
    local r=b.radius
    if u<.5 then
        return v(r*(4*u-1),-9+4*smooth(2*u),-3*sin(u*math.pi*2))
    end
    local a=(u-.5)*math.pi*2
    local lift=math.max(0,sin(math.pi*math.clamp((u-.73)/.26,0,1)))
    return A.orbit(a,r)+v(0,13*lift-1.75*math.max(0,1-(u-.5)*9),0)
end
function A.inBite(mode,d,heading)
    if mode=="breach" then return d.Magnitude<12 end
    local depth=d:Dot(heading)
    return depth> -5 and depth<6 and (d-heading*depth).Magnitude<(mode=="dive" and 4.5 or 6)
end
function A.track(b,t)
    local age=math.max(0,t-b.t)
    local u=math.clamp(age/b.duration,0,1)
    if b.mode=="intro" then
        local p=intro(b,age)
        local d=intro(b,age+.02)-p
        return p,d.Unit,u>.68 and "leap" or "swim",u>.68 and (u-.68)*5 or age
    elseif b.mode=="sink" then
        return b.at+b.dir*(u*4)+v(0,-11*u*u,0),b.dir,"sink",age*.5
    elseif b.mode=="circle" then
        local a=b.angle+u*b.arc
        return A.orbit(a,b.radius),A.rad(a+math.pi/2),"swim",age*(1+b.phase*.2)
    end
    local d=(b.to-b.at).Unit
    local leap=b.mode=="breach"
    -- Coil, accelerate, then bank away. Keep the bite at the contact marker.
    local f=u<.18 and -.09*smooth(u/.18)
        or u<.62 and -.09+1.09*smooth((u-.18)/.44) or 1-smooth((u-.62)/.38)
    local incoming=math.atan2(d.Z,d.X)
    local tangent=b.angle+math.pi/2
    local turn=(tangent-incoming+math.pi)%(2*math.pi)-math.pi
    local dir
    if u<.18 then
        dir=A.rad(tangent-turn*smooth(u/.18))
    elseif u<.62 then dir=d
    else
        -- Recover facing outward before rejoining the tangent of the orbit.
        local swept=turn>0 and turn-2*math.pi or turn+2*math.pi
        dir=A.rad(incoming+swept*smooth((u-.62)/.38))
    end
    local pos=b.at:Lerp(b.to,f)
    if leap then pos=pos+v(0,10*math.sin(math.pi*math.clamp((u-.21)/.41,0,1)),0) end
    return pos,dir,leap and "leap" or "snap",leap and 1.6*u or math.clamp(.67+(u-.62)*1.55,0,1.2)
end
function A.rank(roll)
    return roll<=45 and 1 or roll<=73 and 2 or roll<=90 and 3 or roll<=98 and 4 or 5
end
A.names={"Comum","Incomum","Raro","Épico","Lendário"}
A.colors={"EDE4C8","90ED84","4EB7FF","D884FF","FFD04C"}
A.rewards={{Wood=6,Rope=2},{Iron=2,Water=2},{Glass=3,Copper=2,Ammo=4},{Fins=1,Iron=4,Ammo=7},{CoralBlade=1,Ammo=10}}
A.power={Fang=52,Spear=17,IronSpear=29,Harpoon=16,CoralBlade=42,DepthGun=26}
return A
