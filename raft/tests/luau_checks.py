"""Run the gameplay tests on the standalone Luau VM used by the release job."""
from pathlib import Path
import re, subprocess, tempfile
base = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory() as d:
    for name in ('angler', 'survival', 'building', 'shark', 'reef', 'ocean090', 'deep', 'deepview', 'helm', 'pose', 'playback'):
        test = (base / 'tests' / (name+'.lua')).read_text()
        modules = sorted(set(re.findall(r'dofile\("([^"]+)"\)', test)))
        code = ['local math = table.clone(math)', 'local units = {}',
                'local script = {Parent = {WaitForChild = function(_,k) return k end}}',
                ('local cache={Kit={}}' if name=='deepview' else 'local cache={}')+' local function require(key) if not cache[key] then cache[key]=units["src/"..key..".luau"]() end return cache[key] end']
        for path in modules:
            code += ['units["'+path+'"] = function()', (base / path).read_text(), 'end']
        code += ['local function dofile(key) return units[key]() end', test]
        file = Path(d) / (name+'.luau')
        file.write_text('\n'.join(code))
        subprocess.run(['luau', str(file)],check=True)
