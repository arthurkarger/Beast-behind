-- Pure event clocks. All times in seconds since Voyage entered Active.
-- Replay and late join use the same flight and impact schedule as the server.
local P={warning=6,flight=4.2,hot=4,impactRadius=8,period=65}
function P.launch(seed,wave)
    return 32+seed%7+(wave-1)*P.period
end
local strides={4,7,1}
function P.drop(seed,wave,slot)
    return (seed%9+((wave-1)*3+slot-1)*strides[1+math.floor(seed/9)%3])%9+1
end
function P.impact(seed,wave,slot)
    return P.launch(seed,wave)+(slot-1)*1.65+P.flight
end
function P.arc(a,b,u,slot)
    return a+(b-a)*u+Vector3.new(0,(42+slot*7)*4*u*(1-u),0)
end
function P.heat(t,seed)
    local age=(t-P.launch(seed,1)+P.warning)%P.period-P.warning
    return math.clamp(math.min(1,(age+P.warning)/P.warning,(17-age)/10),0,1)
end
function P.tide(t,seed)
    return .5+.5*math.cos((t+seed%29)*math.pi/15)
end
return P
