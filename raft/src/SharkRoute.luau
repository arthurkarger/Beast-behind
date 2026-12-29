-- Coordinates follow the deck, including while the boat approaches a fixed island.
-- Grid searches are only needed if the direct path is blocked.
return function(B,layout,radius)
    local v,abs=Vector3.new,math.abs
    local N={}
    local path,requested,refresh,revision
    local function clear(p,r)
        local coast=layout.coast
        -- The whole swept shoreline stays reserved until the next voyage.
        if coast and not coast.water then
            local half=coast.half or 86
            if p.X+r>=coast.x-3 and (not coast.last or p.X-r<=coast.last)
                and p.Z+r>=coast.z-coast.span-half and p.Z-r<=coast.z+half then return false end
        end
        for x=B.cell(p.X-r),B.cell(p.X+r) do
            for z=B.cell(p.Z-r),B.cell(p.Z+r) do
                if layout.tile[B.key(x,z,0)] then return false end
            end
        end
        return true
    end
    N.clear=clear
    function N.line(a,b,r)
        local delta=b-a
        local n=math.max(1,math.ceil(delta.Magnitude/1.25))
        for i=1,n do
            if not clear(a+delta*(i/n),r) then return false end
        end
        return true
    end
    local function cost(a,b) return abs(a.X-b.X)+abs(a.Z-b.Z) end
    local cardinal={v(4,0,0),v(-4,0,0),v(0,0,4),v(0,0,-4)}
    -- Bounded A* on a 4 stud lattice. An unreachable swimmer under an
    -- overhang gets the nearest reachable approach instead of a wall crossing.
    local function search(pos,goal)
        local origin={p=pos,g=0,f=cost(pos,goal),x=0,z=0}
        local open,seen,best={origin},{[0]=0},origin
        for _=1,480 do
            if #open==0 then break end
            local i=1
            for j=2,#open do if open[j].f<open[i].f then i=j end end
            local node=open[i]
            open[i]=open[#open]
            open[#open]=nil
            if (node.p-goal).Magnitude<(best.p-goal).Magnitude then best=node end
            if (best.p-goal).Magnitude<2.94 then break end
            for _,step in ipairs(cardinal) do
                local x,z=node.x+step.X,node.z+step.Z
                local k=x*8192+z
                local g=node.g+4
                if not seen[k] or g<seen[k] then
                    local p=node.p+step
                    if clear(p,radius+.16) then
                        seen[k]=g
                        open[#open+1]={p=p,g=g,f=g+1.04*cost(p,goal),prev=node,x=x,z=z}
                    else seen[k]=-1 end
                end
            end
        end
        local points={}
        while best.prev do
            points[#points+1]=best.p
            best=best.prev
        end
        return points
    end
    function N.waypoint(pos,goal,t)
        if N.line(pos,goal,radius) then path=nil return goal end
        if not path or revision~=layout.count or t>=refresh or (requested-goal).Magnitude>5 then
            requested,refresh,revision=goal,t+.8,layout.count
            path=search(pos,goal)
        end
        -- Path is stored far-to-near. Skip redundant doglegs when a shortcut opens.
        for i=1,#path do
            local p=path[i]
            if (p-pos).Magnitude>1 and N.line(pos,p,radius) then return p end
        end
        return pos
    end
    return N
end
