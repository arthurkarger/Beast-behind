local data=require(script.Parent:WaitForChild("RunnerRig"))
local motion=require(script.Parent:WaitForChild("DeckMotion"))
local cf,v=CFrame.new,Vector3.new
return function(parent,splash,sound)
    local R,active={},{}
    local palette={CE4338="182E4B",ED6343="127381",FFB46B="F7C05E",BD4338="18334C",
        FA7850="487089",B43836="1D4755",["632846"]="FDA356",AF3041="36233E",
        F35234="217E8B",FF8950="E9A940",FFD699="FFF6C5",FFA359="7AE6C9"}
    local function spawn(elite)
        local scale=elite and 1.6 or 1
        local a={scale=scale,parts={},offset={},joint={},pose={},bones={}}
        for i,row in ipairs(data.shapes) do
            local p=Instance.new("Part")
            p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
            p.Name=elite and "Caranguejo blindado" or "Corredor da praia"
            p.Material=Enum.Material.SmoothPlastic
            p.Size=v(row[6],row[7],row[8])*scale
            p.Color=Color3.fromHex(elite and palette[row[2]] or row[2])
            a.parts[i],a.joint[i]=p,row[1]
            a.offset[i]=cf(row[3]*scale,row[4]*scale,row[5]*scale,table.unpack(row,9,12))
        end
        if elite then
            local function plate(bone,shape,x,y,z,w,h,d,angle,tint)
                local p=Instance.new(shape)
                p.Name="Carapaça"
                p.Material=Enum.Material.Metal
                p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
                p.Size=v(w,h,d)*scale
                p.Color=Color3.fromHex(tint)
                local i=#a.parts+1
                a.parts[i],a.joint[i]=p,bone
                a.offset[i]=cf(x*scale,y*scale,z*scale)*CFrame.Angles(0,0,angle)
            end
            for _,side in ipairs({-1,1}) do
                plate(1,"WedgePart",side*.78,.52,.12,.34,.74,.82,-side*.45,"F6B456")
                plate(1,"Part",side*.32,.46,0,.69,.16,1.21,-side*.19,"269297")
                plate(side==1 and 6 or 7,"Part",side*.53,.157,-.77,.76,.13,.75,-side*.12,"F4BB63")
            end
        end
        return a
    end
    function R.receive(day,packet)
        local present={}
        for _,row in ipairs(packet) do
            local i,at,d,key,start,hp,elite=table.unpack(row)
            local k=day*10+i
            local a=active[k] or spawn(elite)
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
                local root=a.root*cf(pivots[1]*a.scale)*a.pose[1]
                a.bones[1]=root
                for j=2,7 do a.bones[j]=root*cf((pivots[j]-pivots[1])*a.scale)*a.pose[j] end
                for i,p in ipairs(a.parts) do
                    p.CFrame=a.bones[a.joint[i]]*a.offset[i]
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
