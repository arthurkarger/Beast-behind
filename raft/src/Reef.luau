-- Shared deck-space habitat. The same clock drives the visible bell and its sting.
local R={range=6.7,delay=75}
local v,sin,cos=Vector3.new,math.sin,math.cos
R.banks={"WestBank","NorthBank","SouthBank"}
R.kinds={
    {"Clay","Sand","CopperOre"},
    {"Clay","Sand","IronOre"},
    {"Clay","CopperOre","IronOre"},
}
R.offsets={v(-2.59,.36,0),v(0,.37,2.07),v(2.61,.42,0)}
R.yields={Clay=3,Sand=2,IronOre=2,CopperOre=2}
R.ore={IronOre="Ferro",CopperOre="Cobre"}
function R.anchors(B,layout)
    -- Leave the starboard island berth open. Shift only a blocked shoal.
    local out={}
    for i=1,3 do
        local distance=22
        while true do
            local x,z=i==1 and -distance or -4,i==1 and 0 or (i==2 and -distance or distance)
            local free=true
            for a=B.cell(x-8),B.cell(x+8) do
                for b=B.cell(z-8),B.cell(z+8) do
                    if layout.tile[B.key(a,b,0)] then free=false break end
                end
            end
            if free then
                out[i]=v(x,-4.5-i*.66,z)
                break
            end
            distance=distance+8
        end
    end
    return out
end
-- The outside shelves descend below the old reefs. Node IDs stay stable per bank.
R.count=15
local pockets={v(-10,-5,-13),v(11,-5.6,-10),v(-11,-6.2,10)}
function R.grotto(c,i) return c+pockets[i] end
function R.bank(id) return id<=9 and math.ceil(id/3) or (id-10)%3+1 end
function R.lift(id) return id<=9 and R.offsets[(id-1)%3+1].Y or .14 end
function R.node(centers,id)
    if id>9 then
        local i=R.bank(id)
        local at=R.grotto(centers[i],i)
        if id<=12 then return at+v(-1.46,.14,.36),"Pearl" end
        return at+v(1.04,.14,-.62),"Sunken"
    end
    local i,j=math.ceil(id/3),(id-1)%3+1
    return centers[i]+R.offsets[j],R.kinds[i][j]
end
function R.jelly(c,i,t)
    local a=t*.32+2.12*i
    return c+v(5.4*cos(a),2.32+.55*sin(t*1.22+i),4.83*sin(a))
end
function R.swim(c,i,t)
    local ray=i==3
    local a=t*(ray and .395 or .259)+2*i
    local high=math.max(0,sin(a*.5))^5
    local y=ray and (-2.94+.69*sin(a*1.5)) or (-2.09+1.91*high+.22*sin(2*a))
    local radius=ray and 10 or 7.8
    return v(c.X+radius*cos(a),y,c.Z+6.85*sin(a))
end
return R
