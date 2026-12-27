-- Pure rules shared by the UI and the authoritative server.
local H={
    Count=5, Seconds=60, Rates={1,1.7,2.2}, SlotSpacing=4.55, StandZ=3.32,
    Reach=5, AlignTime=2.2, Range=0.58, Face=0.85, Tick=0.05,
    IntervalMin=6, IntervalMax=12, Warning=0.7, Revolution=1.65,
    Arc=65, Perfect=16, Bonus=2, Loss=5, Pause=2, Alert=5,
    MaxLatency=0.14, PublishEvery=0.2,
}
function H.advance(percent,count,from,to,pausedUntil)
    local seconds=math.max(0,to-math.max(from,pausedUntil))
    return math.min(100,percent+seconds*(H.Rates[count] or 0)*100/H.Seconds)
end
function H.score(check,received,ping)
    local elapsed=received-check.start-math.clamp(ping,0,H.MaxLatency)
    local angle=360*elapsed/H.Revolution-check.angle
    if angle<0 or angle>H.Arc then return "Miss" end
    return angle<=H.Perfect and "Perfect" or "Good"
end
function H.resolve(progress,result)
    if result=="Miss" then return math.max(0,progress-H.Loss) end
    if result=="Perfect" then return math.min(100,progress+H.Bonus) end
    return progress
end
function H.take(session,id,now,ping)
    local check=session.check
    if not check or check.id~=id then return end
    session.check=nil
    return H.score(check,now,ping)
end
function H.nearest(station,position,occupied)
    local best,dist=nil,H.Reach
    local localPos=station:PointToObjectSpace(position)
    if localPos.Z<2 or math.abs(localPos.Y-3)>1 then return end
    for slot=1,#H.Rates do
        if not occupied[slot] then
            local d=(localPos-Vector3.new((slot-2)*H.SlotSpacing,3,H.StandZ)).Magnitude
            if d<dist then best,dist=slot,d end
        end
    end
    return best
end
function H.goal(station,slot)
    return station*CFrame.new((slot-2)*H.SlotSpacing,3,H.StandZ)
end
return H
