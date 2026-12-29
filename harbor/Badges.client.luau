-- The same item icon and price shown in the purchase dialog, queried for this player.
local P=game:GetService("Players")
local p=P.LocalPlayer
local Rep=game:GetService("ReplicatedStorage")
local px,at,hex=UDim2.fromOffset,UDim2.new,Color3.fromHex
local navy,ink,sea,blue="103753","13253B","17557B","307CA1"
local cream,aqua,gold="FFF9E9","39E4D4","FFCA40"
local function new(parent,cls,props)
    local f=Instance.new(cls)
    for k,v in pairs(props) do f[k]=v end
    f.Parent=parent
    return f
end
local function cell(host,x,y,w,h,caption,bg,fg,size,fn)
    local f=new(host,fn and "TextButton" or "TextLabel",{Position=px(x,y),Size=px(w,h),Text=caption,TextColor3=hex(fg or cream),
        Font=Enum.Font.FredokaOne,TextSize=size or 16,BackgroundColor3=hex(bg or ink),BorderSizePixel=0,BackgroundTransparency=bg and 0 or 1})
    if bg then new(f,"UICorner",{CornerRadius=UDim.new(0,12)}) end
    if fn then f.Activated:Connect(fn) end
    return f
end
local function tag(other)
    local function apply()
        local ch=other.Character
        local head=ch and ch:FindFirstChild("Head")
        if not head then return end
        local old=head:FindFirstChild("CrewName")
        if old then old:Destroy() end
        local vip=other:GetAttribute("PassVIP")
        local support=other:GetAttribute("PassSupporter")
        local torso=ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso")
        if torso then
            local function ornament(key,enabled,x)
                if not enabled or torso:FindFirstChild(key) then return end
                local art=require(Rep:WaitForChild("Regalia"))
                art.attach(key,torso,CFrame.new(x,torso.Size.Y*.19,-torso.Size.Z/2-.045))
            end
            ornament("Medal",support,.49)
            ornament("Compass",vip,-.49)
        end
        local boss=(other:GetAttribute("Log_bosses") or 0)>0
        local title=other:GetAttribute("CrewTitle")
        if not vip and not support and not boss and (not title or title=="Tripulação") then return end
        local label=new(head,"BillboardGui",{Name="CrewName",StudsOffset=Vector3.new(0,3.2,0),Size=px(336,28),MaxDistance=47})
        local t=cell(label,27,0,305,28,(vip and "VIP  •  " or "")..(support and "Apoiador  •  " or "")..(title or "Tripulação"),nil,vip and gold or support and "FF9585" or boss and "FF9882" or aqua,17)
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
    local function show(ch)
        if ch:WaitForChild("Head",10) then apply() end
        if not ch:FindFirstChild("UpperTorso") and not ch:FindFirstChild("Torso") then
            task.delay(1,apply)
        end
    end
    other.CharacterAdded:Connect(show)
    for _,k in ipairs({"CrewTitle","PassVIP","PassSupporter","Log_bosses"}) do other:GetAttributeChangedSignal(k):Connect(apply) end
    if other.Character then task.spawn(show,other.Character) end
end
P.PlayerAdded:Connect(tag)
for _,other in ipairs(P:GetPlayers()) do tag(other) end

local chat=game:GetService("TextChatService")
chat.OnIncomingMessage=function(message)
    local source=message.TextSource
    local sender=source and P:GetPlayerByUserId(source.UserId)
    if not sender then return end
    local prefix=""
    if sender:GetAttribute("PassVIP") then prefix='<font color="#FFCA40">[VIP]</font> ' end
    if sender:GetAttribute("PassSupporter") then prefix..='<font color="#FF9585">[Apoiador]</font> ' end
    if prefix=="" then return end
    local props=Instance.new("TextChatMessageProperties")
    props.PrefixText=prefix..message.PrefixText
    return props
end
