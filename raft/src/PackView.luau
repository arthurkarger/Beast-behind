-- Mouse and touch use the same two-tap move operation, including the hotbar.
local Rep=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local Tween=game:GetService("TweenService")
local Kit=require(Rep:WaitForChild("Kit"))
local M=require(Rep:WaitForChild("Scavenge"))
local rgb,at,px=Color3.fromRGB,UDim2.new,UDim2.fromOffset
local ink,night,edge,foam,gold,mint=rgb(19,36,49),rgb(12,27,39),rgb(69,104,121),rgb(245,250,237),rgb(255,193,81),rgb(97,235,205)
local function make(kind,parent,props)
    local obj=Instance.new(kind)
    for k,value in pairs(props) do obj[k]=value end
    obj.Parent=parent
    return obj
end
local function rounded(obj,r,c,w)
    make("UICorner",obj,{CornerRadius=UDim.new(0,r)})
    return make("UIStroke",obj,{Thickness=w or 2,Color=c or night,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
end
local function frame(parent,pos,size,bg)
    return make("Frame",parent,{Position=pos,Size=size,BackgroundColor3=bg or ink,BorderSizePixel=0})
end
local function label(parent,txt,pos,size,fontSize,c)
    return make("TextLabel",parent,{Text=txt,Position=pos,Size=size,BackgroundTransparency=1,
        TextColor3=c or foam,TextSize=fontSize,Font=Enum.Font.GothamBold,TextStrokeTransparency=.82})
end
local function button(parent,txt,pos,size,c)
    local b=make("TextButton",parent,{Position=pos,Size=size,Text=txt,TextSize=16,Font=Enum.Font.GothamBold,
        TextColor3=night,BackgroundColor3=c or gold,BorderSizePixel=0})
    rounded(b,10)
    return b
end
local function scale(parent)
    return make("UIScale",parent,{Scale=1})
end
local function build(remote)
    local ui={open=false,selected=1,mobile=UIS.TouchEnabled}
    local player=game:GetService("Players").LocalPlayer
    local screen=make("ScreenGui",player:WaitForChild("PlayerGui"),{Name="Salvage",ResetOnSpawn=false,DisplayOrder=4})
    local bar=frame(screen,at(.5,0,1,-10),px(410,54))
    bar.BackgroundTransparency=1
    bar.AnchorPoint=Vector2.new(.5,1)
    local barScale=scale(bar)
    local pack=frame(screen,at(.5,0,.5,-28),px(414,362),night)
    pack.AnchorPoint=Vector2.new(.5,.5)
    pack.Active=true
    rounded(pack,16,edge,3)
    local packScale=scale(pack)
    pack.Visible=false
    label(pack,"MOCHILA",px(17,7),px(142,34),23,foam).TextXAlignment=Enum.TextXAlignment.Left
    local count=label(pack,"",px(249,9),px(100,30),16,mint)
    local close=button(pack,"×",px(365,7),px(35,33),foam)
    local toggle=button(bar,"B",px(361,0),px(49,54),mint)
    -- Draw a small pack with a flap and clasp using UI geometry.
    toggle.Text=""
    local handle=frame(toggle,px(18,9),px(13,12),ink)
    rounded(handle,4,ink,1)
    local bag=frame(toggle,px(11,15),px(27,28),ink)
    rounded(bag,6,ink,1)
    local pocket=frame(bag,px(4,14),px(19,10),mint)
    rounded(pocket,3,ink,1)
    frame(bag,px(11,6),px(5,6),gold)
    local description=label(pack,"",px(12,304),px(390,51),15,foam)
    description.TextWrapped=true
    local toast=label(screen,"",at(.5,0,.12,0),px(344,34),17,foam)
    toast.TextScaled=true
    make("UITextSizeConstraint",toast,{MaxTextSize=17})
    toast.AnchorPoint=Vector2.new(.5,0)
    toast.BackgroundColor3=night
    toast.BackgroundTransparency=.12
    rounded(toast,10,edge)
    toast.Visible=false
    local tip=label(screen,"",at(.5,0,1,-76),px(353,27),15,foam)
    tip.AnchorPoint=Vector2.new(.5,1)
    tip.TextStrokeTransparency=.17
    local action=button(screen,"LANÇAR",at(1,-17,.42,0),px(100,51),gold)
    action.AnchorPoint=Vector2.new(1,.5)
    local cancel=button(screen,"×",at(1,-128,.42,0),px(43,43),foam)
    cancel.AnchorPoint=Vector2.new(1,.5)
    local pickup=button(screen,"PEGAR",at(1,-17,.21,0),px(167,44),mint)
    pickup.AnchorPoint=Vector2.new(1,.5)
    local gauge=frame(screen,at(.5,0,.56,0),px(144,12),night)
    gauge.AnchorPoint=Vector2.new(.5,0)
    rounded(gauge,6,night)
    local fill=frame(gauge,px(2,2),px(4,8),mint)
    rounded(fill,4,ink,1)
    local distance=label(gauge,"",px(0,13),px(144,23),16)
    distance.TextStrokeTransparency=.1
    local dot=frame(screen,at(.5,0,.5,0),px(7,7),foam)
    dot.AnchorPoint=Vector2.new(.5,.5)
    rounded(dot,5,ink,1.5)
    local scales={scale(action),scale(cancel),scale(pickup),scale(tip),scale(toast)}
    local cells={}
    local moving,slots
    local hasCast=false
    local function resize()
        local size=screen.AbsoluteSize
        local s=math.clamp(math.min(size.X/675,size.Y/442),.63,1.13)
        local ps=math.min(1.13,(size.Y-25-60*s)/362,(size.X-24)/414)
        barScale.Scale=s
        packScale.Scale=math.max(.38,ps)
        pack.Position=at(.5,0,.5,-30*s)
        tip.Position=at(.5,0,1,-14-57*s)
        for _,obj in ipairs(scales) do obj.Scale=math.min(s, size.X/362) end
        cancel.Position=at(1,-26-100*s,.42,0)
    end
    screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    resize()
    local function paint()
        local used=0
        for i,c in ipairs(cells) do
            local slot=slots and slots[i]
            local key=slot and slot.k or nil
            if i>6 and key then used=used+1 end
            if key~=c.key then
                c.view:ClearAllChildren()
                if key then Kit.icon(c.view,key) end
                c.key=key
            end
            c.n.Text=slot and slot.n>1 and tostring(slot.n) or ""
            local active=moving==i or (not moving and i==ui.selected)
            c.stroke.Color=moving==i and mint or (active and gold or edge)
            c.stroke.Thickness=active and 3 or 1.5
            c.b.BackgroundColor3=active and rgb(83,72,56) or ink
        end
        count.Text=used.." / 24"
        local item=moving and slots[moving]
        if item then
            local info=M.items[item.k]
            description.Text=info.name.."  ·  "..info.type.."\n"..info.desc
        else
            description.Text="Toque em um item e depois no destino para mover ou juntar."
        end
    end
    function ui:setBag(data,index)
        slots=data
        self.selected=index
        self.hook=slots[index] and slots[index].k=="Hook" or false
        moving=nil
        paint()
    end
    function ui:toggle()
        if not slots then return end
        if not self.open and self.busy then remote:FireServer("cancel") end
        self.open=not self.open
        moving=nil
        pack.Visible=self.open
        paint()
    end
    function ui:choose(i)
        if not slots then return end
        if not self.open then
            if self.busy then remote:FireServer("cancel") end
            remote:FireServer("select",i)
        elseif moving then
            if moving~=i then remote:FireServer("move",moving,i) end
            moving=nil
            paint()
        elseif slots[i] then moving=i paint() end
    end
    for i=1,M.slots do
        local hot=i<=6
        local n=i-7
        local pos=hot and px((i-1)*60,0) or px(15+(n%6)*65,50+math.floor(n/6)*64)
        local size=hot and 53 or 58
        local b=button(hot and bar or pack,"",pos,px(size,size),ink)
        b.BackgroundTransparency=hot and .11 or 0
        local view=make("ViewportFrame",b,{Position=px(2,2),Size=at(1,-4,1,-4),BackgroundTransparency=1})
        if hot then label(b,tostring(i),px(2,1),px(14,16),12,foam) end
        local amount=label(b,"",at(1,-32,1,-19),px(29,17),15)
        amount.TextXAlignment=Enum.TextXAlignment.Right
        amount.TextStrokeTransparency=.1
        cells[i]={b=b,n=amount,stroke=b:FindFirstChildOfClass("UIStroke"),view=view}
        b.Activated:Connect(function() ui:choose(i) end)
    end
    local serial=0
    function ui:note(text)
        serial=serial+1
        local id=serial
        toast.Text=text
        toast.Visible=true
        toast.Position=at(.5,0,.12,9)
        Tween:Create(toast,TweenInfo.new(.16),{Position=at(.5,0,.12,0)}):Play()
        task.delay(2,function() if id==serial then toast.Visible=false end end)
    end
    close.Activated:Connect(function() ui:toggle() end)
    toggle.Activated:Connect(function() ui:toggle() end)
    ui.action,ui.cancel,ui.pickup,ui.dot=action,cancel,pickup,dot
    function ui:update(phase,canCast,held,range,near)
        self.busy=phase~="idle"
        local ready=not self.open and self.hook==true and canCast==true
        local charging=phase=="charge"
        local pull=phase=="fly" or phase=="float"
        local idle=phase=="idle"
        pickup.Visible=not self.open and idle and near~=nil
        if pickup.Visible then pickup.Text=(self.mobile and "" or "E · ").."Pegar "..M.items[near.k].name end
        action.Visible=self.mobile and ready and phase~="reel"
        action.Text=charging and "SOLTAR" or (pull and "PUXAR" or "LANÇAR")
        cancel.Visible=self.mobile and self.busy and not self.open
        gauge.Visible=ready and charging
        dot.Visible=ready and self.mobile and (idle or charging)
        if charging then
            fill.Size=px(math.max(4,140*math.clamp(held/M.chargeTime,0,1)),8)
            distance.Text=math.floor(range+.5).." studs"
        end
        if phase=="fly" then hasCast=true end
        tip.Visible=not self.open and ready and (not self.mobile or idle) and (not idle or not hasCast)
        tip.Text=self.mobile and "Segure para mirar e solte para lançar" or
            (idle and "Segure o clique para lançar   ·   B  Mochila" or
            (pull and "Clique para puxar   ·   Q  Cancelar" or
            (charging and "Solte para lançar   ·   Q  Cancelar" or "Recolhendo   ·   Q  Cancelar")))
    end
    ui:update("idle",false,0,0,nil)
    return ui
end
return build
