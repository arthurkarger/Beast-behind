-- Event modules only own their daily folder and explicitly registered disposables.
return function(random,environment)
    local pool,previous={},nil
    local E={}
    function E.register(def)
        assert(def.id and not pool[def.id] and def.weight>0)
        pool[def.id]=def
    end
    function E.draw(ctx,force)
        local choices,total,eligible={},0,nil
        for id,d in pairs(pool) do
            if not d.requires or d.requires(ctx) then
                if ctx.studio and force==id then return d end
                if not d.manual and d.weight>0 then eligible=d end
                local w=(d.manual and 0 or d.weight)*(d.scale and d.scale(ctx.difficulty) or 1)
                -- Give the crew a new route tomorrow. Single-choice test pools
                -- still work through the eligible fallback below.
                if previous==id then w=0 end
                if w>0 then
                    total=total+w
                    choices[#choices+1]={limit=total,def=d}
                end
            end
        end
        if total==0 then return eligible or assert(pool.open) end
        local pick=random:NextNumber(0,total)
        for _,choice in ipairs(choices) do if pick<=choice.limit then return choice.def end end
        return choices[#choices].def
    end
    local function invoke(fn,ctx)
        if not fn then return true end
        local ok,err=pcall(fn,ctx)
        if not ok then warn(err) end
        return ok
    end
    function E.reset() E.finish() previous=nil if environment.terror then environment.terror.reset() end end
    function E.finish()
        if not E.current then return end
        local c=E.current
        E.current=nil
        invoke(c.def.finish,c)
        invoke(c.def.cleanup,c)
        for i=#c.disposables,1,-1 do invoke(c.disposables[i],c) end
        c.folder:Destroy()
    end
    function E.prepare(day,force,recover)
        E.finish()
        local ctx={day=day,difficulty=environment.difficulty(day),studio=environment.studio,
            disposables={},startDrift=environment.startDrift,stopDrift=environment.stopDrift,
            clearDrift=environment.clearDrift}
        if ctx.studio and force=="beast" then ctx.testBeast=true force="apex" end
        local d=(recover or (day==1 and not (ctx.studio and force))) and pool.open or E.draw(ctx,force)
        if not recover and not force and environment.terror and environment.terror.choose(day) then d=pool.apex end
        ctx.def,ctx.intensity=d,d.intensity
        ctx.variant=d.variations[random:NextInteger(1,#d.variations)]
        ctx.folder=environment.folder(day)
        ctx.own=function(obj)
            if typeof(obj)=="Instance" then
                assert(obj:IsDescendantOf(ctx.folder),"Only event objects can be registered")
            elseif typeof(obj)=="RBXScriptConnection" then
                table.insert(ctx.disposables,function() obj:Disconnect() end)
            else
                assert(type(obj)=="function")
                table.insert(ctx.disposables,obj)
            end
            return obj
        end
        E.current=ctx
        if not invoke(d.prepare,ctx) and d~=pool.open then E.prepare(day,nil,true) end
    end
    function E.begin(t)
        local c=E.current
        c.started=t
        previous=c.def.id
        if not invoke(c.def.start,c) and c.def.id~="open" then
            E.prepare(c.day,nil,true)
            E.begin(t)
        end
    end
    function E.tick(t)
        local c=E.current
        if c and c.def.step then c.def.step(c,t) end
        if c and type(c.def.duration)=="number" and t-c.started>=c.def.duration then E.finish() end
    end
    return E
end
