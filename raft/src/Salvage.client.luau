local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local Rep=game:GetService("ReplicatedStorage")
local player=Players.LocalPlayer
local remote=Rep:WaitForChild("OceanPlay")
local M=require(Rep:WaitForChild("Scavenge"))
local view=require(Rep:WaitForChild("HaulView"))
local ui=require(Rep:WaitForChild("PackView"))(remote)
local center=M.flat(workspace:WaitForChild("Raft"):WaitForChild("Deck").Position)
local function clock() return workspace:GetServerTimeNow() end
local function root()
    local ch=player.Character
    return ch and ch:FindFirstChild("HumanoidRootPart")
end
local function phase()
    local rig=view.rigs[player]
    return rig and rig.phase or "idle"
end
local function direction(pos)
    local cam=workspace.CurrentCamera
    local cursor=UIS:GetMouseLocation()
    local ray
    if ui.mobile then
        local xy=ui.dot.AbsolutePosition+ui.dot.AbsoluteSize*.5
        ray=cam:ScreenPointToRay(xy.X,xy.Y)
    else
        ray=cam:ViewportPointToRay(cursor.X,cursor.Y)
    end
    local d=ray.Direction
    local far=ray.Origin+d*(d.Y<-.02 and math.clamp(-ray.Origin.Y/d.Y,1,300) or 150)
    local delta=M.flat(far-pos)
    if delta.Magnitude<.1 then delta=M.flat(cam.CFrame.LookVector) end
    return delta.Magnitude<.01 and Vector3.new(0,0,-1) or delta.Unit
end
local holding,heldAt,nearest
local function cancel()
    holding=nil
    remote:FireServer("cancel")
end
local build=require(Rep:WaitForChild("Construction"))(ui,remote,M,view,root,phase,cancel)
local frozen=false
local function freeze()
    local value=player:GetAttribute("TravelCamera")==true
    if value and not frozen then
        holding=nil
        build.close()
        if ui.open then ui:toggle() end
        view.aim(nil)
    end
    frozen=value
    ui.screen.Enabled=not value
end
player:GetAttributeChangedSignal("TravelCamera"):Connect(freeze)
freeze()
local function take()
    if nearest and not ui.open and not ui.block then remote:FireServer("take",nearest.id) end
end
local function press(input)
    if ui.block or ui.open or not ui.hook or holding then return end
    local ph=phase()
    if ph=="fly" or ph=="float" then remote:FireServer("reel") return end
    local part=root()
    if ph~="idle" or not part or not M.onDeck(part.Position,center) then return end
    holding,heldAt=input,clock()
    remote:FireServer("charge")
end
local function up(input)
    if not holding or (holding~=input and input.UserInputType~=Enum.UserInputType.MouseButton1) then return end
    holding=nil
    local part=root()
    if ui.open or not part or input.UserInputState==Enum.UserInputState.Cancel then cancel() return end
    remote:FireServer("cast",direction(part.Position))
end
local codes={Enum.KeyCode.One,Enum.KeyCode.Two,Enum.KeyCode.Three,Enum.KeyCode.Four,Enum.KeyCode.Five,Enum.KeyCode.Six}
UIS.InputBegan:Connect(function(input,processed)
    if frozen or build.input(input,processed) then return end
    local code=input.KeyCode
    if code==Enum.KeyCode.I then ui:toggle()
    elseif code==Enum.KeyCode.Q then cancel()
    elseif code==Enum.KeyCode.E then take()
    elseif input.UserInputType==Enum.UserInputType.MouseButton1 and not ui.mobile then press(input)
    else
        for i,c in ipairs(codes) do if c==code then ui:choose(i) break end end
    end
end)
UIS.InputEnded:Connect(up)
UIS.WindowFocusReleased:Connect(function() if holding then cancel() end end)
ui.action.InputBegan:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then press(input) end
end)
ui.cancel.Activated:Connect(cancel)
ui.pickup.Activated:Connect(take)
player.CharacterRemoving:Connect(function() holding=nil end)
Players.PlayerRemoving:Connect(view.leave)
remote.OnClientEvent:Connect(function(op,a,b,c,d)
    if op=="bag" then ui:setBag(a,b)
    elseif op=="rig" then
        if a==player and b.phase=="idle" then holding=nil end
        view.rig(a,b)
    elseif op=="add" then view.add(a)
    elseif op=="gone" then view.gone(a)
    elseif op=="earned" then
        view.earned(a,b,d)
        if a==player then ui:received(c) end
    elseif op=="note" then ui:note(a) end
    build.message(op,a,b,c)
end)
remote:FireServer("sync")
local claimed={}
Run.RenderStepped:Connect(function(dt)
    local t=clock()
    if frozen then view.update(t,dt) return end
    local part=root()
    local ph=phase()
    local canCast=part~=nil and M.onDeck(part.Position,center)
    if holding and (ui.open or not canCast or t-heldAt>9) then cancel() end
    local held=holding and math.max(0,t-heldAt) or 0
    local range=0
    if holding and canCast then
        local target=M.target(part.Position,direction(part.Position),held,center)
        range=(target-M.flat(part.Position)).Magnitude
        view.aim(part.Position+Vector3.new(0,1,0),target)
    else view.aim(nil) end
    nearest=nil
    if part and ph=="idle" and not ui.open and not ui.block then
        table.clear(claimed)
        for _,rig in pairs(view.rigs) do
            if rig.cargo then for _,id in ipairs(rig.cargo) do claimed[id]=true end end
        end
        local best=M.reach-.25
        for id,entry in pairs(view.floats) do
            local d=(M.drift(entry.f,t)-part.Position).Magnitude
            if d<best and not claimed[id] then nearest=entry.f best=d end
        end
    end
    ui:update(holding and "charge" or ph,canCast,held,range,nearest)
    build.update(part,t,dt)
    view.update(t,dt)
end)
