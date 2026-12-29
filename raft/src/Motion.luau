-- Distances in studs. The bow points towards -Z.
local Motion = {size=0.277, speed=8.6}
local sin,cos,pi = math.sin,math.cos,math.pi
local clamp = math.clamp
local tau = 2*pi

-- Roblox doesn't expose the rendered wave phase. Start the local wave
-- speed and the sampler together, once for both client scripts.
local startTime
function Motion.start(terrain)
    if not startTime then
        terrain.WaterWaveSize = Motion.size
        terrain.WaterWaveSpeed = Motion.speed
        startTime = time()
    end
    return startTime
end

-- Approximate native Terrain wave dimensions, based on observations in
-- https://devforum.roblox.com/t/sampling-terrain-water-height-at-any-position/1239132
-- Used only for visual buoyancy, never for collision or swimming.
local frequency = tau/(85*math.sqrt(Motion.size))
local amplitude = 1.94*Motion.size
function Motion.surface(t,x,z)
    local phase = frequency*(x+t*Motion.speed)
    return amplitude*(1+.61*(Motion.storm or 0))*sin(frequency*z)*cos(phase)
end

-- Sample the water across the footprint. Positive pitch raises the bow,
-- positive roll raises starboard. Small objects respond faster than the raft.
function Motion.float(t,x,z,span)
    local left = Motion.surface(t,x-span,z)
    local right = Motion.surface(t,x+span,z)
    local bow = Motion.surface(t,x,z-span)
    local stern = Motion.surface(t,x,z+span)
    return (left+right+bow+stern)/4, math.atan((bow-stern)/(2*span)),
        math.atan((right-left)/(2*span))
end

function Motion.heave(t,x,z)
    local h,p,r = Motion.float(t-0.24,x,z,6.4)
    -- Allow a small, slower cross swell and damp the response of the hull.
    -- Keep the walkable plane stable, including when a player jumps.
    local long = t*0.83 + 0.39*sin(0.37*t)
    local weight = 0.384 + 0.035*sin(t*0.47) + .059*(Motion.storm or 0)
    return 0.56*h + 0.042*sin(long),
        weight*p + 0.0021*sin(long+0.7),
        weight*r + 0.0025*cos(0.71*t)
end

-- Stateless pass variations. The same floating wood follows the same path
-- for all players, independent of their frame rates.
local function sample(pass, salt)
    return (sin((pass%65521)*37.137 + salt*73.91)*13941.71)%1
end
local function smooth(u)
    u = clamp(u,0,1)
    return u*u*(3-2*u)
end

local offsets = {0, 10.6, 22.9, 36.2}
function Motion.flotsam(t,index)
    local clock = t+offsets[index]
    local key = math.floor(clock/48)*4+index
    local age = clock%48 - 24 + 4.36*(sample(key,1)-0.5)
    local u = clamp(0.5+age/(28+9*sample(key,2)),0,1)
    local sign = sample(key,3)<0.5 and -1 or 1
    local phase = tau*sample(key,4)
    local z = (u-0.5)*158 + 0.98*sin(phase+u*9)
    local lane = 13 + 18*sample(key,5) + 6*(u-0.5)*(2*sample(key,6)-1)
    local swing = 2.7*sin(phase+u*5.4) + 0.68*sin(phase+u*14)
    -- Current splits around the bow. Avoid the corners even at full yaw.
    local x = sign*(math.max(11.9,lane+swing) + 1.45*math.exp(-(z*z)/250))
    local yaw = phase + u*(sample(key,7)-0.5)*5.6 + 0.26*sin(phase+u*12)
    return x,z,yaw,smooth(u*6)*smooth((1-u)*6)
end

-- A short flight across the view, then a quiet interval. Bank and pitch
-- follow the path, with the primaries trailing the shoulder on the upstroke.
function Motion.gull(t,i)
    local pass = math.floor(t/47)
    local delay = 1.4+sample(pass,1)*6 + (i-1)*0.76
    local age = t%47-delay
    local u = clamp(age/(18+sample(pass,2)*7),0,1)
    local count = pass==0 and 2 or 1+math.floor(sample(pass,3)*3)
    local alpha = i<=count and smooth(u*6)*smooth((1-u)*6) or 0
    local dir = sample(pass,4)<0.5 and 1 or -1
    local sweep = pass==0 and 0 or tau*sample(pass,5)
    local a = pi*u
    local s = i*1.74 + pass
    local x = dir*(u-0.5)*192
    local z = -81 + 37*sin(a) + 6*sin(2*a+s*0.16) + (i-2)*5.7
    local y = 14 + 2.1*(i-2) + 4*cos(2*a+0.7) + 1.25*sin(4*a+s)
    local dz = pi*(37*cos(a)+12*cos(2*a+s*0.16))
    local dy = pi*(-8*sin(2*a+0.7)+5*cos(4*a+s))
    local yaw = math.atan2(-dir*192,-dz)+sweep
    local pitch = math.atan(dy/math.sqrt(192^2+dz^2))
    local bank = dir*(0.28*sin(a)+0.14*sin(a*5+s))
    local beat = age*11.3+s+0.52*sin(3*age)
    local effort = smooth((sin(age*1.23+s)+0.35*sin(age*2.05)-0.32)*1.7)
    local lift = 0.22+0.09*cos(3*a+s)+effort*0.62*sin(beat)
    local tip = -0.4+0.31*effort*sin(beat-1.16)
    return x*cos(sweep)+z*sin(sweep),y,z*cos(sweep)-x*sin(sweep),
        yaw,pitch,bank,lift,tip,alpha
end

-- A group briefly comes close enough to show through the surface.
function Motion.school(t,i)
    local pass = math.floor(t/26)
    local age = t%26 - 2.2 - (i-1)*0.49 - 3*sample(pass,8)
    local u = clamp(age/(9+3*sample(pass,9)),0,1)
    local side = sample(pass,10)<0.5 and -1 or 1
    local a = tau*u + pass*1.8
    local x = side*(u-0.5)*64
    local z = (pass%3==2 and 17 or -16) + 11*(u-0.5) + 2.6*sin(a) + (i-2)*2.08
    local yaw = -math.atan2(11+2.6*tau*cos(a),side*64)
    local near = smooth(u*3.5)*smooth((1-u)*3.5)
    local depth = 0.79+0.22*sin(a*2+i) + (1-near)*4
    return x,z,yaw,depth,near
end
return Motion
