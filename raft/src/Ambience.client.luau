-- Soundings is a short original cue. The remaining sources are Creator Store
-- effects and engine sounds. The wet filter is scoped to surface ambience.
local service=game:GetService("SoundService")
local rep=game:GetService("ReplicatedStorage")
local M=require(rep:WaitForChild("Motion"))
local player=game:GetService("Players").LocalPlayer
local deck=workspace:WaitForChild("Raft"):WaitForChild("Deck")
local group=Instance.new("SoundGroup")
group.Name="Above water"
group.Parent=service
local eq=Instance.new("EqualizerSoundEffect")
eq.Parent=group
local random=Random.new()
local function at(base,pos)
    local p=Instance.new("Attachment")
    p.Position=pos or Vector3.zero
    p.Parent=base
    return p
end
local function sound(name,id,base,wet,looped,range)
    local s=Instance.new("Sound")
    s.Name,s.Volume,s.Looped=name,0,looped or false
    s.SoundId=type(id)=="number" and "rbxassetid://"..id or "rbxasset://sounds/"..id
    s.RollOffMode=Enum.RollOffMode.InverseTapered
    s.RollOffMinDistance=(range or 60)*.19
    s.RollOffMaxDistance=range or 60
    if not wet then s.SoundGroup=group end
    s.Parent=base or service
    return s
end
local v=Vector3.new
local a=at(deck,v(-7,-1,-4))
local b=at(deck,v(6,0,7))
local bird,whale,splash=at(workspace.Terrain),at(workspace.Terrain),at(workspace.Terrain)
local sea=sound("Surf",9126010630,nil,false,true)
local chop=sound("Slap",9126010630,a,false,true,48)
local wood=sound("Timbers",9120835880,b)
local rope=sound("Rigging",9118723089,a)
local canvas=sound("Canvas",9113824917,b)
local call=sound("Gulls",9118858002,bird,false,false,145)
local pod=sound("Humpback",9126210253,whale,true,false,245)
local bubbles=sound("Bubbles",9120308664,nil,true)
local exhale=sound("Exhale",9113585393,nil,true)
local rush=sound("Current","action_swim.mp3",nil,true,true)
local leap=sound("Breach","impact_water.mp3",splash,false,false,95)
local cueId=0 -- Soundings
local score=cueId>0 and sound("Soundings",cueId,nil,true)
-- A bell arrangement of the same recorded motif for clients without access
-- to the master. Intervals and attack times come from the original recording.
local notes={{.6,1,.065},{.65,1.5,.037},{.78,2.245,.024},{4.38,.5,.047},{4.49,.75,.042},{5.14,2,.052},{7.03,2.245,.05},{8.5,.75,.032},{10,1,.026}}
local bells={}
for i,n in ipairs(notes) do
    local bell=sound("Glass","volume_slider.ogg",nil,true)
    bell.PlaybackSpeed=.61*n[2]
    local reverb=Instance.new("ReverbSoundEffect")
    reverb.DecayTime,reverb.WetLevel,reverb.DryLevel=4.2,-3,-7
    reverb.Parent=bell
    bells[i]=bell
end
local function mix(s,vol,speed)
    s.Volume+=(vol-s.Volume)*.18
    s.PlaybackSpeed=speed
    if s.Volume>.001 then
        if not s.IsPlaying then s:Play() end
    elseif s.IsPlaying then s:Stop() end
end
local timers={}
local function cue(s,t,delay,volume,pitch)
    if t<(timers[s] or 0) then return end
    timers[s]=t+delay*random:NextNumber(.72,1.36)
    if s.IsLoaded and not s.IsPlaying then
        s.PlaybackSpeed=pitch*random:NextNumber(.91,1.08)
        s.Volume=volume
        s:Play()
    end
end
local nextScore=time()+23
local started,index,last
timers[wood],timers[canvas],timers[rope]=time()+7,time()+13,time()+19
while task.wait(.12) do
    local t=time()
    local wet=M.dive or 0
    local strength=math.max(M.storm or 0,(M.rain or 0)*.64)
    local ch=player.Character
    local root=ch and ch:FindFirstChild("HumanoidRootPart")
    local pant=ch and ch:GetAttribute("ShortBreath")
    local dark=rep:GetAttribute("OceanNight") or 0
    local quiet=player:GetAttribute("BossCamera") or M.discovery=="apex"
    local gain=quiet and .14 or 1
    group.Volume=gain*(1-wet*.58)
    eq.HighGain,eq.MidGain,eq.LowGain=-36*wet,-12*wet,-2*wet
    mix(sea,.113-.04*dark+.055*strength,.91+.03*math.sin(.37*t))
    mix(chop,.114+.1*strength+.018*math.sin(.86*t),1.17+.09*strength)
    local movement=root and math.clamp(root.AssemblyLinearVelocity.Magnitude/17,0,1) or 0
    mix(rush,wet*gain*(.026+.107*movement),.54+.27*movement)
    cue(wood,t,24-strength*12,.085+.03*strength,.86)
    cue(rope,t,31-strength*18,.057+.065*strength,.7)
    cue(canvas,t,18-strength*9,.037+.081*strength,1+strength*.21)
    if M.gullAt then bird.WorldPosition=M.gullAt cue(call,t,33,.117,1) end
    if M.whaleAt then whale.WorldPosition=M.whaleAt cue(pod,t,72,.17*gain,.81) end
    if M.splashTime~=last then
        last=M.splashTime
        splash.WorldPosition=M.splashAt
        cue(leap,t,1,.17,.9)
    end
    if wet>.46 or pant then
        cue(exhale,t,pant and 1.18 or 4.58,(pant and .164 or .065)*gain,pant and 1.04 or .79)
        cue(bubbles,t,pant and 1.78 or 4.96,.112*gain,.96)
    end
    local calm=not quiet and strength<.24 and (wet>.7 or dark>.18 or game.Lighting.ClockTime<8.2)
    if score then score.Volume+=((calm and .29 or 0)-score.Volume)*.09 end
    if t>nextScore and calm then
        nextScore=t+random:NextNumber(115,194)
        if score and score.IsLoaded then score:Play() else started,index=t,1 end
    end
    if started and not calm then started=nil end
    if started and t-started>=notes[index][1] then
        bells[index].Volume=notes[index][3]
        bells[index]:Play()
        index+=1
        if not notes[index] then started=nil end
    end
end
