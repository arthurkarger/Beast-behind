-- Character playback starts independently of the inventory UI and snapshot.
-- Each client evaluates the same server-timed actions for all visible players.
local players=game:GetService("Players")
local run=game:GetService("RunService")
local rep=game:GetService("ReplicatedStorage")
local D=require(rep:WaitForChild("DeckMotion"))
local idle={phase="idle",t=0}
local crew,applied={},{}
local owner=players.LocalPlayer
local deck=workspace:WaitForChild("Raft"):WaitForChild("Deck")

local function join(p)
    crew[p]=crew[p] or {}
end
players.PlayerAdded:Connect(join)
players.PlayerRemoving:Connect(function(p)
    crew[p]=nil
    D.forget(p)
end)
for _,p in ipairs(players:GetPlayers()) do join(p) end

local function restore()
    for joint,base in pairs(applied) do
        if joint.Parent then joint.Transform=base end
        applied[joint]=nil
    end
end
run.PreAnimation:Connect(restore)

local function pose(p,s,t,dt)
    local ch=p.Character
    if not ch or not ch.Parent then return end
    local hum=ch:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    if s.ch~=ch then
        s.ch,s.links,s.retry,s.probe,s.moved=ch,nil,0,0,0
        s.lastClip,s.failed=nil,nil
        if D.angler then D.angler.forget(p) end
    end
    if not s.links or (s.links.count<6 and t>=s.retry) then
        s.links,s.retry=D.bind(ch),t+.25
        s.rest=t+.5
    elseif t>=s.rest then
        -- Appearance can resize joints after CharacterAdded.
        s.rest=t+1
        for i=1,6 do
            local link=s.links[i]
            if link and link.motor and (link.joint.C0~=link.from or link.joint.C1~=link.to) then
                s.links=D.bind(ch)
                break
            end
        end
    end
    for i=1,6 do
        local link=s.links[i]
        if link and (not link.joint.Parent or not link.a.Parent or not link.b.Parent) then
            s.links=nil
            return
        end
    end
    if s.links.count==0 then s.clip=nil return end
    s.clip=D.pose(p,D.rigs[p] or idle,nil,hum,applied,t,dt,deck,D.angler,s.links)
end
run.PreSimulation:Connect(function(dt)
    local t=workspace:GetServerTimeNow()
    for p,s in pairs(crew) do
        local ok,err=pcall(pose,p,s,t,dt)
        if not ok and not s.failed then
            s.failed=true
            warn("DON'T SINK! • DeckPlayback",err)
        elseif ok then s.failed=nil end
    end
end)

-- Compare the requested pose with the resulting relative body-part transforms
-- after physics. No remote reports, player identifiers or stored telemetry.
local function near(a,b)
    local d=a:ToObjectSpace(b)
    return d.Position.Magnitude<.025 and d.XVector.X>.9996 and d.YVector.Y>.9996
end
local function verify(s)
    local matched,changed=0,0
    if not s.clip and not s.failed and s.links.count>0 then
        s.ch:SetAttribute("DeckCheck","Pausado")
        s.ch:SetAttribute("DeckClip",nil)
        s.lastClip=nil
        return
    end
    for i=1,6 do
        local k=s.links[i]
        if k and k.wanted and k.joint.Parent then
            local measured=(k.a.CFrame*k.from):ToObjectSpace(k.b.CFrame*k.to)
            if near(k.wanted,measured) then
                matched=matched+1
                if k.before and not near(k.before,measured) then changed=changed+1 end
                k.before=measured
            end
        end
    end
    if matched==6 and changed>0 then s.moved=s.moved+1 end
    local status=string.format("%d/6 juntas  •  %d movimentos",matched,s.moved)
    if s.failed then status="Erro de reprodução" end
    if s.ch:GetAttribute("DeckCheck")~=status then s.ch:SetAttribute("DeckCheck",status) end
    if s.lastClip~=s.clip then
        s.ch:SetAttribute("DeckClip",s.clip)
        s.lastClip=s.clip
    end
end
run.PostSimulation:Connect(function()
    local s=crew[owner]
    if not s or not s.links or not s.ch.Parent then return end
    local t=workspace:GetServerTimeNow()
    if t<s.probe then return end
    s.probe=t+.125
    verify(s)
end)
rep:WaitForChild("OceanPlay").OnClientEvent:Connect(D.receive)
