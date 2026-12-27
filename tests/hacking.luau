local H=require("../src/shared/Hacking")
local function close(a,b) assert(math.abs(a-b)<0.0001) end
for n,rate in ipairs({1,1.7,2.2}) do
    for _,fps in ipairs({10,30,60,120}) do
        local value=0
        for frame=1,fps*15 do
            value=H.advance(value,n,(frame-1)/fps,frame/fps,0)
        end
        close(value,25*rate)
    end
end
close(H.advance(22,0,1,44,0),22)
close(H.advance(22,3,5,7,7),22)
close(H.advance(22,1,6,8,7),22+100/60)
close(H.advance(98,1,5,30,0),100)
close(H.resolve(99,"Perfect"),100)
close(H.resolve(44,"Good"),44)
close(H.resolve(44,"Miss"),39)
close(H.resolve(3,"Miss"),0)
local s={}
for _,test in ipairs({{0,"Miss"},{99,"Miss"},{105,"Perfect"},{128,"Good"},{165.5,"Miss"},{380,"Miss"}}) do
    s.check={id=22,start=100,angle=100}
    assert(not H.take(s,14,100,0))
    local t=100+H.Revolution*test[1]/360+.075
    assert(H.take(s,22,t,.075)==test[2])
    assert(not H.take(s,22,t,.075))
end
assert(H.score({start=0,angle=90},1.4,10)=="Miss")
print("Cooperative progress, latency, results and replay tests passed")
