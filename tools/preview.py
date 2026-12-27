"""Generate the three-angle R6 contact reel. Run from the repository root.
Requires luau or texlua, Python 3, g++, libcairo and ffmpeg on Linux.
"""
from pathlib import Path
import re,shutil,subprocess as sp,tempfile,sys
root=Path("src/client")
names=["Idle","Walk","Run","Jump","Leap","Fall","Land","Low","Sneak","Vault","Watch","Stalk","Pursuit","Type","Error","Success"]
def source():
    code="local function sampler()\n"+(root/"Rig.luau").read_text()+"\nend\nlocal rig=sampler()\nlocal clips={}\n"
    for p in sorted((root/"Clips").glob("*.luau")):
        code+="for k,v in pairs((function()\n"+p.read_text()+"\nend)()) do clips[k]=v end\n"
    code+='local order={"'+'","'.join(names)+'"}\n'
    code+="""
for id,name in ipairs(order) do
    local c=clips[name]
    local loops=c.loop and math.ceil(2.5/c.duration) or 2
    for pass=1,loops do
        local speed=c.loop and 1 or pass==1 and 1 or .28
        local frames=math.ceil(c.duration*30/speed)
        for j=0,frames-1 do
            local t=j/(c.loop and frames or frames-1)
            local pose={}
            rig.sample(c,t,pose)
            local line={id,t,speed,pass}
            for k=2,17 do table.insert(line,pose[k]) end
            for _,side in ipairs({1,-1}) do
                local x,y,z,a=rig.leg(pose,side,c.air,c.low)
                table.insert(line,x) table.insert(line,y) table.insert(line,z) table.insert(line,a)
            end
            print(table.concat(line," "))
        end
    end
end
"""
    if not shutil.which("luau"):
        code='math.clamp=function(x,l,h) return math.min(h,math.max(l,x)) end\n'+re.sub(r'([\w.]+(?:\[\w+\])?)\s*([+*\-])=',r'\1=\1\2',code)
    return code
with tempfile.TemporaryDirectory() as tmp:
    folder=Path(tmp)
    lua=folder/'sample.lua'
    lua.write_text(source())
    stream=sp.check_output([shutil.which('luau') or 'texlua',str(lua)])
    viewer=folder/'viewer'
    sp.run(['g++','-O3','-std=c++17','tools/viewer.cpp','-l:libcairo.so.2','-o',str(viewer)],check=True)
    data=folder/'clips.txt'
    data.write_bytes(stream)
    with data.open() as inp:
        renderer=sp.Popen([str(viewer)],stdin=inp,stdout=sp.PIPE)
        sp.run(['ffmpeg','-loglevel','error','-f','rawvideo','-pix_fmt','bgra','-s','1152x576','-r','30','-i','pipe:0','-an','-vcodec','libx264','-preset','veryfast','-crf','16','-pix_fmt','yuv420p','-movflags','+faststart','-y',sys.argv[1]],stdin=renderer.stdout,check=True)
        assert renderer.wait()==0
