from pathlib import Path
import xml.etree.ElementTree as ET
base=Path(__file__).resolve().parent
root=ET.parse(base.parent/'DontSink_1.2.0.rbxlx').getroot()
items={i.findtext('Properties/string[@name="Name"]'):i for i in root.iter('Item')}
def add(parent,kind,name,src=None):
    obj=ET.SubElement(parent,'Item',{'class':kind,'referent':'RBX'+format(900000+len(items),'032X')})
    items[name]=obj
    props=ET.SubElement(obj,'Properties')
    ET.SubElement(props,'string',name='Name').text=name
    if src: ET.SubElement(props,'ProtectedString',name='Source').text=(base/src).read_text()
    return obj
def edit(name,a,b):
    node=items[name].find('Properties/ProtectedString[@name="Source"]')
    assert node.text.count(a)==1,(name,a)
    node.text=node.text.replace(a,b)
for key in ('Regalia','RegaliaData'):
    add(items['ReplicatedStorage'],'ModuleScript',key,key+'.luau')
add(items['StarterPlayerScripts'],'LocalScript','Badges','Badges.client.luau')
add(items['ServerScriptService'],'ModuleScript','Accounts','Accounts.luau')
add(items['ReplicatedStorage'],'ModuleScript','Logbook','Logbook.luau')
add(items['ServerScriptService'],'ModuleScript','Passage','Passage.luau')
add(add(root,'ReplicatedFirst','ReplicatedFirst'),'LocalScript','Arrival','Arrival.client.luau')
add(items['ReplicatedStorage'],'ModuleScript','Crossing','Crossing.luau')
edit('Harvest','local function attachPlayer(p)','''local passage=require(server.Passage)
passage.bind(users)
local checking={}
local function attachPlayer(p)
    if checking[p] or users[p] then return end
    checking[p]=true
    local allowed=passage.allow(p)
    checking[p]=nil
    if not allowed or not p.Parent or crew.over then
        if allowed and p.Parent then passage.back(p,true) end
        return
    end''')
edit('Harvest','in ipairs(Players:GetPlayers()) do attachPlayer(p) end','in ipairs(Players:GetPlayers()) do task.spawn(attachPlayer,p) end')
edit('Harvest','crew.attach(p,s)','crew.attach(p,s)\n    p:SetAttribute("Admitted",true)')
edit('Harvest','if crew.over then\n        if op=="restart" and voyage then\n            shark.clear()\n            sea.reset()\n            workshop.reset()\n            voyage.restart(t)\n            crew.restart(t)\n        end\n        return\n    end','''if op=="return" and (crew.over or s.down) then passage.back(p) return end
    if crew.over then return end''')
edit('Expedition','local E={over=false}','local E={over=false}\n    local passage=require(script.Parent.Passage)')
edit('Expedition','marker(p,s)\n            persist(p,s)','marker(p,s)\n            passage.finish(p,s)\n            persist(p,s)')
edit('Expedition','function E.leave(p,s)','function E.leave(p,s)\n        passage.finish(p,s)')
edit('Expedition','s.written=math.max(s.written,tonumber(value) or 0)','s.previous=tonumber(value) or 0\n                s.written=math.max(s.written,s.previous)')
edit('Expedition','s.saved==true)','s.saved==true,s.previous~=nil and s.days>s.previous)')
edit('Expedition','and not u.loading and','and not u.loading and not other:GetAttribute("Returning") and')
edit('Salvage','function(op,a,b,c,d,extra)','function(op,a,b,c,d,extra,newBest)')
edit('Salvage','results.show(a,b,c,d,extra)','results.show(a,b,c,d,extra,newBest) player:SetAttribute("HudReady",true)')
edit('Salvage','remote:FireServer("sync")','''while not player:GetAttribute("Admitted") do task.wait(.15) end
task.spawn(function()
    repeat
        remote:FireServer("sync")
        task.wait(2.2)
    until player:GetAttribute("HudReady")
end)''')
edit('VoyageResult','"Nova partida"','"Voltar ao porto"')
edit('VoyageResult','remote:FireServer("restart")','remote:FireServer("return")')
edit('VoyageResult','12,151,316,63,17','12,211,316,21,13')
edit('VoyageResult','function R.show(n,high,over,down,saved)','function R.show(n,high,over,down,saved,newBest)')
edit('VoyageResult','restart.Visible=over','''if newBest then status.Text="Novo recorde!" end
        restart.Visible=blocked''')
edit('VoyageResult','return R','''player:GetAttributeChangedSignal("TravelError"):Connect(function()
        if player:GetAttribute("TravelError") then status.Text="Falha na viagem. Tente novamente." end
    end)
    return R''')
ET.ElementTree(root).write('Survival.rbxlx',encoding='utf-8')
