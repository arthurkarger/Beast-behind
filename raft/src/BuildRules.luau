-- All positions are relative to Deck. Ground tiles straddle its origin.
local B={unit=8, rise=8, reach=23, useRange=11, capacity=5, storage=12}
B.groups={
    {"Fundações","Foundation","Reinforced"},
    {"Paredes","Wall","Half","Fence","Frame","Door"},
    {"Pisos e telhados","Floor","Roof","Flat"},
    {"Escadas e suportes","Stairs","Post"},
    {"Armazenamento","Chest","Bed"},
    {"Utilidades","Net","Grill","Purifier","Planter","Collector"},
    {"Oficina","Kiln","Armored","Lamp","Window","Stove"},
    {"Caça","Launcher","Trophy"},
    {"Bancadas","Bench","Press","Forge","HarborLight"},
}
-- Display name, plank count, socket, placement hint.
B.benches={Bench=true,Press=true,Forge=true}
B.types={
    Bed={"Cama de bordo",4,"inside","Deite para descansar. Use Levantar ou pule para sair."},
    Bench={"Bancada básica",4,"inside","Libera ferramentas e equipamento de mergulho."},
    Press={"Prensa de nácar",3,"inside","Faça lentes com areia e nácar."},
    Forge={"Bancada avançada",6,"inside","Monte equipamentos com metais e lentes."},
    HarborLight={"Farol de bordo",3,"inside","Use uma lente para iluminar a jangada."},
    Launcher={"Lançador de arpões",5,"inside","Dispare dardos contra chefes marinhos."},
    Trophy={"Troféu do Megalodon",2,"inside","Decore sua jangada com a mandíbula."},
    Kiln={"Forno de fundição",4,"inside","Use argila, areia ou minério e 1 madeira."},
    Armored={"Fundação blindada",4,"tile","Proteção de ferro com 370 de resistência."},
    Lamp={"Lampião de cais",2,"edge","Ilumina a borda à noite."},
    Window={"Janela de madeira",3,"edge","Feche a lateral sem perder a vista."},
    Stove={"Fogão de tijolos",4,"inside","Asse até 2 peixes iguais com 1 madeira."},
    Reinforced={"Fundação reforçada",4,"tile","Use pedra para resistir a mais ataques."},
    Planter={"Canteiro",4,"inside","Plante uma semente e regue."},
    Foundation={"Fundação de madeira",4,"tile","Encoste na lateral de uma fundação."},
    Floor={"Piso superior",3,"tile","Apoie em pilar, parede ou escada."},
    Wall={"Parede de madeira",3,"edge","Feche uma lateral do piso."},
    Half={"Meia parede",2,"edge","Proteção de meia altura."},
    Fence={"Cerca",2,"edge","Proteja a borda sem perder a vista."},
    Post={"Pilar",2,"corner","Apoia os pisos que tocam este canto."},
    Stairs={"Escada",5,"inside","O patamar vai à frente, um andar acima."},
    Roof={"Telhado inclinado",4,"tile","Gire para mudar a inclinação."},
    Flat={"Telhado plano",4,"tile","Cubra um espaço com apoio."},
    Frame={"Moldura de porta",3,"edge","Instale uma porta nesta moldura."},
    Door={"Porta de madeira",3,"door","Encaixe em uma moldura livre."},
    Grill={"Grelha",4,"inside","Asse um peixe com uma madeira."},
    Collector={"Coletor de chuva",4,"inside","Deixe a céu aberto. Armazena até 8 copos."},
    Purifier={"Purificador",4,"inside","Use água do mar e 1 madeira."},
    Chest={"Baú",6,"inside","Guarde até 12 pilhas compartilhadas."},
    Net={"Rede coletora",4,"tile","Na borda, captura até 5 objetos do mar."},
}
for k,d in pairs(B.types) do d.cost={Wood=d[2],Rope=k=="Net" and 3 or nil} end
B.types.Bed.cost.Leaf=3
B.types.Bench.cost.Scrap=1
B.types.Press.cost.Stone=2
B.types.Forge.cost.Iron=2
B.types.HarborLight.cost.Lens=1
B.types.Launcher.cost.Iron=3
B.types.Trophy.cost.Tooth=2
B.types.Collector.cost.Plastic=3
B.types.Grill.cost.Scrap=2
B.types.Purifier.cost.Plastic=3
B.types.Reinforced.cost.Stone=3
B.types.Planter.cost.Leaf=3
B.types.Kiln.cost.Clay=3
B.types.Armored.cost.Iron=2
B.types.Lamp.cost.Copper=1
B.types.Window.cost.Glass=2
B.types.Stove.cost.Brick=3
function B.extra(k)
    for key in pairs(B.types[k].cost) do if key~="Wood" then return key end end
