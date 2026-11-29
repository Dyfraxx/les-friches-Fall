"""Check actual local asset readiness; never claim an incomplete pack is final."""
from pathlib import Path
from PIL import Image
import json,hashlib
game=Path(__file__).resolve().parents[1]
root=game.parent
assets=game/"assets/friches"
checks=[]
def png(p):
    try:
        with Image.open(p) as im:
            im.load()
            return "A" in im.getbands() and im.getchannel("A").getbbox() is not None
    except Exception:return False
def check(name,ok,detail):
    checks.append({"name":name,"ok":bool(ok),"detail":detail})
for h in ("bulbzy","bzzz","skratch"):
    resource=assets/"heroes"/(h+"_approved.tres")
    text=resource.read_text(encoding="utf-8") if resource.exists() else ""
    for k in ("idle","walk","attack","shoot","dodge","death"):
        for d in ("se","ne"):
            n=k+"_"+d
            frames=sorted((assets/"heroes"/(h+"_approved")).glob(n+"_*.png"))
            check(h+"/"+n,len(frames)>=4 and n in text and all(png(p) for p in frames) and len({hashlib.sha256(p.read_bytes()).hexdigest() for p in frames})>1,len(frames))
for i in range(8):
    files=[p for p in (assets/"landmarks"/str(i)).glob("*.png") if not p.name.endswith(".render.png") and png(p)]
    check("landmarks/"+str(i),len(files)>=2,len(files))
    p=assets/"bosses"/f"sector_{i}.png"
    check("boss/"+str(i),png(p),p.name)
for e in ("bat","skeleton","zombie","ghost"):
    frames=[p for p in (assets/"enemies"/e).glob("*.png") if png(p)]
    check("enemy/"+e,len(frames)>0,len(frames))
    check("enemy_motion/"+e,len(frames)>=4 and len({hashlib.sha256(p.read_bytes()).hexdigest() for p in frames})>1,len(frames))
for a in ("menu","run","hit","death","gem","level_up","click","hurt","boss"):
    p=assets/"audio"/(a+".wav")
    check("audio/"+a,p.exists() and p.stat().st_size>44,p.name)
report={"automated_assets_pass":all(c["ok"] for c in checks),"checks":checks,"manual_qa_required":["eight complete runs","UHD620 performance","visual color and scale","gamepad","browser audio and controls","original art review"]}
(root/"LOCAL_ASSET_QA.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
for c in checks:
    if not c["ok"]:print("MISSING / INCOMPLETE",c["name"],c["detail"])
print("PASS",sum(c["ok"] for c in checks),"/",len(checks))
raise SystemExit(int(not report["automated_assets_pass"]))
