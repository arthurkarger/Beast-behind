"""Run the gameplay tests on the standalone Luau VM used by the release job."""
from pathlib import Path
import re, subprocess, tempfile
base = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory() as d:
    for name in ('events','highlands','waters','tide','combat','strikes','ocean','habitat','pelagic','angler', 'survival', 'building', 'shark', 'reef', 'ocean090', 'deep', 'deepview', 'helm', 'pose', 'playback', 'pack', 'release', 'voyage', 'rescue', 'reefview', 'accounts', 'paid_rescue', 'tides', 'seasky'):
        test = (base / 'tests' / (name+'.lua')).read_text()
        modules = sorted(set(re.findall(r'(?:dofile|loadfile)\("([^"]+\.luau)"', test)))
        if name=='pelagic':
            modules.extend('src/'+k+'.luau' for k in ('Motion','Scavenge','Bathymetry','Benthos','Pelagic','PelagicKit'))
        if name=='reefview':
            modules.extend('src/'+k+'.luau' for k in re.findall(r'"([A-Za-z]+)"',next(l for l in test.splitlines() if l.startswith('for _,k in ipairs({"Scavenge"'))))
            modules.append('src/TideView.luau')
        code = ['local math = table.clone(math)', 'local units = {}',
                'local script = {Parent = {WaitForChild = function(_,k) return k end}}',
                ('local cache={Kit={}}' if name=='deepview' else 'local cache={}')+' local function require(key) if type(key)~="string" then return key end if not cache[key] then cache[key]=units["src/"..key..".luau"]() end return cache[key] end']
        code.append('local package={loaded=cache} local table=table.clone(table)')
        if name in ("waters","tide","ocean","reefview"):
            code.append('local function loadfile(path,mode,env) local f=units[path] setmetatable(env,{__index=getfenv(0)}) setfenv(f,env) return f end')
        if name=='accounts':
            code.append('local os={clock=function() return mockClock end}')
        for path in sorted(set(modules)):
            code += ['units["'+path+'"] = function()', (base / path).read_text(), 'end']
        code += ['local function dofile(key) return units[key]() end', test]
        file = Path(d) / (name+'.luau')
        file.write_text('\n'.join(code))
        subprocess.run(['luau', str(file)],check=True)
