-- Client bootstrap smoke test. The workflow appends the production modules
-- via sed. These stubs model input events, not the Roblox physics engine.
local function signal()
    return {Connect=function(self,fn) self.fire=fn return {} end}
end
local function child(self,key) return assert(self[key],key) end
local function noop() end
local function obj() return {} end
local function enum() return setmetatable({},{__index=function(_,k) return k end}) end
local Enum={ScreenInsets=enum(),Font=enum(),ApplyStrokeMode=enum(),UserInputType=enum(),
    KeyCode=enum(),EasingStyle=enum(),RaycastFilterType=enum(),HumanoidStateType=enum(),
    RenderPriority={Camera={Value=200}},Material=enum()}
local coords={__eq=function(a,b) return a.X==b.X and a.Y==b.Y and a.Z==b.Z end}
local function vec3(x,y,z) return setmetatable({X=x,Y=y,Z=z},coords) end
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
local CFrame={new=obj,Angles=obj,identity={}}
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
local hum={Health=100,SetStateEnabled=noop,FindFirstChildOfClass=noop}
local function joint() return {C0={Rotation=basis},IsA=function() return true end} end
local root={FindFirstChild=joint,CFrame={LookVector=Vector3.new(0,0,-1)}}
local char={Parent={},Humanoid=hum,HumanoidRootPart=root,Torso={FindFirstChild=joint},
    GetAttribute=noop,WaitForChild=child,FindFirstChildOfClass=function() return hum end,
    GetDescendants=obj,DescendantAdded=signal(),FindFirstChild=function(self,k) return self[k] end}
local player={Character=char,PlayerGui={},WaitForChild=child,CharacterAdded=signal(),CharacterRemoving=signal()}
local players={LocalPlayer=player,PlayerAdded=signal(),PlayerRemoving=signal(),GetPlayers=function() return {player} end}
local workspace={CurrentCamera={},WaitForChild=obj}
local task={spawn=function(f) f() end}
local op
local event={FireServer=function(_,who,action) assert(who==char) op=action end}
local rs={Movement={Motion={},Space={},WaitForChild=child},MovementIntent=event,WaitForChild=child}
local runService={PreSimulation=signal(),BindToRenderStep=function(self,_,_,fn) self.render=fn end}
local game={GetService=child,UserInputService=touch,Players=players,ReplicatedStorage=rs,
    RunService=runService,ContextActionService={BindActionAtPriority=noop},GuiService={},
    TweenService={Create=function() return {Play=noop} end}}
local script={Parent={WaitForChild=child,Foley={new=noop}}}
local function require(m) return assert(m) end
script.Parent.Controls=(function()
-- INSERT CONTROLS
end)()
script.Parent.View=(function()
-- INSERT VIEW
end)()
script.Parent.Poses=(function()
-- INSERT POSES
end)()
-- INSERT CLIENT
assert(runService.render and current==char and actors[char] and view.look==Vector3.zero)
assert(velocity==Vector3.zero and actors[char].joints[1].value==CFrame.identity)
assert(get("TrainingControls").Parent==player.PlayerGui)
for _,name in ipairs({"CORRER","AGACHAR","NORMAL","OLHAR"}) do assert(get(name).Visible) end
local finger={UserInputType="Touch",Position=vec2(59,59)}
get("Direcao").InputBegan.fire(finger)
finger.Position=vec2(59,10)
touch.TouchMoved.fire(finger)
assert(input:move().Z < -0.9)
get("CORRER").Activated.fire()
assert(op=="Sprint" and input.sprint)
touch.InputEnded.fire({})
assert(input:move().Z < -0.9)
touch.InputEnded.fire(finger)
assert(input:move()==Vector3.zero)
get("NORMAL").Activated.fire()
assert(op=="Mode")
print("Mobile bootstrap and touch passed")
