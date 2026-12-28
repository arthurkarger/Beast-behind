local data=require(script.Parent:WaitForChild("RunnerRig"))
local motion=require(script.Parent:WaitForChild("DeckMotion"))
local cf,v=CFrame.new,Vector3.new
return function(parent,splash,sound)
    local R,active={},{}
    local function spawn()
        local a={parts={},offset={},loc={},pose={},bones={}}
        for i,row in ipairs(data.shapes) do
            local p=Instance.new("Part")
            p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
            p.Name="Corredor da praia"
            p.Material=Enum.Material.SmoothPlastic
            p.Size=v(row[6],row[7],row[8])
            p.Color=Color3.fromHex(row[2])
            a.parts[i]=p
            a.offset[i]=cf(row[3],row[4],row[5],table.unpack(row,9,12))
        end
        return a
    end
    function R.receive(day,packet)
        local present={}
        for _,row in ipairs(packet) do
            local i,at,d,key,start,hp=table.unpack(row)
            local k=day*10+i
            local a=active[k] or spawn()
            present[k],active[k]=true,a
            a.goal=cf(at,at+d)
            a.root=a.root or a.goal
            if a.start~=start then a.played=false end
            a.key,a.start,a.hp=key,start,hp
        end
        for k,a in pairs(active) do
            if not present[k] then
                for _,p in ipairs(a.parts) do p:Destroy() end
                active[k]=nil
            end
        end
    end
    local pivots={}
    for i,pt in ipairs(data.pivots) do pivots[i]=v(table.unpack(pt)) end
    function R.draw(t)
        local cam=workspace.CurrentCamera
        if not cam then return end
        for _,a in pairs(active) do
            local dist=(cam.CFrame.Position-a.goal.Position).Magnitude
            local visible=dist<125
            if visible~=a.visible then
                a.visible=visible
                for _,p in ipairs(a.parts) do p.Parent=visible and parent or nil end
            end
            if visible and t>=(a.next or 0) then
                a.next=t+(dist>55 and .065 or .031)
                a.root=a.root:Lerp(a.goal,1-math.exp(-16*(t-(a.last or t-.06))))
                a.last=t
                local age=math.max(0,t-a.start)
                motion.sample(a.pose,a.key,age,a.key=="scuttle")
                local root=a.root*cf(pivots[1])*a.pose[1]
                a.bones[1]=root
                for j=2,7 do a.bones[j]=root*cf(pivots[j]-pivots[1])*a.pose[j] end
                for i,p in ipairs(a.parts) do
                    p.CFrame=a.bones[data.shapes[i][1]]*a.offset[i]
                    if a.hp==0 then p.Transparency=math.clamp((age-.68)*3.6,0,1) end
                end
                if not a.played and a.key~="scuttle" and age>=motion.hit(a.key) then
                    a.played=true
                    if dist<38 then
                        splash(root.Position,a.hp==0 and 13 or 4,true)
                        sound("action_jump_land.mp3",a.key=="snap" and 1.85 or 1.24,.29)
                    end
                end
            end
        end
    end
    return R
end
