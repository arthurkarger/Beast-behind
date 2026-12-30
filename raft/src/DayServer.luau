return function(server,rep,players,env)
    local run=game:GetService("RunService")
    local function import(key) return require(server:WaitForChild(key)) end
    local D=require(rep:WaitForChild("DayConfig"))
    env.studio=run:IsStudio()
    env.difficulty=function(day) return env.tier(day).weather end
    env.folder=function(day)
        local f=Instance.new("Folder")
        f.Name="OceanDay_"..day
        f.Parent=workspace
        return f
    end
    env.publish=function(data) rep:SetAttribute("Voyage",data) end
    env.crew=import("ReturnCrew")(workspace:WaitForChild("Raft"),players)
    local deck=env.deck
    local home=deck.CFrame
    require(rep:WaitForChild("Coast")).bind(deck,run)
    env.resetCourse=function()
        -- Recenter the ship and recalled passengers together during the wash.
        local destination=home-Vector3.new(0,deck:GetAttribute("Submersion") or 0,0)
        local delta=destination.Position-deck.Position
        deck.CFrame=destination
        env.crew.translate(delta)
    end
    local rng=Random.new()
    local events=import("SeaEvents")(rng,env)
    env.events=events
    local open=import("OpenOcean")
    open.manual=true
    events.register(open)
    if env.terror then
        events.register({id="apex",weight=1,manual=true,variations={1},intensity=1,
            start=function(c)
                c.startDrift(c)
                env.terror.begin(c.day,c.started,env.crew,c.testBeast)
            end,finish=function(c) c.stopDrift() c.clearDrift() end})
    end
    env.site=import("SeaSites")(rep,env)
    import("Uncharted")(server,rep,env,events,rng)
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
        cmd.OnInvoke=function(op,value)
            if op=="island" and env.tools(op,value) then voyage.debug("event","island",env.now()) return true end
            local result=voyage.debug(op,value,env.now())
            if result~=nil then return result end
            return env.tools(op,value)
        end
        cmd.Parent=server
    end
    return voyage
end
