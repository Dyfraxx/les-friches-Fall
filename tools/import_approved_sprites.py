"""Install approved directional sprite sequences into Godot without overwriting legacy assets.
Input: approved_sprites/<hero>/<idle_se|idle_ne|walk_se|walk_ne>/*.png
Only use visually approved animation sequences.
"""
import json, shutil, sys
from pathlib import Path
from PIL import Image,ImageChops,ImageEnhance
root=Path(__file__).resolve().parents[2]
game=Path(__file__).resolve().parents[1]
source=root/"approved_sprites"
dest=game/"assets/friches/heroes"
names=tuple(f'{kind}_{d}' for kind in ('idle','walk','run','attack','shoot','dodge','death') for d in ('se','ne'))
for hero in ("bulbzy","bzzz","skratch"):
    base=source/hero
    if not base.is_dir(): continue
    seq={n:sorted((base/n).glob("*.png")) for n in names}
    if any(not seq[n] for n in names[:4]): print(hero,"missing locomotion");continue
    seq={n:v for n,v in seq.items() if v}
    for n,paths in seq.items():
        images=[Image.open(p).convert("RGBA") for p in paths]
        if len({im.size for im in images})!=1: raise ValueError(f"{hero}/{n}: inconsistent canvas")
        if any(im.getchannel("A").getextrema()[0]!=0 for im in images): raise ValueError(f"{hero}/{n}: no transparency")
        if n.startswith("walk") and (len(images)<4 or all(ImageChops.difference(images[0],im).convert("RGB").getbbox() is None and ImageChops.difference(images[0],im).getchannel("A").getbbox() is None for im in images[1:])): raise ValueError(f"{hero}/{n}: static walk")
    if len({Image.open(p).size for paths in seq.values() for p in paths})!=1: raise ValueError(f"{hero}: inconsistent sequence sizes")
    out=dest/(hero+"_approved");out.mkdir(parents=True,exist_ok=True)
    ext=[];anims=[];i=0
    for n,paths in seq.items():
        frames=[]
        for j,p in enumerate(paths):
            i+=1; target=out/f"{n}_{j:03}.png";im=Image.open(p).convert('RGBA'); alpha=im.getchannel('A'); rgb=ImageEnhance.Color(im.convert('RGB')).enhance(1.35); rgb=ImageEnhance.Contrast(rgb).enhance(1.18); rgb.putalpha(alpha); rgb.save(target)
            ext.append(f'[ext_resource type="Texture2D" path="res://assets/friches/heroes/{out.name}/{target.name}" id="{i}"]')
            frames.append('{"duration": 1.0, "texture": ExtResource("%d")}'%i)
        anims.append('{"frames": [%s], "loop": %s, "name": &"%s", "speed": %.1f}'%(", ".join(frames),"true" if n.startswith(("idle","walk","run")) else "false",n,12 if n.startswith(("attack","shoot","dodge","run")) else 10 if n.startswith("walk") else 6))
    resource=dest/(hero+"_approved.tres")
    resource.write_text('[gd_resource type="SpriteFrames" load_steps=%d format=3]\n\n'% (i+1)+"\n".join(ext)+"\n\n[resource]\nanimations = ["+",\n".join(anims)+"]\n",encoding="utf-8")
    print("Installed",hero,resource)
