local Rooms=require("./Rooms")
local rooms=Rooms.new()
local people={}
for i=1,27 do people[i]={UserId=i,DisplayName="Sailor"..i} end
local a,b,c,d=people[1],people[2],people[3],people[4]
local function board(p,i,t,friend)
    return rooms:enter(p,i,rooms.piers[i].serial,t or 0,friend)
end
local function empty()
    for _,r in ipairs(rooms.piers) do assert(r.state=="Available" and #r.crew==0) end
    assert(next(rooms.member)==nil)
end
local function eject(r)
    while #r.crew>0 do assert(rooms:remove(r.crew[1],true)) end
end
local trips=0
local function launch(r)
    trips=trips+1
    assert(r.state=="Teleporting" and #r.crew>0)
end
empty()
assert(board(a,1) and not board(b,1) and not board(a,2))
assert(not rooms:start(a,1) and not rooms:configure(b,2,true,true,1))
for _,n in ipairs({0,6,1.5,0/0,"3",math.huge}) do assert(not rooms:configure(a,n,false,false,1)) end
assert(not rooms:configure(a,2,1,false,1))
rooms:step(45,launch,eject)
empty()
assert(not rooms:enter(a,1,1,46))
assert(board(a,1) and rooms:configure(a,3,true,false,1))
assert(not board(b,1,2) and board(b,1,2,a) and not rooms:start(b,3))
assert(rooms:remove(a) and rooms:snapshot()[1].ids[1]==2)
assert(not board(c,1,3,a) and board(c,1,4,b))
rooms:step(200,launch,eject)
assert(trips==0 and rooms.piers[1].state=="Waiting")
launch(rooms:start(b,201))
assert(not board(d,1,202,b) and not rooms:start(b,202) and not rooms:remove(b))
rooms:step(251,launch,eject)
empty()
assert(board(a,5) and rooms:configure(a,1,false,true,1) and not board(b,5))
rooms:step(20.99,launch,eject)
assert(trips==1 and rooms.piers[5].state=="Countdown")
rooms:step(21,launch,eject)
assert(trips==2 and rooms:remove(a,true))
empty()
for i=1,5 do
    local p=people[i]
    assert(board(p,i) and rooms:configure(p,5,false,true,0))
    for j=1,4 do assert(board(people[i+j*5],i,1)) end
    assert(not board(people[26],i,2))
end
assert(rooms:remove(a) and rooms:remove(people[6]))
assert(rooms.piers[1].crew[1]==people[11] and not board(a,1,20))
rooms:step(20,launch,eject)
rooms:step(21,launch,eject)
assert(trips==7)
rooms:step(70,launch,eject)
empty()
print("Rooms OK: five simultaneous parties, 25 users, timeout, privacy, leadership, solo, manual, countdown, stale tickets, locks")