end
B.durability={Foundation=100,Reinforced=220,Armored=370}
B.stations={Kiln={time=10,extra="Clay"},Stove={time=9,extra="Brick"},Collector={extra="Plastic",capacity=8},Planter={extra="Leaf"},Grill={time=14,extra="Scrap"},Purifier={time=18,extra="Plastic"}}
local dx,dz={0,1,0,-1},{-1,0,1,0}
function B.dir(r) return dx[r+1],dz[r+1] end
function B.hinge(fraction)
    local cf=CFrame.new
    return cf(-2.5,0,0)*CFrame.Angles(0,math.pi*.5*fraction,0)*cf(2.5,0,0)
end
function B.cell(n) return math.floor(n/B.unit) end
function B.key(x,z,h) return (x+0)..":"..(z+0)..":"..(h+0) end
local key=B.key
function B.edge(x,z,h,r)
    local a,b=B.dir(r)
    return key(x*2+a,z*2+b,h)
end
-- X limits and half-width relative to each starboard encounter.
-- Use a water-only reserve around the stars and vortex, so predators can still swim through.
local sites={
    ghost={-4,23,29},volcano={-2,312,156},merchant={-6,7,12},
    whirlpool={-6,27,17,true},luminous={-2,11,20,true},
}
function B.berth(x,z,site)
    if not x or not z then return end
    if site=="Needles" or site=="Sundial" then
        return {x=x,z=z,span=142,last=x+(site=="Needles" and 336 or 432),half=188}
    end
    local bounds=sites[site]
    if not bounds then return {x=x,z=z,span=142} end
    return {x=x+bounds[1],last=x+bounds[2],z=z,span=0,half=bounds[3],water=bounds[4]}
end
function B.new()
    local s={tile={},inside={},corner={},edge={},door={},byId={},nets={},interact={},count=0}
    for x=-1,0 do for z=-1,0 do
        s.tile[key(x,z,0)]={k="Foundation",x=x,z=z,h=0,r=0,core=true}
    end end
    return s
end
function B.socket(p)
    local t=B.types[p.k][3]
    return t,(t=="edge" or t=="door") and B.edge(p.x,p.z,p.h,p.r) or key(p.x,p.z,p.h)
end
function B.xyz(p)
    local t=B.types[p.k][3]
    local x,z=p.x*8,p.z*8
    if t~="corner" then x,z=x+4,z+4 end
    if t=="edge" or t=="door" then
        local a,b=B.dir(p.r)
        x,z=x+4*a,z+4*b
    end
    return x,p.h*8,z
end
-- One shared corner cap for up to four edges. A full post replaces it.
function B.ends(q)
    local a,b=B.dir(q.r)
    local x,z=q.x+(1+a)/2,q.z+(1+b)/2
    return x-b/2,z-a/2,x+b/2,z+a/2
end
function B.pose(q,angle)
    local frame=CFrame.new(B.xyz(q))*CFrame.Angles(0,-math.pi*q.r/2,0)
    if q.k=="Door" then frame=frame*B.hinge(angle or (q.open and 1 or 0)) end
    return frame
end
function B.set(s,p,add)
    local t,i=B.socket(p)
    local value=add and p or nil
    s[t][i],s.byId[p.id]=value,value
    if p.k=="Net" then s.nets[i]=value end
    if B.benches[p.k] or B.stations[p.k] or p.k=="Chest" or p.k=="Net" or p.k=="Door" or p.k=="Launcher" then s.interact[p.id]=value end
    s.count=s.count+(add and 1 or -1)
