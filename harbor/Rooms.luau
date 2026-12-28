-- Server only. No Roblox services or yields in a state transition.
local Rooms = {}
Rooms.__index = Rooms

local function empty(id, serial)
    return {id=id, serial=serial, state="Available", crew={}, cap=5, private=false}
end

function Rooms.new()
    local self = setmetatable({piers={}, member={}}, Rooms)
    for i=1,5 do self.piers[i]=empty(i,1) end
    return self
end

function Rooms:snapshot()
    local list={}
    for i,r in ipairs(self.piers) do
        local ids,names={},{}
        for j,p in ipairs(r.crew) do ids[j],names[j]=p.UserId,p.DisplayName end
        list[i]={serial=r.serial, state=r.state, cap=r.cap, ids=ids, names=names,
            private=r.private, ends=r.ends}
    end
    return list
end

-- A potentially slow friendship lookup runs outside this module. Revalidate
-- the ticket, current captain and remaining space after every yield.
function Rooms:enter(p,i,serial,t,friendOf)
    local r=self.piers[i]
    if not r or r.serial~=serial then return nil,"Pier changed. Try again." end
    if self.member[p] then return nil,"Leave your party first." end
    if r.state=="Available" then
        r.state,r.ends="Configuration",t+45
    elseif r.state=="Countdown" or r.state=="Waiting" then
        if r.ends and t>=r.ends then return nil,"Already departing." end
        if #r.crew>=r.cap then return nil,"Party full." end
        if r.private and r.crew[1]~=friendOf then return nil,"Friends only." end
    else
        return nil,r.state=="Configuration" and "Party being set up." or "Already departing."
    end
    table.insert(r.crew,p)
    self.member[p]=r
    return r
end

function Rooms:configure(p,cap,private,auto,t)
    local r=self.member[p]
    if not r or r.state~="Configuration" or r.crew[1]~=p or t>=r.ends
        or type(cap)~="number" or cap%1~=0 or cap<1 or cap>5
        or type(private)~="boolean" or type(auto)~="boolean" then return false end
    r.cap,r.private=cap,private
    r.state=auto and "Countdown" or "Waiting"
    r.ends=auto and t+20 or nil
    return true
end

function Rooms:remove(p,forced)
    local r=self.member[p]
    if not r or (r.state=="Teleporting" and not forced) then return false end
    self.member[p]=nil
    for j,other in ipairs(r.crew) do
        if other==p then table.remove(r.crew,j) break end
    end
    if #r.crew==0 then self.piers[r.id]=empty(r.id,r.serial+1) end
    return true
end

function Rooms:start(p,t)
    local r=self.member[p]
    if not r or r.crew[1]~=p or (r.state~="Waiting" and r.state~="Countdown") then return end
    r.state,r.ends,r.timeout,r.attempt="Teleporting",nil,t+50,{}
    return r
end

function Rooms:step(t,launch,eject)
    for _,r in ipairs(self.piers) do
        if r.state=="Countdown" and t>=r.ends then
            launch(self:start(r.crew[1],t))
        elseif r.state=="Configuration" and t>=r.ends then
            eject(r,"Setup expired. Choose a pier again.")
        elseif r.state=="Teleporting" and t>=r.timeout then
            eject(r,"Travel timed out. Try again.")
        end
    end
end

return Rooms
