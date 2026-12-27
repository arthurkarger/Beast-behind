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
        + (0.11 + 0.39*tail)*curl + 3.4*tail^1.45
    local opacity = math.min(1, u*10, (1-u)*4) * (1-0.84*tail)
    local angle = 0.07*curl + 0.24*(1-bow) + 0.37*tail^0.45
    return side*x, 0.066 + 0.014*curl, -9.4 + 28*u, side*angle, opacity
end

-- Short arcs of reflected sky travel with the same current as the foam.
function Motion.crest(t, phase, lane, speed)
    local life = (phase + t * speed / 144) % 1
    local z = -72 + life*144
    local x = lane + 1.45 * sin(2*pi*life + phase*28)
    local swell = 0.5 + 0.5 * sin(2.15*t + phase*119 + lane)
    local fade = math.min(1,life*9,(1-life)*9)
    return x, 0.05 + 0.022*swell, z, fade*swell*swell
end

return Motion