end
function B.walk(s,x,z,h)
    local p=s.tile[key(x,z,h)]
    return p and (B.durability[p.k]~=nil or p.k=="Floor" or p.k=="Flat" or p.k=="Net")
end
function B.onDeck(s,x,y,z)
    if y<.55 then return false end
    for a=B.cell(x-.72),B.cell(x+.72) do
        for b=B.cell(z-.72),B.cell(z+.72) do
            for h=math.max(0,math.floor((y-13)/8)),math.floor(y/8) do
                local lift=y-8*h
                local o=s.inside[key(a,b,h)]
                if B.walk(s,a,b,h) and (lift<=9.65 or (lift<=13 and o and o.k=="Stairs")) then return true end
            end
        end
    end
    return false
end
local function floor(s,x,z,h)
    local q=s.tile[key(x,z,h)]
    return q and (B.durability[q.k]~=nil or q.k=="Floor")
end
local function supported(s,p)
    local x,z,h,k=p.x,p.z,p.h,p.k
    local t=B.types[k][3]
    if t=="corner" then
        for a=x-1,x do for b=z-1,z do if floor(s,a,b,h) then return true end end end
    elseif t=="door" then
        local e=s.edge[B.edge(x,z,h,p.r)]
        return e and e.k=="Frame"
    elseif t=="edge" then
        local a,b=B.dir(p.r)
        return floor(s,x,z,h) or floor(s,x+a,z+b,h)
    elseif t=="inside" then
        return floor(s,x,z,h)
    elseif h==0 then
        for r=0,3 do local a,b=B.dir(r)
            if floor(s,x+a,z+b,0) then return true end
        end
    else
        for a=x,x+1 do for b=z,z+1 do
            if s.corner[key(a,b,h-1)] then return true end
        end end
        for r=0,3 do
            local e=s.edge[B.edge(x,z,h-1,r)]
            if e and (e.k=="Wall" or e.k=="Frame" or e.k=="Window") then return true end
            local a,b=B.dir(r)
            local stair=s.inside[key(x-a,z-b,h-1)]
            if stair and stair.k=="Stairs" and stair.r==r then return true end
        end
    end
    return false
end
local function enclosed(s,x,z)
    for r=0,3 do local a,b=B.dir(r)
        if not s.tile[key(x+a,z+b,0)] then return false end
    end
    return true
end
function B.valid(s,p)
    if p.h==0 and s.predator and B.types[p.k][3]=="tile" then
        local x,_,z=B.xyz(p)
        if math.abs(x-s.predator.X)<9.3 and math.abs(z-s.predator.Z)<9.3 then
            return false,"Aguarde o tubarão passar"
        end
    end
    local coast=s.coast
    if coast then
        local u,_,w=B.xyz(p)
        local half=coast.half and coast.half+5 or 86
        if u+6>=coast.x and u<(coast.last and coast.last+5 or coast.x+129)
            and w>=coast.z-half-coast.span and w<=coast.z+half then
            return false,coast.last and "Deixe espaço para o encontro" or "Deixe espaço para a ilha"
        end
    end
    local x,z,h,r,k=p.x,p.z,p.h,p.r,p.k
    local t,i=B.socket(p)
    if s[t][i] then return false,"Espaço ocupado" end
    if t=="tile" then
        if (h==0)~=(B.durability[k]~=nil or k=="Net") then return false,"Andar incorreto" end
        if h==0 then
            if k=="Net" and enclosed(s,x,z) then return false,"Use uma borda livre" end
            s.tile[i]=p
            for j=0,3 do
                local a,b=B.dir(j)
                if s.nets[key(x+a,z+b,0)] and enclosed(s,x+a,z+b) then
                    s.tile[i]=nil
                    return false,"Deixe a rede na borda"
                end
            end
            s.tile[i]=nil
        else
            local below=s.inside[key(x,z,h-1)]
            if below and below.k=="Stairs" then return false,"Deixe a escada livre" end
            local under=s.tile[key(x,z,h-1)]
            if under and under.k=="Roof" then return false,"Há um telhado inclinado" end
        end
    elseif t=="door" then
        local dx,dz=B.dir(r)
        if s.inside[key(x+dx,z+dz,h)] then return false,"Deixe a porta abrir" end
    elseif t=="inside" then
        for j=0,3 do
            local door=s.door[B.edge(x,z,h,j)]
            if door and door.r==(j+2)%4 then return false,"Área de abertura da porta" end
        end
        if k=="Stairs" then
            if s.edge[B.edge(x,z,h+1,r)] or s.tile[key(x,z,h+1)] or s.edge[B.edge(x,z,h,r)] or s.edge[B.edge(x,z,h,(r+2)%4)] then
                return false,"Libere a passagem da escada"
            end
        end
    elseif t=="edge" then
        local a,b=B.dir(r)
        for j=0,1 do
            local stair=s.inside[key(x+a*j,z+b*j,h-1)]
            if stair and stair.k=="Stairs" and stair.r==(r+j*2)%4 then return false,"Saída da escada" end
            local o=s.inside[key(x+a*j,z+b*j,h)]
            if o and o.k=="Stairs" and o.r%2==r%2 then return false,"Passagem da escada" end
        end
    end
    -- Preserve the central spawn and rescue point, including headroom.
    local u,_,w=B.xyz(p)
    if h==0 and ((math.abs(u)<2 and math.abs(w)<2) or (t=="edge" and (u==0 or w==0) and math.abs(u+w)<8)) then return false,"Área de retorno" end
    if not supported(s,p) then
        return false,t=="door" and "Precisa de moldura" or "Falta apoio na jangada"
    end
    return true
