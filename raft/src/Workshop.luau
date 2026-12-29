-- Server only. All operations are synchronous inside OceanPlay's rate limiter.
return function(B,M,api)
    local s=B.new()
    local perform=api.perform or function() end
    local nextId=0
    local function integer(v,min,max)
        return type(v)=="number" and v>=min and v<=max and v%1==0
    end
    local function near(pos,p,range)
        local x,y,z=B.xyz(p)
        return (pos.X-x)^2+(pos.Y-y)^2+(pos.Z-z)^2<=range^2
    end
    local function public(q)
        local data={id=q.id,k=q.k,x=q.x,h=q.h,z=q.z,r=q.r,owner=q.owner,hp=q.hp,open=q.open,batch=q.batch,sequence=q.sequence,stored=q.stored}
        if q.cargo then
            data.catch={}
            for i,v in ipairs(q.cargo) do data.catch[i]={k=v.k,variant=v.variant} end
        end
        return data
    end
    local function report(p,msg) api.send(p,"note",msg) end
    local function store(p,user,bag)
        user.bag=bag
        api.pack(p,user)
    end
    local function chest(p,q) api.send(p,"chest",q.id,q.slots,q.version) end
    local function extent()
        local size=0
        for _,q in pairs(s.tile) do
            if q.h==0 and not q.core then
                local x,_,z=B.xyz(q)
                size=math.max(size,math.sqrt(x*x+z*z)+6)
            end
        end
        api.extent(size)
    end
    local W={layout=s}
    function W.sync(p)
        local batch={}
        for _,q in pairs(s.byId) do
            batch[#batch+1]=public(q)
            if #batch==48 then api.send(p,"layout",batch) batch={} end
        end
        api.send(p,"layout",batch)
    end
    function W.leave(p,user)
        user.chest=nil
        for _,q in pairs(s.byId) do
            if q.owner==p.UserId then q.owner=0 api.all("unowned",q.id) end
        end
    end
    function W.capture(f,loot,point)
        local q=s.nets[B.key(B.cell(point.X),B.cell(point.Z),0)]
        if not q or #q.cargo>=B.capacity then return false end
        local x,_,z=B.xyz(q)
        if math.abs(x-point.X)>3.8 or math.abs(z-point.Z)>3.8 then return false end
        table.insert(q.cargo,{k=f.k,variant=f.variant,loot=loot})
        api.all("caught",q.id,public(q).catch)
        return true
    end
    function W.damage(q,amount)
        if not q or not q.hp or s.byId[q.id]~=q then return end
        q.hp=math.max(0,q.hp-amount)
        if q.hp==0 and B.removable(s,q) and not api.standing(q) then
            B.set(s,q,false)
            api.destroy(q)
            extent()
            api.all("removed",q.id)
        else
            -- A load-bearing tile always leaves a repairable frame.
            q.hp=math.max(1,q.hp)
            api.all("durability",q.id,q.hp)
        end
    end
    function W.repair(p,user,pos,id)
        if not integer(id,1,nextId) then return end
        local q=s.byId[id]
        if not q or not q.hp or not near(pos,q,B.useRange) or q.hp>=B.durability[q.k] then return end
        local rest=B.spend(user.bag,M.balance.repairCost)
        if not rest then return report(p,"Precisa de madeira") end
        store(p,user,rest)
        W.damage(q,-math.min(M.balance.repair,B.durability[q.k]-q.hp))
        api.all("impact",p,"Hammer",q.hp)
    end
    local sampleAt=0
    function W.rain(t,intensity)
        if t<sampleAt then return end
        sampleAt=t+.5
        if intensity<.03 then return end
        for _,q in pairs(s.interact) do
            if q.k=="Collector" and q.stored<B.stations.Collector.capacity
                and api.clearSky(q.model.PrimaryPart.Position+Vector3.new(0,1.6,0)) then
                q.water=q.water+.5*(.5+intensity*.75)
                if q.water>=10 then
                    q.water,q.stored,q.sequence=q.water-10,q.stored+1,q.sequence+1
                    api.all("waterLevel",q.id,q.stored,q.sequence)
                end
            end
        end
    end
    function W.reset()
        for _,q in pairs(s.byId) do api.destroy(q) end
        for k in pairs(s) do s[k]=nil end
        for k,v in pairs(B.new()) do s[k]=v end
        extent()
        api.all("clearLayout")
    end
    function W.request(p,user,pos,t,op,a,b,c,d,e)
        if op=="closeChest" then user.chest=nil return end
        if op=="craft" and type(a)=="string" and M.recipes[a] then
            local station=M.requires[a]
            if station then
                local found=false
                for _,piece in pairs(s.interact) do
                    if piece.k==station and pos and near(pos,piece,B.useRange) then found=true break end
                end
                if not found then return report(p,"Aproxime-se de uma estação • "..B.types[station][1]) end
            end
            local rest=B.spend(user.bag,M.recipes[a])
            if not rest then return report(p,"Faltam materiais") end
            local bag=M.deposit(rest,{[a]=a=="Ammo" and 4 or 1})
            if not bag then return report(p,"Mochila cheia") end
            store(p,user,bag)
            perform(p,"station")
            api.send(p,"gain",{[a]=a=="Ammo" and 4 or 1})
            return
        end
        if op=="craft" then
            if not integer(a,1,750) then return end
            local rest=B.spend(user.bag,{Leaf=2*a})
            if not rest then return report(p,"Faltam fibras") end
            local bag=M.deposit(rest,{Rope=a})
            if not bag then return report(p,"Mochila cheia") end
            store(p,user,bag)
            perform(p,"station")
            api.send(p,"gain",{Rope=a})
            return
        end
        if op~="place" and op~="salvage" and op~="use" and op~="transfer" then return end
        if not B.onDeck(s,pos.X,pos.Y,pos.Z) then return report(p,"Volte à jangada") end
        if op=="place" then
            if type(a)~="string" or not B.types[a] or not integer(b,-100000,100000)
                or not integer(c,-100000,100000) or not integer(d,0,100000) or not integer(e,0,3) then return end
            local q={id=nextId+1,k=a,x=b,z=c,h=d,r=e,owner=p.UserId}
            if not near(pos,q,B.reach) then return report(p,"Chegue mais perto") end
            local ok,reason=B.valid(s,q)
            if not ok then return report(p,reason) end
            local bag=B.spend(user.bag,B.types[a].cost)
            if not bag then return report(p,"Faltam materiais") end
            if api.occupied(q) then return report(p,"Há alguém nesse espaço") end
            if a=="Chest" then
                q.slots,q.version={},0
                for i=1,B.storage do q.slots[i]=false end
            elseif a=="Collector" then q.stored,q.water,q.sequence=0,0,0
            elseif a=="Net" then q.cargo={}
            elseif a=="Door" then q.open=false end
            q.hp=B.durability[q.k]
            api.create(q)
            nextId=q.id
            B.set(s,q,true)
            if B.durability[a] or a=="Net" then extent() end
            store(p,user,bag)
            perform(p,"build")
            api.all("built",public(q))
            return
        end
        if not integer(a,1,nextId) then return end
        local q=s.byId[a]
        if not q or not near(pos,q,op=="salvage" and B.reach or B.useRange) then
            return report(p,"Fora de alcance")
        end
        if op=="salvage" then
            if q.owner~=p.UserId and q.owner~=0 then return report(p,"Peça de outro jogador") end
            local ok,reason=B.removable(s,q)
            if not ok then return report(p,reason) end
            if api.standing(q) then return report(p,"Há alguém sobre a peça") end
            local refund=B.refund(q)
            local bag=M.deposit(user.bag,refund)
            if not bag then return report(p,"Libere espaço na mochila") end
            B.set(s,q,false)
            api.destroy(q)
            if B.durability[q.k] or q.k=="Net" then extent() end
            store(p,user,bag)
            api.send(p,"gain",refund)
            api.all("removed",q.id)
        elseif op=="use" and B.benches[q.k] then
            api.send(p,"bench",q.k)
        elseif op=="use" and B.stations[q.k] then
            -- A queued interaction for an old batch must never buy another.
            if (q.sequence or 0)~=b then return end
            if q.k=="Collector" then
                local slot=user.bag[user.selected]
                if q.stored<1 then return report(p,"Coletor vazio") end
                if not slot or slot.k~="Cup" then return report(p,"Equipe um copo vazio") end
                slot.k="FreshCup"
                q.stored,q.sequence=q.stored-1,b+1
                api.pack(p,user)
                perform(p,"station")
                api.all("waterLevel",q.id,q.stored,q.sequence)
                return
            end
            if q.k=="Planter" and not q.batch then
                local slot=user.bag[user.selected]
                local seed=slot and M.crops[slot.k]
                if not seed then return report(p,"Selecione uma semente") end
                local rest=B.spend(user.bag,{[slot.k]=1})
                if not rest then return end
                q.batch={seed=slot.k,item=seed.fruit,dry=true}
                store(p,user,rest)
            elseif q.batch and q.batch.dry then
                local rest=B.spend(user.bag,{FreshCup=1})
                if rest then rest=M.deposit(rest,{Cup=1}) else rest=B.spend(user.bag,{Water=1}) end
                if not rest then return report(p,"Precisa de água potável") end
                q.batch.dry=nil
                q.batch.ready=t+M.crops[q.batch.seed].seconds
                store(p,user,rest)
            elseif q.batch then
                if t<q.batch.ready then return report(p,"Ainda preparando") end
                local crop=q.batch.seed and M.crops[q.batch.seed]
                local loot={[q.batch.item]=crop and crop.qty or q.batch.qty or 1}
                if crop then loot[q.batch.seed]=1 end
                local bag=M.deposit(user.bag,loot)
                if not bag then return report(p,"Mochila cheia") end
                q.batch=nil
                store(p,user,bag)
                api.send(p,"gain",loot)
            else
                local cost={Wood=1}
                local product="FreshCup"
                if q.k=="Purifier" then
                    if B.total(user.bag,"SaltCup")==0 then return report(p,"Encha o copo no mar") end
                    cost.SaltCup=1
                end
                local qty=1
                if q.k=="Kiln" then
                    local slot=user.bag[user.selected]
                    if not slot or not M.smelts[slot.k] then
                        return report(p,"Equipe argila, areia ou minério")
                    end
                    cost[slot.k]=1
                    product=M.smelts[slot.k]
                elseif q.k=="Grill" or q.k=="Stove" then
                    local slot=user.bag[user.selected]
                    if not slot or not M.items[slot.k].cooks then
                        slot=nil
                        for _,v in ipairs(user.bag) do
                            if v and M.items[v.k].cooks then slot=v break end
                        end
                    end
                    if not slot then return report(p,"Pesque um peixe primeiro") end
                    if q.k=="Stove" then qty=math.min(2,B.total(user.bag,slot.k)) end
                    cost[slot.k]=qty
                    product=M.items[slot.k].cooks
                end
                local bag=B.spend(user.bag,cost)
                if not bag then return report(p,"Precisa de 1 madeira") end
                q.batch={item=product,qty=qty,ready=t+B.stations[q.k].time}
                store(p,user,bag)
            end
            perform(p,q.k~="Planter" and "station" or not q.batch and "harvest" or q.batch.dry and "plant" or "station")
            q.sequence=b+1
            api.all("station",q.id,q.batch or false,q.sequence)
        elseif op=="use" and q.k=="Door" then
            if t<(q.nextUse or 0) then return end
            if api.occupied(q,not q.open) then return report(p,"Passagem ocupada") end
            q.nextUse=t+.32
            q.open=not q.open
            api.rotate(q)
            api.all("door",q.id,q.open)
        elseif op=="use" and q.k=="Net" then
            local loot={}
            for _,v in ipairs(q.cargo) do
                for k,n in pairs(v.loot) do loot[k]=(loot[k] or 0)+n end
            end
            if not next(loot) then return report(p,"Rede vazia") end
            local bag=M.deposit(user.bag,loot)
            if not bag then return report(p,"Libere espaço na mochila") end
            q.cargo={}
            store(p,user,bag)
            api.send(p,"gain",loot)
            perform(p,"gather")
            api.all("caught",q.id,{})
        elseif op=="use" and q.k=="Chest" then
            perform(p,"chest")
            user.chest=a
            chest(p,q)
        elseif op=="transfer" and q.k=="Chest" and user.chest==a then
            if d~=q.version then chest(p,q) return report(p,"O baú mudou. Escolha novamente.") end
            if b~="in" and b~="out" then return end
            local toChest=b=="in"
            if not integer(c,1,toChest and #user.bag or B.storage) then return end
            local from=toChest and user.bag or q.slots
            local slot=from[c]
            if not slot or slot.k~=e or slot.k=="Hook" then return report(p,"Escolha uma pilha de materiais") end
            local dest=M.deposit(toChest and q.slots or user.bag,{[slot.k]=slot.n},toChest and B.storage or #user.bag)
            if not dest then return report(p,toChest and "Baú cheio" or "Mochila cheia") end
            from[c]=false
            if toChest then q.slots=dest else user.bag=dest end
            q.version=q.version+1
            api.pack(p,user)
            for other,u in pairs(api.users) do
                if u.chest==a then
                    local at=api.position(other)
                    if at and near(at,q,B.useRange) then chest(other,q) else u.chest=nil end
                end
            end
        end
    end
    return W
end
