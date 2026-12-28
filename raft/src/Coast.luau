-- Both simulations drive the anchored root from the same absolute clock.
-- The welded collision assembly carries passengers by surface velocity.
local C={distance=142}
function C.approach(left,duration)
    local ramp=math.min(10,duration*.4)
    if left<=0 then return 0,0,0 end
    left=math.min(left,duration)
    local speed=C.distance/(duration-ramp*.5)
    if left>=ramp then return speed*(left-ramp*.5),1,speed end
    return speed*left*left/(2*ramp),left/ramp,speed*left/ramp
end
-- Epoch seconds cannot be carried by a float32 Vector3. A single string
-- also keeps the arrival and origin atomic for late joiners.
function C.encode(arrival,duration,z)
    return string.format("%.6f|%.6f|%.6f",arrival,duration,z)
end
function C.decode(data)
    if not data then return end
    local t,d,z=string.match(data,"^([%d.]+)|([%d.]+)|([%d.%-]+)$")
    if t then return {arrival=tonumber(t),duration=tonumber(d),z=tonumber(z)} end
end
function C.frame(course,t)
    local remaining,_,speed=C.approach(course.arrival-t,course.duration)
    return course.z-C.distance+remaining,-speed
end
function C.move(deck,course,t)
    local z,speed=C.frame(course,t)
    local delta=z-deck.Position.Z
    if math.abs(delta)>.00001 then deck.CFrame=deck.CFrame+Vector3.new(0,0,delta) end
    deck.AssemblyLinearVelocity=Vector3.new(0,0,speed)
end
function C.bind(deck,run)
    local connection
    local function changed()
        if connection then connection:Disconnect() connection=nil end
        local course=C.decode(deck:GetAttribute("Course"))
        if not course then deck.AssemblyLinearVelocity=Vector3.zero return end
        local function step()
            local t=workspace:GetServerTimeNow()
            C.move(deck,course,t)
            if t>=course.arrival then connection:Disconnect() connection=nil end
        end
        connection=run.PreSimulation:Connect(step)
        step()
    end
    deck:GetAttributeChangedSignal("Course"):Connect(changed)
    changed()
end
-- Intersect the vertical line with the upward prism face. Project that
-- point onto the two in-plane axes and test the right triangle.
function C.height(rows,x,z)
    local h
    for _,r in ipairs(rows) do
        local a,b=x-r[4],z-r[6]
        local dy=((r[13]>0 and 1 or -1)*r[7]*.5-r[10]*a-r[16]*b)/r[13]
        -- The side distance is measured along the unit normal.
        local u=(a*r[11]+dy*r[14]+b*r[17])/r[8]
        local w=(a*r[12]+dy*r[15]+b*r[18])/r[9]
        if u>=-.5001 and w<=.5001 and u<=w+.0001 then
            h=math.max(h or -10,r[5]+dy)
        end
    end
    return h
end
function C.berth(B,layout)
    local edge,along=8,0
    for _,q in pairs(layout.tile) do
        if q.h==0 then
            local x,_,z=B.xyz(q)
            if x+4>edge or (x+4==edge and math.abs(z)<math.abs(along)) then edge,along=x+4,z end
        end
    end
    -- Allow for overhanging upper decks along the entire course.
    for _,q in pairs(layout.byId) do
        local x=B.xyz(q)
        edge=math.max(edge,x+4)
    end
    return edge+9,along
end
-- A rotated tabletop may cover a plant or pickup that used to sit on sand.
function C.ground(rows,shelves,x,z)
    local h=C.height(rows,x,z)
    if not h then return end
    for _,r in ipairs(shelves) do
        local a,b=x-r[1],z-r[2]
        local angle=math.rad(r[6])
        local co,si=math.cos(angle),math.sin(angle)
        if math.abs(a*co-b*si)<=r[3]*.5 and math.abs(a*si+b*co)<=r[4]*.5 then
            h=math.max(h,C.height(rows,r[1],r[2])+r[5])
        end
    end
    return h
end
-- Follow each bay with short cross sections. These stop below the beach
-- so a swimmer can still walk up the sloped outer wedges.
function C.foundation(rows,add)
    for z=-78,78,6 do
        local lo,hi
        for x=0,120,3 do
            local h=C.height(rows,x,z)
            if h and h>.05 then lo=lo or x hi=x end
        end
        if lo and hi>lo then
            local w=hi-lo
            local center=(hi+lo)*.5
            local tilt=4*math.sin(z*.17)
            add("Shale",center,z,w+1,6.4,-16.4,-1.86,tilt*.27,"225775")
            add("Shelf",center,z,w+7,6.7,-16.46,-6.28+.8*math.cos(z),tilt,"307782")
            add("Beachrock",center,z,w+13,7.4,-16.52,-11.46+math.sin(z),-tilt,"57948A")
        end
    end
end
return C
