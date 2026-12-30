-- Shared constants, kinematics and inventory operations. World coordinates.
local M = {
    range=40, chargeTime=1.05, reelSpeed=24, reach=7.5, maxCargo=3,
    radius=2.35, slots=30, maxSlots=45, hotbar=6, interval=2.85, limit=11, floor=8, barrelGap=34,
    window=1.32,rodCost={Wood=3,Rope=1},
    items={
        Rod={name="Vara de pesca",type="Ferramenta",desc="Segure e solte para lançar. Fisgue no sinal!",max=1},
        Coconut={name="Coco",type="Fruta",food=12,water=24,desc="+12 fome  +24 água",max=12},
        Mango={name="Manga",type="Fruta",food=22,water=10,desc="+22 fome  +10 água",max=12},
        Water={name="Água potável",type="Bebida",food=0,water=42,desc="+42 água",max=12},
        Hook={name="Gancho",type="Ferramenta",desc="Segure, solte para lançar e aperte de novo para puxar.",max=1},
        Wood={name="Madeira",type="Material",desc="Tábua de madeira recuperada do mar.",max=50},
        Leaf={name="Fibra",type="Material",desc="Fibra das folhas de palmeira. Duas fazem uma corda.",max=50},
        Rope={name="Corda",type="Material",desc="Trançada com duas fibras para montar redes.",max=50},
        Plastic={name="Plástico",type="Material",desc="Plástico leve de garrafas e galões.",max=50},
        Scrap={name="Sucata",type="Material",desc="Metal aproveitável encontrado à deriva.",max=50},
        Crate={name="Caixa",type="Suprimentos",desc="Contém de 3 a 5 materiais."},
        Barrel={name="Barril",type="Suprimentos",desc="Contém de 3 a 6 materiais."},
    },
}
-- Economy and survival tuning. All transactions use the server's copy.
M.balance={
    foodSeconds=8,waterSeconds=6,swimCost=1.35,stormCost=1.45,
    fed=55,heal=.85,hungerDamage=1.25,thirstDamage=1.7,rampSeconds=18,
    stormGrace=8,stormDamage=2.4,bandage=38,revive=42,reviveRange=8,
    harvestRange=9,toolDelay=.62,repair=48,repairCost={Wood=1},
    shark={body=4.95,spear=12,hitDelay=.45,biteDamage=22,patrol=7,dash=32,
        first=22,deckDamage=15,chews=7,chewTime=.82,step=1/30,update=.095},
    tiers={
        {day=1,gap=0,hits=0,weather=0},
        {day=2,gap=78,hits=1,weather=.86,range=44,chase=15,study=1.7,pursue=9,again=7,wind=.78,lead=.56},
        {day=6,gap=60,hits=2,weather=.94,range=53,chase=17,study=1.3,pursue=12,again=5.8,wind=.68,lead=.69},
        {day=11,gap=48,hits=2,weather=1,range=62,chase=18.5,study=1,pursue=15,again=4.6,wind=.6,lead=.81},
        {day=21,gap=38,hits=3,weather=1.08,range=72,chase=20,study=.8,pursue=18,again=3.8,wind=.52,lead=.9},
    },
    woodHits=3,stoneHits=4,
}
function M.tier(day)
    if day>21 then
        local high=M.balance.tiers[#M.balance.tiers]
        local d={}
        for k,v in pairs(high) do d[k]=v end
        local pressure=1-21/day
        d.day,d.chase,d.gap=day,20+4*pressure,38-14*pressure
        d.hits,d.range,d.again=3+math.floor(pressure*3),72+10*pressure,3.8-1.5*pressure
        d.wind,d.weather=.52-.13*pressure,1.08+.22*pressure
        return d
    end
    for i=#M.balance.tiers,1,-1 do
        local d=M.balance.tiers[i]
        if day>=d.day then return d end
    end
end
M.orderKeys={"sail","fish","dive","rescue"}
M.orders={
    sail={title="Sobreviva ao dia",goal=1,coins=6,icon="Health"},
    fish={title="Pesque dois peixes",goal=2,coins=8,icon="Rod"},
    dive={title="Colete três recursos em ilhas ou recifes",goal=3,coins=9,icon="Pearl"},
    rescue={title="Reanime um aliado • bônus em grupo",goal=1,coins=12,icon="Bandage"},
}
M.trades={
    {name="2 bandagens",cost={Wood=3,Leaf=2},loot={Bandage=2},icon="Bandage"},
    {name="Mapa do tesouro",cost={Scrap=4,Rope=1},loot={Chart=1},icon="Chart"},
    {name="Nadadeiras",cost={Plastic=3,Wood=2},loot={Fins=1},icon="Fins"},
    {name="3 corais",cost={Copper=1,Glass=1},loot={Coral=3},icon="Coral"},
    {name="Lâmina de coral",cost={Pearl=4,Iron=3,Coral=3},loot={CoralBlade=1},icon="CoralBlade"},
}
-- One discount per visit day, derived from server-issued day on both sides.
function M.price(day,i)
    local cost=M.trades[i].cost
    if (day-1)%#M.trades+1~=i then return cost,false end
    local deal=table.clone(cost)
    local key=({"Wood","Scrap","Plastic","Glass","Pearl"})[i]
    deal[key]=deal[key]>1 and deal[key]-1 or nil
    return deal,true
end
M.damageCurve={grace=3,rate=.025,cap=1.75}
function M.hit(base,day)
    local c=M.damageCurve
    local days=math.max(0,(day or M.currentDay or 1)-c.grace)
    return math.floor(base*math.min(c.cap,1+c.rate*days)+.5)
end
M.recipes={Sunbrand={Obsidian=4,MagmaCore=1,Iron=1},Lens={Pearl=2,Sand=2},Beacon={Lens=1,Copper=1,Glass=1},Reel={Iron=1,Lens=1,Rope=1},Spade={Wood=2,Scrap=2},Ammo={Wood=2,Iron=1},Fins={Plastic=4,Rope=1},Mask={Glass=1,Plastic=2},
    Compass={Scrap=3,Copper=1},DepthGun={Iron=3,Copper=2,Rope=2},Fang={Tooth=1,Hide=1,Wood=2},Rod=M.rodCost,Axe={Wood=3,Rope=1},Pick={Wood=3,Rope=1},Spear={Wood=4,Rope=1},
    Hammer={Wood=2,Scrap=1},Bandage={Leaf=3},Cup={Plastic=2},
    Tank={Glass=2,Copper=1,Plastic=3},Vest={Iron=2,Rope=2},IronSpear={Iron=1,Wood=3,Rope=1},
    Harpoon={Iron=2,Copper=1,Rope=2}}
M.categories={
    {"Ferramentas","Axe","Pick","Hammer","Spade","Rod","Compass","Reel"},
    {"Armas","Spear","IronSpear","Sunbrand","Fang","Harpoon","DepthGun","Ammo"},
    {"Armaduras"},
    {"Utilidades","Rope","Cup","Bandage","Lens","Fins","Mask","Tank","Beacon"},
}
M.requires={Sunbrand="Forge",Lens="Press",Pick="Bench",Spade="Bench",Hammer="Bench",Mask="Bench",Fins="Bench",Compass="Bench",
    Beacon="Forge",Reel="Forge",Tank="Forge",Vest="Forge",IronSpear="Forge",Harpoon="Forge",Ammo="Forge",DepthGun="Forge",Fang="Forge"}
M.recipeList={"Sunbrand","Lens","Beacon","Reel","Rod","Cup","Axe","Pick","Spear","Hammer","Bandage","Tank","Vest","IronSpear","Harpoon","Spade","Ammo","Fins","Mask","Compass","DepthGun","Fang"}
M.tools={Sunbrand="Golpear",Spade="Cavar",Fang="Golpear",CoralBlade="Golpear",DepthGun="Disparar",Harpoon="Disparar",IronSpear="Golpear",Axe="Cortar",Pick="Minerar",Spear="Golpear",Hammer="Reparar",Bandage="Curar",Cup="Encher"}
local function item(k,name,category,desc,max)
    M.items[k]={name=name,type=category,desc=desc,max=max or 1}
end
item("Obsidian","Obsidiana","Minério","Extraia com uma picareta no Monte Brasa. Usada no sabre.",30)
item("MagmaCore","Núcleo de magma","Relíquia","Recolha após o impacto no Monte Brasa. Usado no sabre.",12)
item("Sunbrand","Sabre da Caldeira","Defesa","A lâmina vulcânica alcança inimigos a até 15 studs.")
item("Pearl","Nácar","Material","Abra baús e colete conchas no leito marinho.",30)
item("Lens","Lente polida","Componente","Use na bancada avançada ou no farol da jangada.",12)
item("Beacon","Luz de mergulho","Equipamento","Na mochila, ilumina os recifes sob a água.")
item("Reel","Carretilha","Ferramenta","Na mochila, recolhe o gancho 30% mais rápido.")
item("Sunken","Baú submerso","Exploração","Tesouro perdido nas grutas do recife.")
item("Cup","Copo","Recipiente","Chuva: olhe para cima e segure. Mar: use na borda.")
item("SaltCup","Água do mar","Recipiente","Use no purificador com madeira.")
item("FreshCup","Água potável","Bebida","+42 água • devolve o copo")
M.items.FreshCup.food,M.items.FreshCup.water=0,42
item("Axe","Machado de madeira","Ferramenta","Corte árvores nas ilhas.")
item("Pick","Picareta de madeira","Ferramenta","Extraia pedra nas ilhas e minérios nos recifes.")
item("Hammer","Martelo de reparo","Ferramenta","No centro, repare o casco com 1 madeira.")
item("Spear","Lança de madeira","Defesa","Ataque em sequência para um golpe mais forte.")
item("Bandage","Bandagem","Curativo","Cure-se ou reanime um aliado.",12)
item("Tank","Cilindro de ar","Mergulho","Na mochila, aumenta o fôlego de 26 para 65 s.")
-- Slot order is also the order of the replicated R6 outfit.
M.armorSlots={"Capacete","Peitoral","Grevas"}
M.armors={
    {name="Ferro",rarity="Incomum",tone="A2BED0",trim="FFBF57",base="415F80",
        {"IronHelm",4,{Iron=1,Rope=1}},{"Vest",10,M.recipes.Vest},{"IronLegs",6,{Iron=2,Plastic=2}}},
    {name="Coral",rarity="Épico",tone="29CAB5",trim="FF846A",base="097C89",
        {"CoralHelm",7,{Coral=2,Glass=1}},{"CoralMail",14,{Coral=3,Pearl=2,Rope=2}},{"CoralLegs",9,{Coral=2,Copper=1}}},
    {name="Megalodon",rarity="Lendário",tone="8464DB",trim="FFC266",base="2D2257",
        boss=true,{"ApexHelm",10},{"ApexMail",18},{"ApexLegs",12}},
}
item("Coral","Coral marinho","Material","Procure nos recifes e no mar luminoso.",30)
for index,set in ipairs(M.armors) do
    for i,piece in ipairs(set) do
        local key,guard=piece[1],piece[2]
        local name=M.armorSlots[i].." • "..set.name
        item(key,name,set.rarity,guard.."% de defesa")
        local def=M.items[key]
        def.slot,def.guard,def.set,def.tier=i,guard,set.name,index
        if set.boss then
            def.desc=def.desc.." • Exclusivo do Megalodon"
        else
            table.insert(M.categories[3],key)
            M.recipes[key],M.requires[key]=piece[3],"Forge"
            if key~="Vest" then table.insert(M.recipeList,key) end
        end
    end
end
function M.guard(slots)
    local n=0
    for i=1,3 do
        local piece=slots and M.items[slots[i]]
        if piece and piece.slot==i then n+=piece.guard end
    end
    return math.min(n,40)
end
function M.injury(s,base,day)
    return M.hit(base,day)*(100-M.guard(s and s.gear))/100
end
item("IronSpear","Lança reforçada","Defesa","Combo de 3 golpes. Alcance de 14 studs.")
item("Harpoon","Arpão","Defesa","Mire na criatura e dispare. Alcance de 43 studs.")
item("Spade","Pá","Ferramenta","Com um mapa, cave três vezes no X da ilha.")
item("Chart","Mapa do tesouro","Exploração","Na próxima ilha, abra o mapa e use uma pá no X.",8)
item("Bottle","Garrafa à deriva","Exploração","Contém um mapa.",8)
item("Ammo","Dardo","Munição","A oficina produz 4 por vez. Use no lançador.",50)
item("Fins","Nadadeiras","Mergulho","Na mochila, aumentam a velocidade de nado.")
item("Mask","Máscara","Mergulho","Na mochila, melhora a visão submersa.")
item("Compass","Bússola","Exploração","Na mochila, mostra o rumo e aponta para o tesouro.")
item("DepthGun","Arpão submarino","Defesa","Alcance de 58 studs, acima e abaixo da água.")
item("CoralBlade","Lâmina de coral","Defesa","Relíquia de um tesouro lendário.")
item("Fang","Lança serrilhada","Defesa","Fabricada com um dente de Megalodon.")
item("Tooth","Dente de Megalodon","Material","Use na lança serrilhada ou no troféu.",20)
item("Hide","Couro de Megalodon","Material","Use para fabricar a lança serrilhada.",20)
item("Meat","Carne de Megalodon","Refeição","+55 fome",12)
M.items.Meat.food,M.items.Meat.water=55,0
item("Stone","Pedra","Material","Reforce as fundações.",50)
item("Clay","Argila","Material","Construa um forno ou faça tijolos.",50)
item("Sand","Areia","Material","Aqueça no forno para fazer vidro.",50)
item("IronOre","Minério de ferro","Minério","Use a picareta nos recifes ou nas ilhas grandes.",50)
item("CopperOre","Minério de cobre","Minério","Use a picareta nos recifes ou nas ilhas grandes.",50)
item("Brick","Tijolo","Material","Para o fogão de tijolos.",50)
item("Glass","Vidro","Material","Para a janela de madeira.",50)
item("Iron","Ferro","Metal","Para a fundação blindada.",50)
item("Copper","Cobre","Metal","Para o lampião de cais.",50)
M.smelts={Clay="Brick",Sand="Glass",IronOre="Iron",CopperOre="Copper"}
-- Key, name, tier, weight in kg, food, flank, fins, body proportions, pattern, movement.
M.species={}
M.schools={{48,"Comum"},{77,"Incomum"},{92,"Raro"},{98.5,"Épico"},{100,"Lendário"}}
for _,f in ipairs({
    {"Sardine","Sardinha",1,.09,.42,32,"7FC6DB","30698B",1.75,.48,"stripe","glide"},
    {"Tilapia","Tilápia",1,.32,2.8,36,"89B999","386459",1.74,.84,"bars","pause"},
    {"Anchovy","Anchova",1,.14,.69,30,"4CA9A9","215974",1.63,.4,"stripe","dart"},
    {"Herring","Arenque",1,.2,.95,34,"AEBCE2","435B92",1.85,.55,"dots","glide"},
    {"Snapper","Pargo",2,.55,4.5,43,"FC7968","B3354F",2,.78,"stripe","dart"},
    {"Puffer","Baiacu",2,.24,1.65,39,"FFCC59","B66C32",1.27,1.1,"spikes","pause"},
    {"Clown","Peixe-palhaço",2,.08,.32,38,"FF8332","B93624",1.48,.69,"bands","glide"},
    {"Mackerel","Cavala",3,1.1,6.4,49,"57BCCC","205B81",2.25,.63,"bars","dart"},
    {"Salmon","Salmão",3,2.1,9.4,51,"F49588","674062",2.32,.74,"dots","pause"},
    {"Barracuda","Barracuda",3,3.2,14.3,52,"A4C4C8","416273",2.85,.49,"fang","rush"},
    {"Tuna","Atum",4,7,64,56,"508ED7","FBD65B",2.74,1.05,"keel","rush"},
    {"Swordfish","Peixe-espada",4,12,82,63,"5476BE","233B78",2.65,.71,"sword","dart"},
    {"Mahi","Mahi-mahi",4,3,24,59,"3DCFAD","087892",2.61,.89,"crest","pause"},
    {"Dorado","Dourado",5,9,48,74,"FFCA41","EC7021",2.86,1,"gold","rush"},
    {"Sunfish","Peixe-lua",5,35,165,78,"B89AEE","54448E",1.97,1.73,"moon","pause"},
}) do
    local k,name,n=f[1],f[2],f[6]
    local group=M.schools[f[3]]
    group[#group+1]=k
    M.species[k]={tier=f[3],min=f[4],max=f[5],color=f[7],fin=f[8],length=f[9],height=f[10],pattern=f[11],style=f[12]}
    item(k,name,"Peixe cru","Asse na grelha com 1 madeira.",12)
    M.items[k].cooks="Grilled"..k
    M.items[k].rarity=group[2]
    item("Grilled"..k,name.." na brasa","Refeição","+"..n.." fome",12)
    M.items["Grilled"..k].food,M.items["Grilled"..k].water=n,0
end
function M.power(seconds)
    local n=math.max(0,seconds)/M.chargeTime
    return n<=1 and n or .6+.4*math.cos((n-1)*3.8)
end
function M.drawFish(rng,weather,rain,perfect)
    -- Shift odds smoothly, without pushing all the extra probability into legendary.
    local luck=(perfect and .14 or 0)+.28*rain+(weather=="luminous" and .72 or weather=="storm" and .24 or weather=="fog" and .12 or 0)
    local roll=100*rng:NextNumber(0,1)^(1/(1+luck))
    for _,group in ipairs(M.schools) do
        if roll<=group[1] then return group[rng:NextInteger(3,#group)] end
    end
end
function M.zone(k) return .216-.019*M.species[k].tier end
function M.fishPos(k,age,seed)
    local f=M.species[k]
    local u=math.max(0,age)*(1.23+.24*f.tier)+seed
    local wave=math.sin(u)
    if f.style=="dart" then wave=.65*wave+.35*math.sin(2.5*u+1)
    elseif f.style=="pause" then wave=math.sin(u+.44*math.sin(2*u))
    elseif f.style=="rush" then wave=.7*wave+.3*math.sin(3.3*u)
    else wave=.78*wave+.22*math.sin(.62*u) end
    return .5+.405*wave
end
function M.steer(pos,held,dt,zone)
    return math.clamp(pos+(held and 1 or -1)*dt*1.07,zone,1-zone)
end
function M.rainLevel(t,start,duration,peak)
    if not start or t<start or t>=start+duration then return 0 end
    local age=t-start
    return math.min(1,age/6,(duration-age)/7)*peak*(.9+.1*math.sin(age*.24))
end
M.fillTime=4
M.crops={TomatoSeed={fruit="Tomato",seconds=90,qty=3},CarrotSeed={fruit="Carrot",seconds=110,qty=3},
    MelonSeed={fruit="Melon",seconds=145,qty=2}}
for _,row in ipairs({{"Tomato","Tomate",16,12},{"Carrot","Cenoura",25,6},{"Melon","Melancia",18,30}}) do
    local k,n,f,w=row[1],row[2],row[3],row[4]
    item(k.."Seed","Semente de "..string.lower(n),"Semente","Plante no canteiro e regue.",20)
    item(k,n,"Colheita","+"..f.." fome  +"..w.." água",12)
    M.items[k].food,M.items[k].water=f,w
end
local v=Vector3.new
function M.flat(a) return v(a.X,0,a.Z) end
function M.drift(f,t)
    local age=t-f.t
    local z=f.z+age*f.speed
    local front=z-f.origin
    -- Distinct crossing angles and long curves. Give the hull a smooth berth
    -- only where it is needed, leaving open water ahead and behind unrestricted.
    local side=f.x+f.slope*front+f.swing*math.sin(f.seed+age*f.rate)
        +.34*math.sin(age*1.04+2*f.seed)
    local blend=math.clamp((math.abs(front)-11)/28,0,1)
    local clearance=11.2*(1-blend*blend*(3-2*blend))
    if side<clearance+1 then side=clearance+math.exp(side-clearance-1) end
    -- Drift records use the deck position at spawn. Translate exactly once.
    return v(f.mid+f.sign*side,0,z+((M.deck and M.deck.Position.Z or f.origin)-f.origin))
end
function M.target(root,dir,held,center)
    local start=M.flat(root)
    local length=8+(M.range-8)*math.clamp(held/M.chargeTime,0,1)
    -- Even a light toss clears the far rim when thrown across the deck.
    local function exit(p,d)
        if math.abs(d)<0.00001 then return math.huge end
        return ((d>0 and 10.4 or -10.4)-p)/d
    end
    local delta=start-center
    local edge=math.min(exit(delta.X,dir.X),exit(delta.Z,dir.Z))
    local distance=math.min(M.range,math.max(length,edge))
    if M.layout and M.layout.count>0 then
        -- A light toss from an expansion must still clear the planks.
        local B=M.rules
        while distance<M.range do
            local d=delta+dir*distance
            if not M.layout.tile[B.key(B.cell(d.X),B.cell(d.Z),0)] then break end
            distance=math.min(distance+1,M.range)
        end
    end
    return start+dir*distance
end
function M.flight(r,t)
    local u=math.clamp((t-r.t)/r.duration,0,1)
    return r.from:Lerp(r.to,u)+v(0,4*r.height*u*(1-u),0)
end
function M.float(r,t)
    return r.to+v(0,0,math.min(r.drift or 2.8,math.max(0,t-r.t)*0.67))
end
function M.onDeck(pos,center)
    local d=pos-center
    if M.layout and M.rules.onDeck(M.layout,d.X,d.Y-1.35,d.Z) then return true end
    return math.abs(d.X)<8.75 and math.abs(d.Z)<8.75 and pos.Y>=2 and pos.Y<=11
end
function M.closeToSegment(point,a,b)
    local d=b-a
    local fraction=math.clamp((point-a):Dot(d)/math.max(0.0001,d:Dot(d)),0,1)
    return (point-(a+d*fraction)).Magnitude
end
function M.bag()
    local bag={}
    for i=1,M.slots do bag[i]=false end
    bag[1]={k="Hook",n=1}
    return bag
end
-- Transactional, including mixed barrels. Never consume a partial reward.
function M.deposit(bag,loot,size)
    size=size or math.max(#bag,M.slots)
    local out={}
    for i=1,size do
        local slot=bag[i]
        out[i]=slot and {k=slot.k,n=slot.n} or false
    end
    for key,n in pairs(loot) do
        local limit=M.items[key].max
        for pass=1,2 do
            for i=1,size do
                local slot=out[i]
                if pass==2 and not slot then
                    slot={k=key,n=0}
                    out[i]=slot
                end
                if slot and slot.k==key then
                    local take=math.min(n,limit-slot.n)
                    slot.n=slot.n+take
                    n=n-take
                    if n==0 then break end
                end
            end
            if n==0 then break end
        end
        if n>0 then return nil end
    end
    return out
end
function M.move(bag,i,j)
    local a,b=bag[i],bag[j]
    if not a or i==j then return end
    if b and a.k==b.k then
        local n=math.min(a.n,M.items[b.k].max-b.n)
        b.n,a.n=b.n+n,a.n-n
        if a.n==0 then bag[i]=false end
    else
        bag[i],bag[j]=b,a
    end
end
function M.fits(cargo,key,isBarrel)
    return #cargo==0 or (key~="Barrel" and key~="Crate" and not isBarrel and #cargo<M.maxCargo)
end
return M
