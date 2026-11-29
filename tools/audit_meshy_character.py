"""Inspect a Meshy rigged GLB locally without loading geometry in Blender."""
import json, struct, sys
from pathlib import Path
name="Meshy_AI_Bulbzy_the_Festive_Mutant_Creature_20261129_character.glb"
if len(sys.argv)>1:
    p=Path(sys.argv[1])
else:
    roots=[Path.home()/"Downloads",Path.home()/"Documents"/"Meshy",Path(r"I:\NOXLY_GAME_STUDIO")]
    p=next((p for root in roots if root.exists() for p in root.rglob(name)),None)
if p is None or not p.is_file(): raise SystemExit("GLB introuvable. Enregistrer le fichier dans Downloads.")
with p.open("rb") as f:
    magic,version,length=struct.unpack("<4sII",f.read(12))
    size,kind=struct.unpack("<II",f.read(8))
    if magic!=b"glTF" or version!=2 or kind!=0x4e4f534a: raise ValueError("Invalid GLB")
    g=json.loads(f.read(size))
nodes=g.get("nodes",[])
report={"file":str(p),"skins":[{"joints":[{"id":i,"name":nodes[i].get("name",""),"children":nodes[i].get("children",[]),"translation":nodes[i].get("translation"),"rotation":nodes[i].get("rotation"),"matrix":nodes[i].get("matrix")} for i in s["joints"]]} for s in g.get("skins",[])],"mesh_nodes":[{"name":n.get("name"),"skin":n.get("skin"),"mesh":n["mesh"]} for n in nodes if "mesh" in n],"primitives":[{"attributes":list(pr["attributes"])} for m in g.get("meshes",[]) for pr in m["primitives"]],"animations":[{"name":a.get("name"),"channels":len(a["channels"])} for a in g.get("animations",[])]}
out=Path(r"I:\NOXLY_GAME_STUDIO\FRICHES_SURVIVORS")/"MESHY_RIG_AUDIT.json"
out.write_text(json.dumps(report,indent=2),encoding="utf-8")
print(json.dumps(report,indent=2))
