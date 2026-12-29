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
model:Destroy()
return "DONTSINK_POSE_OK",total,count
