-- One encounter per active ocean day. Only changes of state cross the network.
return function(A,api,deck,M,B,sea,workshop,rootOf,rng)
    local L={}
    local b,last,crew,held
    local v=Vector3.new
    local function send() api.all("apex",b or false) end
    function L.sync(p) api.send(p,"apex",b or false) end
    local function hold(value)
        if held==value then return end
        held=value
        if value then crew.hold() else crew.release() end
    end
    function L.protected() return held end
    function L.finish()
        if held then hold(false) end
        if b then b=nil send() end
    end
    function L.reset() L.finish() last=nil end
    function L.choose(day)
        return A.encounter(day,last,rng:NextNumber(0,1))
    end
    function L.begin(day,t,captain)
        L.finish()
        local n=0
        for _,s in pairs(api.users) do if not s.down then n=n+1 end end
        local cap=A.hp(n)
        local repeatVisit=last~=nil
        last,crew=day,captain
        b={mode="intro",t=t,duration=repeatVisit and 5 or 12,phase=1,hp=cap,max=cap,
            radius=math.max(32,(deck:GetAttribute("ReachFromCenter") or 0)+19),party=n,round=0}
        hold(true)
        send()
    end
    local function circle(t,angle)
        b.mode,b.t,b.angle="circle",t,angle
        b.round=b.round+1
        b.arc=rng:NextNumber(2.6,4.7)
        b.duration=({9,6.8,4.7})[b.phase]
        b.hit=false
        send()
    end
    local function attack(t)
        b.angle=b.angle+b.arc
        b.at=A.orbit(b.angle,b.radius)
        local dir=A.rad(b.angle)
        local edge=8
        for _,q in pairs(workshop.layout.tile) do
            if q.h==0 then
                local x,_,z=B.xyz(q)
                local proj=x*dir.X+z*dir.Z
                if math.abs(x*dir.Z-z*dir.X)<8 then edge=math.max(edge,proj+4) end
            end
        end
        b.to=dir*math.min(b.radius-3,edge+7)+v(0,-1.6,0)
        b.mode=b.phase>=2 and b.round%2==0 and "breach" or "bite"
        if b.phase>=2 and b.mode=="bite" then
            local best=50
            for p,s in pairs(api.users) do
                local r=not s.down and rootOf(p)
                if r and r.Position.Y<.65 then
                    local target=r.Position-A.origin(deck)
                    local delta=target-b.at
                    if delta.Magnitude<best and delta.Magnitude>10 and target:Dot(dir)>edge then
                        best,b.mode,b.to=delta.Magnitude,"dive",target-delta.Unit*7
                    end
                end
            end
        end
        b.t,b.duration=t,4.6-b.phase*.47
        send()
    end
    local function impact()
        local pt=A.origin(deck)+b.to+(b.to-b.at).Unit*8
        if b.mode~="dive" then
            local closest,target=13
            for _,q in pairs(workshop.layout.byId) do
                if q.hp and q.h==0 then
                    local x,_,z=B.xyz(q)
                    local d=(pt-A.origin(deck)-v(x,0,z)).Magnitude
                    if d<closest then target,closest=q,d end
                end
            end
            local armor=target and target.k=="Armored"
            if target then workshop.damage(target,armor and 28 or (45+12*b.phase)) end
            sea.bite(armor and 4 or 7+3*b.phase+math.max(0,b.party-1))
        end
        for p,s in pairs(api.users) do
            local r=not s.down and rootOf(p)
            if r and (r.Position-pt).Magnitude<(b.mode=="breach" and 12 or 8) then
                local h=p.Character:FindFirstChildOfClass("Humanoid")
                if h then h:TakeDamage(M.hit((16+6*b.phase)*(B.total(s.bag,"Vest")>0 and .6 or 1))) end
            end
        end
        api.all("surge",pt)
    end
    function L.step(t)
        if not b then return end
        local u=(t-b.t)/b.duration
        if held then crew.hold() end
        if b.mode=="intro" or b.mode=="sink" then
            if u>=1 then
                hold(false)
                if b.mode=="sink" then
                    b=nil send()
                else circle(t,math.pi) end
            end
        elseif b.mode=="circle" then
            if u>=1 then attack(t) end
        else
            if not b.hit and u>=.62 then b.hit=true impact() end
            if u>=1 then circle(t,b.angle) end
        end
    end
    -- A fixed launcher has its own cooldown. Preserve selected slot on every spend.
    function L.fire(p,s,q,root,t)
        if not b or held then return api.send(p,"note","Aguardando o Megalodon") end
        if not q or q.k~="Launcher" or t<(q.loadedAt or 0) or t<s.manual then return end
        local pos=deck.Position+v(B.xyz(q))+v(0,3,0)
        if (pos-root.Position).Magnitude>10 then return end
        local bag=B.spend(s.bag,{Ammo=1})
        if not bag then return api.send(p,"note","Fabrique dardos na oficina") end
        s.bag,s.manual,q.loadedAt=bag,t+.5,t+3.25
        api.pack(p,s)
        local pt=A.origin(deck)+A.track(b,t)
        api.all("bolt",q.id,pos,pt)
        if api.perform then api.perform(p,"station") end
        L.damage(55,t)
    end
    function L.damage(n,t)
        if not b or held or b.hp<=0 then return end
        b.hp=math.max(0,b.hp-n)
        b.phase=A.phase(b.hp,b.max)
        b.hurt=t
        if b.hp==0 then
            api.spoils()
            b.at,b.dir=A.track(b,t)
            b.mode,b.t,b.duration="sink",t,4.5
            hold(true)
        end
        send()
    end
    function L.hit(p,key,root,dir,t)
        if not b or held then return false end
        local pos,look=A.track(b,t)
        local spec=api.sea.weapons[key]
        local aim=dir or root.CFrame.LookVector
        for _,offset in ipairs({6,0,-6}) do
            local pt=A.origin(deck)+pos+look*offset
            local d=pt-root.Position
            if d.Magnitude<=spec.range+4 and (d.Magnitude<7 or d.Unit:Dot(aim)>(spec.range>20 and .84 or .1)) then
                if api.visible(p,root,pt) then
                    api.all("impact",p,key,nil,pt)
                    L.damage(A.power[key],t)
                    return true
                end
            end
        end
        return false
    end
    return L
end
