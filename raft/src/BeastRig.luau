-- Sea Beast. Local -Z points through the jaws. Shapes are bound once to
-- two jaw pivots, whiskers, cheek fans and a travelling spline of vertebrae.
local v,cf,rot=Vector3.new,CFrame.new,CFrame.Angles
local sin,cos,pi=math.sin,math.cos,math.pi
local R={}
local dark,indigo,scale,rim,ice="11203A","203557","176479","30ABB0","9FDFD4"
local glow,pearl,ink,gum="41FFE1","FFF0CE","100F21","8F344E"
local function build(add,small)
    local function shape(bone,name,kind,tint,x,y,z,w,h,d,rx,ry,rz)
        add(bone,name,kind,tint,v(w,h,d),cf(x,y,z)*rot(rx or 0,ry or 0,rz or 0))
    end
    local function oval(b,n,c,...) shape(b,n,"sphere",c,...) end
    local function blade(b,n,c,...) shape(b,n,"wedge",c,...) end
    local function rod(b,n,c,p,q,width)
        local m=(p+q)*.5
        add(b,n,"box",c,v(width,width,(p-q).Magnitude+width*.35),CFrame.lookAt(m,q))
    end
    oval(0,"Skull",indigo,0,1,1.5,10,9,10)
    oval(0,"Throat",ink,0,0,-1.65,8.6,7.7,5)
    oval(1,"Nose",scale,0,1.68,-3.95,8.2,4.1,8.1,.08)
    oval(1,"Crown",indigo,0,2.92,-2.2,7.5,3.4,8,.16)
    oval(1,"Lip",rim,0,.52,-4.7,8.6,1.88,7.4)
    oval(1,"Palate",gum,0,.06,-4.6,8.05,1.48,7)
    oval(2,"Chin",ice,0,-1.38,-3.9,8.1,2.85,8,.06)
    oval(2,"Lip",scale,0,-.52,-4.18,8.55,1.72,8)
    oval(2,"Tongue",gum,0,-.06,-4.3,8.15,1.35,7.32)
    oval(2,"Tongue","D35967",0,.32,-4.7,4.27,.78,5)
    blade(1,"Keel",rim,0,4.2,-2.1,1.32,2.5,8,.23)
    blade(1,"Glow",glow,0,4.7,-2,.36,1.85,7.3,.24)
    blade(2,"Beard",indigo,0,-3,-4,1.23,2.35,6,-.48,pi)
    -- Short, staggered cutters around the lips and a long pair of canines.
    for b=1,2 do
        local up=b==1 and -1 or 1
        for i=-8,8 do
            local angle=i*.212+(b==2 and .064 or 0)
            local length=(math.abs(i)==4 and 2.15 or .9+.49*(i%2))*(b==2 and .82 or 1)
            blade(b,"Fang",pearl,3.56*sin(angle),up*(.31+length*.4),-4.34-(b==1 and 3.32 or 3.05)*cos(angle),
                .32,.51,length,up*1.51,-angle,0)
        end
    end
    for _,s in ipairs({-1,1}) do
        local fin=s==1 and 3 or 4
        oval(1,"Nostril",dark,s*1.72,2.29,-7.26,1.36,.6,1.42,.14,.2*s,-s*.2)
        oval(1,"Socket",ink,s*3.41,2.74,-4.4,2.37,2.08,3.28,.23,-.46*s,.2*s)
        oval(1,"Glow",glow,s*3.81,2.62,-5.07,2.11,1.22,2.48,.28,-.45*s,.26*s)
        oval(1,"Pupil",ink,s*4.34,2.61,-5.84,.35,1.46,.47,.15)
        blade(1,"Brow",indigo,s*3.58,3.82,-3.78,2.36,2.02,7.66,-.24,.27*s,.39*s)
        blade(1,"Glow",glow,s*4.36,3.51,-4.02,.46,.63,6.04,-.25,.15*s,.32*s)
        blade(0,"Antler",dark,s*4.36,6.42,2.8,1.75,2.6,13,.72,pi+.32*s,.24*s)
        blade(0,"Horn",scale,s*4.34,6.45,2.05,.93,1.46,11,.81,pi+.34*s,.26*s)
        blade(0,"Tine",rim,s*5.95,9,4.82,.59,1.4,6,1.09,pi+.51*s)
        for i=0,4 do
            local pitch=.69-i*.32
            local x=s*(5.9+sin(i*.85)*1.34)
            local y=.72+pitch*6
            blade(fin,"Frill",i%2==0 and indigo or scale,x,y,2.44,.84,4.48,11-i*.44,pitch,pi+s*.68,s*.26)
            blade(fin,"Ray",dark,x+s*.49,y+1.03,2.57,.58,1.26,13-i*.44,pitch,pi+s*.71,s*.24)
            if i%2==1 then blade(fin,"Glow",glow,x+s*.82,y+.68,2.51,.33,.5,9,pitch,pi+s*.71,s*.24) end
        end
        oval(0,"Gill",scale,4.18*s,.8,.1,2.88,6,6,-.6)
        for i=0,2 do
            blade(0,"Glow",glow,s*(5.46-i*.1),.88-i*.53,i*1.2-1.4,.22,1.13,3.76,.94,pi+.1*s)
        end
        local whisker=s==1 and 5 or 6
        local p=v(s*3,-.48,-6.26)
        for j=1,5 do
            local q=v(s*(3+j*2.01),-.44-j*1.19+1.31*sin(j*1.28),-6.4-j*1.69+j*j*.42)
            rod(whisker,"Barbel",j==5 and glow or ice,p,q,.35-.042*j)
            p=q
        end
    end
    for i=1,30 do
        local r=(4.5+1.5*sin(math.min(i/14,1)*pi))*(1-.87*(i/31)^2.5)
        local b=i+6
        local d=math.min(15,r*1.75+5.3)
        oval(b,"Coil",i%2==0 and "16465D" or "164058",0,0,0,r*2,r*2,d)
        if i<25 then oval(b,"Scute","58969D",0,-r*.49,0,r*1.67,r*1.22,d*.94) end
        if i<11 or i>16 and i%2==0 then
            local height=r*(i%2==0 and 1.27 or .88)
            blade(b,"Spine",dark,0,r*.94+height*.24,.3,r*.34,height,2*r,.51,pi)
            if i<14 and not small then blade(b,"Sail",rim,0,r*1.11,.6,r*.41,height*.65,1.63*r,.44,pi) end
        end
        if i<23 and (not small or i%2==1) then
            for _,s in ipairs({-1,1}) do
                blade(b,"Glow",i%3==0 and rim or glow,s*r*.91,.19*r,0,r*.17,r*.53,r*1.3,.17,pi+s*.19,s*.33)
                if i<9 and not small then
                    blade(b,"Scale",scale,s*r*.71,r*.59,1.12,r*.47,r*.95,2*r,.1,pi+s*.41,s*.53)
                end
            end
        end
    end
    for _,s in ipairs({-1,1}) do
        blade(36,"Fluke",scale,s*2.34,0,2,.87,3.6,9,.05,pi+.61*s,s*1.37)
    end
