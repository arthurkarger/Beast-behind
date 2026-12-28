-- Shared constants, kinematics and inventory operations. World coordinates.
local M = {
    range=40, chargeTime=1.05, reelSpeed=24, reach=7.5, maxCargo=3,
    radius=2.35, slots=30, hotbar=6, interval=2.85, limit=11, floor=8, barrelGap=34,
    window=.94,rodCost={Wood=3,Rope=1},
    items={
        Rod={name="Vara de pesca",type="Ferramenta",desc="Lance e puxe na faixa verde.",max=1},
        Coconut={name="Coco",type="Fruta",food=12,water=24,desc="+12 fome  +24 água",max=12},
        Mango={name="Manga",type="Fruta",food=22,water=10,desc="+22 fome  +10 água",max=12},
        Water={name="Água potável",type="Bebida",food=0,water=42,desc="+42 água",max=12},
        Sardine={name="Sardinha",type="Peixe cru",cooks="GrilledSardine",max=12},
        Snapper={name="Pargo",type="Peixe cru",cooks="GrilledSnapper",max=12},
        Tuna={name="Atum",type="Peixe cru",cooks="GrilledTuna",max=12},
        GrilledSardine={name="Sardinha assada",type="Refeição",food=32,water=0,desc="+32 fome",max=12},
        GrilledSnapper={name="Pargo assado",type="Refeição",food=43,water=0,desc="+43 fome",max=12},
        GrilledTuna={name="Atum assado",type="Refeição",food=56,water=0,desc="+56 fome",max=12},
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
    fish={{45,"Sardine","Comum"},{72,"Snapper","Incomum"},{88,"Mackerel","Raro"},
        {98,"Tuna","Épico"},{100,"Dorado","Lendário"}},
    shark={range=45,bite=6.6,spear=12,dash=13,patrol=7,chase=10,notice=2.25,
        escape=2.6,recover=4,first=22,deckDamage=32,biteDamage=22,hitDelay=.45,
        body=4.95,scan=.1,update=.1},
    tiers={
        {day=1,gap=0,hits=0,weather=0},
        {day=2,gap=78,hits=1,weather=.86},
        {day=6,gap=60,hits=2,weather=.94},
        {day=11,gap=48,hits=2,weather=1},
        {day=21,gap=38,hits=3,weather=1.08},
    },
    woodHits=3,stoneHits=4,
}
function M.tier(day)
    for i=#M.balance.tiers,1,-1 do
        local d=M.balance.tiers[i]
        if day>=d.day then return d end
    end
end
M.recipes={Rod=M.rodCost,Axe={Wood=3,Rope=1},Pick={Wood=3,Rope=1},Spear={Wood=4,Rope=1},
    Hammer={Wood=2,Scrap=1},Bandage={Leaf=3},Cup={Plastic=2}}
M.recipeList={"Rod","Cup","Axe","Pick","Spear","Hammer","Bandage"}
M.tools={Axe="Cortar",Pick="Minerar",Spear="Golpear",Hammer="Reparar",Bandage="Curar",Cup="Encher"}
local function item(k,name,category,desc,max)
    M.items[k]={name=name,type=category,desc=desc,max=max or 1}
end
item("Cup","Copo","Recipiente","Encha com água do mar na borda.")
item("SaltCup","Água do mar","Recipiente","Use no purificador com madeira.")
item("FreshCup","Água filtrada","Bebida","+42 água • devolve o copo")
M.items.FreshCup.food,M.items.FreshCup.water=0,42
item("Axe","Machado de madeira","Ferramenta","Corte árvores nas ilhas.")
item("Pick","Picareta de madeira","Ferramenta","Extraia pedra nas ilhas.")
item("Hammer","Martelo de reparo","Ferramenta","Gaste 1 madeira por reparo.")
item("Spear","Lança de madeira","Defesa","Repila o tubarão a curta distância.")
item("Bandage","Bandagem","Curativo","Cure-se ou reanime um aliado.",12)
item("Stone","Pedra","Material","Reforce as fundações.",50)
for _,f in ipairs({{"Mackerel","Cavala",49},{"Dorado","Dourado",74}}) do
    local k,name,n=f[1],f[2],f[3]
    item(k,name,"Peixe cru","Asse na grelha.",12)
    M.items[k].cooks="Grilled"..k
    item("Grilled"..k,name.." na brasa","Refeição","+"..n.." fome",12)
    M.items["Grilled"..k].food,M.items["Grilled"..k].water=n,0
end
for _,row in ipairs(M.balance.fish) do M.items[row[2]].rarity=row[3] end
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
    size=size or M.slots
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
