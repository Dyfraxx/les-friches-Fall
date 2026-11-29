"""Resume the single local production without replacing original assets."""
from pathlib import Path
import subprocess,sys,json
game=Path(__file__).resolve().parents[1]
root=game.parent
blender=Path(r"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe")
report=[]
def run(label,args):
    print("\n==",label,"==",flush=True)
    p=subprocess.run([str(x) for x in args])
    report.append({"step":label,"exit":p.returncode})
    (root/"LOCAL_FINISH_REPORT.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
    return p.returncode==0
for hero in ("bulbzy","bzzz","skratch"):
    src=root/"animated_heroes"/(hero+"_animated.glb")
    if src.is_file():
        run(hero,[blender,"--factory-startup","-b","--python-exit-code","1","-P",game/"tools/render_textured_heroes.py","--",src,root/"approved_sprites"/hero])
    else:
        print("Missing",src)
        report.append({"step":hero,"exit":1})
for script in ("import_approved_sprites.py","integrate_landmarks.py","integrate_bestiary.py","integrate_bosses.py","finish_local_assets.py","generate_industrial_audio.py"):
    run(script,[sys.executable,game/"tools"/script])
print("Report:",root/"LOCAL_FINISH_REPORT.json")
sys.exit(int(any(r["exit"]!=0 for r in report)))
