"""Build local RC only after checking actual private assets and Godot regression tests."""
import argparse, json, shutil, subprocess, sys
from pathlib import Path
game=Path(__file__).resolve().parents[1]
root=game.parent
parser=argparse.ArgumentParser()
parser.add_argument("--godot",default=shutil.which("godot") or shutil.which("godot4"))
parser.add_argument("--accept-static-art",action="store_true",help="Explicitly accept static enemy/boss art for this candidate only")
args=parser.parse_args()
if not args.godot:
    parser.error("Provide --godot followed by the full path to your Godot executable.")
godot=str(Path(args.godot).resolve())
if not Path(godot).is_file():parser.error("Godot executable not found")
report=[]
logdir=root/"RELEASE_QA_LOGS";logdir.mkdir(exist_ok=True)
def run(name,cmd,timeout=300):
    print("==",name,"==",flush=True)
    try:
        p=subprocess.run([str(x) for x in cmd],cwd=game,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=timeout)
        log=p.stdout.decode("utf-8",errors="replace")
        ok=p.returncode==0 and not any(s in log for s in ("SCRIPT ERROR","Parse Error","Compile Error","Assertion failed"))
    except Exception as exc:
        log=str(exc);ok=False
    (logdir/(name+".log")).write_text(log,encoding="utf-8")
    report.append(dict(step=name,ok=ok))
    (root/"RELEASE_BUILD_REPORT.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
    if not ok:
        print(log[-3000:]);raise SystemExit("FAILED: "+name)
version=subprocess.check_output([godot,"--version"],text=True).strip()
if "4.8.beta3" not in version:raise SystemExit("Expected Godot 4.8.beta3, found "+version)
run("asset_audit",[sys.executable,game/"tools/audit_local_release.py"])
asset_report=json.loads((root/"LOCAL_ASSET_QA.json").read_text(encoding="utf-8"))
if asset_report["animation_review_required"] and not args.accept_static_art:
    raise SystemExit("Unapproved static art: "+", ".join(asset_report["animation_review_required"]))
run("import",[godot,"--headless","--path",game,"--import"],600)
for test in sorted((game/"scripts/ci").glob("*.gd")):
    run(test.stem,[godot,"--headless","--path",game,"-s","res://scripts/ci/"+test.name],120)
build=game/"build"
build.mkdir(exist_ok=True)
web=build/"web";web.mkdir(exist_ok=True)
run("windows",[godot,"--headless","--path",game,"--export-release","Windows Desktop",build/"FRICHES_SURVIVORS.exe"],600)
run("web",[godot,"--headless","--path",game,"--export-release","Web",web/"index.html"],600)
for path in (build/"FRICHES_SURVIVORS.exe",web/"index.html",web/"index.wasm",web/"index.pck"):
    if not path.is_file() or path.stat().st_size==0:raise SystemExit("Missing export: "+str(path))
for target in (build,web):
    shutil.copyfile(game/"LICENSE",target/"LICENSE.txt")
    shutil.copyfile(game/"assets/LICENSE",target/"LICENSE_CC0.txt")
print("RC exported:",build)
print("Manual release checks remain: see RELEASE.md")
