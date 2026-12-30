-- Local rows use the same basis as the island and workshop art kits.
-- Slot 0 is crew storage. Hinges run along +X at the back of every lid.
local C={labels={"Baú comum","Baú incomum","Baú raro","Baú épico","Baú lendário"}}
local palettes={
    [0]={"653F2F","BC6C39","26898C","1C4251","EEB461","E6FFED"},
    {"593228","AA623A","D98B4C","433B39","8A8476","E3BF76"},
    {"312835","84503A","237E65","223744","90B49F","7BFDB0"},
    {"192445","254673","1465A5","112441","EEAD4C","6FF5FF"},
    {"1A1535","542E6B","772F88","261945","F8B358","FE87EF"},
    {"251331","6E2734","AA3B33","411B2D","FFA635","FFEF92"},
}
function C.rows(rank)
    local wood,plank,lacquer,edge,brass,gem=table.unpack(palettes[rank])
    local rows={}
    local function bar(tag,color,x,y,z,w,h,d,angle,shape)
        local r=math.rad(angle or 0)
        local c,s=math.cos(r),math.sin(r)
        table.insert(rows,{tag,shape or "box",color,x,y,z,w,h,d,c,-s,0,s,c,0,0,0,1})
    end
    bar("Coffer",wood,0,.81,0,3.82,1.6,2.51)
    for j=1,3 do bar("Board",j==2 and wood or plank,0,.16+.4*(j-.5),0,3.9,.37,2.58) end
    bar("Rim",edge,0,.11,0,4.02,.22,2.74)
    bar("Gilt",brass,0,1.45,0,4.02,.1,2.72)
    bar("Rim",edge,0,1.57,0,4.08,.16,2.79)
    bar("Treasure",rank==0 and wood or gem,0,1.65,0,3.63,.062,2.41)
    bar("Lid",lacquer,0,1.92,0,4,.48,2.66)
    bar("LidTop",rank==1 and plank or lacquer,0,2.28,0,3.97,.26,2.22)
    bar("LidTop",lacquer,0,2.47,0,3.93,.19,1.46)
    for _,side in ipairs({-1,1}) do
        local x=1.54*side
        bar("Gilt",edge,x,.84,0,.32,1.52,2.78)
        bar("LidBand",brass,x,1.92,0,.32,.49,2.79)
        bar("LidBand",brass,x,2.28,0,.32,.31,2.32)
        bar("LidBand",brass,x,2.49,0,.32,.22,1.53)
        bar("Bolt",brass,x,.51,-1.42,.14,.14,.07,45)
        bar("Bolt",brass,x,1.16,-1.42,.14,.14,.07,45)
        bar("GripMetal",brass,side*1.99,.85,0,.16,.24,1.13)
        if rank>=3 then
            bar("Gilt",brass,side*.85,.73,-1.33,1.14,.1,.1,side*23)
            bar("LidWing",brass,side*.85,2.04,-1.36,1.19,.1,.09,side*11)
        end
        if rank>=4 then
            bar("LidWing",brass,x,2.73,0,.23,.69,.92,-side*30,"wedge")
            bar("LidJewel",gem,x,2.02,-1.44,.21,.21,.1,45)
        end
    end
    bar("Latch",brass,0,1.25,-1.44,.75,.75,.17,45)
    bar("Latch",edge,0,1.25,-1.55,.56,.56,.13,45)
    if rank<=1 then
        bar("Bolt",gem,0,1.27,-1.64,.23,.23,.08,45)
        bar("Latch",gem,0,1.12,-1.64,.12,.23,.08)
    else
        bar("CutStone",gem,0,1.25,-1.67,.36,.36,.17,45)
        if rank==5 then
            for j=-1,1 do
                bar("LidBand",brass,j*.39,2.72,0,.5,.5,.42,45)
                bar("LidJewel",gem,j*.39,2.97-.15*math.abs(j),0,.24,.24,.26,45)
            end
        end
    end
    if rank==0 then
        -- Crossed lashing and painted teal lid distinguish the shared locker.
        for _,s in ipairs({-1,1}) do bar("LidRope","FFE8BE",s*.54,2.57,0,.12,.072,2.08) end
        for _,r in ipairs(rows) do
            for j=4,9 do r[j]*=1.075 end
        end
    end
    return rows
end
return C
