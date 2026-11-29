"""Non-destructive color grading of generated local scenery; original GLBs remain untouched."""
from pathlib import Path
from PIL import Image, ImageEnhance
import hashlib, json
root=Path(__file__).resolve().parents[2]
game=root/"game"
base=game/"assets/friches"
backup=root/"asset_color_originals"
report=[]
for category in ("landmarks","props"):
    for path in sorted((base/category).rglob("*.png")):
        if path.name.endswith(".render.png"):
            continue
        rel=path.relative_to(base)
        original=backup/rel
        original.parent.mkdir(parents=True,exist_ok=True)
        if not original.exists():
            original.write_bytes(path.read_bytes())
        with Image.open(original) as src:
            im=src.convert("RGBA")
            alpha=im.getchannel("A")
            rgb=ImageEnhance.Color(im.convert("RGB")).enhance(1.4)
            rgb=ImageEnhance.Contrast(rgb).enhance(1.22)
            rgb.putalpha(alpha)
            temp=path.with_suffix(".tmp.png")
            rgb.save(temp,optimize=True)
            temp.replace(path)
        report.append(str(rel))
(root/"ASSET_COLOR_REPORT.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
print("Decor textures corrected:",len(report))
