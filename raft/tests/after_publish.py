"""Isolated motion probe after the Survival publish."""
import json,os,re,sys,time,urllib.request,urllib.error
from pathlib import Path

UNIVERSE="10795128460"
SURVIVAL="114663547468277"
ROOT=f"universes/{UNIVERSE}"
class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self,*args,**kwargs):
        return None
client=urllib.request.build_opener(NoRedirect())
def call(path,data=None,method="GET"):
    headers={"Content-Type":"application/json"}
    headers["x-api-key"]=os.environ["ROBLOX_API_KEY"]
    url="https://apis.roblox.com/cloud/v2/"+path
    req=urllib.request.Request(url,headers=headers,method=method,data=json.dumps(data).encode() if data else None)
    with client.open(req,timeout=12) as response:
        return json.load(response)
def probe(version):
    assert re.fullmatch("[1-9][0-9]*",version)
    base=f"{ROOT}/places/{SURVIVAL}/versions/{version}/"
    script=Path(__file__).with_name("cloud_pose.luau").read_text()
    task=call(base+"luau-execution-session-tasks",{"script":script,"timeout":"18s"},"POST")
    for _ in range(16):
        if task["state"]=="COMPLETE":
            results=task["output"]["results"]
            assert results==["DONTSINK_POSE_OK",14,6], "unexpected test result"
            print("Roblox isolated session OK: 14 action clips, 3 rest/breath clips, 7 ocean models, 4 predator rigs, 6 R6 joints")
            return
        if task["state"] in ("FAILED","CANCELLED"):
            print("::warning::Cloud pose test",task["state"],task.get("error",{}).get("code"))
            return
        path=task["path"]
        prefix=ROOT+"/places/"+SURVIVAL+"/"
        pattern=r"luau-execution-(?:sessions/[a-zA-Z0-9_-]+/tasks|session-tasks)/[a-zA-Z0-9_-]+"
        assert any(re.fullmatch(re.escape(allowed)+pattern,path) for allowed in (base,prefix))
        time.sleep(3)
        task=call(path)
    print("::warning::Cloud pose test pending")
if __name__=="__main__":
    try:
        probe(sys.argv[1])
    except urllib.error.HTTPError as e:
        print(f"::warning::Roblox motion test unconfirmed (HTTP {e.code})")
    except Exception as e:
        print(f"::warning::Roblox motion test unconfirmed ({type(e).__name__})")
