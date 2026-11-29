"""Build local rig prototypes sequentially, never overwrite original models."""
import json, subprocess, shutil, sys
from pathlib import Path
ROOT=Path(r"I:\NOXLY_GAME_STUDIO\FRICHES_SURVIVORS")
TOOLS=Path(__file__).resolve().parent
def main():
    report=json.loads((ROOT/"RIG_AUDIT.json").read_text(encoding="utf-8-sig"))
    candidates=[Path(r"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe")]
    candidates+=sorted(Path(r"C:\Program Files\Blender Foundation").glob("Blender */blender.exe"),reverse=True)
    found=shutil.which("blender")
    if found: candidates.append(Path(found))
    blender=next((p for p in candidates if p.is_file()),None)
    if not blender: raise SystemExit("Blender introuvable.")
    output=ROOT/"rig_prototypes";output.mkdir(exist_ok=True)
    results=[]
    for hero in ("bulbzy","bzzz","skratch"):
        options=[r for r in report if r.get("hero")==hero and not r.get("error") and "bar_" not in r["path"].lower() and "bulbzys_bar" not in r["path"].lower() and Path(r["path"]).is_file()]
        if not options:
            results.append({"hero":hero,"status":"missing"});continue
        row=options[0];source=Path(row["path"])
        if row.get("skins",0)>0:
            results.append({"hero":hero,"status":"already rigged; skipped"});continue
        target=output/hero/(hero+"_rig.blend");target.parent.mkdir(exist_ok=True)
        if target.exists():
            results.append({"hero":hero,"status":"existing prototype preserved","file":str(target)});continue
        log=target.parent/"blender.log"
        print("Traitement:",hero,flush=True)
        with log.open("w",encoding="utf-8") as f:
            try:
                run=subprocess.run([str(blender),"-b","-t","2","--python-exit-code","1","-P",str(TOOLS/"rig_hero.py"),"--",str(source),str(target)],stdout=f,stderr=subprocess.STDOUT,timeout=900)
                ok=run.returncode==0 and target.is_file()
                results.append({"hero":hero,"status":"prototype awaiting visual approval" if ok else "failed","file":str(target),"log":str(log),"returncode":run.returncode})
            except subprocess.TimeoutExpired:
                results.append({"hero":hero,"status":"timeout","log":str(log)})
        (output/"RIG_PRODUCTION.json").write_text(json.dumps(results,indent=2),encoding="utf-8")
    (output/"RIG_PRODUCTION.json").write_text(json.dumps(results,indent=2),encoding="utf-8")
    print("Rapport:",output/"RIG_PRODUCTION.json")
if __name__=="__main__": main()
