-- Runs only in an isolated version-specific Open Cloud session.
-- Exercise the shipped decoder and the exact layer used in PreSimulation.
local rep=game:GetService("ReplicatedStorage")
local D=require(rep:FindFirstChild("DeckMotion"))
local clips=require(rep:FindFirstChild("DeckClips"))
local model=Instance.new("Model")
model.Name="R6 test"
local function part(name)
    local p=Instance.new("Part")
    p.Name,p.CanCollide,p.Parent=name,false,model
    return p
end
local root,torso=part("HumanoidRootPart"),part("Torso")
root.Anchored=true
local function joint(a,b,name,x,y,z,rx,ry,rz)
    local j=Instance.new("Motor6D")
    j.Name,j.Part0,j.Part1=name,a,b
    j.C0=CFrame.new(x,y,z)*CFrame.Angles(math.rad(rx),math.rad(ry),math.rad(rz))
    j.Parent=a
    return j
end
joint(root,torso,"RootJoint",0,0,0,-90,0,180)
joint(torso,part("Head"),"Neck",0,1,0,-90,0,180)
local right=joint(torso,part("Right Arm"),"Right Shoulder",1,.5,0,0,90,0)
joint(torso,part("Left Arm"),"Left Shoulder",-1,.5,0,0,-90,0)
joint(torso,part("Right Leg"),"Right Hip",1,-1,0,0,90,0)
joint(torso,part("Left Leg"),"Left Hip",-1,-1,0,0,-90,0)
model.Parent=workspace
local hum={RootPart=root,Health=100,GetState=function() return Enum.HumanoidStateType.Running end}
local actor={Character=model}
local rig={t=0,phase="idle"}
local applied={}
local kit=require(rep.Kit)
local rules=require(rep.Seamanship)
local countCombat=0
for key,spec in pairs(rules.weapons) do
    local weapon=kit.prop(key,model)
    assert(#weapon:GetChildren()>=7)
    kit.recycle(weapon)
    for _,wet in ipairs({false,true}) do
        local last
        for i=1,(spec.range>20 and 1 or 3) do
            last=rules.swing(last,key,last and last.ready or 0,wet)
            local pose={}
            D.sample(pose,last.clip,D.hit(last.clip),false)
            assert(#pose==7 and pose[3]~=CFrame.new())
            countCombat+=1
        end
    end
end
assert(countCombat==28)
local armor=require(rep.ArmorView)
for _,set in ipairs(require(rep.Scavenge).armors) do
    local rigged=armor.preview(model,set)
    for _,slot in ipairs(set) do assert(rigged:FindFirstChild(slot[1])) end
    rigged:Destroy()
end
local total=0
for _,k in ipairs({"dig","axe","hammer","pick","spear","harpoon","drink","eat","plant","chest","revive","bandage","hurt","death"}) do
    total=total+1
    local t=total*3
    D.action(actor,k,t)
    D.pose(actor,rig,torso,hum,applied,t,1/30,root)
    local initial=right.Transform
    for frame=1,clips[k].hit do D.pose(actor,rig,torso,hum,applied,t+frame/60,1/60,root) end
    assert(initial~=right.Transform,k)
end
local count=0
for joint in pairs(applied) do
    count=count+1
    assert(joint:IsA("Motor6D") and joint.Transform.Position.Magnitude<5)
end
assert(count==6)
local rigs=require(rep.ApexRig)
local A=require(rep.Abyss)
local boss={mode="intro",t=0,duration=12,radius=32}
local body=Instance.new("Part")
body.Anchored=true
body.Parent=model
for _,kind in ipairs({"Meg","Hammerhead","Moray","Volt"}) do
    local data=rigs[kind]
    local previous
    for i,pose in ipairs(data.clips.swim) do
        local pos,look=A.track(boss,i*.2)
        body.CFrame=CFrame.lookAt(pos,pos+look)*CFrame.new(0,0,0,pose[1]/10000,pose[2]/10000,pose[3]/10000,pose[4]/10000)
        assert(body.CFrame~=previous and body.Position.Magnitude<50)
        previous=body.CFrame
    end
end
D.forget(actor)
local art=require(rep.Pelagic)
local map=require(rep.Bathymetry)
for _,name in ipairs({"Dolphin","Whale","Gull","Turtle","Kelp","Ray","Staghorn"}) do
    local obj=art.get(name,2,model,1,.51)
    art.pose(obj,CFrame.new(500,-30,500),.62)
    art.flush()
    for _,a in ipairs(obj.links) do
        assert(not a.part.CanCollide and (a.part.Position-Vector3.new(500,-30,500)).Magnitude<18)
    end
    art.free(obj)
end
assert(art.live==0)
local h=map.field(-620,435)
assert(h<=-20 and h>=-105)
for _,key in ipairs({"perch","lie","gasp"}) do
    local out={}
    D.sample(out,key,.22,true)
    assert(#out==7 and out[1].Position.Magnitude<4)
end
model:Destroy()
return "DONTSINK_POSE_OK",total,count
