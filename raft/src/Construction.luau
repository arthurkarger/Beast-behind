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
    local function avatar(p)
        local hum=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
        return hum and hum.Health>0 and hum.RootPart or nil
    end
    local function berth()
        local x,z=deck:GetAttribute("BerthX"),deck:GetAttribute("BerthZ")
        s.coast=B.berth(x,z,deck:GetAttribute("BerthKind"))
    end
    deck:GetAttributeChangedSignal("BerthX"):Connect(berth)
    deck:GetAttributeChangedSignal("BerthZ"):Connect(berth)
    deck:GetAttributeChangedSignal("BerthKind"):Connect(berth)
    berth()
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
        return B.pose(p,opening)
    end
    local function visual()
        return hull:GetPivot()*cf(0,1.35,0)
    end
    local joints={}
    local function join(q,adding)
        local socket=B.types[q.k][3]
        if socket~="edge" and socket~="corner" then return end
        local function refresh(x,z)
            local key=B.key(x,z,q.h)
            local j=joints[key] or {edges={}}
            joints[key]=j
            if socket=="edge" then j.edges[q.id]=adding and q.k or nil end
            local height=0
            for _,k in pairs(j.edges) do height=math.max(height,(k=="Fence" or k=="Lamp") and 2.9 or k=="Half" and 4 or 8) end
            local form
            if not s.corner[key] and height>0 then form=height==8 and "Seam" or height==4 and "HalfEnd" or "RailEnd" end
            if form~=j.form then
                if j.model then j.model:Destroy() j.model=nil end
                j.form=form
                if form then
                    j.model=Kit.prop(form,hull)
                    j.model:PivotTo(visual()*cf(x*8,q.h*8,z*8))
                end
            end
            if height==0 then joints[key]=nil end
        end
        if socket=="corner" then refresh(q.x,q.z) else
            local x,z,u,w=B.ends(q)
            refresh(x,z) refresh(u,w)
        end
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
        local ready=data and data.ready and data.ready<=t
        q.done=ready==true
        for _,p in ipairs(q.model:GetChildren()) do
            if q.k=="Collector" then
                local n=tonumber(p.Name:match("^Level(%d+)$"))
                if n then p.Transparency=n<=(q.stored or 0) and 0 or 1 end
            elseif p.Name=="Shoot" then p.Transparency=data and 0 or 1
            elseif p.Name=="Soil" then p.Color=Color3.fromHex(data and not data.dry and "402925" or "75462A")
            elseif p.Name=="Crop" or p.Name=="Calyx" then
                p.Transparency=ready and 0 or 1
                if ready and p.Name=="Crop" then
                    p.Color=Color3.fromHex(({Melon="74BD3A",Carrot="FF932E",Tomato="EF5037"})[data.item])
                    p.Size=data.item=="Carrot" and v(.48,.91,.48) or data.item=="Melon" and v(1.12,.97,1.05) or v(.79,.84,.8)
                end
            elseif p.Name=="Embers" then
                if q.k=="Grill" or q.k=="Stove" then
                    local smoke=p:FindFirstChildOfClass("Smoke")
                    if not smoke then
                        smoke=Instance.new("Smoke")
                        smoke.Opacity,smoke.RiseVelocity,smoke.Size=.13,2,.8
                        smoke.Parent=p
                    end
                    smoke.Enabled=data and not ready or false
                end
                p.Color=Color3.fromHex(data and not ready and "FF7824" or "542F28")
                if q.k=="Kiln" then
                    p.Material=data and not ready and Enum.Material.Neon or Enum.Material.SmoothPlastic
                end
            elseif p.Name=="Output" then
                p.Transparency=ready and 0 or 1
                if ready then
                    p.Color=Color3.fromHex(({Glass="95EFF5",Iron="C4DBEA",Copper="F48045",Brick="BD4F36"})[data.item])
                end
            elseif p.Name=="Second" then
                p.Transparency=data and data.qty==2 and 0 or 1
                p.Color=Color3.fromHex(ready and "FFAC53" or "F97676")
            elseif p.Name=="Meal" or p.Name=="Fin" or p.Name=="Sear" then
                p.Transparency=(ready or (data and (q.k=="Grill" or q.k=="Stove"))) and 0 or 1
                if p.Name=="Meal" and (q.k=="Grill" or q.k=="Stove") then p.Color=Color3.fromHex(ready and "FFAC53" or "F97676") end
            end
        end
    end
    local function integrity(q,hp)
        q.hp=hp
        if not hp then return end
        q.colors=q.colors or {}
        for _,part in ipairs(q.model:GetChildren()) do
            if part.Name=="Board" then
                q.colors[part]=q.colors[part] or part.Color
                part.Color=q.colors[part]:Lerp(Color3.fromHex("522D27"),.73*(1-hp/B.durability[q.k]))
            end
        end
    end
    local function add(q,live)
        if s.byId[q.id] then return end
        B.set(s,q,true) join(q,true)
        local model=Kit.prop(q.k,hull)
        q.model=model
        model:PivotTo(visual()*at(q))
        if q.k=="Lamp" or q.k=="HarborLight" then
            local light=Instance.new("PointLight")
            light.Range,light.Brightness,light.Color=17,1.55,Color3.fromHex("FFCB78")
            if q.k=="HarborLight" then light.Range,light.Color=28,Color3.fromHex("9DFFF8") end
            light.Parent=model:FindFirstChild("Wick")
            if q.k=="Lamp" then
                local pivot=visual()*at(q)*cf(0,5.96,0)
                for _,part in ipairs(model:GetChildren()) do
                    if part:IsA("BasePart") and pivot:PointToObjectSpace(part.Position).Y> -1.75 then
                        part:SetAttribute("Socket",at(q)*cf(0,5.96,0))
                        part:SetAttribute("Hanging",pivot:ToObjectSpace(part.CFrame))
                        part:AddTag("TradeWind")
                    end
                end
            end
            local function illuminate()
                local hour=game:GetService("Lighting").ClockTime
                light.Enabled=hour<6.4 or hour>17.7
            end
            illuminate()
            local connection=game:GetService("Lighting"):GetPropertyChangedSignal("ClockTime"):Connect(illuminate)
            model.Destroying:Connect(function() connection:Disconnect() end)
        end
        if q.catch then caught(q,q.catch) end
        integrity(q,q.hp)
        if live then
            local pos=(visual()*at(q)).Position
            for _,part in ipairs(model:GetChildren()) do
                if part:IsA("BasePart") and not B.stations[q.k] then
                    local final=part.Transparency
                    part.Transparency=.72
                    ui.widgets.tween(part,.18,{Transparency=final})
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
    local book
    local function change(mode)
        if book and mode~="journal" then book.show(nil) end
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
        if B.durability[kind] or kind=="Net" then return 0,0 end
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
        if B.types[k][3]=="edge" then
            local cap=(k=="Fence" or k=="Lamp") and "RailEnd" or k=="Half" and "HalfEnd" or "Seam"
            for _,side in ipairs({-4,4}) do
                local tip=Kit.prop(cap,nil)
                tip:PivotTo(cf(side,0,0))
                for _,part in ipairs(tip:GetChildren()) do part.Parent=ghost end
                tip:Destroy()
            end
        end
        for _,p in ipairs(ghost:GetChildren()) do
            local hidden=p.Name=="Meal" or p.Name=="Fin" or p.Name=="Sear" or p.Name=="Shoot" or p.Name=="Crop" or p.Name=="Calyx"
            p.Transparency=hidden and 1 or .46
            p.Material=Enum.Material.SmoothPlastic
            p.CastShadow=false
        end
    end
    function actions.level(n)
        local low,initial=bounds()
        if B.durability[kind] or kind=="Net" then return end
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
        if B.occupied(base(),p,false,Players,avatar) then return false,"Há alguém nesse espaço",red end
        local def=B.types[kind]
        local have=B.total(ui.bag,"Wood")
        local line=def[1].."   •   "..have.."/"..def[2].." madeira"
        local key=B.extra(kind)
        if key then
            line=line.."   "..B.total(ui.bag,key).."/"..def.cost[key].." "..M.items[key].name
        end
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
                local material=B.extra(selected.k)
                local extra=material and refund[material] and "   +"..refund[material].." "..M.items[material].name or ""
                panel:hint(B.types[selected.k][1].."   •   +"..refund.Wood.." madeira"..extra,yellow,0)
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
        lastPose=goal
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
    function actions.book(tab)
        if not ui.bag then return end
        if panel.mode~="journal" then change("journal") end
        book.show(tab)
    end
    panel=newUI(ui,remote,B,M,Kit,actions)
    book=require(Rep:WaitForChild("CrewBook"))(ui,remote,M,B,player,actions)
    function actions.input(input,processed)
        local code=input.KeyCode
        if code==Enum.KeyCode.Escape and ui.block then actions.close() return true end
        if processed then return true end
        if code==Enum.KeyCode.J and (not ui.block or book.mode) then
            if book.mode then actions.close() else actions.book("orders") end
            return true
        end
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
        book.message(op,a,b,c)
        if op=="clearLayout" then
            change("idle")
            for _,q in pairs(s.byId) do q.model:Destroy() end
            for _,j in pairs(joints) do if j.model then j.model:Destroy() end end
            joints={}
            s=B.new()
            berth()
            M.layout=s
        elseif op=="bolt" and s.byId[a] then
            local q=s.byId[a]
            local origin=(visual()*at(q)).Position
            local target=Vector3.new(c.X,origin.Y,c.Z)
            if (target-origin).Magnitude>.1 then q.model:PivotTo(CFrame.lookAt(origin,target)) end
            q.loadedAt=now()+3.25
        elseif op=="durability" and s.byId[a] then
            integrity(s.byId[a],b)
        elseif op=="bag" then panel:refresh()
        elseif op=="layout" then for _,q in ipairs(a) do add(q,false) end
        elseif op=="built" then add(a,true)
        elseif op=="unowned" and s.byId[a] then s.byId[a].owner=0
        elseif op=="removed" and s.byId[a] then
            local q=s.byId[a]
            if panel.id==a then actions.close() end
            view.buildEffect((visual()*at(q)).Position,true)
            q.model:Destroy()
            B.set(s,q,false) join(q,false)
        elseif op=="waterLevel" and s.byId[a] then
            local q=s.byId[a]
            q.stored,q.sequence=b,c
            batch(q,nil,now())
        elseif op=="station" and s.byId[a] then
            local q=s.byId[a]
            q.sequence=c
            batch(q,b,now())
        elseif op=="caught" and s.byId[a] then caught(s.byId[a],b)
        elseif op=="door" and s.byId[a] then toggleDoor(s.byId[a],b)
        elseif op=="chest" and s.byId[a] then
            panel.id,panel.slots,panel.version=a,b,c
            if panel.mode=="chest" then panel:refresh() else change("chest") end
        elseif op=="bench" then
            actions.craft()
            panel:selectStation(a)
        elseif op=="gain" then
            ui:received(a)
            if panel.mode=="craft" then
                local k,n=next(a)
                ui:note("+"..n.."  "..M.items[k].name)
            end
        elseif op=="note" and ui.block then view.buildError() end
    end
    function actions.update(part,t,dt)
        book.tick(part)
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
            if q.batch and q.batch.ready and not q.done and t>=q.batch.ready then batch(q,q.batch,t) end
        end
    end
    function actions.targets(position,t,offer)
        local frame=base()
        local pos=frame:PointToObjectSpace(position)
        local slot,frameAt,clip=B.rest(s,pos)
        if slot and (not ui.tool or clip=="lie") then
            offer("rest",slot,(frame*frameAt).Position,.85,clip=="lie" and "Deitar" or "Sentar")
        end
        if not B.onDeck(s,pos.X,pos.Y,pos.Z) then return end
        if ui.tool=="Hammer" then
            for _,q in pairs(s.byId) do
                if q.hp and q.hp<B.durability[q.k] then
                    local xyz=v(B.xyz(q))
                    if (xyz-pos).Magnitude<=B.useRange then
                        offer("tool",q.id,frame:PointToWorldSpace(xyz),1.4,"Reparar "..q.hp)
                    end
                end
            end
        end
        for _,q in pairs(s.interact) do
            local xyz=v(B.xyz(q))
            if (xyz-pos).Magnitude<=B.useRange then
                local label
                if q.k=="Door" then label=q.open and "Fechar" or "Abrir"
                elseif B.benches[q.k] then label=B.types[q.k][1]
                elseif q.k=="Launcher" then
                    local waitTime=math.ceil((q.loadedAt or 0)-t)
                    label=waitTime>0 and "Recarregando  "..waitTime or "Disparar  •  "..B.total(ui.bag,"Ammo").." dardos"
                elseif q.k=="Net" then label="Rede  "..#q.catch.."/5"
                elseif q.k=="Collector" then label="Água  "..(q.stored or 0).."/8"
                elseif q.k=="Chest" then label="Abrir baú"
                elseif q.batch and q.batch.dry then label="Regar"
                elseif q.batch then
                    local left=math.ceil(q.batch.ready-t)
                    label=left>0 and left.." s" or "Recolher"
                elseif q.k=="Planter" then label="Plantar"
                elseif q.k=="Kiln" then
                    local slot=ui.bag and ui.bag[ui.selected]
                    local k=slot and M.smelts[slot.k]
                    label=k and M.items[k].name or "Fundir"
                elseif q.k=="Stove" then label="Cozinhar"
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