end
-- Vertical supports always lead down one level. Only the foundation layer
-- can contain cycles, so one flood fill there plus local support checks suffice.
function B.removable(s,p)
    if not p or p.core then return false,"Fundação principal protegida" end
    if (p.stored or 0)>0 then return false,"Esvazie o coletor" end
    if p.batch then return false,"Recolha o preparo primeiro" end
    if p.slots then for _,v in ipairs(p.slots) do if v then return false,"Esvazie o baú" end end end
    if p.cargo and #p.cargo>0 then return false,"Recolha os itens da rede" end
    B.set(s,p,false)
    local ok=true
    if B.durability[p.k]~=nil then
        local queue,seen={{0,0}},{[key(0,0,0)]=true}
        local head=1
        while head<=#queue do
            local pos=queue[head]
            head=head+1
            for r=0,3 do
                local a,b=B.dir(r)
                a,b=a+pos[1],b+pos[2]
                local i=key(a,b,0)
                if not seen[i] and floor(s,a,b,0) then
                    seen[i]=true
                    queue[#queue+1]={a,b}
                end
            end
        end
        for i,q in pairs(s.tile) do if B.durability[q.k]~=nil and not seen[i] then ok=false break end end
    end
    for _,q in pairs(s.byId) do
        if not B.durability[q.k] and not supported(s,q) then ok=false break end
    end
    B.set(s,p,true)
    if not ok then return false,"Outra peça depende deste apoio" end
    return true
end
function B.total(bag,k)
    local n=0
    for _,v in ipairs(bag or {}) do if v and v.k==k then n=n+v.n end end
    return n
end
function B.canPay(bag,cost)
    for k,n in pairs(cost) do if B.total(bag,k)<n then return false end end
    return true
end
function B.spend(bag,cost)
    if not B.canPay(bag,cost) then return end
    local out={}
    for i,v in ipairs(bag) do out[i]=v and {k=v.k,n=v.n} or false end
    for k,n in pairs(cost) do
        for i,v in ipairs(out) do
            if v and v.k==k then
                local take=math.min(n,v.n)
                n,v.n=n-take,v.n-take
                if v.n==0 then out[i]=false end
                if n==0 then break end
            end
        end
    end
    return out
end
function B.refund(p)
    local out={}
    for k,n in pairs(B.types[p.k].cost) do if n>=2 then out[k]=math.floor(n/2) end end
    return out
end
function B.shapes(origin,q,open,fn)
        local cf,rot,v=CFrame.new,CFrame.Angles,Vector3.new
        local k=q.k
        local frame=origin*B.pose(q,0)
        local function box(x,y,z,w,h,d,slope)
            return fn(frame*cf(x,y,z)*rot(slope or 0,0,0),v(w,h,d))
        end
        if B.benches[k] then return box(0,1.4,0,4.6,2.8,2.65)
        elseif k=="HarborLight" then return box(0,2.7,0,.65,5.4,.65)
        elseif k=="Planter" then return box(0,.75,0,5,1.5,3.1)
        elseif k=="Launcher" then return box(0,1.45,0,3,2.9,3)
        elseif k=="Trophy" then return box(0,1.8,0,4.2,3.6,1)
        elseif k=="Kiln" then return box(0,2.05,0,3.8,4.1,3.5)
        elseif k=="Stove" then return box(0,1.36,0,4.1,2.72,2.9)
        elseif k=="Lamp" then return box(0,1.45,0,8,2.9,.45) or box(0,4.5,0,1.34,3.3,1.34)
        elseif k=="Wall" or k=="Window" then return box(0,4,0,8,8,.45)
        elseif k=="Half" then return box(0,2,0,8,4,.45)
        elseif k=="Fence" then return box(0,1.45,0,8,2.9,.38)
        elseif k=="Post" then return box(0,4,0,.8,8,.8)
        elseif k=="Collector" then return box(0,1.52,0,3.65,3.04,3.05)
        elseif k=="Grill" then return box(0,1.28,0,3.6,2.56,2.62)
        elseif k=="Purifier" then return box(0,1.69,0,3.88,3.38,2.44)
        elseif k=="Bed" then return box(0,.66,0,3.03,1.32,6.03)
        elseif k=="Chest" then return box(0,1.45,0,4.4,2.9,3.2)
        elseif k=="Frame" then
            return box(-3.25,3.44,0,1.5,6.88,.56) or box(3.25,3.44,0,1.5,6.88,.56)
                or box(0,7.44,0,8,1.12,.56)
        elseif k=="Door" then
            return fn(frame*B.hinge(open and 1 or 0)*cf(0,3.44,0),v(5,6.88,.35))
        elseif k=="Stairs" then return box(0,4-.19*math.sqrt(2),0,5.9,.38,math.sqrt(128),math.pi/4)
        elseif k=="Roof" then return box(0,2,0,8,.39,math.sqrt(80),math.atan(.5))
        else return box(0,-.3,0,8,.6,8) end
    end
function B.occupied(origin,q,open,players,rootOf)
        return B.shapes(origin,q,open,function(frame,size)
            for _,p in ipairs(players:GetPlayers()) do
                local root=rootOf(p)
                if root then
                    local d=frame:PointToObjectSpace(root.Position)
                    if math.abs(d.X)<size.X/2+.94 and math.abs(d.Z)<size.Z/2+.94
                        and math.abs(d.Y)<size.Y/2+2.25 then return true end
                end
            end
            return false
        end)
    end
-- Select the nearest clear edge in deck space, or a bed on the same floor.
-- Both the HUD and the server recompute it, including after construction.
function B.rest(s,pos)
    local x,z,h=B.cell(pos.X),B.cell(pos.Z),math.floor(pos.Y/8)
    local best,keyId,frame,clip=4.6
    for i=x-1,x+1 do for j=z-1,z+1 do
        local index=key(i,j,h)
        local tile=s.tile[index]
        local item=s.inside[index]
        if item and item.k=="Bed" then
            local pose=B.pose(item)
            local distance=(pos-(pose.Position+Vector3.new(0,3,0))).Magnitude
            if distance<best then
                best,keyId,clip=distance,"bed"..item.id,"lie"
                frame=pose*CFrame.new(0,1.96,0)
            end
        elseif tile and not item and h==0 and tile.k~="Net" then
            for r=0,3 do
                local a,b=B.dir(r)
                if not s.tile[key(i+a,j+b,0)] and not s.edge[B.edge(i,j,0,r)] then
                    local at=Vector3.new(i*8+4+a*3.87,1.13,j*8+4+b*3.87)
                    local dist=(pos-at).Magnitude
                    if dist<best then
                        best,keyId,clip=dist,index.."@"..r,"perch"
                        frame=CFrame.lookAt(at,at+Vector3.new(a,0,b))
                    end
                end
            end
        end
    end end
    return keyId,frame,clip
end
return B
