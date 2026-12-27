local Motion = {
    Version = "0.1.0",
    Normal = {walk=8, run=16, crouch=4.5, accel=48, brake=60, slow=1.2, fast=0.65, stride=8.1},
    Hunter = {walk=10, run=18.4, accel=34, brake=47, slow=1.8, fast=1.8, stride=9.8},
    SlideTime = 0.82, SlideCooldown = 2.1, MinSlide = 11,
}

function Motion.alpha(rate, dt)
    return 1 - math.exp(-rate * dt)
end

function Motion.approach(current, target, profile, dt)
    return current + math.clamp(target-current, -profile.brake*dt, profile.accel*dt)
end

function Motion.speed(profile, sprint, low)
    if low and profile.crouch then return profile.crouch end
    return sprint and profile.run or profile.walk
end

function Motion.state(action, grounded, recovery, low, speed, sprint)
    if action then return action end
    if not grounded then return "Falling" end
    if recovery > 0 then return "Landing" end
    if low then return "Crouching" end
    if speed < 0.55 then return "Idle" end
    return sprint and "Running" or "Walking"
end

function Motion.slideSpeed(initial, t)
    return initial * (1 - 0.78 * math.clamp(t,0,1))
end

function Motion.impact(velocity)
    return math.clamp((velocity-12)/53,0,1)
end

function Motion.vaultCurve(t)
    t = math.clamp(t,0,1)
    local across = math.clamp((t-0.16)/0.68,0,1)
    local up = math.clamp(math.min(t,1-t)/0.26,0,1)
    return across*across*(3-2*across), up*(2-up)
end

return Motion
