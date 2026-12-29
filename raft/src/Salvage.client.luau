local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local Rep=game:GetService("ReplicatedStorage")
local player=Players.LocalPlayer
local remote=Rep:WaitForChild("OceanPlay")
local M=require(Rep:WaitForChild("Scavenge"))
local view=require(Rep:WaitForChild("HaulView"))
local ui=require(Rep:WaitForChild("PackView"))(remote)
local deck=workspace:WaitForChild("Raft"):WaitForChild("Deck")
view.reef=require(Rep:WaitForChild("ReefView"))(M,deck,ui)
-- Per-player paint on the shared hull, without competing color changes by crew members.
local function paint()
    if not player:GetAttribute("PassRaft") then return end
    local tint=({"2BCBB6","FF7359","7677F5"})[player:GetAttribute("Trim") or 1]
    for _,piece in ipairs(deck.Parent.Hull.Beams:GetChildren()) do
        if piece.Name=="Teak trim" then piece.Color=Color3.fromHex(tint) end
    end
end
player:GetAttributeChangedSignal("PassRaft"):Connect(paint)
player:GetAttributeChangedSignal("Trim"):Connect(paint)
paint()
local center=M.flat(deck.Position)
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
local holding,heldAt,mode
local function sky()
    local cam=workspace.CurrentCamera
    return cam and cam.CFrame.LookVector.Y>.17
end
local function cancel()
    holding=nil
    remote:FireServer("cancel")
end
local build=require(Rep:WaitForChild("Construction"))(ui,remote,M,view,root,phase,cancel)
local life=require(Rep:WaitForChild("SurvivalHUD"))(ui,remote,M,view,build,player)
local results=require(Rep:WaitForChild("VoyageResult"))(ui,remote,player,view)
local depths=require(Rep:WaitForChild("TerrorView"))(M,deck,view,ui)
local frozen=false
local function freeze()
    local value=player:GetAttribute("TravelCamera")==true or player:GetAttribute("BossCamera")==true
    if value and not frozen then
        holding=nil
        build.close()
        if ui.open then ui:toggle() end
        view.aim(nil)
    end
    frozen=value
    ui.screen.Enabled=not value and not results.blocked
end
player:GetAttributeChangedSignal("TravelCamera"):Connect(freeze)
player:GetAttributeChangedSignal("BossCamera"):Connect(freeze)
freeze()
local function press(input)
    if ui.block or ui.open or holding then return end
    local ph=phase()
    if ui.tool=="Cup" and sky() and ph=="idle" then
        holding,heldAt,mode=input,clock(),"fill"
        remote:FireServer("rainCup")
        return
    end
    if ui.tool=="DepthGun" or ui.tool=="Fang" or ui.tool=="CoralBlade" or ui.tool=="Harpoon" or ui.tool=="IronSpear" or ui.tool=="Spear" then
        local cam=workspace.CurrentCamera
        local xy=ui.mobile and (ui.dot.AbsolutePosition+ui.dot.AbsoluteSize*.5) or UIS:GetMouseLocation()
        local ray=ui.mobile and cam:ScreenPointToRay(xy.X,xy.Y) or cam:ViewportPointToRay(xy.X,xy.Y)
        local part=root()
        if part then
            local goal=ray.Origin+ray.Direction*math.max(32,(ray.Origin-part.Position).Magnitude+18)
            remote:FireServer("tool",(goal-part.Position).Unit)
        end
        return
    end
    if ui.tool then life.tool() return end
    if ui.meal then remote:FireServer("eat",ui.selected,ui.meal) return end
    if ui.rod then
        local part=root()
        if not part then return end
        if ph=="idle" then
            if not M.onDeck(part.Position,center) then return ui:note("Pesque da jangada") end
            holding,heldAt,mode=input,clock(),"windup"
            remote:FireServer("windup")
        elseif ph=="bite" or ph=="fight" then
            holding,heldAt,mode=input,clock(),"tension"
            remote:FireServer(ph=="bite" and "fish" or "tension",true)
        end
        return
    end
    if not ui.hook then return end
    if ph=="fly" or ph=="float" then remote:FireServer("reel") return end
    local part=root()
    if ph~="idle" or not part or not M.onDeck(part.Position,center) then return end
    holding,heldAt,mode=input,clock(),"charge"
    remote:FireServer("charge")
end
local function up(input)
    if not holding or (holding~=input and (holding.UserInputType~=Enum.UserInputType.MouseButton1
        or input.UserInputType~=Enum.UserInputType.MouseButton1)) then return end
    holding=nil
    local part=root()
    if ui.open or not part or input.UserInputState==Enum.UserInputState.Cancel then cancel() return end
    if mode=="tension" then remote:FireServer("tension",false)
    elseif mode=="fill" then remote:FireServer("cancel")
    else remote:FireServer(mode=="windup" and "castRod" or "cast",direction(part.Position)) end
