-- Pure functions, in studs / seconds. Travel is towards -Z.
local Motion = {}
local sin, pi = math.sin, math.pi

function Motion.heave(t)
    local swell, cross = t * 1.34, t * 1.91 + 0.87
    return 0.056 * sin(swell) + 0.019 * sin(cross),
        0.0048 * sin(swell + 1.2), 0.0054 * sin(cross - 1.6)
end

-- A dense curl at the bow splits into uneven bubbles in the stern wake.
function Motion.wake(t, phase, side, lane)
    local u = (phase + t / 4.1) % 1
    local z = -8.9 + 29.6 * u
    local wave = sin(18 * phase + 1.9 * t)
    local x = 8.27 + 0.34 * sin(5.2 * u) + 3.9 * u ^ 3
        + (0.22 + u ^ 2) * wave + lane * (0.3 + u * 1.3)
    local swell = 0.03 * sin(4 * t + 22 * phase)
    local opacity = math.min(1,u*11) * (1-u^2.2)
    return side*x, 0.152 + swell, z, side*(0.04 + 0.36*u^2), opacity
end

function Motion.crest(t, phase, lane, speed)
    local life = (phase + t * speed / 168) % 1
    local z = -84 + life*168
    local x = lane + 1.45 * sin(2*pi*life + phase*28)
    local swell = 0.5 + 0.5 * sin(2.15*t + phase*119 + lane)
    local strength = math.min(1,life*8,(1-life)*8)
    return x, 0.1 + 0.127*swell, z, strength*(0.25+0.75*swell)
end

function Motion.row(t, index)
    return ((index-1)*18 + t*5.85) % 144 - 72
end

function Motion.tint(x,z)
    local r = math.sqrt((x*0.63)^2 + z^2)
    return math.clamp((68-r)/58,0,1)
end
return Motion
