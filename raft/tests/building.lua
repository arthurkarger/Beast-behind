-- Execute real BuildRules and Workshop without a Roblox client.
local B=dofile("src/BuildRules.luau")
Vector3={new=function(x,y,z) return {X=x,Y=y,Z=z} end}
local M=dofile("src/Scavenge.luau")
local templates=dofile("src/Structures.luau")
templates.Collector=dofile("src/AnglingModels.luau").Collector
for key,model in pairs(dofile("src/ReefKit.luau")) do templates[key]=model end
for key,model in pairs(dofile("src/SalvageKit.luau")) do templates[key]=model end
local definitions,primitives=0,0
for _,group in ipairs(B.groups) do
    for i=2,#group do
        local k=group[i]
        local object=assert(templates[k],k)
        assert(B.types[k] and #object>0)
        for _,v in ipairs(object) do
            assert(#v==18 and v[7]>0 and v[8]>0 and v[9]>0 and #v[3]==6)
            for a=10,16,3 do for b=10,16,3 do
                local dot=v[a]*v[b]+v[a+1]*v[b+1]+v[a+2]*v[b+2]
                assert(math.abs(dot-(a==b and 1 or 0))<.0001)
            end end
        end
        definitions,primitives=definitions+1,primitives+#object
    end
end
assert(definitions==30)
local function pos(x,y,z) return {X=x,Y=y,Z=z} end
local a,b={UserId=1},{UserId=2}
local users,views={},{}
local at=pos(0,3,0)
local function init(p)
    users[p]={bag=M.deposit(M.bag(),{Wood=160,Leaf=12})}
end
init(a) init(b)
local api={users=users,position=function() return at end,create=function() end,destroy=function() end,
    occupied=function() return false end,standing=function() return false end,extent=function() end,
    rotate=function() end,pack=function() end,all=function() end}
local lastNote
function api.send(p,op,id,slots,version)
    if op=="chest" then views[p]=version
    elseif op=="note" then lastNote=id end
end
local W=dofile("src/Workshop.luau")(B,M,api)
local s=W.layout
local function req(p,...)
    lastNote=nil
    W.request(p,users[p],at,10,...)
end
local function n(p,k) return B.total(users[p].bag,k or "Wood") end
local function place(k,x,z,h,r)
    local count,wood=s.count,n(a)
    req(a,"place",k,x,z,h or 0,r or 0)
    assert(s.count==count+1 and n(a)==wood-B.types[k][2],k.." "..tostring(lastNote))
    local t,key=B.socket({k=k,x=x,z=z,h=h or 0,r=r or 0})
    return assert(s[t][key])
end
local function invalid(...)
    local count,wood=s.count,n(a)
    req(a,"place",...)
    assert(s.count==count and n(a)==wood)
end
invalid("Floor",0,0,1,0)
invalid("Door",0,0,0,0)
invalid("Foundation",1,1,0,0)
invalid("Foundation",0/0,0,0,0)
invalid("Wall",1,1,-1,0)
invalid("Wall",1,1,0,4)
invalid("Net",1,-1,0,0)
invalid("Fake",1,0,0,0)
at=pos(9.6,3,2)
invalid("Foundation",1,0,0,0)
at=pos(0,3,0)
assert(not B.removable(s,s.tile[B.key(0,0,0)]))
local link=place("Foundation",1,0)
local tip=place("Foundation",2,0)
req(b,"place","Foundation",1,0,0,0)
assert(n(b)==160)
req(a,"salvage",link.id)
assert(s.byId[link.id] and lastNote)
req(b,"salvage",tip.id)
assert(s.byId[tip.id] and lastNote)
assert(B.onDeck(s,20,3,4))
req(a,"salvage",tip.id)
assert(not s.byId[tip.id] and n(a)==154)
local post=place("Post",1,1)
local upper=place("Floor",0,0,1)
assert(B.onDeck(s,5,11,5) and not B.removable(s,post))
place("Roof",1,0,1)
place("Flat",0,1,1)
local wall=place("Wall",0,0,1,1)
invalid("Fence",1,0,1,3)
place("Half",0,0,1,0)
place("Fence",0,0,1,2)
assert(not B.removable(s,upper))
local frame=place("Frame",-1,-1,0,0)
local door=place("Door",-1,-1,0,0)
req(b,"use",door.id)
assert(door.open and not B.removable(s,frame))
local stair=place("Stairs",0,-1,0,0)
invalid("Floor",0,-1,1,0)
place("Floor",0,-2,1)
assert(not B.removable(s,stair))
local chest=place("Chest",-1,0)
req(a,"use",chest.id)
req(b,"use",chest.id)
assert(views[a]==0 and views[b]==0 and #chest.slots==12)
local before=n(a)
local woodIndex
for i,slot in ipairs(users[a].bag) do if slot and slot.k=="Wood" then woodIndex=i break end end
req(a,"transfer",chest.id,"in",woodIndex,0,"Wood")
assert(views[b]==1 and not B.removable(s,chest) and B.total(chest.slots,"Wood")+n(a)==before)
req(b,"transfer",chest.id,"out",1,1,"Wood")
req(a,"transfer",chest.id,"out",1,1,"Wood")
assert(n(b)+n(a)==before+160 and not chest.slots[1] and views[a]==2)
req(a,"craft",7)
assert(n(a,"Leaf")==12)
req(a,"craft",6)
assert(n(a,"Leaf")==0 and n(a,"Rope")==6)
local net=place("Net",-2,0)
assert(n(a,"Rope")==3)
local f={k="Barrel",variant=1}
local loot={Plastic=1,Wood=3}
assert(not W.capture(f,loot,pos(-7,0,4)))
for i=1,5 do
    local item=i%2==1 and {k="Crate",variant=2} or f
    assert(W.capture(item,loot,pos(-12,0,4)))
    assert(net.cargo[i].k==item.k)
end
assert(not W.capture(f,loot,pos(-12,0,4)) and not B.removable(s,net))
at=pos(-6,3,3)
local saved=users[b].bag
users[b].bag=M.bag()
for i=2,30 do users[b].bag[i]={k="Scrap",n=50} end
req(b,"use",net.id)
assert(#net.cargo==5 and n(b)==0)
users[b].bag=saved
local bw=n(b)
req(b,"use",net.id)
req(a,"use",net.id)
assert(#net.cargo==0 and n(b)==bw+15 and n(b,"Plastic")==5 and n(a,"Plastic")==0)
req(a,"salvage",net.id)
assert(n(a,"Rope")==4 and not s.byId[net.id])
W.leave(a,users[a])
req(b,"salvage",door.id)
assert(not s.byId[door.id])
local copy=B.new()
function api.send(p,op,list)
    if op=="layout" then for _,q in ipairs(list) do assert(not q.slots and not q.model) B.set(copy,q,true) end end
end
W.sync(b)
assert(copy.count==s.count)
print("OK:",definitions,"pieces,",primitives,"parts, costs, upper floors, support flood fill, ownership, chest races, crafting, net limit, overflow and join")
for r=0,3 do
    local a,b=B.dir(r)
    local x,z,u,w=B.ends({r=r,x=-2,z=3})
    assert((x-u)^2+(z-w)^2==1 and x%1==0 and z%1==0)
    assert(B.edge(-2,3,1,r)==B.edge(-2+a,3+b,1,(r+2)%4))
    local cx,cy,cz=B.xyz({k="Wall",x=-2,z=3,h=1,r=r})
    assert(cx==(x+u)*4 and cz==(z+w)*4 and cy==8)
end