end

function R.new(add,small)
    build(add,small)
    local bones,k,p={},{},{}
    -- The first arch follows the skull. The second rises out of the water
    -- behind it. Keeping the lower knots at sea level prevents a floating tail.
    return function(root,t,open,submerge,flinch,pitch)
        local sway=sin(t*1.7)
        local yaw=.055*sin(t*1.11)
        local lift=root.Position.Y
        local head=root*rot((pitch or 0)-.26-.04*open+flinch*.16,yaw,.046*sway+flinch*.1)
        bones[0]=head
        bones[1]=head*rot(.31*open,0,0)
        bones[2]=head*rot(-.16-.79*open,0,0)
        for j=3,4 do
            local s=j==3 and 1 or -1
            bones[j]=head*rot(0,s*(.29*open+.047*sway),0)
            bones[j+2]=bones[1]*rot(.09*sin(t*2.43),s*.1*sway,s*.105*cos(t*1.76))
        end
        local sea=-lift-submerge
        k[0]=v(0,-3,-12)
        k[1]=v(0,0,1.3)
        k[2]=v(4*sway+5,9+2*sin(t),16)
        k[3]=v(16+3*sway,sea*.51+6,24)
        k[4]=v(23+3*sin(t-1),sea-7,29)
        k[5]=v(36+4*sin(t-.7),sea+3,30)
        k[6]=v(54+3*sin(t-2),sea+13+4*sin(t-1),33)
        k[7]=v(68+5*sin(t-2.8),sea-9,17+6*cos(t))
        k[8]=v(75,sea-19,6)
        for i=0,29 do
            local j=1+math.floor(i/5)
            local u=(i%5)*.2
            local a,b,c,d=k[j-1],k[j],k[j+1],k[j+2]
            p[i]=b+((c-a)+((a*2-b*5+c*4-d)+(b*3-a-c*3+d)*u)*u)*(.5*u)
        end
        p[30]=k[7]
        for i=1,30 do
            local mid=(p[i-1]+p[i])*.5
            bones[6+i]=root*CFrame.lookAt(mid,p[i-1])*rot(0,0,.19*sin(t*1.9-i*.32))
        end
        return bones
    end
