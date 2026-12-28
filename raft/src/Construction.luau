-- One client controller for the shared raft. No per-piece Heartbeat connections.
local Rep=game:GetService("ReplicatedStorage")
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local B=require(Rep:WaitForChild("BuildRules"))
local Kit=require(Rep:WaitForChild("Kit"))
local newUI=require(Rep:WaitForChild("WorkshopUI"))
local cf,rot,v=CFrame.new,CFrame.Angles,Vector3.new
local green,red,yellow=Color3.fromHex("8EFF79"),Color3.fromHex("FF6757"),Color3.fromHex("FFCB42")
local function now() return workspace:GetServerTimeNow() end
return function(ui,remote,M,view,root,phase,cancel)
    local player=Players.LocalPlayer
    local raft=workspace:WaitForChild("Raft")
    local hull=raft:WaitForChild("Hull")
    local deck=raft:WaitForChild("Deck")
    local solids=raft:WaitForChild("StructureCollision")
    local function base() return deck.CFrame*cf(0,deck.Size.Y/2,0) end
    local filter=RaycastParams.new()
    filter.FilterType=Enum.RaycastFilterType.Include
    filter.FilterDescendantsInstances={solids,deck}
    local s=B.new()
    M.rules,M.layout=B,s
    local actions={}
    local panel,ghost,preview,selected,kind,lastTint,lastPose,manualRotation
    local layer,angle,nextScan,ready=0,0,0,0
    local focus=Instance.new("Highlight")
    focus.Name="Dismantle"
    focus.Enabled=false
    focus.FillTransparency=.45
    focus.OutlineColor=Color3.new(1,1,1)
    focus.DepthMode=Enum.HighlightDepthMode.Occluded
    focus.Parent=workspace
    local function at(p,opening)
        local frame=cf(B.xyz(p))*rot(0,-p.r*math.pi/2,0)
        if p.k=="Door" then frame=frame*B.hinge(opening or (p.open and 1 or 0)) end
        return frame
    end
    local function visual()
        return hull:GetPivot()*cf(0,1.35,0)
    end
    local function caught(q,list)
        if q.items then q.items:Destroy() end
        q.catch=list
        local display=Instance.new("Model")
        display.Name="Capturas"
        display.Parent=q.model
        q.items=display
        for i,item in ipairs(list) do
            local prop=Kit.prop(item.k..item.variant,display)
            prop:ScaleTo(.53)
            local a=(i-1)*math.pi*.4
            prop:PivotTo(visual()*at(q)*cf(1.75*math.sin(a),.16,1.75*math.cos(a))*rot(0,a,0))
        end
    end
    local function batch(q,data,t)
        q.batch=data
        local ready=data and data.ready<=t
        q.done=ready==true
        for _,p in ipairs(q.model:GetChildren()) do
            if p.Name=="Embers" then p.Color=Color3.fromHex(data and not ready and "FF7824" or "542F28")
            elseif p.Name=="Meal" or p.Name=="Fin" or p.Name=="Sear" then
                p.Transparency=(ready or (data and q.k=="Grill")) and 0 or 1
                if p.Name=="Meal" and q.k=="Grill" then p.Color=Color3.fromHex(ready and "FFAC53" or "F97676") end
            end
        end
    end
    local function add(q,live)
        if s.byId[q.id] then return end
        B.set(s,q,true)
        local model=Kit.prop(q.k,hull)
        q.model=model
        model:PivotTo(visual()*at(q))
        if q.catch then caught(q,q.catch) end
        if live then
            local pos=(visual()*at(q)).Position
            for _,part in ipairs(model:GetChildren()) do
                if part:IsA("BasePart") and not B.stations[q.k] then
                    part.Transparency=.63
                    ui.widgets.tween(part,.18,{Transparency=0})
                end
            end
            view.buildEffect(pos,false)
            if q.owner==player.UserId then
                ui:note("Construção concluída")
            end
        end
        if B.stations[q.k] then batch(q,q.batch,now()) end
    end
    local function toggleDoor(q,open)
        q.open=open
        local value=Instance.new("NumberValue")
        value.Value=open and 0 or 1
        local conn=value.Changed:Connect(function(n)
            if q.model.Parent then q.model:PivotTo(visual()*at(q,n)) end
        end)
        ui.widgets.tween(value,.21,{Value=open and 1 or 0})
        task.delay(.24,function()
            conn:Disconnect()
            value:Destroy()
            if q.model.Parent then q.model:PivotTo(visual()*at(q)) end
        end)
    end
    local function resetPreview()
        if ghost then ghost:Destroy() ghost=nil end
        selected,preview,lastTint,lastPose=nil,nil,nil,nil
        focus.Enabled=false
        focus.Adornee=nil
    end
    local function change(mode)
        local old=panel.mode
        if old=="chest" and mode~="chest" then
            remote:FireServer("closeChest")
            panel.id,panel.slots=nil,nil
        end
        if mode~="idle" then
            cancel()
            if ui.open then ui:toggle() end
        end
        resetPreview()
        panel:modeTo(mode,kind)
    end
    function actions.close()
        local wasCraft=panel.mode=="craft"
        change("idle")
        if wasCraft and not ui.open then ui:toggle() end
    end
    function actions.list() change("menu") end
    function actions.build()
        if not ui.bag then return end
        if panel.mode=="idle" then actions.list() else actions.close() end
    end
    function actions.remove()
        if not ui.bag then return end
        if panel.mode=="remove" then actions.list() else change("remove") end
    end
    function actions.craft() panel.n=1 change("craft") end
    local function bounds()
        if kind=="Foundation" or kind=="Net" then return 0,0 end
        local part=root()
        local floor=part and math.max(0,math.floor((part.Position.Y-base().Position.Y)/8)) or 0
        local higher=kind=="Floor" or kind=="Roof" or kind=="Flat"
        return higher and 1 or 0,floor+(higher and 1 or 0)
    end
    function actions.select(k)
        kind=k
        local _,start=bounds()
        layer,angle,manualRotation=start,0,false
        change("place")
        ghost=Kit.prop(k,nil)
        for _,p in ipairs(ghost:GetChildren()) do
            p.Transparency=.46
            p.Material=Enum.Material.SmoothPlastic
            p.CastShadow=false
        end
    end
    function actions.level(n)
        local low,initial=bounds()
        if kind=="Foundation" or kind=="Net" then return end
        layer=math.clamp(layer+n,low,initial+2)
    end
    function actions.rotate()
        if panel.mode=="place" then
            angle=((preview and preview.r or angle)+1)%4
            manualRotation=true
        end
    end
    local function ray()
        local camera=workspace.CurrentCamera
        if ui.mobile then
            local dot=panel.cross
            local pos=dot.AbsolutePosition+dot.AbsoluteSize*.5
            return camera:ScreenPointToRay(pos.X,pos.Y)
        end
        local p=UIS:GetMouseLocation()
        return camera:ViewportPointToRay(p.X,p.Y)
    end
    local function findCandidate(beam)
        local o=base():PointToObjectSpace(beam.Origin)
        local d=base():VectorToObjectSpace(beam.Direction)
        if math.abs(d.Y)<.006 then return end
        -- When the camera is below the next storey, aim at its supporting floor.
        local plane=layer*8
        if layer>0 and o.Y<plane+1 and d.Y<0 then plane=plane-8 end
        local dist=(plane-o.Y)/d.Y
        if dist<0 or dist>95 then return end
        local hit=o+d*dist
        local x,z=B.cell(hit.X),B.cell(hit.Z)
        local t=B.types[kind][3]
        local r=angle
        if t=="corner" then x,z=B.cell(hit.X+4),B.cell(hit.Z+4)
        elseif t=="edge" or t=="door" then
            local u,w=hit.X-x*8-4,hit.Z-z*8-4
            if not manualRotation then
                if math.abs(u)>math.abs(w) then r=u>0 and 1 or 3 else r=w>0 and 2 or 0 end
            end
            if t=="door" and not manualRotation then
                local frame=s.edge[B.edge(x,z,layer,r)]
                if frame and frame.k=="Frame" then x,z,r=frame.x,frame.z,frame.r end
            end
        end
        return {x=x,z=z,h=layer,k=kind,r=r}
    end
    local function check(p,pos)
        if not p then return false,"Mire na jangada",red end
        if not B.onDeck(s,pos.X,pos.Y,pos.Z) then return false,"Volte à jangada",red end
        if (pos-v(B.xyz(p))).Magnitude>B.reach then return false,"Chegue mais perto",red end
        local ok,why=B.valid(s,p)
        if not ok then return false,why,red end
        local def=B.types[kind]
        local have=B.total(ui.bag,"Wood")
        local line=def[1].."   •   "..have.."/"..def[2].." madeira"
        if B.stations[kind] then
            local key=B.stations[kind].extra
            line=line.."   "..B.total(ui.bag,key).."/"..def.cost[key].." "..M.items[key].name
        end
        if kind=="Net" then line=line.."   "..B.total(ui.bag,"Rope").."/3 cordas" end
        if not B.canPay(ui.bag,def.cost) then return false,line,yellow end
        return true,line,green
    end
    local function aim(pos,dt)
        local beam=ray()
        if panel.mode=="remove" then
            local hit=workspace:Raycast(beam.Origin,beam.Direction*96,filter)
            local id=hit and hit.Instance.Parent:GetAttribute("BuildId")
            selected=id and s.byId[id]
            focus.Adornee=selected and selected.model or nil
            focus.Enabled=selected~=nil
            focus.FillColor=red
            if selected then
                local refund=B.refund(selected)
                panel:hint(B.types[selected.k][1].."   •   +"..refund.Wood.." madeira"..(refund.Rope and "   +1 corda" or ""),yellow,0)
            else panel:hint(hit and "Fundação principal protegida" or "Mire em uma peça para remover",yellow,0) end
            return
        end
        preview=findCandidate(beam)
        local _,message,tint=check(preview,pos)
        panel:hint(message,tint,layer)
        if not preview then ghost.Parent=nil lastPose=nil return end
        if lastTint~=tint then
            for _,p in ipairs(ghost:GetChildren()) do p.Color=tint end
            lastTint=tint
        end
        local goal=at(preview)
        if lastPose and dt>0 then lastPose=lastPose:Lerp(goal,1-math.exp(-32*dt)) else lastPose=goal end
        ghost:PivotTo(visual()*lastPose)
        ghost.Parent=hull
    end
    function actions.confirm()
        local part=root()
        if not part or now()<ready or (panel.mode~="remove" and panel.mode~="place") then return end
        ready=now()+.16
        local pos=base():PointToObjectSpace(part.Position)
        aim(pos,0)
        if panel.mode=="place" then
            local ok,msg,tint=check(preview,pos)
            if not ok then ui:note(tint==yellow and "Faltam materiais" or msg) view.buildError() return end
            remote:FireServer("place",kind,preview.x,preview.z,preview.h,preview.r)
        elseif selected then
            remote:FireServer("salvage",selected.id)
        end
    end
    panel=newUI(ui,remote,B,M,Kit,actions)
    function actions.input(input,processed)
        local code=input.KeyCode
        if code==Enum.KeyCode.Escape and ui.block then actions.close() return true end
        if processed then return true end
        if code==Enum.KeyCode.B then actions.build() return true end
        if code==Enum.KeyCode.X and not ui.open and panel.mode~="chest" and panel.mode~="craft" then actions.remove() return true end
        if ui.block then
            if code==Enum.KeyCode.R then actions.rotate()
            elseif code==Enum.KeyCode.Q then actions.close()
            elseif not ui.mobile and input.UserInputType==Enum.UserInputType.MouseButton1 then actions.confirm() end
            return true
        end
        return false
    end
    function actions.message(op,a,b,c)
        if op=="bag" then panel:refresh()
        elseif op=="layout" then for _,q in ipairs(a) do add(q,false) end
        elseif op=="built" then add(a,true)
        elseif op=="unowned" and s.byId[a] then s.byId[a].owner=0
        elseif op=="removed" and s.byId[a] then
            local q=s.byId[a]
            if panel.id==a then actions.close() end
            view.buildEffect((visual()*at(q)).Position,true)
            q.model:Destroy()
            B.set(s,q,false)
        elseif op=="station" and s.byId[a] then
            local q=s.byId[a]
            q.sequence=c
            batch(q,b,now())
        elseif op=="caught" and s.byId[a] then caught(s.byId[a],b)
        elseif op=="door" and s.byId[a] then toggleDoor(s.byId[a],b)
        elseif op=="chest" and s.byId[a] then
            panel.id,panel.slots,panel.version=a,b,c
            if panel.mode=="chest" then panel:refresh() else change("chest") end
        elseif op=="gain" then
            ui:received(a)
            if panel.mode=="craft" then ui:note(a.Rod and "Vara de pesca pronta" or "+"..a.Rope..(a.Rope==1 and " corda" or " cordas")) end
        elseif op=="note" and ui.block then view.buildError() end
    end
    function actions.update(part,t,dt)
        if not part then return end
        local targeting=panel.mode=="place" or panel.mode=="remove"
        if not targeting and t<nextScan then return end
        local pos=base():PointToObjectSpace(part.Position)
        if targeting then aim(pos,dt) return end
        nextScan=t+.13
        if panel.mode=="chest" then
            local q=s.byId[panel.id]
            if not q or (v(B.xyz(q))-pos).Magnitude>B.useRange or not B.onDeck(s,pos.X,pos.Y,pos.Z) then actions.close() end
            return
        end
        for _,q in pairs(s.interact) do
            if q.batch and not q.done and t>=q.batch.ready then batch(q,q.batch,t) end
        end
    end
    function actions.targets(position,t,offer)
        local frame=base()
        local pos=frame:PointToObjectSpace(position)
        if not B.onDeck(s,pos.X,pos.Y,pos.Z) then return end
        for _,q in pairs(s.interact) do
            local xyz=v(B.xyz(q))
            if (xyz-pos).Magnitude<=B.useRange then
                local label
                if q.k=="Door" then label=q.open and "Fechar" or "Abrir"
                elseif q.k=="Net" then label="Rede  "..#q.catch.."/5"
                elseif q.k=="Chest" then label="Abrir baú"
                elseif q.batch then
                    local left=math.ceil(q.batch.ready-t)
                    label=left>0 and left.." s" or "Recolher"
                else label=q.k=="Grill" and "Assar" or "Purificar" end
                offer("use",q.id,frame:PointToWorldSpace(xyz),q.k=="Net" and .45 or 3.2,label,q.sequence or 0)
            end
        end
    end
    player.CharacterRemoving:Connect(function()
        change("idle")
        if ui.open then ui:toggle() end
    end)
    game:GetService("GuiService").MenuOpened:Connect(function()
        if ui.block then actions.close() end
    end)
    return actions
end
