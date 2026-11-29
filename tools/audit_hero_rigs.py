"""Inspect local GLBs, including actual skin and animation metadata, without loading textures."""
import json, struct
from pathlib import Path
ROOT=Path(r"I:\NOXLY_GAME_STUDIO\FRICHES_SURVIVORS")
def read_glb(p):
    with p.open("rb") as f:
        magic,version,length=struct.unpack("<4sII",f.read(12))
        if magic!=b"glTF" or version!=2: raise ValueError("Not GLB 2")
        size,kind=struct.unpack("<II",f.read(8))
        if kind!=0x4E4F534A or size>64*1024*1024: raise ValueError("Invalid JSON chunk")
        return json.loads(f.read(size))
def main():
    report=json.loads((ROOT/"ASSETS_LOCAL.json").read_text(encoding="utf-8"))
    results=[]
    for hero in ("bulbzy","bzzz","skratch"):
        paths=[Path(r["path"]) for r in report["inventory"] if r["type"]==".glb" and hero in r["path"].lower()]
        for p in paths:
            if not p.exists(): continue
            try:
                g=read_glb(p)
                results.append(dict(hero=hero,path=str(p),skins=len(g.get("skins",[])),animations=[a.get("name","unnamed") for a in g.get("animations",[])],meshes=len(g.get("meshes",[])),nodes=[n.get("name","") for n in g.get("nodes",[])],bounds=[{"min":a.get("min"),"max":a.get("max")} for a in g.get("accessors",[]) if a.get("type")=="VEC3" and "min" in a][:20]))
            except Exception as e: results.append(dict(hero=hero,path=str(p),error=str(e)))
    (ROOT/"RIG_AUDIT.json").write_text(json.dumps(results,indent=2,ensure_ascii=False),encoding="utf-8")
    for r in results: print(r["hero"],r.get("skins"),r.get("animations"),r.get("error",""))
if __name__=="__main__": main()
