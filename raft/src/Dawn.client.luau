local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local D=require(Rep:WaitForChild("DayConfig"))
local camera=require(Rep:WaitForChild("VoyageCamera"))
local hud=require(Rep:WaitForChild("DayHUD"))
local paint=require(Rep:WaitForChild("Daylight"))
local weather=require(Rep:WaitForChild("Weather"))
local info,inFilm,failed,paintAt,uiAt=nil,false,nil,0,0
local function read()
    info=D.read(Rep:GetAttribute("Voyage"))
    paintAt,uiAt=0,0
end
Rep:GetAttributeChangedSignal("Voyage"):Connect(read)
read()
local function restore()
    inFilm=false
    camera.release()
    hud.finish()
end
local function update()
    if not info then return end
    local now=workspace:GetServerTimeNow()
    local t,remaining=D.time(info,now)
    local film=info.film and t<D.film+.45 and failed~=info.start
    if not film and inFilm then restore() end
    weather(info,t,now)
    if now>=paintAt then
        paintAt=now+(film and 1/30 or .12)
        paint(D,info,info.film and t*D.timeline/D.film or t)
    end
    if film then
        inFilm=true
        local shotTime=math.clamp(t/D.film,0,1)*D.timeline
        hud.movie(D,info,shotTime)
        camera.frame(shotTime)
    elseif not info.film and now>=uiAt then
        uiAt=now+.08
        hud.active(D,info,t,remaining)
    end
end
local errorShown=false
Run:BindToRenderStep("VoyagePresentation",Enum.RenderPriority.Camera.Value+1,function()
    local ok,err=pcall(update)
    if not ok then
        if not errorShown then warn(err) errorShown=true end
        if info and info.film then failed=info.start end
        if inFilm then restore() end
    end
end)
script.Destroying:Connect(function()
    Run:UnbindFromRenderStep("VoyagePresentation")
    restore()
end)