end
-- The render pool is scoped to this encounter. It also owns the warning
-- geometry so a late join, a skip or a defeat can tear it down in one call.
local function serpent(A,make,hex,view,player)
    local small=game:GetService("UserInputService").TouchEnabled
    local model=make(workspace,"Model","SeaBeast")
    local parts,frames,ids,offsets={},{},{},{}
    local function part(name,kind,color,size,neon)
        local p=make(model,kind=="wedge" and "WedgePart" or "Part",name,{
            Anchored=true,CanCollide=false,CanQuery=false,CanTouch=false,CastShadow=false,
            CFrame=cf(0,-350,0),Size=size,Color=hex(color),Material=neon and Enum.Material.Neon or Enum.Material.SmoothPlastic})
        if kind=="sphere" then make(p,"SpecialMesh","Contour",{MeshType=Enum.MeshType.Sphere}) end
        return p
    end
    local pose=R.new(function(bone,name,kind,c,size,offset)
        local i=#parts+1
        parts[i],ids[i],offsets[i]=part(name,kind,c,size,name=="Glow"),bone,offset
    end,small)
    local fx={}
    local function effect(kind)
        local p=part("Riptide",kind,"72FAFF",v(1,1,1),true)
        if kind=="tube" then p.Shape=Enum.PartType.Cylinder end
        p.Transparency=1
        table.insert(fx,p)
        return p
    end
    local bands={effect("box"),effect("box"),effect("box")}
    local foam={}
    for i=1,(small and 12 or 22) do foam[i]=effect("sphere") end
    local zones={}
    for i=1,3 do zones[i]={effect("tube"),effect("tube"),effect("sphere")} end
    local orb=effect("sphere")
    local flare=make(orb,"PointLight","Charge",{Color=hex("78FFEA"),Range=14,Brightness=0})
    local last,call,burst,spray
    local function show(p,at,size,alpha,color)
        p.CFrame,p.Size,p.Transparency,p.Color=at,size,alpha,hex(color)
    end
    local function hazards(b,t,origin,pos,dir)
        local age=t-b.t
        local delta=age-b.impact
        local pct=math.clamp(age/b.impact,0,1)
        local solo=b.victim==player.UserId
        local color=solo and "FF563E" or b.mode=="vents" and "FF9F32" or "36DBFF"
        if b.mode=="tide" then
            local normal=A.rad(b.angle)
            local front=A.crest(b,math.max(age,b.impact))
            if front< -b.radius then return end
            local center=origin+normal*front
            local line=CFrame.lookAt(center,center-normal)
            local height=delta<0 and 1+pct*4 or A.crestHeight
            show(bands[1],line*cf(0,height*.5,0),v(2*b.radius,height,1.6),.68,"077EDA")
            show(bands[2],line*cf(0,height,.12),v(2*b.radius,.33,1.9),.19,"B8FFF8")
            local stride=2*b.radius/#foam
            for i,p in ipairs(foam) do
                local pulse=sin(i*2.42+age*6)
                local h=height+.42*pulse
                local along=(i-.5)*stride-b.radius
                show(p,line*cf(along,h,pulse*.38-.32),v(1.35*stride,1.2+.53*pulse,1.9),.29,"8DFFF4")
            end
            show(bands[3],line*cf(0,height*.73,.92),v(2*b.radius,.7,2.4),.46,"15F1FD")
        elseif delta<.65 then
            for i,zone in ipairs(zones) do
                local q=b.spots and b.spots[i] or i==1 and b.mark
                if q then
                    local at=origin+q
                    local center=cf(at-v(0,2.54,0))*rot(0,0,pi/2)
                    local width=b.size*2
                    if delta<0 then
                        show(zone[1],center,v(.19,width,width),.68,color)
                        local pulse=math.max(.1,width*pct)
                        show(zone[2],center*cf(.13,0,0),v(.14,pulse,pulse),.39,color)
                        show(zone[3],cf(at),v(.18,6,.18),.36,color)
                    elseif b.mode=="vents" then
                        local height=22*math.sin(pi*delta/.65)
                        show(zone[3],cf(at+v(0,height*.32,0)),v(width,1+height,width),.27+delta,"80F6FF")
                        show(zone[1],center,v(1,width,width),.35+delta,"F4FFFF")
                    end
                end
            end
            if b.mode=="jet" and delta<0 then
                local q=math.clamp(1+delta/.55,0,1)
                local aim=(pos+dir*6):Lerp(origin+b.mark,q)
                local size=1+3*pct
                show(orb,cf(aim),v(size,size,size),.08,"ABFAFF")
                flare.Brightness=pct*3
            end
        end
        if delta>=0 and not burst then
            burst=true
            if b.mode=="tide" then view.splash(origin+A.rad(b.angle)*b.radius,30,false,true,true) end
        end
    end
    local actor={model=model,kind="SeaBeast"}
    function actor.pose(b,t,origin,pos,dir,open)
        if last and t-last<(small and 1/30 or 1/60)-.001 then return end
        last=t
        local u=math.clamp((t-b.t)/b.duration,0,1)
        local intro,sink=b.mode=="intro",b.mode=="sink"
        local sub=intro and math.clamp(2-u*5,0,1)*45 or sink and 55*u*u or 0
        local hurt=b.hurt and math.clamp(1-(t-b.hurt)*4,0,1) or 0
        local axis=v(dir.X,0,dir.Z)
        local bones=pose(CFrame.lookAt(pos,pos+axis),t-b.born,open,sub,hurt,math.asin(math.clamp(dir.Y,-1,1)))
        for i=1,#parts do frames[i]=bones[ids[i]]*offsets[i] end
        workspace:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged)
        for _,p in ipairs(fx) do p.Transparency=1 end
        flare.Brightness=0
        if (not spray or t-spray>.38) and sub<8 then
            spray=t
            for i=8,36 do
                local point=bones[i].Position
                if math.abs(point.Y)<2.5 then
                    view.splash(v(point.X,.15,point.Z),small and 5 or 9,false,true,false)
                    break
                end
            end
        end
        if b.impact and not sink then
            if call~=b.t then
                call,burst=b.t,false
                view.sound("volume_slider.ogg",b.victim==player.UserId and 1.35 or .75,.55)
            end
            hazards(b,t,origin,pos,dir)
        end
    end
    return actor
end
R.actor=serpent
return R
