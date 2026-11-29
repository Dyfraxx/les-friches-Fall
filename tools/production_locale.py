from pathlib import Path
import os, sys, json, shutil, zipfile, hashlib, subprocess, re, unicodedata, tempfile
ROOT=Path(r"I:\NOXLY_GAME_STUDIO\FRICHES_SURVIVORS")
PROJECT=ROOT/"game"
HOME=Path.home()
SOURCES=[HOME/"Downloads"/"sprites pour animation jeu",HOME/"Documents"/"Meshy"/"Library",HOME/"Downloads"/"Meshy modelisation 3D",HOME/"Downloads",ROOT/"incoming"]
def norm(s): return unicodedata.normalize("NFKD",s).encode("ascii","ignore").decode().lower()
def safe_extract(z,d, prefix=""):
    for n in z.namelist():
        if not n.startswith(prefix): continue
        p=(d/n).resolve()
        if not p.is_relative_to(d.resolve()): raise ValueError("Unsafe ZIP path")
        if n.endswith("/"): continue
        p.parent.mkdir(parents=True,exist_ok=True)
        if not p.exists():
            with z.open(n) as a,p.open("wb") as b: shutil.copyfileobj(a,b)
def main():
    if not ROOT.drive or not Path(ROOT.anchor).exists(): raise SystemExit("Disque I: absent. Modifier ROOT dans le script.")
    ROOT.mkdir(parents=True,exist_ok=True)
    (ROOT/"incoming").mkdir(exist_ok=True)
    if not (PROJECT/"project.godot").exists():
        git=shutil.which("git")
        if not git: raise SystemExit("Git est requis pour recuperer le projet.")
        subprocess.run([git,"clone","--single-branch","--branch","friches-survivors","https://github.com/Dyfraxx/les-friches-Fall.git",str(PROJECT)],check=True)
    records=[]; seen=set()
    for source in SOURCES:
        if not source.exists(): continue
        for base,dirs,files in os.walk(source):
            dirs[:]=[d for d in dirs if d not in (".git",".godot","node_modules","CACHE")]
            for name in files:
                p=Path(base)/name
                if p.suffix.lower() not in (".png",".glb",".wav",".ogg",".zip",".rar",".blend"): continue
                key=str(p.resolve()).casefold()
                if key in seen: continue
                seen.add(key); records.append({"path":str(p),"bytes":p.stat().st_size,"type":p.suffix.lower()})
    assets=PROJECT/"assets"/"friches"
    assets.mkdir(parents=True,exist_ok=True)
    actions=[]
    packs=[Path(r["path"]) for r in records if "friches_survivors" in norm(Path(r["path"]).name) and r["type"]==".zip"]
    for p in sorted(packs,key=lambda p:p.stat().st_mtime,reverse=True):
        with zipfile.ZipFile(p) as z:
            for n in z.namelist():
                marker="assets/friches/"
                if marker not in n or n.endswith("/"): continue
                relative=n[n.index(marker)+len(marker):]
                dst=(assets/relative).resolve()
                if not dst.is_relative_to(assets.resolve()): continue
                if dst.suffix.lower() not in (".png",".tres",".wav",".ogg",".json"): continue
                dst.parent.mkdir(parents=True,exist_ok=True)
                if dst.exists(): continue
                with z.open(n) as a,dst.open("wb") as b: shutil.copyfileobj(a,b)
                actions.append(str(dst))
    try:
        from PIL import Image
    except ImportError:
        Image=None
    if Image:
        props=assets/"props"; props.mkdir(exist_ok=True)
        groups=[(0,6,("module mural","balcon industriel","trappe industrielle","sas industriel","escalier industriel","planche d elements industriels")),(6,16,("epave","camion","camionnette","fourgon"))]
        for lo,hi,terms in groups:
            candidates=[Path(r["path"]) for r in records if r["type"]==".png" and any(t in norm(Path(r["path"]).name) for t in terms)]
            candidates.sort(key=lambda p:norm(p.name))
            for idx,p in zip(range(lo,hi),candidates):
                dst=props/f"prop_{idx:02d}.png"
                if dst.exists(): continue
                try:
                    with Image.open(p) as im:
                        im=im.convert("RGBA")
                        if im.getchannel("A").getextrema()==(255,255): continue
                        bbox=im.getbbox()
                        if not bbox: continue
                        im=im.crop(bbox); im.thumbnail((512,512),Image.Resampling.LANCZOS)
                        im.save(dst,optimize=True)
                    actions.append(str(dst))
                except Exception as e: print("Image ignoree:",p,e)
    else: print("Pillow absent: conversion PNG ignoree; installer via py -m pip install Pillow si souhaite.")
    report={"project":str(PROJECT),"inventory":records,"copied":actions,"existing_assets":[str(p.relative_to(PROJECT)) for p in assets.rglob("*") if p.is_file()],"limitations":["GLB inventories only; no automatic rendering yet","opaque PNG skipped","visual QA and gameplay test pending"]}
    (ROOT/"ASSETS_LOCAL.json").write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding="utf-8")
    print("Inventaire:",len(records),"fichiers; nouveaux assets:",len(actions))
    print("Projet:",PROJECT,"; rapport:",ROOT/"ASSETS_LOCAL.json")
    print("Ouvrir project.godot dans Godot et importer les ressources.")
if __name__=="__main__": main()
