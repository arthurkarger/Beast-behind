-- One encounter per active ocean day. Only changes of state cross the network.
return function(A,api,deck,M,B,sea,workshop,rootOf,rng)
    local L={}
    local b,last,crew,held,previous,contacts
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
        if b and b.beast and b.hp>0 then
            api.all("note","O Sea Beast voltou às profundezas.")
        end
        if b then b=nil send() end
        previous,contacts=nil,nil
    end
    function L.reset() L.finish() last=nil end
    function L.choose(day)
        return A.encounter(day,last,rng:NextNumber(0,1))
    end
    function L.begin(day,t,captain,testBeast)
        L.finish()
        local n=0
        for _,s in pairs(api.users) do if not s.down then n=n+1 end end
        local beast=day==A.beastDay or testBeast==true
        local cap=A.hp(n,beast)
        local repeatVisit=last~=nil
        last,crew=day,captain
        b={beast=beast,born=t,angle=-math.pi/2,mode="intro",t=t,duration=beast and 10 or repeatVisit and 5 or 12,phase=1,hp=cap,max=cap,
            radius=math.max(32,(deck:GetAttribute("ReachFromCenter") or 0)+19),party=n,round=0}
        hold(true)
        send()
    end
    local function circle(t,angle)
        if b.beast then
            b.at=A.track(b,t)
            b.victim,b.mark,b.spots,b.impact=nil,nil,nil,nil
        end
        b.mode,b.t,b.angle="circle",t,angle
        b.round=b.round+1
        b.arc=rng:NextNumber(2.6,4.7)
        b.duration=({9,6.8,4.7})[b.phase]
        if b.beast then
            b.arc=rng:NextNumber(1.15,2.22)
            b.duration=({4.6,3.7,2.9})[b.phase]
        end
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
        -- The jaws arrive on the announced line, even if the diver turns.
        local heading=(b.to-b.at).Unit
        local pt=A.origin(deck)+b.to+heading*8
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
            local d=r and r.Position-pt
            if d and A.inBite(b.mode,d,heading) and api.visible(p,r,pt) then
                local h=p.Character:FindFirstChildOfClass("Humanoid")
                if h then h:TakeDamage(M.injury(s,16+6*b.phase)) end
            end
        end
        api.all("surge",pt)
    end
    -- Alternate marked attacks and crew-wide hazards. Victim selection and
    -- contact history never leave the server, except the announced user ID.
    local pattern={"fang","vents","jet","tide"}
    local function beastAttack(t)
        b.at=A.track(b,t)
        b.angle=b.angle+b.arc
        local normal=A.rad(b.angle)
        local origin=A.origin(deck)
        local targets={}
        local edge=8
        for _,tile in pairs(workshop.layout.tile) do
            if tile.h==0 then
                local x,_,z=B.xyz(tile)
                if math.abs(normal.Z*x-normal.X*z)<6 then edge=math.max(edge,x*normal.X+z*normal.Z+4) end
            end
        end
        for p,s in pairs(api.users) do
            local root=not s.down and rootOf(p)
            local at=root and root.Position-origin
            if at and at.Magnitude<85 and at:Dot(normal)<b.radius-7 then
                table.insert(targets,{id=p.UserId,at=at})
            end
        end
        table.sort(targets,function(x,y) return x.id<y.id end)
        local index=1
        for i,row in ipairs(targets) do
            if row.id==previous then index=i%#targets+1 break end
        end
        local first=targets[index]
        local move=pattern[1+(b.round-1)%#pattern]
        b.rest=normal*math.min(b.radius-2,edge+7)+v(0,4,0)
        b.mode,b.t,b.impact=move,t,2.7-.25*b.phase
        b.mark,b.victim,b.spots=nil,nil,nil
        b.hit=false
        contacts={}
        if move=="tide" then
            b.impact=b.impact+.35
        elseif move=="vents" then
            b.spots={}
            local function add(at)
                for _,q in ipairs(b.spots) do
                    local d=q-at
                    if d.X*d.X+d.Z*d.Z<49 then return end
                end
                table.insert(b.spots,at)
            end
            for i=0,#targets-1 do
                add(targets[(index+i-1)%#targets+1].at)
                if #b.spots>=3 then break end
            end
            -- Leave a safe lane even on an unexpanded 16x16 deck.
            for _,offset in ipairs({-5,5}) do
                if #b.spots>=math.min(3,b.phase+1) then break end
                add(v(offset,3,offset))
            end
            b.size=4.25
        else
            b.victim=first and first.id
            previous=b.victim
            b.mark=first and first.at or v(0,3,0)
            b.size=move=="fang" and 5.5 or 3.8
        end
        b.duration=b.impact+math.max(4.6-.3*b.phase,move=="tide" and 2*b.radius/A.crestSpeed+.5 or 0)
        send()
    end
    local function beastStep(t)
        local age=t-b.t
        if age<b.impact then return end
        local origin=A.origin(deck)
        local tide=b.mode=="tide"
        local normal=A.rad(b.angle)
        local front=tide and A.crest(b,age)
        if not b.hit then
            b.hit=true
            if b.mode=="vents" then
                for _,q in ipairs(b.spots) do api.all("surge",origin+q) end
            else
                api.all("surge",origin+(b.mark or normal*b.radius))
            end
        elseif not tide then return end
        for p,s in pairs(api.users) do
            local r=not s.down and not contacts[p] and rootOf(p)
            if r then
                local pos=r.Position-origin
                local loss
                if tide then
                    -- Sweep between heartbeats. Crossing the wave above or
                    -- below it also consumes this player's contact.
                    local along=pos:Dot(normal)
                    if along>=math.max(front,-b.radius) and along<=(contacts.front or b.radius)+1.6
                        and math.abs(pos.X*normal.Z-pos.Z*normal.X)<b.radius then
                        contacts[p]=true
                        if pos.Y<A.crestHeight and pos.Y>A.crestDepth then loss=14 end
                    end
                elseif b.mode=="vents" then
                    for _,q in ipairs(b.spots) do
                        local d=pos-q
                        if math.abs(d.Y)<11 and d.X*d.X+d.Z*d.Z<b.size*b.size then loss=15 break end
                    end
                elseif p.UserId==b.victim and (pos-b.mark).Magnitude<b.size and api.visible(p,r,origin+b.at) then
                    loss=b.mode=="fang" and 21 or 17
                end
                local h=loss and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
                if h then h:TakeDamage(M.injury(s,loss)) end
            end
        end
        contacts.front=front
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
                else circle(t,b.beast and b.angle or math.pi) end
            end
        elseif b.mode=="circle" then
            if u>=1 then
                if b.beast then beastAttack(t) else attack(t) end
            end
        elseif b.beast then
            beastStep(t)
            if u>=1 then circle(t,b.angle) end
        else
            if not b.hit and u>=.62 then b.hit=true impact() end
            if u>=1 then circle(t,b.angle) end
        end
    end
    -- A fixed launcher has its own cooldown. Preserve selected slot on every spend.
    function L.fire(p,s,q,root,t)
        if not b or held then return api.send(p,"note","Aguardando o chefe marinho") end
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
            api.spoils(b.beast)
            b.at,b.dir=A.track(b,t)
            b.impact=nil
            b.mode,b.t,b.duration="sink",t,4.5
            hold(true)
        end
        send()
    end
    function L.offer(swing,t,offer)
        if not b or held then return end
        local pos,look=A.track(b,t)
        local function damage()
            local loss=api.sea.damage(A.power[swing.key],b.hp,swing.index)
            L.damage(loss,t)
            return loss
        end
        if b.beast then
            offer(A.origin(deck)+pos,5.3,"SeaBeast",damage)
            offer(A.origin(deck)+pos+look*5,3.8,"SeaBeast",damage)
            return
        end
        for _,offset in ipairs({6,0,-6}) do
            offer(A.origin(deck)+pos+look*offset,offset==0 and 4.3 or 3.4,"Meg",damage)
        end
    end
    return L
end
