-- Local plants, collectible shells, veins and rock outcrops. A chunk holds
-- only accepted samples. Visibility and the pool have independent budgets.
local B=require(script.Parent:WaitForChild("Bathymetry"))
local Art=require(script.Parent:WaitForChild("Pelagic"))
local Motion=require(script.Parent:WaitForChild("Motion"))
local v,rot=Vector3.new,CFrame.Angles
local S={taken={}}
local world=Instance.new("Folder")
world.Name="Benthos"
world.Parent=workspace
local chunks,visible={},{}
local grid=32
local function chunk(c)
    local list={}
    for i=c.i*4,c.i*4+3 do for j=c.j*4,c.j*4+3 do
        local a=B.sample(i,j)
        if a then table.insert(list,a) end
    end end
    chunks[c.key]=list
end
function S.targets(pos,offer,M,tool)
    if pos.Y>=-6 then return end
    for _,a in pairs(visible) do
        if B.loot[a.kind] and (pos-a.p).Magnitude<=6.4 and not S.taken[a.key] then
            local txt=M.items[a.kind].name
            if a.kind~="Pearl" and tool~="Pick" then txt="Picareta" end
            offer("seabed",a.i,a.p,1.3,txt,a.j)
        end
    end
end
local function release(a)
    Art.free(a.obj)
    visible[a.key]=nil
    a.obj,a.tick=nil,nil
end
local function near(a,b) return a.d<b.d end
local function plan(eye,t,budget)
    local want,candidates={},{}
    B.window(want,eye.X,eye.Z,grid,2,0)
    for key in pairs(chunks) do if not want[key] then chunks[key]=nil end end
    for key,untilTime in pairs(S.taken) do if t>=untilTime then S.taken[key]=nil end end
    local new=0
    for key,c in pairs(want) do
        if not chunks[key] and (new<5 or c.score<=1) then chunk(c) new+=1 end
        for _,a in ipairs(chunks[key] or {}) do
            local d=(eye.X-a.x)^2+(eye.Y-a.y)^2+(eye.Z-a.z)^2
            if d<68^2 and not S.taken[a.key] and t>=(a.retry or 0) then
                a.d=d
                candidates[#candidates+1]=a
            end
        end
    end
    table.sort(candidates,near)
    local keep={}
    for i=1,math.min(budget,#candidates) do keep[candidates[i].key]=true end
    for key,a in pairs(visible) do if not keep[key] then release(a) end end
    local made=0
    for _,a in ipairs(candidates) do
        if not keep[a.key] then break end
        local level=a.d<(a.level==2 and 26 or 21)^2 and 2 or 1
        -- Stop allocating and raycasting provisional samples once the frame
        -- allowance is exhausted. Already visible props keep their old LOD.
        if made<6 and (not a.obj or a.level~=level or t>=(a.check or 0)) then
            local p,n=B.ground(a)
            a.check=t+1.9+a.shade
            if a.obj and (not p or a.level~=level or (a.p-p).Magnitude>.12) then release(a) end
            if not p then a.retry=t+.48+a.shade*.27 end
            if p and not a.obj then
                a.p,a.level=p,level
                local right=n:Cross(v(0,0,1)).Unit
                a.base=CFrame.fromMatrix(p-n*(.094*a.scale),right,n)*rot(0,a.yaw,0)
                a.obj=Art.get(a.kind,level,world,a.scale,a.shade)
                -- Animated stalks enter the sway pass below, exactly once.
                if #a.obj.poses==0 then Art.pose(a.obj,a.base,a.shade) end
                visible[a.key]=a
                made+=1
            end
        end
    end
end
local nextPlan=0
function S.step(eye,t,low,phone)
    if t>=nextPlan then
        nextPlan=t+.105
        plan(eye,t,low and 26 or phone and 40 or 65)
    end
    for key,a in pairs(visible) do
        if S.taken[key] then release(a)
        elseif #a.obj.poses>0 and t>=(a.tick or 0) then
            a.tick=t+(a.d<23^2 and .056 or .14)
            Art.pose(a.obj,a.base,t*.21+.025*a.x+.014*a.z,.61+.25*(Motion.storm or 0)+.12*math.sin(t*.31+a.shade))
        end
    end
end
return S
