-- Server-only weights, drift rates and loot. Variations are sampled independently.
local C={
    weights={island=28,supply=13,storm=13,fog=8,wreck=7,bloom=5,luminous=9,ghost=6,whirlpool=6,volcano=5},
    density={luminous=1,ghost=.8,whirlpool=.85,volcano=.75,wreck=.85,bloom=1.1,island=.72,supply=1.67,storm=.68,fog=.96},
    variations={luminous={1},ghost={1},whirlpool={1},volcano={1},wreck={1},bloom={1},island={"PalmCove","RockyHaven","EmeraldIsle","Needles","Sundial"},
        supply={.94,1,1.06},storm={.79,.91,1},fog={.84,.93,1}},
    names={luminous="Mar bioluminescente",ghost="Navio fantasma",whirlpool="Redemoinho",volcano="Ilha vulcânica",
        wreck="Sunken Cargo",bloom="Jellyfish Bloom",island="Tropical Island",supply="Supply Waters",storm="Ocean Storm",fog="Lost in the Fog"},
    approach=36,apexSetChance=15,
    loot={
        Bottle={1,1,"Chart"},
        Barrel={3,6,"Wood","Leaf","Plastic","Scrap","Coconut"},
        Crate={3,5,"Wood","Wood","Leaf","Rope","Plastic","Scrap","Water","Mango"},
        Kindling={1,3,"Wood"},Flax={1,3,"Leaf"},
    },
}
-- Only roll a size after a tropical island has already been chosen.
C.large={Needles=true,Sundial=true}
function C.island(rng)
    local pool=C.variations.island
    if rng:NextInteger(1,100)<=30 then return pool[rng:NextInteger(4,5)] end
    return pool[rng:NextInteger(1,3)]
end
-- One shared roll per site, independent of the number of hiding places.
-- First column gives presence, the next four are cumulative tier cutoffs.
local odds={
    coast={26,82,97,100,100},
    highland={62,0,40,83,98},
    reef={18,64,92,100,100},
    ghost={40,15,59,91,100},
    volcano={40,12,58,92,100},
    whirlpool={32,40,86,99,100},
    wreck={100,0,0,78,98}, -- Locked by the three ship seals.
}
function C.chest(rng,source)
    local row=assert(odds[source])
    if rng:NextInteger(1,100)>row[1] then return end
    local roll=rng:NextInteger(1,100)
    for i=2,5 do if roll<=row[i] then return i-1 end end
    return 5
end
local drops={
    {{Wood=2,Leaf=1},{Coconut=1,Leaf=1},{Scrap=1,Plastic=1},{Wood=1,Mango=1}},
    {{IronOre=2,Rope=1},{Bandage=1,CopperOre=2},{Pearl=1,Coral=2}},
    {{Iron=2,Coral=2,Glass=1},{Copper=2,Bandage=2,Chart=1},{Pearl=2,Ammo=4,Iron=1}},
    {{Lens=1,Iron=3,Coral=3},{Fins=1,Glass=2,Pearl=3},{Harpoon=1,Ammo=5,Copper=2}},
    {{CoralBlade=1,Ammo=8,Pearl=4},{DepthGun=1,Iron=4,Coral=4}},
}
function C.treasure(rng,rank)
    local pool=drops[rank]
    return table.clone(pool[rng:NextInteger(1,#pool)])
end
function C.reward(rng,k)
    local list=C.loot[k]
    if not list then return {[k]=1} end
    local out={}
    for _=1,rng:NextInteger(list[1],list[2]) do
        local key=list[rng:NextInteger(3,#list)]
        out[key]=(out[key] or 0)+1
    end
    return out
end
return C
