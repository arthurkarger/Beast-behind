-- Recolour the original eight-panel panorama, including its horizon and cap.
-- The same weather mix also drives the dive effects.
local L=game:GetService("Lighting")
local Rep=game:GetService("ReplicatedStorage")
local Motion=require(Rep:WaitForChild("Motion"))
local sea=workspace.Terrain
local sky=workspace:WaitForChild("BlueHour")
local panels,stars={},{}
local random=Random.new(2901)
local color=Color3.fromHex
local sun
for i=0,7 do
    local paint=sky:WaitForChild("Sky panel "..i):WaitForChild("Paint")
    local fill=paint:WaitForChild("Clear sky")
    panels[i+1]={gradient=fill:WaitForChild("Sky tones"),mist=sky:WaitForChild("Mist "..i)}
    if i==4 then sun=paint:WaitForChild("Sun") end
    for j=1,24 do
        local s=Instance.new("Frame")
        s.Name="Star"
        s.BorderSizePixel=0
        s.BackgroundColor3=j%3==0 and color("FFE9AE") or color("D2E6FF")
        s.BackgroundTransparency=1
        local size=j%4==0 and 2.4 or 1.45
        s.Size=UDim2.fromOffset(size,size)
        s.Position=UDim2.fromScale(random:NextNumber(.03,.97),random:NextNumber(.04,.82))
        s.Rotation=45
        s.Parent=fill
        stars[#stars+1]=s
    end
end
local cap=sky:WaitForChild("Zenith"):WaitForChild("Paint"):WaitForChild("Top")
local moon=sun:Clone()
moon.Name="Moon"
moon.BackgroundColor3=color("FFF6D9")
moon.BackgroundTransparency=1
moon.Position=UDim2.fromScale(.59,.61)
moon.Parent=sun.Parent
-- Hour, zenith, middle sky, low sky, haze, sea, ambient, outdoor, sunlight,
-- brightness, shadow softness, reflectance, night mix, painted disc height.
local frames={
    {6.22,"6269BB","F2A4A0","FFCA80","FFE3A8","157F9D","755974","AB9094","FFB375",1.81,.65,.13,0,.911},
    {8.3,"387FD6","5FA5ED","87D6F5","C5EDF5","0589A8","50617A","869DBC","FFE3AD",2.25,.42,.085,0,.47},
    {12.6,"347BD3","4899E7","75C5F2","B2DEED","057FA9","465574","788FA9","FFF5D9",2.25,.36,.065,0,.075},
    {16.45,"416EC3","66A0E9","F3B693","FFD7AB","097D9C","675374","99869A","FFBD80",2.26,.42,.105,0,.58},
    {17.88,"493E91","CC6E91","FFAB57","FFD292","305D91","725475","987785","FF9554",1.85,.55,.175,.08,.887},
    {18.36,"252E66","584977","C27784","F8A475","203F71","56516E","747397","FFAA78",1.47,.68,.13,.52,.941},
    {24,"101933","1A2F60","334878","576891","102E55","464A68","66769A","91AFF8",1.18,.78,.08,1,.971},
    {30.22,"6269BB","F2A4A0","FFCA80","FFE3A8","157F9D","755974","AB9094","FFB375",1.81,.65,.13,0,.911},
}
for _,f in ipairs(frames) do for i=2,9 do f[i]=color(f[i]) end end
local lastMix,lastAlpha
local key=ColorSequenceKeypoint.new
local function smooth(n) n=math.clamp(n,0,1) return n*n*(3-2*n) end
return function(D,info,t)
    local i,u
    if not info.film then i,u=D.phase(t,info.length)
    elseif t<1.35 then i,u=6,0
    elseif t<D.reveal then i,u=6,(t-1.35)/1.52
    else i,u=7,(t-D.reveal)/1.72 end
    u=smooth(u)
    local a,b=frames[i],frames[i+1]
    local function mix(j) return a[j]+(b[j]-a[j])*u end
    local function shade(j) return a[j]:Lerp(b[j],u) end
    local dark=mix(13)
    local high,mid,low,fog=shade(2),shade(3),shade(4),shade(5)
    local storm,mist,flash=Motion.storm or 0,Motion.fog or 0,Motion.flash or 0
    local rain=Motion.rain or 0
    local glow=Motion.glow or 0
    local haze=math.max(storm,mist,.77*rain)
    high=high:Lerp(color("152153"),glow)
    mid=mid:Lerp(color("204074"),glow)
    low=low:Lerp(color("33869B"),glow)
    fog=fog:Lerp(color("67CFCE"),glow)
    local overcast=color("B3D0D6"):Lerp(color("748DA2"),storm):Lerp(color("394E6D"),dark)
    high=high:Lerp(overcast,haze*.74)
    mid=mid:Lerp(overcast,haze*.86)
    low=low:Lerp(overcast,haze*.94)
    fog=fog:Lerp(overcast,haze)
    local ash=Motion.ash or 0
    high=high:Lerp(color("432342"),ash)
    mid=mid:Lerp(color("A94A42"),ash)
    low=low:Lerp(color("FF852C"),ash)
    fog=fog:Lerp(color("E49874"),ash*.82)
    L.ClockTime=mix(1)%24
    L.Ambient=shade(7):Lerp(color("A8573D"),ash*.56)
    L.ColorShift_Top=shade(9):Lerp(Color3.new(),.81)
    local scale=Motion.travelRange and math.max(1,math.ceil(Motion.travelRange/140)) or 1
    sea.WaterReflectance=mix(12)+.047*(1-haze)+.029*dark
    sea.WaterTransparency=.41-.12*haze-.05*dark
    Motion.sunlight=(1-dark)*(1-haze)*(1-glow)
    if Motion.coast then scale=math.max(2,scale) end
    local distant=(462-dark*80)*scale
    local clear=(235-dark*38)*scale
    -- Pull in the horizon independently of the travel range on large rafts.
    local visibility=math.clamp(math.max(mist*1.25,smooth(storm/.77),smooth(rain/.61)),0,1)
    local near=math.max(mist*1.35,storm)
    local veilStart=35-18*math.min(1,near)
    local veilEnd=162-math.min(1,near)*60-math.min(1,mist)*23
    local dive=Motion.dive or 0
    local depth=Motion.pressure or 0
    local waterFog=color("177F94"):Lerp(color("0B2D52"),dark):Lerp(color("041330"),depth)
    L.FogColor=fog:Lerp(waterFog,dive)
    L.Ambient=L.Ambient:Lerp(color("14365B"),depth*dive*.62)
    L.FogStart=(clear+(veilStart-clear)*visibility)*(1-dive)+5*dive
    L.FogEnd=(distant+(veilEnd-distant)*visibility)*(1-dive)+(72-19*dark-10*haze)*(1-.52*depth)*dive
    L.Brightness=mix(10)*(1-.26*storm-.13*mist-.17*rain)*(1-.52*dive*depth)+flash*.89
    L.ShadowSoftness=math.min(1,mix(11)+.44*haze)
    L.OutdoorAmbient=shade(8):Lerp(overcast,haze*.33)
    sea.WaterWaveSize=Motion.size*(1+.61*storm)
    sea.WaterColor=shade(6):Lerp(color("064572"),glow):Lerp(color("285A74"),.53*rain):Lerp(color("153957"),.84*storm):Lerp(overcast,.28*mist):Lerp(waterFog,depth*dive*.72)
    local gradient=ColorSequence.new({key(0,high),key(.14,high),key(.58,mid),key(.89,low),key(1,fog)})
    for _,p in ipairs(panels) do
        p.gradient.Color=gradient
        p.mist.Color=fog
    end
    cap.BackgroundColor3=high
    -- Follow the actual sun during play. Lock the sky during the time lapse
    -- so that crossing midnight never spins the whole star field.
    if not info.film or not Motion.skyYaw or t>=D.timeline-.32 then
        local d=L:GetSunDirection()
        Motion.skyYaw=math.atan2(-d.X,-d.Z)
    end
    sun.Position=UDim2.fromScale(.5-sun.Size.X.Scale*.5,mix(14)-sun.Size.Y.Scale*.5)
    sun.BackgroundColor3=color("FFF4C4"):Lerp(color("FFBD69"),dark)
    sun.BackgroundTransparency=math.max(smooth((dark-.47)/.28),haze*.97,glow)
    moon.BackgroundTransparency=1-(1-haze)*smooth((dark-.71)/.28)
    local alpha=math.floor((1-haze)*math.max(glow,smooth((dark-.17)/.75))*32)/32
    if alpha~=lastAlpha then
        for _,star in ipairs(stars) do star.BackgroundTransparency=1-alpha*.91 end
        lastAlpha=alpha
    end
    local level=math.floor(dark*10+.5)/10
    if level~=lastMix then Rep:SetAttribute("OceanNight",level) lastMix=level end
end
