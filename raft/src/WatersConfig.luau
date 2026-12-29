-- Server-only weights, drift rates and loot. Variations are sampled independently.
local C={
    weights={island=35,supply=20,storm=18,fog=11,wreck=9,bloom=7},
    density={wreck=.85,bloom=1.1,island=.72,supply=1.67,storm=.68,fog=.96},
    variations={wreck={1},bloom={1},island={"PalmCove","RockyHaven","EmeraldIsle"},
        supply={.94,1,1.06},storm={.79,.91,1},fog={.84,.93,1}},
    names={wreck="Sunken Cargo",bloom="Jellyfish Bloom",island="Tropical Island",supply="Supply Waters",storm="Ocean Storm",fog="Lost in the Fog"},
    approach=36,
    loot={
        Bottle={1,1,"Chart"},
        Barrel={3,6,"Wood","Leaf","Plastic","Scrap","Coconut"},
        Crate={3,5,"Wood","Wood","Leaf","Rope","Plastic","Scrap","Water","Mango"},
        TideChest={6,10,"Wood","Wood","Scrap","Leaf","Rope","Plastic","Coconut","Mango"},
        Kindling={1,3,"Wood"},Flax={1,3,"Leaf"},
    },
}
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
