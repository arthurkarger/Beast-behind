local Motion = {
    Version = "0.1.2",
    Normal = {walk=12, run=22, crouch=8, accel=185, brake=230, stride=9.4},
    Hunter = {walk=14, run=25.3, accel=171, brake=213, stride=10.7},
    JumpPower=43,
    MaxRail=3.25,
    AirSteer=88,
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

function Motion.state(grounded, vertical, low, speed, sprint, rail, landing)
    if not grounded then
        if rail then return "Vaulting" end
        return vertical>1 and "Jumping" or "Falling"
    end
    if low then return "Crouching" end
    if landing then return "Landing" end
    if speed < 0.55 then return "Idle" end
    return sprint and "Running" or "Walking"
end

function Motion.canJump(grounded,latched,low,clear)
    return grounded and not latched and (not low or clear)
end

function Motion.impact(velocity)
    return math.clamp((velocity-12)/53,0,1)
end

-- Choose a slightly lower arc when possible. The two ends of the
-- clearance interval bound a concave parabola. Never boost a jump.
function Motion.arc(distance,depth,speed,height,gravity)
    if speed<5 or gravity<=0 or height<1 or height>Motion.MaxRail then return end
    local margin=depth*0.5+0.6
    local first,last=(distance-margin)/speed,(distance+margin)/speed
    if first<=0 then return end
    local function required(t)
        return (height+0.18)/t + 0.5*gravity*t
    end
    local power=math.max(35,required(first),required(last))
    if power>Motion.JumpPower then return end
    power=math.min(Motion.JumpPower,power+1.4)
    return power,2*power/gravity
end

-- A change of heading on the ground does not need to brake to a stop.
-- In air, releasing the stick preserves momentum, steering can redirect it.
function Motion.steer(velocity,dir,target,p,grounded,dt)
    local strength=math.min(dir.Magnitude,1)
    if grounded then
        local speed=Motion.approach(velocity.Magnitude,target*strength,p,dt)
        if strength>0.02 then return dir.Unit*speed end
        return velocity.Magnitude>0.01 and velocity.Unit*speed or Vector3.zero
    end
    if strength<0.05 then return velocity end
    local delta=dir.Unit*math.max(target*strength,velocity.Magnitude)-velocity
    return velocity+(delta.Magnitude>Motion.AirSteer*dt and delta.Unit*Motion.AirSteer*dt or delta)
end
return Motion
