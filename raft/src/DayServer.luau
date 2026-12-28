return function(server,rep,players,env)
    local run=game:GetService("RunService")
    local function import(key) return require(server:WaitForChild(key)) end
    local D=require(rep:WaitForChild("DayConfig"))
    env.studio=run:IsStudio()
    env.difficulty=function() return D.difficulty end
    env.folder=function(day)
        local f=Instance.new("Folder")
        f.Name="OceanDay_"..day
        f.Parent=workspace
        return f
    end
    env.publish=function(data) rep:SetAttribute("Voyage",data) end
    env.crew=import("ReturnCrew")(workspace:WaitForChild("Raft"),players)
    local events=import("SeaEvents")(Random.new(),env)
    env.events=events
    events.register(import("OpenOcean"))
    if env.studio then
        local test=import("TestWaters")
        events.register(test("port",Color3.fromRGB(255,130,68)))
        events.register(test("starboard",Color3.fromRGB(45,243,222)))
    end
    local voyage=import("Voyage")(D,env)
    -- Independent safety release even if a future event throws in its lifecycle.
    local step=voyage.step
    local fault=false
    voyage.step=function(t)
        local ok,err=pcall(step,t)
        if not ok then
            if not fault then warn(err) end
            fault=true
            env.crew.release()
        else fault=false end
    end
    if env.studio then
        local cmd=Instance.new("BindableFunction")
        cmd.Name="DayDebug"
        cmd.OnInvoke=function(op,value) return voyage.debug(op,value,env.now()) end
        cmd.Parent=server
    end
    return voyage
end
