-- One authoritative shark. All horizontal simulation happens in moving deck space.
return function(M,B,W,api,deck,rootOf,rng,routeFactory)
    local cfg,layout=M.balance.shark,W.layout
    local nav=routeFactory(B,layout,cfg.body)
    local v,sin,cos=Vector3.new,math.sin,math.cos
    local abs,min,max=math.abs,math.min,math.max
    local S={}
    local pos,dir,depth,speed,mode,since,day,tier,guard,lastHit
    local last,nextSend,nextScan,nextHull,nextSwim,nextTurn,side,orbit,lastTarget
    local target,deadline,flight,locked,chews,nextChew,priorDepth,priorMouth
    local tracks={}
    local function turn(d,a)
        return v(d.X*cos(a)-d.Z*sin(a),0,d.Z*cos(a)+d.X*sin(a))
    end
    local function unit(d) return d.Magnitude>.001 and d.Unit or dir end
    local function set(modeName,t)
        mode,since,nextSend=modeName,t,t
    end
    local function dive(y,rate,dt)
        -- Rise over solid ledges before the snout crosses the lip.
        local floor=api.reefDepth and api.reefDepth(pos) or -24
        depth=max(floor,depth+math.clamp(max(y,floor)-depth,-rate*dt,rate*dt))
    end
    local function advance(goal,pace,y,t,dt,rate)
        local waypoint=nav.waypoint(pos,goal,t)
        local delta=waypoint-pos
        local aim=unit(delta)
        local angle=math.atan2(dir.X*aim.Z-dir.Z*aim.X,dir:Dot(aim))
        local limit=dt*(rate or 2.8)
        dir=turn(dir,math.clamp(angle,-limit,limit)).Unit
        local throttle=math.clamp(dir:Dot(aim)*1.3,.13,1)
        speed=speed+math.clamp(pace*throttle-speed,-40*dt,24*dt)
        local stride=min(delta.Magnitude,speed*dt)
        local pt=pos+dir*stride
        if nav.clear(pt,cfg.body) then
            pos=pt
        else
            -- Slide tangent to the obstacle while the body finishes its turn.
            local x,z=v(pt.X,0,pos.Z),v(pos.X,0,pt.Z)
            if nav.clear(x,cfg.body) and abs(dir.X)>.02 then pos=x
            elseif nav.clear(z,cfg.body) and abs(dir.Z)>.02 then pos=z
            else speed=0 end
        end
        dive(y,6,dt)
    end
    local function swimmer(p)
        local user=api.users[p]
        local root=user and not user.down and rootOf(p)
        if not root then return end
        local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
        local y=root.Position.Y
        if not h or h.Health<=0 or y< -15.8 or y>1.45 or
            (y>.28 and h:GetState()~=Enum.HumanoidStateType.Swimming) then return end
        local at=M.flat(root.Position-deck.Position)
        if not nav.clear(at,0) then return end
        return at,y,h
    end
    local function scan(t)
        local pick,best
        for p in pairs(tracks) do if not api.users[p] then tracks[p]=nil end end
        for p in pairs(api.users) do
            local at,y,h=swimmer(p)
            if at then
                local a=tracks[p]
                local velocity=v(0,0,0)
                if a and t>a.t and t-a.t<.6 then
                    local sample=(at-a.at)*(1/(t-a.t))
                    if sample.Magnitude<=32 then velocity=a.vel*.46+sample*.54 end
                end
                tracks[p]={at=at,vel=velocity,t=t}
                local d=(at-pos).Magnitude
                if d<tier.range then
                    local visible=nav.line(pos,at,.15)
                    local weak=1-math.clamp(h.Health/(h.MaxHealth or 100),0,1)
                    local score=d+(visible and 0 or 14)+abs(y-depth)*.6-weak*7
                    if lastTarget==p then score=score+2 end
                    if not best or score<best then pick,best=p,score end
                end
            else tracks[p]=nil end
        end
        return pick
    end
    local function exposed(a)
        local q=a.tile
        return q and layout.byId[q.id]==q and q.hp and q.hp>1 and
            not layout.tile[B.key(q.x+a.normal.X,q.z+a.normal.Z,0)] and nav.clear(a.goal,cfg.body)
    end
    local function edge()
        local pick,best
        for _,q in pairs(layout.byId) do
            if q.h==0 and q.hp and q.hp>1 then
                local x,_,z=B.xyz(q)
                for i=0,3 do
                    local dx,dz=B.dir(i)
                    local normal=v(dx,0,dz)
                    local contact=v(x,0,z)+normal*4
                    local a={tile=q,normal=normal,point=contact,goal=contact+normal*(cfg.body+.09)}
                    if exposed(a) then
                        local d=(a.goal-pos).Magnitude
                        local score=d+rng:NextNumber(0,7)+5*q.hp/B.durability[q.k]
                        if (not best or score<best) and nav.clear(a.goal+normal*5,cfg.body) then
                            pick,best=a,score
                        end
                    end
                end
            end
        end
        return pick
    end
    local function finish(t,reason)
        local hull=target and target.tile
        if hull then nextHull=t+tier.gap*rng:NextNumber(.88,1.1) end
        lastTarget=target and target.player
        local flee=reason=="flee"
        nextSwim=t+(flee and 9 or reason=="miss" and 2.25 or reason=="safe" and 1.6 or tier.again)
        -- After a miss the animal carries on down the locked line before banking.
        local outward=hull and target.normal or unit(pos)
        flight=pos+(reason=="miss" and dir*12 or outward*13)+turn(outward,side*1.57)*10
        if not nav.clear(flight,cfg.body) then flight=pos+outward*11 end
        target,locked=nil,nil
        set(flee and "flee" or "recover",t)
    end
    function S.clear()
        if pos then api.all("shark",false) end
        pos,day,target,layout.predator,lastTarget=nil,nil,nil,nil,nil
        tracks={}
    end
    function S.repel(p,t,key,spec,aim)
        if not pos or not target or t-lastHit<cfg.hitDelay or (target.tile and not exposed(target)) then return end
        local root=rootOf(p)
        if not root then return end
        local at=M.flat(root.Position-deck.Position)
        local d=pos-at
        if d.Magnitude^2+(root.Position.Y-depth)^2>(spec and spec.range or cfg.spear)^2 then return end
        if (key=="Harpoon" or key=="DepthGun") then
            local delta=d+v(0,depth-root.Position.Y,0)
            if delta.Magnitude>5 and delta.Unit:Dot(aim)<.83 then return end
            local params=RaycastParams.new()
            params.FilterDescendantsInstances={p.Character}
            params.IgnoreWater,params.RespectCanCollide=true,true
            if workspace:Raycast(root.Position,delta,params) then return end
        end
        -- A player may reach over the rim they stand on, never through the raft.
        if not nav.line(at+d*.52,pos,.05) then return end
        lastHit=t
        guard=math.max(0,guard-(spec and spec.damage or 1))
        api.all("impact",p,key or "Spear",guard,M.flat(deck.Position)+pos+v(0,depth,0))
        if guard<=0 then finish(t,"flee") end
        return true
    end
    local function patrol(t,dt)
        if t>=nextTurn then
            nextTurn=t+rng:NextNumber(5,10)
            orbit=rng:NextNumber(9,17)
            if rng:NextNumber(0,1)<.18 then side=-side end
        end
        local radius=max(11.5,deck:GetAttribute("ReachFromCenter") or 0)+orbit+2.4*sin(.38*t)
        local radial=unit(pos)
        local goal=turn(radial,.78*side)*radius
        if layout.coast and not nav.clear(goal,cfg.body) then
            side=-side
            goal=turn(radial,.78*side)*radius
            nextTurn=t+5
        end
        advance(goal,cfg.patrol+.95*sin(.51*t),-2.38+1.55*sin(t*.64),t,dt,1.86)
    end
    local function hull(t,dt)
        if not exposed(target) or t>deadline then return finish(t,"safe") end
        local dock=target.goal
        local aim=-target.normal
        if mode=="approach" then
            local lineup=dock+target.normal*5
            advance(lineup,tier.chase*.85,-1.15,t,dt)
            if (pos-lineup).Magnitude<.85 then set("align",t) end
        elseif mode=="align" then
            advance(dock,7.5,-.06,t,dt,3.5)
            if (pos-dock).Magnitude<.29 then
                local angle=math.atan2(dir.X*aim.Z-dir.Z*aim.X,dir:Dot(aim))
                dir=turn(dir,math.clamp(angle,-3*dt,3*dt))
                if dir:Dot(aim)<.999 then return end
                pos,dir,speed=dock,aim,0
                chews,nextChew=0,t+.49
                set("latch",t)
            end
        elseif mode=="latch" then
            dive(.14,3,dt)
            if t>=nextChew then
                chews,nextChew=chews+1,t+cfg.chewTime
                local q=target.tile
                W.damage(q,cfg.deckDamage)
                api.all("biteFX",target.point,true)
                if chews>=cfg.chews or not exposed(target) then finish(t,"fed") end
            end
        end
    end
    local function strike(at,y,h,t,dt)
        -- No homing after the launch. Sweep the jaws in three dimensions.
        local step=locked*min(cfg.dash*dt,1.1)
        local blocked=not nav.clear(pos+step,cfg.body)
        if blocked then
            -- Sweep right up to the surface instead of dropping the last metre of travel.
            local lo,hi=0,1
            for _=1,5 do
                local mid=(lo+hi)*.5
                if nav.clear(pos+step*mid,cfg.body) then lo=mid else hi=mid end
            end
            step=step*lo
        end
        pos=pos+step
        dive(priorDepth,9,dt)
        local mouth=pos+locked*3.48+v(0,depth-.22,0)
        local segment=mouth-priorMouth
        local prey=at+v(0,y,0)
        local u=math.clamp((prey-priorMouth):Dot(segment)/max(.0001,segment:Dot(segment)),0,1)
        local dist=(prey-priorMouth-segment*u).Magnitude
        priorMouth=mouth
        if dist<=2.3 and (at-pos):Dot(locked)>0 and nav.line(pos,at,0) then
            local s=api.users[target.player]
            h:TakeDamage(M.hit(s and s.bag and B.total(s.bag,"Vest")>0 and 14 or cfg.biteDamage))
            api.all("biteFX",prey,false)
            finish(t,"fed")
        elseif blocked or t-since>.61 then finish(t,"miss") end
    end
    -- A clear sightline alone is insufficient at a corner. Find an approach
    -- where the jaws can reach the target before the shoulders meet the raft.
    local offsets={.52,-.52,1.04,-1.04,1.57,-1.57,2.09,-2.09,2.62,-2.62,math.pi}
    local function lane(at)
        local out=unit(pos-at)
        local hit=at+out*4.95
        if nav.line(pos,hit,cfg.body) then return true end
        for _,angle in ipairs(offsets) do
            local axis=turn(out,angle)
            local approach=at+axis*10
            if nav.clear(approach,cfg.body) and nav.line(approach,at+axis*4.95,cfg.body)
                and nav.line(approach,at,0) then return false,approach end
        end
        return false
    end
    local function hunt(t,dt)
        local at,y,h=swimmer(target.player)
        if not at or t>deadline or (at-pos).Magnitude>tier.range+14 then return finish(t,"safe") end
        if mode=="strike" then return strike(at,y,h,t,dt) end
        local d=(at-pos).Magnitude
        local track=tracks[target.player]
        local velocity=track and track.vel or v(0,0,0)
        local lead=velocity*(tier.lead*math.clamp((d-3.48)/cfg.dash,.08,.67))
        local future=at+lead
        if not nav.line(at,future,0) then future=at end
        local level=min(-.37,y+.2)
        local clear=nav.line(pos,at,0)
        if mode=="investigate" then
            local flank=at+turn(unit(pos-at),side*.58)*13
            advance(nav.clear(flank,cfg.body) and flank or at,10,level-1.35,t,dt)
            if t-since>=tier.study then set("chase",t) end
        elseif mode=="chase" then
            local ready,approach=true,nil
            if d<=16 and clear then ready,approach=lane(at) end
            if approach then
                advance(approach,tier.chase*.82,level,t,dt,3.7)
            elseif d<6 and clear then
                advance(pos+unit(pos-at)*9,8,level-.55,t,dt)
            else
                advance(future,tier.chase,level,t,dt,3.7)
                if d<=14 and ready and clear and abs(depth-level)<2.4 then set("windup",t) end
            end
        elseif mode=="windup" then
            -- Ease away for room to accelerate. Finish the turn before committing.
            local aim=unit(future-pos)
            local a=math.atan2(dir.X*aim.Z-dir.Z*aim.X,dir:Dot(aim))
            dir=turn(dir,math.clamp(a,-4*dt,4*dt))
            speed=0
            local back=pos-dir*(dt*4)
            if d<11 and nav.clear(back,cfg.body) then pos=back end
            dive(level,7,dt)
            if not clear or d>19 or t-since>tier.wind+1.2 then set("chase",t)
            elseif t-since>=tier.wind and dir:Dot(aim)>.985 and abs(depth-level)<1.8 then
                if not lane(at) then return set("chase",t) end
                locked,priorDepth,speed=dir,level,cfg.dash
                priorMouth=pos+dir*3.48+v(0,depth-.22,0)
                set("strike",t)
            end
        end
    end
    local function tick(t,dt)
        if t>=nextScan then
            nextScan=t+.14
            local pick=scan(t)
            if pick and t>=nextSwim and (mode=="patrol" or mode=="approach") then
                if mode=="approach" then nextHull=t+9 end
                target,guard,deadline={player=pick},tier.hits,t+tier.pursue+tier.study
                set("investigate",t)
            elseif mode=="patrol" and t>=nextHull then
                target=edge()
                if target then
                    guard,deadline=tier.hits,t+22
                    set("approach",t)
                else nextHull=t+5 end
            end
        end
        if target then
            if target.tile then hull(t,dt) else hunt(t,dt) end
        elseif mode=="recover" or mode=="flee" then
            local fleeing=mode=="flee"
            advance(flight,fleeing and 21 or 13,fleeing and -4.8 or -3.5,t,dt,2.55)
            if t-since>(fleeing and 2.15 or 1.35) then set("patrol",t) end
        else patrol(t,dt) end
    end
    function S.step(c,t)
        if not c or c.day<2 then if pos then S.clear() end return end
        if day~=c.day then
            S.clear()
            day,tier=c.day,M.tier(c.day)
            local edgeX=-8
            for _,q in pairs(layout.tile) do
                if q.h==0 then edgeX=min(edgeX,q.x*B.unit) end
            end
            pos,dir,depth,speed=v(edgeX-13,0,0),v(0,0,-1),-2,7
            last,lastHit,nextScan,nextTurn=t-cfg.step,-math.huge,t,t
            side,orbit=1,12
            nextHull,nextSwim=t+cfg.first,t+1.25
            set("patrol",t)
        end
        local delta=min(t-last,.2)
        if delta<.0001 then return end
        last=t
        local count=math.ceil(delta/cfg.step)
        for i=1,count do tick(t-delta*(count-i)/count,delta/count) end
        layout.predator=pos
        if t>=nextSend then
            nextSend=t+cfg.update
            api.all("shark",pos+v(0,depth,0),dir,mode,since,t)
        end
    end
    return S
end
