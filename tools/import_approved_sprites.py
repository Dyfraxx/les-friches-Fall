"""Install approved directional sprite sequences into Godot without overwriting legacy assets.
Input: approved_sprites/<hero>/<idle_se|idle_ne|walk_se|walk_ne>/*.png
Only use visually approved animation sequences.
"""
import json, shutil, sys
from pathlib import Path
from PIL import Image,ImageChops
root=Path(__file__).resolve().parents[2]
game=Path(__file__).resolve().parents[1]
source=root/"approved_sprites"
dest=game/"assets/friches/heroes"
names=("idle_se","idle_ne","walk_se","walk_ne")
for hero in ("bulbzy","bzzz","skratch"):
    base=source/hero
    if not base.is_dir(): continue
    seq={n:sorted((base/n).glob("*.png")) for n in names}
    if any(not v for v in seq.values()): print(hero,"missing sequence");continue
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
            i+=1; target=out/f"{n}_{j:03}.png";shutil.copy2(p,target)
            ext.append(f'[ext_resource type="Texture2D" path="res://assets/friches/heroes/{out.name}/{target.name}" id="{i}"]')
            frames.append('{"duration": 1.0, "texture": ExtResource("%d")}'%i)
        anims.append('{"frames": [%s], "loop": true, "name": &"%s", "speed": %.1f}'%(", ".join(frames),n,10 if n.startswith("walk") else 6))
    resource=dest/(hero+"_approved.tres")
    resource.write_text('[gd_resource type="SpriteFrames" load_steps=%d format=3]\n\n'% (i+1)+"\n".join(ext)+"\n\n[resource]\nanimations = ["+",\n".join(anims)+"]\n",encoding="utf-8")
    print("Installed",hero,resource)
