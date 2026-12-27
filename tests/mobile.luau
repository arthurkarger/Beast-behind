-- Client bootstrap smoke test. The workflow appends the production modules
-- via sed. These stubs model input events, not the Roblox physics engine.
local function signal()
    return {Connect=function(self,fn) self.fire=fn return {Disconnect=function() self.fire=nil end} end}
end
local function child(self,key) return assert(self[key],key) end
local function noop() end
local function obj() return {} end
local function enum() return setmetatable({},{__index=function(_,k) return k end}) end
local Enum={MouseBehavior=enum(),ScreenInsets=enum(),Font=enum(),ApplyStrokeMode=enum(),UserInputType=enum(),
    UserInputState=enum(),ContextActionResult=enum(),KeyCode=enum(),EasingStyle=enum(),RaycastFilterType=enum(),HumanoidStateType=enum(),
    RenderPriority={Camera={Value=200}},Material=enum()}
local coords={__eq=function(a,b) return a.X==b.X and a.Y==b.Y and a.Z==b.Z end}
local function vec3(x,y,z) return setmetatable({X=x,Y=y,Z=z},coords) end
coords.__index=function(a,k)
    if k=="Magnitude" then return math.sqrt(a.X*a.X+a.Y*a.Y+a.Z*a.Z) end
    if k=="Unit" then return a*(1/a.Magnitude) end
    if k=="Dot" then return function(x,y) return x.X*y.X+x.Y*y.Y+x.Z*y.Z end end
