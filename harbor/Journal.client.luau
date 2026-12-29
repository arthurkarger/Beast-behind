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
local coinLabel=cell(log,246,9,152,38,"",ink,gold,16)
local feedback=new(gui,"Sound",{SoundId="rbxasset://sounds/impact_water.mp3",Volume=.23,PlaybackSpeed=1.65})
local function ping()
    if not p:GetAttribute("QuietHarbor") then feedback:Play() end
end
local notice=cell(shop,217,9,180,38,"",nil,aqua,15)
local prompt
Market.PromptGamePassPurchaseFinished:Connect(function(who,id,paid)
    if who==p and id==prompt then
        prompt=nil
        notice.Text=paid and "Verificando…" or "Compra cancelada"
        if paid then
            for k,v in pairs(Book.passes) do
                if v==id and p:GetAttribute("Pass"..k) then notice.Text="Passe ativo" end
            end
        end
    end
end)
for i,row in ipairs({{"VIP","VIP","Insígnia e +20% de moedas"},
    {"Backpack","Bigger Backpack","45 espaços em vez de 30"},
    {"Raft","Custom Raft","Velas, bandeiras e madeiras"},
    {"Supporter","Donation","Medalha e tag de apoiador"}}) do
    local k,id=row[1],Book.passes[row[1]]
    local f=cell(shop,14,57+(i-1)*87,436,79,"",ink)
    local icon=new(f,"ImageLabel",{BackgroundTransparency=1,Size=px(56,56),Position=px(8,11),
        Image="rbxthumb://type=GamePass&id="..id.."&w=150&h=150"})
    local title=left(f,72,5,238,26,row[2],nil,gold,19)
    title.TextTruncate=Enum.TextTruncate.AtEnd
    local desc=left(f,72,32,232,40,row[3],nil,cream,14)
    desc.TextWrapped=true
    desc.TextTruncate=Enum.TextTruncate.AtEnd
    local ready=false
    local button=cell(f,310,16,116,47,"…",sea,cream,15,function()
        if prompt or not ready or p:GetAttribute("Pass"..k) or Rep:GetAttribute(k.."Id")~=id then return end
        prompt=id
        ping()
        notice.Text=""
        local ok=pcall(function() Market:PromptGamePassPurchase(p,id) end)
        if not ok then prompt=nil notice.Text="Tente novamente" end
    end)
    local function load()
        local ok,info=pcall(function() return Market:GetProductInfoAsync(id,Enum.InfoType.GamePass) end)
        if ok and Book.matches(k,id,info) then
            title.Text=info.Name
            if (info.IconImageAssetId or 0)>0 then icon.Image="rbxassetid://"..info.IconImageAssetId end
            if info.Description and info.Description~="" then
                desc.Text=row[3].."  •  "..info.Description
            end
        end
        ready=ok and Book.offer(k,id,info) and Rep:GetAttribute(k.."Id")==id
        local owned=p:GetAttribute("Pass"..k)
        button.TextColor3=hex(cream)
        button.BackgroundColor3=hex(sea)
        if owned then
            button.Text="Adquirido"
            button.TextColor3=hex(aqua)
        elseif game:GetService("RunService"):IsStudio() then button.Text="Teste local"
        elseif ready then
            button.Text=info.PriceInRobux.." Robux"
            button.TextColor3,button.BackgroundColor3=hex(ink),hex(aqua)
        else button.Text="Indisponível" end
    end
    p:GetAttributeChangedSignal("Pass"..k):Connect(function()
        if p:GetAttribute("Pass"..k) then
            button.Text="Adquirido"
            if shop.Visible then notice.Text="Passe ativo" ping() end
        end
        load()
    end)
    Rep:GetAttributeChangedSignal(k.."Id"):Connect(load)
    shop:GetPropertyChangedSignal("Visible"):Connect(function() if shop.Visible then load() end end)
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
    coinLabel.Text=tostring(p:GetAttribute("Log_coins") or 0).." moedas"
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
local trimText=left(settings,16,252,430,37,"Vela, bandeira e madeira",nil,gold,18)
for i,name in ipairs({"Laguna","Coral","Noite"}) do
    trims[i]=cell(settings,14+(i-1)*147,297,140,46,name,sea,cream,17,function() ping() remote:FireServer("trim",i) end)
end
local balance=left(settings,16,353,430,40,"",nil,cream,16)
local function state()
    refresh()
    trimText.Text=p:GetAttribute("PassRaft") and "Vela, bandeira e madeira" or "Personalização disponível com Custom Raft"
    balance.Text="Créditos de resgate • "..(p:GetAttribute("Log_credits") or 0)
end
for _,k in ipairs({"Log_coins","CrewTitle","PassRaft","Trim","HasLogbook","Log_credits","Log_days","Log_runs","Log_kills","Log_best","Log_bosses"}) do
    p:GetAttributeChangedSignal(k):Connect(state)
end
state()
