-- Shared schedule. Only Voyage chooses a day and publishes its start time.
local D={difficulty=1,length=300, film=6, warning=60, final=10, holdWarning=4.5,
    recall=.48, midnight=3, reveal=4, phases={0,30,120,210,270},
    names={"Dawn","Morning","Afternoon","Sunset","Dusk"}}
function D.phase(seconds,length)
    local at=math.clamp(seconds/length,0,1)*D.length
    for i=#D.phases,1,-1 do
        local lo=D.phases[i]
        if at>=lo then return i,(at-lo)/((D.phases[i+1] or D.length)-lo) end
    end
end
function D.snapshot(day,state,start,length)
    return string.format("%d|%s|%.6f|%.3f",day,state,start,length)
end
function D.read(snapshot)
    if not snapshot then return end
    local n,s,t,d=string.match(snapshot,"^(%d+)|(%a+)|([%d.]+)|([%d.]+)$")
    if not n then return end
    return {day=tonumber(n),state=s,start=tonumber(t),length=tonumber(d),film=s~="Active"}
end
function D.time(info,now)
    local elapsed=math.max(0,now-info.start)
    return elapsed,math.max(0,math.ceil(info.length-elapsed))
end
-- The camera and score are authored on a six-second editing timeline.
D.timeline=6
D.recall=D.recall*D.film/D.timeline
D.midnight=D.midnight*D.film/D.timeline
return D
