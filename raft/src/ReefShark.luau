-- One shark per server. All movement and hits are in stable deck space.
-- The client only receives poses; neither the target nor damage is requested.
return function(M,B,W,api,deck,rootOf,rng)
    local cfg=M.balance.shark
    local layout=W.layout
    local vec=Vector3.new
    local pos,dir,mode,untilAt,nextAttack,target,tier,day,guard,lastHit
    local last=0
    local S={}
    local function localPoint(p)
        local root=rootOf(p)
        return root and M.flat(root.Position-deck.Position)
    end
    local function swimmer(p)
        local s=api.users[p]
        local root=s and not s.down and rootOf(p)
        local hum=root and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health>0 and root.Position.Y>-12 and
            (hum:GetState()==Enum.HumanoidStateType.Swimming or root.Position.Y<1) then
            return localPoint(p)
        end
    end
    local function clear(pt,r)
        -- Reserve the entire berth while the boat moves. This is conservative
        -- at coves but never lets a fin cut a corner through the beach.
        if layout.coast and pt.X+r>=layout.coast.x-3 then return false end
        for x=B.cell(pt.X-r),B.cell(pt.X+r) do
            for z=B.cell(pt.Z-r),B.cell(pt.Z+r) do
                if layout.tile[B.key(x,z,0)] then return false end
            end
        end
        return true
    end
    local function move(aim,speed,dt)
        if aim.Magnitude<.01 then return end
        local unit=aim.Unit
        local stride=math.min(speed*dt,aim.Magnitude)
        -- Sweep a conservative hull one short substep at a time.
        local best,bias
        for _,a in ipairs({0,.42,-.42,.96,-.96,1.57,-1.57,2.25,-2.25,3.14159}) do
            local co,si=math.cos(a),math.sin(a)
            local d=vec(unit.X*co-unit.Z*si,0,unit.Z*co+unit.X*si)
            local score=co+.32*dir:Dot(d)
            if (not bias or score>bias) and clear(pos+d*stride,cfg.body+.2) and clear(pos+d*(stride*.5),cfg.body+.1) then
                best,bias=d,score
            end
        end
        if best then
            dir=best
            pos=pos+best*stride
        end
    end
    function S.clear()
        if pos then api.all("shark",false) end
        pos,day,target,layout.predator=nil,nil,nil,nil
    end
    local function retreat(t)
        mode,untilAt="retreat",t+cfg.escape
        nextAttack=t+tier.gap*rng:NextNumber(.85,1.12)
        dir=-dir
        target=nil
    end
    local function choose()
        local distance=cfg.range
        local prey
        for p in pairs(api.users) do
            local pt=swimmer(p)
            if pt and (pt-pos).Magnitude<distance then prey={player=p} distance=(pt-pos).Magnitude end
        end
        if prey then return prey end
        local edge
        for _,q in pairs(layout.byId) do
            if q.hp and q.hp>1 then
                local x,_,z=B.xyz(q)
                for i=0,3 do
                    local a,b=B.dir(i)
                    local normal=vec(a,0,b)
                    local contact=vec(x,0,z)+normal*4
                    local goal=contact+normal*(cfg.body+.55)
                    local d=(goal-pos).Magnitude
                    if (not edge or d<edge) and clear(goal,cfg.body+.2) then
                        edge=d
                        prey={tile=q,point=contact,goal=goal}
                    end
                end
            end
        end
        return prey
    end
    function S.repel(p,t)
        if not pos or (mode~="chase" and mode~="warning" and mode~="attack") or t<lastHit+cfg.hitDelay then return end
        local at=localPoint(p)
        local root=rootOf(p)
        if not at or (at-pos).Magnitude>cfg.spear or math.abs(root.Position.Y)>7 then return end
        local delta=pos-at
        for i=1,3 do
            if not clear(at+delta*(i*.25),0) and i>1 then return end
        end
        guard=guard-1
        lastHit=t
        api.all("impact",p,"Spear",guard)
        if guard<=0 then retreat(t) end
    end
    function S.step(c,t)
        if not c or c.day<2 then return end
        if day~=c.day then
            tier=M.tier(c.day)
            local edge=-8
            for _,q in pairs(layout.tile) do if q.h==0 then edge=math.min(edge,q.x*8) end end
            pos,dir=vec(edge-13,0,0),vec(0,0,-1)
            mode,untilAt,day,lastHit="patrol",t,c.day,0
            nextAttack=t+cfg.first
            last=t-cfg.update
        end
        if t-last<cfg.update then return end
        local dt=math.min(t-last,.15)
        last=t
        if mode=="patrol" then
            local radius=math.max(20,(deck:GetAttribute("ReachFromCenter") or 0)+9)
            local radial=pos.Unit
            move(vec(-radial.Z,0,radial.X)*8+radial*(radius-pos.Magnitude),cfg.patrol,dt)
            if t>=nextAttack then
                target=choose()
                if target then
                    mode,untilAt,guard="chase",t+12,tier.hits
                else nextAttack=t+2 end
            end
        elseif mode=="retreat" then
            move(dir*8,cfg.dash,dt)
            if t>=untilAt then mode,untilAt="recover",t+cfg.recover end
        elseif mode=="recover" then
            if t>=untilAt then mode="patrol" end
        else
            local q=target.tile
            local goal=q and layout.byId[q.id]==q and target.goal or (target.player and swimmer(target.player))
            if not goal then retreat(t)
            elseif mode=="chase" then
                local delta=goal-pos
                if delta.Magnitude<=(q and 1.15 or 9) then
                    mode,untilAt="warning",t+cfg.notice
                    api.all("alert",target.player or false,q and q.id)
                elseif t>untilAt then retreat(t)
                else move(delta,cfg.chase,dt) end
            elseif mode=="warning" then
                local delta=(target.point or goal)-pos
                if delta.Magnitude>.01 then dir=delta.Unit end
                if t>=untilAt then mode,untilAt="attack",t+.42 end
            elseif mode=="attack" then
                local prey=not q and target.player
                local at=prey and swimmer(prey)
                if at and (at-pos).Magnitude<=cfg.bite then
                    local diff=at-pos
                    if clear(pos+diff*.4,0) and clear(pos+diff*.8,0) and clear(at,0) then
                        local hum=prey.Character and prey.Character:FindFirstChildOfClass("Humanoid")
                        if hum and hum.Health>0 then
                            hum:TakeDamage(cfg.biteDamage)
                            retreat(t)
                        end
                    end
                end
                if mode=="retreat" then
                    -- A successful bite ends this attack, preventing duplicate damage.
                elseif t>=untilAt then
                    if q and (target.point-pos).Magnitude<=cfg.bite and clear(target.goal,cfg.body) then
                        W.damage(q,cfg.deckDamage)
                    end
                    retreat(t)
                else move(goal-pos,cfg.dash,dt) end
            end
        end
        layout.predator=pos
        api.all("shark",pos,dir,mode,guard)
    end
    return S
end
