"""Bake original Friches creature models into compact enemy sprites, no AI calls."""
from pathlib import Path
import json,unicodedata,subprocess
from PIL import Image,ImageEnhance
root=Path(__file__).resolve().parents[2]
game=root/"game"
blender=Path(r"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe")
inventory=json.loads((root/"ASSETS_LOCAL.json").read_text(encoding="utf-8-sig"))["inventory"]
base=game/"assets/friches/enemies"
# Roles map to existing combat archetypes; do not modify source GLBs.
roles={"bat":"neon_tentacled_jester","skeleton":"neon_alley_cat_punk","zombie":"mutant_lab_creatures","ghost":"zynix_audiophagic_aliens"}
def norm(s):return unicodedata.normalize("NFKD",s).encode("ascii","ignore").decode().lower()
report=[]
for role,term in roles.items():
    candidates=[Path(r["path"]) for r in inventory if r["type"]==".glb" and term in norm(Path(r["path"]).parent.name) and Path(r["path"]).is_file()]
    folder=base/role;folder.mkdir(parents=True,exist_ok=True)
    target=folder/"00.png"
    if target.exists():
        report.append({"role":role,"status":"existing"});continue
    if not candidates:
        report.append({"role":role,"status":"missing","search":term});continue
    model=min(candidates,key=lambda p:p.stat().st_size)
    raw=root/("enemy_"+role+"_render.png")
    try:
        subprocess.run([str(blender),"--factory-startup","--background","--python-exit-code","1","--python",str(game/"tools/render_landmark.py"),"--",str(model),str(raw)],check=True,timeout=600)
        with Image.open(raw) as image:
            im=image.convert("RGBA")
            bbox=im.getchannel("A").getbbox()
            if not bbox:raise ValueError("Empty alpha")
            im=im.crop(bbox);im.thumbnail((144,144),Image.Resampling.LANCZOS)
            alpha=im.getchannel("A");rgb=ImageEnhance.Color(im.convert("RGB")).enhance(1.3);rgb.putalpha(alpha)
            rgb.save(target)
        raw.unlink(missing_ok=True)
        report.append({"role":role,"status":"rendered_static","source":str(model)})
    except Exception as e:
        report.append({"role":role,"status":"failed","error":str(e)})
    (root/"BESTIARY_REPORT.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
(root/"BESTIARY_REPORT.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
print("Bestiary report:",root/"BESTIARY_REPORT.json")
