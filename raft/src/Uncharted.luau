return function(server,rep,env,events,rng)
    local C=require(server:WaitForChild("WatersConfig"))
    local island=require(server:WaitForChild("Landfall"))(server,rep,env,rng,C)
    local choices,options={},{}
    env.treasure,env.rng=C,rng
    local function publish(c)
        -- Only the current environment is replicated. No forecast or loot.
        rep:SetAttribute("Waters",table.concat({c.day,c.def.id,c.intensity,c.seed,
            string.format("%.5f",c.arrival or 0),c.duration or 0,c.def.id=="island" and c.variant or ""},"|"))
    end
    local sites={luminous=true,ghost=true,whirlpool=true,volcano=true}
    local function prepare(c)
        local id=c.def.id
        c.seed=rng:NextInteger(10,1000000)
        c.intensity=id=="island" and 1 or c.variant
        if id=="storm" or id=="fog" then c.intensity=math.min(1,c.difficulty*c.variant+.07) end
        c.density=C.density[id]*(id=="supply" and c.variant or 1)
        if env.site then
            if sites[id] then env.site(c,id)
            elseif id=="supply" or ((id=="fog" or id=="bloom") and c.seed%2==0) then env.site(c,"merchant") end
            if id=="fog" then env.signals(c) end
        end
        if id=="island" then
            c.variant=options.model or C.island(rng)
            options.model=nil
            c.duration=options.duration or C.approach
            island(c)
        elseif id=="wreck" then island(c)
        elseif id=="supply" then
            c.startDrift(c)
            c.seeded=true
        end
        publish(c)
    end
    local function start(c)
        if not c.seeded then c.startDrift(c) end
        if c.dock then c.arrival=c.started+c.duration c.sail() publish(c) end
    end
    local function step(c,t)
        if t>=(c.checkHazards or 0) and (c.eye or c.mountain) then
            c.checkHazards=t+.2
            if c.eye then
                local surge=c.tide(t-c.started,c.seed)
                env.hazard(c.eye,3.2+2.4*surge,4+math.floor(4*surge),t)
            end
            if c.mountain then c.mountain(t) end
        end
        if c.dock and not c.docked and t>=c.arrival then c.dock() end
    end
    local function finish(c)
        rep:SetAttribute("Waters",nil)
        c.stopDrift()
    end
    for id,w in pairs(C.weights) do
        local d={id=id,name=C.names[id],weight=w,variations=C.variations[id],duration="day",
            rarity=w>=30 and "common" or "uncommon",intensity=1,prepare=prepare,start=start,
            step=step,finish=finish,cleanup=function(c) c.clearDrift() end}
        events.register(d)
        choices[id]=d
    end
    if env.studio then
        env.tools=function(op,v)
            if op=="island" then
                for _,name in ipairs(C.variations.island) do
                    if name==v then options.model=name return true end
                end
            elseif op=="approach" and type(v)=="number" and v>=3 and v<=90 then
                options.duration=v return true
            elseif op=="dock" then
                local c=events.current
                if c and c.started and c.dock then c.arrival=env.now() step(c,c.arrival) publish(c) return true end
            elseif op=="weights" and type(v)=="table" then
                local sum=0
                for k,n in pairs(v) do
                    if not choices[k] or type(n)~="number" or not (n>=0 and n<=10000) then return false end
                    sum=sum+n
                end
                if sum==0 then return false end
                for k,d in pairs(choices) do d.weight=v[k] or 0 end
                return true
            elseif op=="reward" and v=="TideChest" then return C.treasure(rng,1)
            elseif op=="reward" and C.loot[v] then return C.reward(rng,v) end
            return false
        end
    end
end
