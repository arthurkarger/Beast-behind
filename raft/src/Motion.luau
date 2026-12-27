-- Pure functions, in studs / seconds. Travel is towards -Z.
local Motion = {}
local sin, pi = math.sin, math.pi

function Motion.heave(t)
    local swell, cross = t * 1.34, t * 1.91 + 0.87
    return 0.056 * sin(swell) + 0.019 * sin(cross),
        0.0048 * sin(swell + 1.2), 0.0054 * sin(cross - 1.6)
end

-- Flow past the pontoons before the wake fans out astern. A quiet
-- interval at each end hides recycling, even with a low mobile frame rate.
function Motion.wake(t, phase, side, lane)
    local u = (phase + t / 4.2) % 1
    local bow = math.min(1, 4*u)
    local tail = math.max(0, (u-0.56)/0.44)
    local curl = sin(2*t + phase*29 + side)
    local x = 8.18 + 0.65*bow*(2-bow) + (0.38 + 1.1*tail)*lane
        + (0.16 + 0.55*tail)*curl + 3.4*tail^1.45
    local opacity = math.min(1, u*10, (1-u)*4) * (1-0.93*tail)
    local angle = 0.12*curl + 0.24*(1-bow) + 0.37*tail^0.45
    return side*x, 0.086 + 0.020*curl, -9.4 + 28*u, side*angle, opacity
end

-- Short arcs of reflected sky travel with the same current as the foam.
function Motion.crest(t, phase, lane, speed)
    local life = (phase + t * speed / 144) % 1
    local z = -72 + life*144
    local x = lane + 1.45 * sin(2*pi*life + phase*28)
    local swell = 0.5 + 0.5 * sin(2.15*t + phase*119 + lane)
    local fade = math.min(1,life*9,(1-life)*9)
    return x, 0.068 + 0.038*swell, z, fade*(0.28+0.72*swell), fade
end

-- The field drifts towards +Z. Keep distance between successive pieces
-- even when their side, lane and angle change behind the fade.
function Motion.flotsam(t, index, count)
    local progress = t/30 + (index-1)/count
    local pass = math.floor(progress)
    local u = progress-pass
    local key = 2.41*index + 4.61*pass
    local side = index%2==0 and 1 or -1
    local lane = 14 + 22*(0.5+0.5*sin(key))^2
    local x = side*(lane + 1.3*sin(t*0.28+key))
    local z = 200*u - 100 + 4*sin(key*3)
    local bob = 0.075 + 0.09*sin(2.5*t+key) + 0.033*sin(4.1*t-key)
    local alpha = math.clamp((94-math.abs(z))/22,0,1)
    return x,bob,z,key + 0.36*sin(t*0.38+key),alpha
end

-- Fly tangent to an elliptical orbit. The outer wing lags the inner
-- wing during short bursts of flapping followed by longer glides.
function Motion.gull(t, phase, radius, altitude, seed)
    local a = 0.153*t + phase + 0.075*sin(t*0.41+seed)
    local x,z = radius*sin(a), -0.82*radius*math.cos(a)
    local y = altitude + 1.65*sin(t*0.48+seed) + 0.69*sin(2*a)
    local yaw = -math.atan2(0.82*sin(a),math.cos(a)) - pi/2
    local bank = -0.24 + 0.19*sin(t*0.76+seed)
    local burst = math.clamp(2.4*sin(t*1.34+seed)-0.63,0,1)
    local beat = t*10.4+seed
    local lift = 0.29 + 0.08*sin(a*4) + 0.56*burst*sin(beat)
    local tip = -0.53 + 0.32*burst*sin(beat-1.23)
    return x,y,z,yaw,bank,lift,tip
end

-- Fish move across the current in loose groups. The darkening follows
-- a short ascent to the surface, then fades as the group dives.
function Motion.school(t, group, lag, offset)
    local pass = (t-lag)/18 + 0.5*(group-1)
    local cycle = math.floor(pass)
    local u = math.min(1,(pass-cycle)*2)
    local side = (cycle+group)%2==0 and 1 or -1
    local x = side*(u-0.5)*72
    local band = group==1 and -18 or 15
    local a = 2*pi*u + cycle*1.8 + group
    local z = band + 3.5*sin(2.31*cycle+group) + 13*(u-0.5) + 2.2*sin(a) + offset
    local yaw = -math.atan2(13 + 4.4*pi*math.cos(a),side*72)
    local strength = math.min(1,u*4,(1-u)*4)*(0.78+0.22*sin(2*a))
    return x,z,yaw,strength
end

return Motion
