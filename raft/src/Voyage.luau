-- Single authoritative timeline. Reuse the server's existing heartbeat.
return function(D,env)
    local state,day,start,length="Initializing",1,0,D.length
    local events,crew=env.events,env.crew
    local nextLength,forced,holdAt=D.length,nil,0
    local function publish(name)
        state=name
        env.publish(D.snapshot(day,state,start,length))
    end
    local function begin(t)
        start,length=t,nextLength
        if env.dawn then env.dawn(day) end
        events.begin(t)
        publish("Active")
    end
    local function advance(t)
        if state~="Active" then return end
        start=t
        publish("Ending")
        env.settle()
        if env.complete then env.complete() end
        crew.hold()
        holdAt=t+.1
    end
    local V={}
    function V.active(t) return state=="Active" and t<start+length end
    function V.skip(player,shownDay,t)
        -- Player is the sender supplied by Roblox. Ignore delayed taps from a previous day.
        if string.lower(player.Name)~="hindraa3" or shownDay~=day or not V.active(t) then return end
        advance(t)
    end
    function V.step(t)
        if state=="Active" then
            if not V.active(t) then advance(t) else events.tick(t) end
            return
        end
        local age=t-start
        if t>=holdAt then crew.hold() holdAt=t+.1 end
        if age>=D.recall then
            crew.recall()
            if state=="Ending" then publish("Cinematic") end
        end
        if age>=D.midnight and state=="Cinematic" then
            events.prepare(day+1,forced)
            forced=nil
            publish("PreparingNext")
        end
        if age>=D.film then
            crew.release()
            day=day+1
            begin(t)
        end
    end
    function V.restart(t)
        crew.release()
        events.reset()
        day,forced,nextLength=1,nil,D.length
        events.prepare(1)
        begin(t)
    end
    function V.debug(command,value,t)
        if not env.studio then return end
        if command=="inspect" then
            return {day=day,state=state,elapsed=t-start,length=length,event=events.current and events.current.def.id,
                variant=events.current and events.current.variant,docked=events.current and events.current.docked,
                temporaryFolder=events.current and events.current.folder,world=env.inspect()}
        elseif command=="length" and type(value)=="number" and value>=3 and value<=D.length then
            nextLength=value
            if state=="Active" then
                start=t-(t-start)/length*value
                length=value
                publish("Active")
            end
        elseif command=="event" then forced=value return true
        elseif command=="next" or command=="film" then advance(t) end
    end
    publish("Initializing")
    publish("Preparing")
    events.prepare(1)
    begin(env.now())
    return V
end
