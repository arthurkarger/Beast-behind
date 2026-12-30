"""Generate part poses with the Luau CLI for Blender, no network calls."""
import tempfile,subprocess,re
from pathlib import Path
def replay():
    base=Path(__file__).resolve().parents[1]
    test=(base/'art/events_view.luau').read_text()+(base/'tests/events.lua').read_text()
    modules=sorted(set(re.findall(r'dofile\("([^"]+\.luau)"',test)))
    data=['local units,cache={},{} local script={Parent={WaitForChild=function(_,k) return k end}}',
          'local package={loaded=cache} local function require(k) return assert(cache[k],k) end']
    for path in modules:data.extend(['units["'+path+'"]=function()', (base/path).read_text(),'end'])
    data+=['local function dofile(key) return units[key]() end',test]
    with tempfile.TemporaryDirectory() as d:
        path=Path(d)/'render.luau'
        path.write_text('\n'.join(data))
        return subprocess.check_output(['luau',str(path)],text=True).splitlines()
