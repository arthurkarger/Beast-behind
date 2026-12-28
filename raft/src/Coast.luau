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
-- Match a Blender shoreline prism in its own axes, including the diagonal edge.
function C.height(rows,x,z)
    local h
    for _,r in ipairs(rows) do
        local a,b=x-r[4],z-r[6]
        if r[2]=="wedge" then
            local u,v=a*r[11]/r[8],b*r[18]/r[9]
            if math.abs(u)<=.50001 and math.abs(v)<=.50001 and u<=v+.00001 then
                h=math.max(h or 0,r[5]+r[7]*.5)
            end
        elseif math.abs(a)<=r[7]*.5 and math.abs(b)<=r[9]*.5 then
            h=math.max(h or 0,r[5]+r[8]*.5)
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
return C