end
local codes={Enum.KeyCode.One,Enum.KeyCode.Two,Enum.KeyCode.Three,Enum.KeyCode.Four,Enum.KeyCode.Five,Enum.KeyCode.Six}
UIS.InputBegan:Connect(function(input,processed)
    if frozen or results.blocked or build.input(input,processed) then return end
    local code=input.KeyCode
    if code==Enum.KeyCode.I then ui:toggle()
    elseif code==Enum.KeyCode.Q then cancel()
    elseif code==Enum.KeyCode.E or code==Enum.KeyCode.F then life.use()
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
player.CharacterRemoving:Connect(function() holding=nil end)
Players.PlayerRemoving:Connect(view.leave)
local tutorial=ui.widgets.text(ui.screen,"FirstWatch","",0,0,325,34,15,Color3.fromHex("FFF9E9"),2)
tutorial.Position=UDim2.new(.5,0,0,70)
tutorial.AnchorPoint=Vector2.new(.5,0)
tutorial.TextWrapped=true
tutorial.Visible=false
local function fitHint()
    tutorial.Size=UDim2.fromOffset(math.max(90,math.min(325,ui.screen.AbsoluteSize.X-36)),38)
end
ui.screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitHint)
fitHint()
local B=require(Rep:WaitForChild("BuildRules"))
local goal,nextTip=1,0
local function guide(t)
    if t<nextTip then return end
    nextTip=t+.4
    local voyage=Rep:GetAttribute("Voyage") or ""
    local bag=ui.bag
    if goal>4 or not bag or not voyage:match("^1|Active|") or ui.open or ui.block or results.blocked then
        tutorial.Visible=false
        return
    end
    if goal==1 and B.total(bag,"Leaf")>=2 then goal=2 end
    if goal==2 and B.total(bag,"Rope")>0 then goal=3 end
    if goal==3 and (M.layout.count>0 or B.total(bag,"Wood")>=4) then goal=4 end
    if goal==4 and M.layout.count>0 then goal=5 end
    tutorial.Text=({"Lance o gancho e recolha 2 fibras","Mochila → Fabricar → Corda","Junte 4 madeiras para ampliar a jangada","Construir → Fundações → Madeira"})[goal] or ""
    tutorial.Visible=goal<5
end
remote.OnClientEvent:Connect(function(op,a,b,c,d,extra)
    depths.receive(op,a,b,c,d,extra)
    if op=="score" then results.show(a,b,c,d,extra)
    elseif op=="reef" then view.reef.show(a,b)
    elseif op=="deposit" then view.reef.deposit(a,b)
    elseif op=="impact" then view.impact(a,b,c,d,extra)
    elseif op=="perform" then view.action(a,b,c,d)
    elseif op=="shark" then M.layout.predator=a or nil view.shark(a,b,c,d,extra)
    elseif op=="biteFX" then view.biteFX(a,b)
    elseif op=="air" then life.air(a,b)
    elseif op=="runners" then view.runners(a,b)
    elseif op=="breaker" then view.breaker(a)
    elseif op=="vitals" then life.vitals(a,b)
    elseif op=="bite" then life.bite(a,b)
    elseif op=="pull" then
        local rig=view.rigs[a]
        if rig and rig.phase=="fight" then rig.pull=b end
    elseif op=="tug" then
        local rig=view.rigs[player]
        if rig and rig.start==a then rig.cursor,rig.progress,rig.stalled=b,c,d end
    elseif op=="bag" then ui:setBag(a,b)
    elseif op=="rig" then
        if a==player and (b.phase=="idle" or b.phase=="land") then holding=nil end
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
Run.RenderStepped:Connect(function(dt)
    center=M.flat(deck.Position)
    local t=clock()
    guide(t)
    view.reef.update(t,center)
    if frozen or results.blocked then view.update(t,dt) return end
    local part=root()
    local ph=phase()
    local canCast=part~=nil and M.onDeck(part.Position,center)
    if holding and (ui.open or ui.block or not part or
        (mode=="fill" and (not sky() or t-heldAt>5)) or
        (mode~="fill" and (not canCast or (mode~="tension" and t-heldAt>9)))) then cancel() end
    local held=holding and math.max(0,t-heldAt) or 0
    local range=0
    if holding and canCast and (mode=="windup" or mode=="charge") then
        local power=mode=="windup" and M.power(held)*M.chargeTime or held
        local target=M.target(part.Position,direction(part.Position),power,center)
        range=(target-M.flat(part.Position)).Magnitude
        view.aim(part.Position+Vector3.new(0,1,0),target)
    else view.aim(nil) end
    local state=holding and (mode=="windup" or mode=="charge") and mode or ph
    ui:update(state,canCast,held,range)
    life.update(part,t,state,held,holding and mode=="tension",dt)
    build.update(part,t,dt)
    view.update(t,dt)
end)