end
coords.__mul=function(a,n) return vec3(a.X*n,a.Y*n,a.Z*n) end
coords.__add=function(a,b) return vec3(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
coords.__sub=function(a,b) return vec3(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
local Vector3={new=vec3,zero=vec3(0,0,0)}
local v2={}
local function vec2(x,y)
    return setmetatable({X=x,Y=y,Magnitude=math.sqrt(x*x+y*y)},v2)
end
v2.__add=function(a,b) return vec2(a.X+b.X,a.Y+b.Y) end
v2.__sub=function(a,b) return vec2(a.X-b.X,a.Y-b.Y) end
v2.__mul=function(a,n) return vec2(a.X*n,a.Y*n) end
v2.__index=function(a,k)
    if k=="Unit" then return vec2(a.X/a.Magnitude,a.Y/a.Magnitude) end
end
local Vector2={new=vec2,zero=vec2(0,0)}
local basis={Inverse=obj}
local cf={LookVector=vec3(0,0,-1),Position=vec3(0,3,0),
    Lerp=function(self) return self end, VectorToWorldSpace=function(_,v) return v end,
    PointToObjectSpace=function(_,v) return v end}
local CFrame={new=obj,Angles=function() return cf end,lookAt=obj,identity={}}
local OverlapParams={new=obj}
local RaycastParams={new=obj}
local UDim2={new=obj,fromScale=obj,fromOffset=obj}
local UDim,Color3,TweenInfo={new=obj},{new=obj,fromRGB=obj},{new=obj}
local objects={}
local Instance={new=function(kind)
    local o={ClassName=kind,InputBegan=signal(),Activated=signal(),
        AbsolutePosition=vec2(0,0),AbsoluteSize=vec2(118,118)}
    table.insert(objects,o)
    return o
end}
local function get(name)
    for _,o in ipairs(objects) do if o.Name==name then return o end end
    error("Missing "..name)
end
local touch={TouchEnabled=true,InputBegan=signal(),InputChanged=signal(),InputEnded=signal(),
    TouchMoved=signal(),WindowFocusReleased=signal(),GetFocusedTextBox=noop,IsKeyDown=noop}
local hum={Health=100,FloorMaterial="Concrete",Move=function(self,v) self.dir=v end,SetStateEnabled=noop,FindFirstChildOfClass=noop}
local function joint() return {C0={Rotation=basis},IsA=function() return true end} end
local root={FindFirstChild=joint,CFrame=cf,AssemblyLinearVelocity=Vector3.zero,Position=cf.Position,Parent={}}
local attrs={Mode="Normal",Low=false}
local char={Parent={},Humanoid=hum,HumanoidRootPart=root,Torso={FindFirstChild=joint},
    GetAttribute=function(_,key) return attrs[key] end,WaitForChild=child,FindFirstChildOfClass=function() return hum end,
    GetDescendants=obj,DescendantAdded=signal(),FindFirstChild=function(self,k) return self[k] end}
local player={Character=char,PlayerGui={},WaitForChild=child,CharacterAdded=signal(),CharacterRemoving=signal()}
local players={LocalPlayer=player,PlayerAdded=signal(),PlayerRemoving=signal(),GetPlayers=function() return {player} end}
local now=100
local workspace={CurrentCamera={ViewportSize=vec2(800,400)},WaitForChild=obj,Gravity=196.2,
    GetServerTimeNow=function() return now end, Raycast=noop, Blockcast=noop, GetPartBoundsInBox=obj}
local task={spawn=function(f) f() end}
local op
local event={FireServer=function(_,who,action) assert(who==char) op=action end}
local rs={Movement={Motion={},Space={},WaitForChild=child},MovementIntent=event,WaitForChild=child}
local runService={PreSimulation=signal(),BindToRenderStep=function(self,_,_,fn) self.render=fn end}
local game={GetService=child,UserInputService=touch,Players=players,ReplicatedStorage=rs,
    RunService=runService,CollectionService={HasTag=function(_,bar,tag) return bar.tag==tag end},
    ContextActionService={BindActionAtPriority=function(self,_,fn) self.press=fn end},GuiService={},
    TweenService={Create=function() return {Play=noop} end}}
local script={Parent={WaitForChild=child,Foley={new=noop}}}
local function require(m) return assert(m) end
rs.Movement.Motion=(function()
-- INSERT MOTION
end)()
script.Parent.Motion=rs.Movement.Motion
rs.Movement.Space=(function()
-- INSERT SPACE
end)()
script.Parent.Controls=(function()
-- INSERT CONTROLS
end)()
script.Parent.View=(function()
-- INSERT VIEW
end)()
script.Parent.Rig=(function()
-- INSERT RIG
end)()
script.Parent.Clips={WaitForChild=child}
script.Parent.TerminalUI={mount=noop}
script.Parent.Clips.Survivor=(function()
-- INSERT SURVIVOR
end)()
script.Parent.Clips.Hunter=(function()
-- INSERT HUNTER
end)()
script.Parent.Clips.Air=(function()
-- INSERT AIR
end)()
script.Parent.Clips.Console=(function()
-- INSERT CONSOLE
end)()
script.Parent.Poses=(function()
-- INSERT POSES
end)()
-- INSERT CLIENT
assert(runService.render and current==char and actors[char] and view.look==Vector3.zero)
assert(velocity==Vector3.zero and actors[char].joints[1].value==CFrame.identity)
assert(get("TrainingControls").Parent==player.PlayerGui)
for _,name in ipairs({"CORRER","AGACHAR","NORMAL","PULAR"}) do assert(get(name).Visible) end
for _,button in ipairs(objects) do assert(button.Name~="OLHAR") end
touch.InputBegan.fire({KeyCode="Q"},false)
assert(input.back)
touch.InputEnded.fire({KeyCode="Q"})
assert(not input.back)
local finger={UserInputType="Touch",Position=vec2(59,59)}
get("Direcao").InputBegan.fire(finger)
finger.Position=vec2(59,10)
touch.TouchMoved.fire(finger)
assert(input:move().Z < -0.9)
get("CORRER").Activated.fire()
assert(op=="Sprint" and input.sprint)
-- Render the real controller against a flat test floor, with a fixed camera.
local turns=0
View.render=function(_,i)
    turns+=i.delta.X
    i.delta=Vector2.zero
end
local function frame()
    now+=1/60
    hum.Jump=false
    runService.render(1/60)
    root.AssemblyLinearVelocity=hum.dir*hum.WalkSpeed
end
for i=1,12 do frame() end
assert(hum.WalkSpeed==22)
local cameraTouch={UserInputType="Touch",Position=vec2(520,150),Delta=vec2(30,7)}
touch.InputBegan.fire(cameraTouch,false)
touch.InputChanged.fire(cameraTouch)
local tap={UserInputType="Touch"}
get("PULAR").InputBegan.fire(tap)
frame()
assert(hum.Jump and hum.WalkSpeed==22 and turns>0 and hum.dir.Z< -0.99)
hum.FloorMaterial="Air"
get("PULAR").InputBegan.fire(tap)
frame()
assert(not hum.Jump and hum.WalkSpeed==22)
touch.InputEnded.fire(tap)
touch.InputEnded.fire(cameraTouch)
assert(input:move().Z < -0.9)
hum.FloorMaterial="Concrete"
frame()
get("AGACHAR").Activated.fire()
assert(op=="Crouch")
attrs.Low=true
for i=1,8 do frame() end
assert(hum.WalkSpeed==8)
workspace.GetPartBoundsInBox=function() return {{}} end
get("PULAR").InputBegan.fire(tap)
frame()
assert(not hum.Jump)
workspace.GetPartBoundsInBox=obj
game.ContextActionService.press(nil,"Begin")
frame()
assert(hum.Jump and op=="Jump")
touch.InputEnded.fire(finger)
assert(input:move()==Vector3.zero)
get("NORMAL").Activated.fire()
assert(op=="Mode")
attrs.Mode,attrs.Low="Hunter",false
for i=1,16 do frame() end
assert(get("PULAR").Visible and not get("AGACHAR").Visible)
get("PULAR").InputBegan.fire(tap)
frame()
assert(hum.Jump and velocity.Magnitude==0)
player.CharacterRemoving.fire(char)
attrs.Mode="Normal"
player.CharacterAdded.fire(char)
for i=1,5 do frame() end
assert(get("PULAR").Visible and get("AGACHAR").Visible and not input.sprint)
print("Mobile bootstrap and touch passed")

-- World queries model a single level rail and an optional obstruction.
local rail={CFrame=cf,Size=vec3(10,2.75,1),Position=vec3(0,1.375,-4.8),tag="VaultRail",
    GetAttribute=function() return true end}
local floor={Normal=vec3(0,1,0),Distance=3,Instance={},Position=vec3(0,0,-9)}
workspace.Raycast=function(_,_,direction)
    if direction.Y<0 then return floor end
    return {Normal=vec3(0,0,1),Instance=rail,Distance=4.3}
end
local approach=vec3(0,0,-22)
local route=Space.route(root.Position,approach)
assert(route and route.kind=="Window" and route.power<=M.JumpPower)
get("Direcao").InputBegan.fire(finger)
get("CORRER").Activated.fire()
for i=1,12 do frame() end
get("PULAR").InputBegan.fire(tap)
frame()
assert(hum.Jump and flight and clientState=="Vaulting")
assert(hum.WalkSpeed==22 and hum.dir.Z < -0.99 and hum.JumpPower<=M.JumpPower)
hum.FloorMaterial="Air"
frame()
finger.Position=vec2(110,59)
touch.TouchMoved.fire(finger)
frame()
assert(hum.dir.X>0 and hum.dir.Z<0 and clientState=="Vaulting")
hum.FloorMaterial="Concrete"
attrs.Landed=now
frame()
assert(hum.WalkSpeed==22 and hum.dir.X>0.99 and clientState=="Landing")
rail.tag=nil
assert(not Space.route(root.Position,approach))
rail.tag="VaultRail"
workspace.Blockcast=function() return {} end
assert(not Space.route(root.Position,approach))
workspace.Blockcast=noop
floor.Distance=12
assert(not Space.route(root.Position,approach))
print("Traversal clearance tests passed")

local answers=0
local leaves=0
input.terminal={token=1,goal=cf,answer=function() answers+=1 end,
    leave=function(self) self.token=nil leaves+=1 end}
touch.InputEnded.fire(finger)
game.ContextActionService.press(nil,"Begin")
frame()
assert(not hum.Jump and not get("PULAR").Visible and answers==1)
get("Direcao").InputBegan.fire(finger)
frame()
assert(leaves==1 and hum.dir.X>0)
for i=1,6 do frame() end
assert(get("PULAR").Visible)
print("Input capture and immediate exit passed")
local clips=script.Parent.Clips
local rig=script.Parent.Rig
for _,group in ipairs({clips.Survivor,clips.Hunter,clips.Air,clips.Console}) do
    for id,clip in pairs(group) do
        local last=-1
        for _,key in ipairs(clip.keys) do
            assert(#key==17 and key[1]>last,id)
            last=key[1]
        end
        assert(last==1 and clip.keys[1][1]==0)
        if clip.loop then
            for i=2,17 do assert(clip.keys[1][i]==clip.keys[#clip.keys][i],id) end
        end
        for step=0,100 do
            local row={}
            rig.sample(clip,step/100,row)
            for _,side in ipairs({1,-1}) do
                local x,y,z,angle=rig.leg(row,side,clip.air,clip.low)
                assert(x*side>0 and math.abs(z)<2.5 and math.abs(angle)<1.55,id)
                if not clip.air then
                    assert(y+3-math.cos(angle)-0.5*math.abs(math.sin(angle))> -0.001,id)
                end
                if clip.low then
                    local p,h=math.rad(row[2]),math.rad(row[3])
                    local by,bz=-math.sin(p)*math.cos(h),math.cos(p)*math.cos(h)
                    local edge=math.sin(h)*(x-row[17])+by*(y+math.cos(angle)-row[5])+bz*(z+math.sin(angle)-row[6])
                    edge+=.5*(math.abs(math.sin(h))+math.abs(bz*math.cos(angle)-by*math.sin(angle)))
                    assert(edge<=0.43,id)
                end
            end
        end
    end
end
print("R6 tracks, looping, floor and crouch clearance passed")

-- Mount the full terminal HUD against replicated station fixtures.
local terminalEvent={OnClientEvent=signal(),FireServer=event.FireServer}
rs.TerminalEvent=terminalEvent
rs.Movement.Hacking=(function()
-- HACKING RULES
end)()
local function attr(self,k) return self[k] end
local area={WaitForChild=child,GetAttribute=attr,Completed=0}
local basisStation=setmetatable({PointToObjectSpace=function() return vec3(0,3,3.32) end},{__mul=function() return cf end})
for i=1,5 do
    area["Terminal"..i]={Display={WaitForChild=child,Glass={WaitForChild=child,Output={}}},
        WaitForChild=child,GetAttribute=attr,Origin=basisStation,State=i==1 and "Ready" or "Done",
        Progress=0,Users=0,Lamp1={},Lamp2={},Lamp3={}}
end
workspace.TestFloor=area
workspace.WaitForChild=child
runService.RenderStepped=signal()
task.delay=noop
local newObject=Instance.new
Instance.new=function(kind)
    local o=newObject(kind)
    o.Play,o.Stop,o.Destroy=noop,noop,noop
    return o
end
local hud=(function()
-- TERMINAL HUD
end)()
hud.mount(input)
local function draw()
    now+=.15
    runService.RenderStepped.fire(.15)
end
local function label(text)
    for _,o in ipairs(objects) do if o.Text==text then return o end end
    error("Missing label "..text)
end
draw()
label("HACKEAR").Activated.fire()
assert(op=="Join")
terminalEvent.OnClientEvent.fire("Enter",1,10,2)
area.Terminal1.State="Busy"
draw()
local button=label("CANCELAR")
terminalEvent.OnClientEvent.fire("Check",1,10,{start=now+.1,id=8,angle=93})
draw()
label("TOCAR").InputBegan.fire(tap)
assert(op=="Answer" and not input.terminal.check)
op=nil
label("TOCAR").InputBegan.fire(tap)
assert(not op)
terminalEvent.OnClientEvent.fire("Result",1,10,"Perfect")
draw()
assert(label("PERFEITO   +2%").Visible)
button.Activated.fire()
assert(op=="Leave" and not input.terminal.token)
attrs.Mode="Hunter"
terminalEvent.OnClientEvent.fire("Alert",1,now)
draw()
assert(not button.Visible)
area.Completed=5
area.Terminal1.State="Done"
draw()
assert(label("TODOS OS COMPUTADORES HACKEADOS").Visible)
print("Terminal HUD, single tap, feedback, alert and counter passed")
