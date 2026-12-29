-- The same item icon and price shown in the purchase dialog, queried for this player.
local P=game:GetService("Players")
local p=P.LocalPlayer
local Rep=game:GetService("ReplicatedStorage")
local Market=game:GetService("MarketplaceService")
local Book=require(Rep:WaitForChild("Logbook"))
local remote=Rep:WaitForChild("HarborAccount")
local px,at,hex=UDim2.fromOffset,UDim2.new,Color3.fromHex
local navy,ink,sea,blue="103753","13253B","17557B","307CA1"
local cream,aqua,gold="FFF9E9","39E4D4","FFCA40"
local function new(parent,cls,props)
    local f=Instance.new(cls)
    for k,v in pairs(props) do f[k]=v end
    f.Parent=parent
    return f
end
local gui=new(p:WaitForChild("PlayerGui"),"ScreenGui",{Name="PortServices",ResetOnSpawn=false,
    DisplayOrder=16,ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
local function cell(host,x,y,w,h,caption,bg,fg,size,fn)
    local f=new(host,fn and "TextButton" or "TextLabel",{Position=px(x,y),Size=px(w,h),Text=caption,TextColor3=hex(fg or cream),
        Font=Enum.Font.FredokaOne,TextSize=size or 16,BackgroundColor3=hex(bg or ink),BorderSizePixel=0,BackgroundTransparency=bg and 0 or 1})
    if bg then new(f,"UICorner",{CornerRadius=UDim.new(0,12)}) end
    if fn then f.Activated:Connect(fn) end
    return f
end
local function left(...)
    local f=cell(...)
    f.TextXAlignment=Enum.TextXAlignment.Left
    return f
end
local bar=new(gui,"Frame",{Name="Menus",Position=at(0,12,.5,-71),Size=px(96,142),BackgroundTransparency=1})
local veil=new(gui,"Frame",{Name="Veil",BackgroundColor3=hex(ink),BackgroundTransparency=.37,
    Size=UDim2.fromScale(1,1),Visible=false,Active=true})
local pages,options={},{true,true,true}
local function display(index)
    for i,page in ipairs(pages) do page.Visible=i==index end
    veil.Visible=index~=nil
    bar.Visible=index==nil
end
local function fit()
    for _,panel in ipairs(pages) do
        panel.UIScale.Scale=math.clamp(math.min((gui.AbsoluteSize.X-20)/464,(gui.AbsoluteSize.Y-20)/416),.25,1.12)
    end
end
for i,title in ipairs({"Loja do porto","Diário de bordo","Ajustes"}) do
    local win=new(veil,"Frame",{Name=title,Size=px(464,416),AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
        BackgroundColor3=hex(navy),Visible=false})
    new(win,"UICorner",{CornerRadius=UDim.new(0,21)})
    new(win,"UIStroke",{Thickness=3,Color=hex(blue)})
    new(win,"UIScale",{})
    pages[i]=win
    left(win,20,5,355,46,title,nil,cream,28)
    cell(win,408,7,44,43,"×","FF604B",cream,26,function() display(nil) end)
    cell(bar,0,(i-1)*49,96,43,({"Loja","Diário","Ajustes"})[i],i==1 and gold or ink,i==1 and ink or cream,17,function() display(i) end)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()
local function lock()
    gui.Enabled=not p:GetAttribute("Boarding")
    if not gui.Enabled then display(nil) end
end
p:GetAttributeChangedSignal("Boarding"):Connect(lock)
lock()
local shop,log,settings=table.unpack(pages)
for i,row in ipairs({{"VIP","VIP","Título e brilho dourado"},{"Backpack","Bigger Backpack","Mais 6 espaços na mochila"},
    {"Raft","Custom Raft","Três cores de acabamento"},{"Donation","Donation","Apoie o jogo"},{"Revive","Revive","Crédito para voltar à partida"}}) do
    local k=row[1]
    local f=cell(shop,14,60+(i-1)*70,436,62,"",ink)
    local icon=new(f,"ImageLabel",{BackgroundTransparency=1,Size=px(50,50),Position=px(9,6)})
    left(f,69,3,246,27,row[2],nil,gold,19)
    left(f,69,31,245,24,row[3],nil,cream,14)
    local pass=Book.passes[k]
    local ready,id=false,nil
    local button=cell(f,319,10,106,42,"—",sea,cream,15,function()
        if game:GetService("RunService"):IsStudio() or not ready or not id or (pass and p:GetAttribute("Pass"..k)) then return end
        if pass then Market:PromptGamePassPurchase(p,id) else Market:PromptProductPurchase(p,id) end
    end)
    local function load()
        id=pass or Rep:GetAttribute(k.."Id")
        if not id then button.Text="Indisponível" return end
        local ok,info=pcall(function() return Market:GetProductInfoAsync(id,pass and Enum.InfoType.GamePass or Enum.InfoType.Product) end)
        if ok and info.IconImageAssetId and info.IconImageAssetId>0 then
            icon.Image="rbxassetid://"..info.IconImageAssetId
        elseif pass then icon.Image="rbxthumb://type=GamePass&id="..id.."&w=150&h=150" end
        ready=ok and info.IsForSale==true and type(info.PriceInRobux)=="number"
        if game:GetService("RunService"):IsStudio() then button.Text="Teste local"
        elseif pass and p:GetAttribute("Pass"..k) then
            button.Text="Adquirido"
            button.TextColor3=hex(aqua)
        elseif ready then
            button.Text=info.PriceInRobux.." Robux"
            button.TextColor3,button.BackgroundColor3=hex(ink),hex(aqua)
        else button.Text="Indisponível" end
    end
    if pass then p:GetAttributeChangedSignal("Pass"..k):Connect(load)
    else Rep:GetAttributeChangedSignal(k.."Id"):Connect(load) end
    task.spawn(load)
end
local values,awards={},{}
for i,row in ipairs({{"best","Recorde"},{"runs","Partidas"},{"days","Dias no mar"},{"kills","Criaturas"},{"bosses","Chefes"}}) do
    local f=cell(log,14,59+(i-1)*41,436,37,"",ink)
    left(f,14,0,236,37,row[2],nil,cream,18)
    values[row[1]]=cell(f,292,0,138,37,"—",nil,aqua,19)
end
left(log,18,267,415,35,"Escolha um título • dias ou Megalodon",nil,gold,17)
local active=left(log,18,352,428,46,"Carregando…",nil,gold,21)
for i=1,7 do
    awards[i]=cell(log,15+(i-1)*62,307,57,39,tostring(Book.marks[i] or "Mega"),sea,cream,16,function()
        if Book.available({best=p:GetAttribute("Log_best") or 0,bosses=p:GetAttribute("Log_bosses") or 0},i) then
            remote:FireServer("title",i)
        end
    end)
end
local trims={}
local function refresh()
    local d={}
    for key,f in pairs(values) do
        d[key]=p:GetAttribute("Log_"..key) or 0
        f.Text=p:GetAttribute("HasLogbook") and tostring(d[key]) or "—"
    end
    for i,b in ipairs(awards) do
        local on=Book.available(d,i)
        b.BackgroundColor3,b.TextColor3=hex(on and aqua or sea),hex(on and ink or cream)
    end
    active.Text=p:GetAttribute("CrewTitle") or "Diário indisponível"
    for i,f in ipairs(trims) do
        f.Visible=p:GetAttribute("PassRaft")==true
        f.TextColor3=hex(p:GetAttribute("Trim")==i and gold or cream)
    end
end
for i,title in ipairs({"Sons do porto","Movimento das ondas","Sombras"}) do
    local host=cell(settings,14,60+(i-1)*62,436,54,"",ink)
    left(host,16,0,282,54,title,nil,cream,18)
    local b
    b=cell(host,309,6,118,42,"Ligado",sea,aqua,16,function()
        options[i]=not options[i]
        b.Text=options[i] and "Ligado" or "Desligado"
        if i==1 then p:SetAttribute("QuietHarbor",not options[i])
        elseif i==2 then p:SetAttribute("StillSea",not options[i])
        else game:GetService("Lighting").GlobalShadows=options[i] end
    end)
end
local trimText=left(settings,16,252,430,37,"Acabamento • Custom Raft",nil,gold,18)
for i,name in ipairs({"Turquesa","Coral","Anil"}) do
    trims[i]=cell(settings,14+(i-1)*147,297,140,46,name,sea,cream,17,function() remote:FireServer("trim",i) end)
end
local balance=left(settings,16,353,430,40,"",nil,cream,16)
local function state()
    refresh()
    trimText.Text=p:GetAttribute("PassRaft") and "Acabamento • Custom Raft" or "Personalização disponível com Custom Raft"
    balance.Text="Créditos de resgate • "..(p:GetAttribute("Log_credits") or 0)
end
for _,k in ipairs({"CrewTitle","PassRaft","Trim","HasLogbook","Log_credits","Log_days","Log_runs","Log_kills","Log_best","Log_bosses"}) do
    p:GetAttributeChangedSignal(k):Connect(state)
end
state()
local function tag(other)
    local function apply()
        local ch=other.Character
        local head=ch and ch:FindFirstChild("Head")
        if not head then return end
        local old=head:FindFirstChild("CrewName")
        if old then old:Destroy() end
        local vip=other:GetAttribute("PassVIP")
        local boss=(other:GetAttribute("Log_bosses") or 0)>0
        local title=other:GetAttribute("CrewTitle")
        if not vip and not boss and (not title or title=="Tripulação") then return end
        local label=new(head,"BillboardGui",{Name="CrewName",StudsOffset=Vector3.new(0,3.2,0),Size=px(235,28),MaxDistance=47})
        local t=cell(label,0,0,235,28,(vip and "VIP  •  " or "")..(title or "Tripulação"),nil,vip and gold or boss and "FF9882" or aqua,17)
        new(t,"UIStroke",{Thickness=2,Color=hex(ink)})
        -- A gilded jawbone badge stays with the crew member even on a different title.
        if boss then
            local badge=new(label,"Frame",{Name="Presa",Position=px(2,2),Size=px(23,23),BackgroundColor3=hex(ink),BorderSizePixel=0})
            new(badge,"UICorner",{CornerRadius=UDim.new(1,0)})
            new(badge,"UIStroke",{Color=hex(gold),Thickness=1.5})
            for j=0,4 do
                new(badge,"Frame",{Position=px(5+j,5+j*2.7),Size=px(13-j*2.4,3),Rotation=9,
                    BackgroundColor3=hex(j==0 and gold or cream),BorderSizePixel=0})
            end
        end
        if vip then new(t,"UIGradient",{Color=ColorSequence.new(hex("FFCF62"),hex("FFFBE1")),Rotation=90}) end
    end
    local function show(ch) if ch:WaitForChild("Head",10) then apply() end end
    other.CharacterAdded:Connect(show)
    for _,k in ipairs({"CrewTitle","PassVIP","Log_bosses"}) do other:GetAttributeChangedSignal(k):Connect(apply) end
    if other.Character then task.spawn(show,other.Character) end
end
P.PlayerAdded:Connect(tag)
for _,other in ipairs(P:GetPlayers()) do tag(other) end
