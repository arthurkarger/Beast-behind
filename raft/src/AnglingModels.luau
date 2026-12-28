local shapes={}
-- Block silhouettes, markings and paired fins. Models face +X for the catch pose.
local function add(list,name,color,x,y,z,w,h,d,deg)
    local a=math.rad(deg or 0)
    local c,s=math.cos(a),math.sin(a)
    list[#list+1]={name,"box",color,x,y,z,w,h,d,c,-s,0,s,c,0,0,0,1}
end
local tank={}
shapes.Collector=tank
for _,side in ipairs({-1,1}) do
    add(tank,"Leg","784734",side*1.18,1.17,0,.31,2.34,1.84)
    add(tank,"Rim","4EC2CE",side*1.73,2.91,0,.2,.34,3.04)
    add(tank,"Rim","2DA1B3",0,2.91,side*1.42,3.32,.34,.2)
    add(tank,"Chute","16698E",side*.86,2.57,0,1.84,.2,2.92,side*15)
end
add(tank,"Tank","186787",0,1.33,0,2.25,2.03,1.75)
add(tank,"Band","F9AF46",0,.45,0,2.73,.17,1.91)
add(tank,"Band","F9AF46",0,2.13,0,2.73,.17,1.91)
add(tank,"Valve","FF713C",.52,.8,1.01,.4,.38,.51)
add(tank,"Tap","FFF2B9",.52,.66,1.32,.22,.48,.22)
add(tank,"Gauge","143754",-.49,1.3,.9,.6,1.55,.11)
for i=1,8 do add(tank,"Level"..i,"61F7F0",-.49,.53+i*.17,.973,.41,.127,.062) end

function shapes.fish(f)
    local m={}
    local l,h,c,fin,pat=f.length,f.height,f.color,f.fin,f.pattern
    local d=math.min(.72,.43*h+.19)
    if pat=="spikes" then d=.93 end
    if pat=="moon" then d=.49 end
    local function part(name,color,x,y,z,w,b,t,a)
        add(m,name,color,l*x,h*y,d*z,l*w,h*b,d*t,a)
    end
    part("Flank",c,0,0,0,.73,.83,1)
    part("Back",c,.01,.41,0,.54,.17,.78)
    part("Belly","FFF2CF",.02,-.32,0,.65,.23,1.03)
    part("Nose",c,.366,.01,0,.16,.56,.83)
    part("Jaw","FFE4B7",.393,-.19,0,pat=="fang" and .26 or .13,.19,.79)
    part("Tail",c,-.41,0,0,.18,.42,.65)
    if pat=="sword" then part("Bill",fin,.61,.04,0,.49,.097,.2) end
    if pat=="crest" then part("Crown",fin,0,.52,0,.77,.17,.29,6)
    else part("Dorsal",fin,-.092,.52,0,.24,.25,.36,-14) end
    for _,i in ipairs({-1,1}) do
        part("Fork",fin,-.54,i*.18,0,.24,.26,.39,-i*33)
        part("Eye","142740",.276,.095,.51*i,.092,.227,.067)
        part("Spark","FFFFFF",.295,.14,.55*i,.033,.078,.035)
        part("Fin",fin,-.052,-.076,.57*i,.19,.194,.2,22)
        if pat=="moon" then part("Sail",fin,-.22,.56*i,0,.14,.51,.31,i*21) end
        if pat=="spikes" then
            for j=-1,1 do part("Spine",fin,j*.22,i*.47,0,.096,.17,.14,45) end
        end
        if pat=="keel" or pat=="gold" then
            for j=1,3 do part("Finlet",fin,-.26-j*.061,i*(.43-j*.059),0,.045,.1,.17,35) end
        end
    end
    if pat=="stripe" or pat=="crest" then
        part("Stripe",pat=="crest" and "FEE35A" or "C8F9FF",-.06,.096,0,.59,.08,1.04)
    elseif pat=="dots" or pat=="moon" or pat=="spikes" then
        for j=1,6 do part("Spot",fin,j*.08-.36,.15+.13*(j%2),0,.045,.084,1.022,21) end
    elseif pat~="sword" and pat~="keel" then
        for j=1,3 do part("Bar",pat=="bands" and "FFFCEB" or fin,-.44+.17*j,.123,0,
            pat=="bands" and .078 or .043,pat=="bands" and .69 or .39,1.016,pat=="bands" and -9 or 19) end
    end
    return m
end
return shapes
