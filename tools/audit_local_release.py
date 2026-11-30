"""Check the real local asset pack, separating structural blockers from visual review."""
from pathlib import Path
from PIL import Image
import json, hashlib, re, wave
game=Path(__file__).resolve().parents[1]
root=game.parent
assets=game/"assets/friches"
checks=[]
def check(name,ok,detail,blocking=True):
    checks.append(dict(name=name,ok=bool(ok),detail=detail,blocking=blocking))
def info(p):
    try:
        with Image.open(p) as src:
            im=src.convert("RGBA")
            alpha=im.getchannel("A")
            box=alpha.point(lambda x:255 if x>=102 else 0).getbbox()
            if not box or alpha.getextrema()[0]!=0:return None
            return dict(size=im.size,bounds=box,hash=hashlib.sha256(im.tobytes()).hexdigest())
    except Exception:return None
def sequence(paths):
    data=[info(p) for p in paths]
    valid=bool(data) and all(data)
    if not valid:return False,False
    motion=len({x["hash"] for x in data})>1
    return len({x["size"] for x in data})==1,motion
for h in ("bulbzy","bzzz","skratch"):
    resource=assets/"heroes"/(h+"_approved.tres")
    text=resource.read_text(encoding="utf-8") if resource.exists() else ""
    paths=re.findall(r'path="res://([^"]+)"',text)
    check(h+"/resource",bool(paths) and all((game/p).is_file() for p in paths),len(paths))
    for k in ("idle","walk","attack","shoot","dodge","death"):
        for d in ("se","ne"):
            n=k+"_"+d
            frames=sorted((assets/"heroes"/(h+"_approved")).glob(n+"_*.png"))
            same,motion=sequence(frames)
            check(h+"/"+n,len(frames)>=4 and n in text and same and (motion or k=="idle"),len(frames))
for i in range(8):
    files=[p for p in (assets/"landmarks"/str(i)).glob("*.png") if not p.name.endswith(".render.png") and info(p)]
    check("landmarks/"+str(i),len(files)>=2,len(files))
    p=assets/"bosses"/f"sector_{i}.png"
    check("boss/"+str(i),info(p) is not None,p.name)
    frames=sorted((assets/"bosses"/f"sector_{i}").glob("*.png"))
    same,motion=sequence(frames)
    check("boss_motion/"+str(i),len(frames)>=4 and same and motion,len(frames),False)
for e in ("bat","skeleton","zombie","ghost"):
    frames=[p for p in sorted((assets/"enemies"/e).glob("*.png")) if info(p)]
    check("enemy/"+e,bool(frames) and (assets/"enemies"/e/"00.png").exists(),len(frames))
    same,motion=sequence(frames)
    check("enemy_motion/"+e,len(frames)>=4 and same and motion,len(frames),False)
def valid_wav(p):
    try:
        with wave.open(str(p),"rb") as w:return w.getnframes()>0 and w.getframerate()>0
    except Exception:return False
for a in ("menu","run"):
    files=[assets/"audio"/(a+s) for s in ("_custom.ogg","_custom.wav","_r3.wav")]
    valid=[p.name for p in files if (p.suffix==".wav" and valid_wav(p)) or (p.suffix==".ogg" and p.is_file() and p.stat().st_size>64)]
    check("audio/"+a,bool(valid),valid)
for a in ("hit","death","gem","level_up","click","hurt","boss"):
    p=assets/"audio"/(a+".wav")
    check("audio/"+a,valid_wav(p),p.name)
report=dict(automated_assets_pass=all(c["ok"] for c in checks if c["blocking"]),animation_review_required=[c["name"] for c in checks if not c["blocking"] and not c["ok"]],checks=checks,manual_qa_required=["eight complete runs","UHD620 performance","visual color and scale","gamepad","browser audio and controls","original art review","license review"])
(root/"LOCAL_ASSET_QA.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
for c in checks:
    if not c["ok"]:print("BLOCKER" if c["blocking"] else "VISUAL REVIEW",c["name"],c["detail"])
print("PASS",sum(c["ok"] for c in checks),"/",len(checks))
print("Report:",root/"LOCAL_ASSET_QA.json")
raise SystemExit(int(not report["automated_assets_pass"]))
