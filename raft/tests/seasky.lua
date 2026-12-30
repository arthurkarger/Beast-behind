-- Evaluate actual lighting mixes through rain, storm, diving and a return to clear skies.
local function signal()
    return {Connect=function(self,fn) self.fire=fn end}
end
local change=signal()
local function v(x,y,z) return {X=x or 0,Y=y or 0,Z=z or 0} end
local function cf(x,y,z) return setmetatable({Position=v(x,y,z)},{__mul=function(a) return a end}) end
local made,removed,latest=0,0,0
local function node(name)
    if name=="Part" then made+=1 end
    return {Name=name,WaitForChild=function(_,k) return node(k) end,Clone=function() return node("Clone") end,
        Stop=function() end,Play=function() end,Destroy=function() removed+=1 end,
        Size={X={Scale=.1},Y={Scale=.1}},GetAttribute=function(_,k) if k=="Vortex" then return v(27,0,0) end end,
        Position=v(),CFrame=cf()}
end
Instance={new=node}
Enum={Material={SmoothPlastic=1,Neon=2},BulkMoveMode={FireCFrameChanged=1}}
Vector3={new=v}
UDim2={fromScale=v,fromOffset=v}
CFrame={new=cf,Angles=cf}
local function color(s)
    local t={b=tonumber(string.sub(s,5,6),16)}
    function t:Lerp(other,n)
        local out=color("000000")
        out.b=self.b+(other.b-self.b)*n
        return out
    end
    return t
end
Color3={fromHex=color,new=function() return color("000000") end}
ColorSequence={new=function(x) return x end}
ColorSequenceKeypoint={new=v}
Random={new=function() return {NextNumber=function(_,a,b) return (a+b)/2 end} end}
time=function() return 42 end
workspace={Terrain={},CurrentCamera={CFrame=cf(0,12,0)},WaitForChild=function(_,k) return node(k) end,
    BulkMoveTo=function(_,parts,poses)
        assert(#parts==#poses)
        latest=#parts
        for _,p in ipairs(parts) do assert(p.Name~="Cloud") end
    end}
local rep={WaitForChild=function(_,key) return key end,GetAttributeChangedSignal=function() return change end,
    SetAttribute=function(self,k,a) self[k]=a end,GetAttribute=function(self,k) return self[k] end}
local L={GetSunDirection=function() return v(0,1,0) end}
local services={ReplicatedStorage=rep,Lighting=L,UserInputService={TouchEnabled=true},SoundService={}}
game={GetService=function(_,key) return assert(services[key]) end}
local motion=dofile("src/Motion.luau")
local D=dofile("src/DayConfig.luau")
package.loaded.Motion=motion
package.loaded.Coast=dofile("src/Coast.luau")
local weather=dofile("src/Weather.luau")
local paint=dofile("src/Daylight.luau")
local info={day=2,length=D.length,film=false}
local function render(t)
    weather(info,t,t+1000)
    paint(D,info,t)
    assert(L.FogStart<L.FogEnd)
    return L.FogStart,L.FogEnd,workspace.Terrain.WaterColor.b
end
local function event(id)
    rep.Waters=id and "2|"..id.."|1|43|0|0"
    change.fire()
end
local clear,far,bright=render(120)
motion.rain=.75
local wet,veil,blue=render(120)
assert(wet<clear and veil<far and blue<bright)
motion.rain=0
event("storm")
local near,fog,dark=render(120)
assert(near<wet and fog<veil and dark<blue and made==62 and latest==58)
motion.dive=1
assert(render(121)==5)
motion.dive=0
event("luminous")
render(120)
assert(latest==45 and motion.glow==1 and motion.storm==0)
event("whirlpool")
render(120)
assert(latest==45 and motion.glow==0)
local count=made
for i=1,100 do render(120+i*.05) end
assert(made==count)
event("ghost") render(120)
assert(motion.coast and motion.fog>0)
event(nil)
local a,b,c=render(120)
assert(a==clear and b==far and c==bright and removed==3 and not motion.coast)
print("OK: rain visibility, stronger storm, water tint, dive, 45 pooled mobile effects and full weather cleanup")
