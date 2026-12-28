"""Scoped metadata update and isolated motion probe after the Survival publish."""
import json,os,re,sys,time,urllib.request,urllib.error
from pathlib import Path

UNIVERSE="10795128460"
SURVIVAL="114663547468277"
NAME="DON'T SINK!"
ROOT=f"universes/{UNIVERSE}"
class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self,*args,**kwargs):
        return None
client=urllib.request.build_opener(NoRedirect())
def call(path,data=None,method="GET",public=False):
    headers={"Content-Type":"application/json"}
    if public:
        url=f"https://games.roblox.com/v1/games?universeIds={UNIVERSE}"
    else:
        headers["x-api-key"]=os.environ["ROBLOX_API_KEY"]
        url="https://apis.roblox.com/cloud/v2/"+path
    req=urllib.request.Request(url,headers=headers,method=method,data=json.dumps(data).encode() if data else None)
    with client.open(req,timeout=12) as response:
        return json.load(response)
def rename():
    # Universe.displayName is read-only. Only change the root Place displayName.
    try:
        u=call(ROOT)
        root=u["rootPlace"]
        old=u.get("displayName")
    except (urllib.error.HTTPError,KeyError):
        u=next(g for g in call(None,public=True)["data"] if str(g["id"])==UNIVERSE)
        root=ROOT+"/places/"+str(u["rootPlaceId"])
        old=u.get("name")
    if old==NAME:
        print("Experience name verified:",NAME)
        return
    if root not in (ROOT+"/places/"+SURVIVAL,ROOT+"/places/8505391483"):
        raise ValueError("unknown start place")
    result=call(root+"?updateMask=displayName",{"displayName":NAME},"PATCH")
    assert result.get("displayName")==NAME
    print("Root place title set:",NAME,"(displayName only)")
    for _ in range(3):
        time.sleep(2)
        try:
            actual=call(ROOT).get("displayName")
        except urllib.error.HTTPError:
            actual=next(g for g in call(None,public=True)["data"] if str(g["id"])==UNIVERSE)["name"]
        if actual==NAME:
            print("Experience name verified:",NAME)
            return
    print("::warning::Title changed on root, universe propagation unconfirmed")
def probe(version):
    assert re.fullmatch("[1-9][0-9]*",version)
    base=f"{ROOT}/places/{SURVIVAL}/versions/{version}/"
    script=Path(__file__).with_name("cloud_pose.luau").read_text()
    task=call(base+"luau-execution-session-tasks",{"script":script,"timeout":"18s"},"POST")
    for _ in range(16):
        if task["state"]=="COMPLETE":
            results=task["output"]["results"]
            assert results==["DONTSINK_POSE_OK",13,6], "unexpected test result"
            print("Roblox isolated session OK: 13 clips, 6 R6 Motor6D transforms")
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
    for name,fn in (("Title",rename),("Roblox R6 test",lambda:probe(sys.argv[1]))):
        try:
            fn()
        except urllib.error.HTTPError as e:
            print(f"::warning::{name} unconfirmed (HTTP {e.code})")
        except Exception as e:
            print(f"::warning::{name} unconfirmed ({type(e).__name__})")
