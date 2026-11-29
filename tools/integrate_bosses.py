"""Render eight distinct existing models. No generation services or source modifications."""
import json,subprocess,unicodedata,struct
from pathlib import Path
from PIL import Image,ImageEnhance
game=Path(__file__).resolve().parents[1]
root=game.parent
blender=Path(r"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe")
inventory=json.loads((root/"ASSETS_LOCAL.json").read_text(encoding="utf-8-sig"))["inventory"]
# Art assignments based on the 29 Nov inventory, not new canonical characters.
assignments=[
("Le Collecteur","mutant_media_monsters"),
("Le Broyeur","wasteland_war_rig"),
("Le Contremaitre","dr_blorb_scientific_mutant"),
("Le Derailleur","heavy_mining_machine_tracks"),
("L'Avaleur","neon_slime_dj_monster"),
("Le Prefet","neon_anarchy_hyena"),
("Le Regulateur","shocktail_squirrels"),
("La Racine","toxic_bloom"),
]
def norm(s):return unicodedata.normalize("NFKD",s).encode("ascii","ignore").decode().lower()
def textured(p):
    try:
        with p.open("rb") as f:
            if f.read(4)!=b"glTF":return False
            f.read(8)
            length,kind=struct.unpack("<II",f.read(8))
            if kind!=0x4e4f534a:return False
            j=json.loads(f.read(length))
        return bool(j.get("images") and j.get("materials") and j.get("textures"))
    except (OSError,ValueError,struct.error):return False
out=game/"assets/friches/bosses";out.mkdir(parents=True,exist_ok=True)
report=[]
for sector,(label,term) in enumerate(assignments):
    dst=out/f"sector_{sector}.png"
    rec={"sector":sector,"boss":label,"model":term}
    candidates=sorted({Path(r["path"]) for r in inventory if r["type"]==".glb" and term in norm(Path(r["path"]).parent.name) and Path(r["path"]).is_file()},key=lambda p:p.stat().st_size)
    if dst.exists():
        rec["status"]="existing"
    else:
        source=next((p for p in candidates if textured(p)),None)
        if source is None:
            rec["status"]="missing_textured_model"
        else:
            raw=root/f"boss_{sector}_render.png"
            try:
                raw.unlink(missing_ok=True)
                subprocess.run([str(blender),"--factory-startup","-b","--python-exit-code","1","-P",str(game/"tools/render_landmark.py"),"--",str(source),str(raw)],check=True,timeout=900)
                with Image.open(raw) as image:
                    im=image.convert("RGBA")
                    bbox=im.getchannel("A").getbbox()
                    if not bbox:raise ValueError("Empty render")
                    im=im.crop(bbox);im.thumbnail((384,384),Image.Resampling.LANCZOS)
                    alpha=im.getchannel("A");rgb=ImageEnhance.Color(im.convert("RGB")).enhance(1.25);rgb.putalpha(alpha)
                    rgb.save(dst)
                rec.update(status="rendered_static",source=str(source))
                raw.unlink(missing_ok=True)
            except Exception as e:rec.update(status="failed",error=str(e))
    report.append(rec)
    (root/"BOSS_ASSETS_REPORT.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
    print(sector,label,rec["status"],flush=True)
raise SystemExit(int(any(r["status"] not in ("existing","rendered_static") for r in report)))
