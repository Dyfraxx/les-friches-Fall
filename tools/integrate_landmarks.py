from pathlib import Path
import json,re,subprocess,sys,unicodedata
from PIL import Image
root=Path(__file__).resolve().parents[2]
game=root/"game"
blender=Path(r"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe")
inventory=json.loads((root/"ASSETS_LOCAL.json").read_text(encoding="utf-8-sig"))["inventory"]
out=game/"assets/friches/landmarks";out.mkdir(parents=True,exist_ok=True)
groups=[
["bulbzy","boucherie_mecanisee","pharmacie_des_mauvais_remedes","rue_de_la_soif","cuisine_moleculaire_clandestine","observatoire_des_ordures_celestes","rue_de_la_pisse","passage_pieton"],
["surplus_de_la_casse","casse_de_vaisseaux","garage","recyclerie_des_souvenirs"],
["friches_usine_13","l_usine_oubliee","l_incinerie_recyclage","radioactive_laundromat","psychedelic_laboratory"],
["la_vieille_gare","gare_de_la_manchette","gare_de_la_loose"],
["la_friche_recyclerie","le_grand_foutoir"],
["commissariat_des_oublies","rond_point_gilets_troues","statue_monumentale_rebellion","bureau_plaintes_inutiles"],
["banque_oligarchie_coupole","batiment_officiel_coupole","palais_champignon","prison_club_med","villa_oligarchie_cloture"],
["refuge_creatures_rejetees","musee_des_ruines","friches_usine_13","la_friche_recyclerie"]]
def norm(s):return unicodedata.normalize("NFKD",s).encode("ascii","ignore").decode().lower()
report=[]
for sector,terms in enumerate(groups):
    folder=out/str(sector);folder.mkdir(exist_ok=True)
    for term in terms:
        candidates=[]
        for rec in inventory:
            p=Path(rec["path"])
            name=norm(p.parent.name)
            if rec["type"]!=".glb" or term not in name or not p.is_file():continue
            if term=="bulbzy" and "bar" not in name:continue
            candidates.append(p)
        if not candidates:report.append({"sector":sector,"name":term,"status":"missing"});continue
        p=min(candidates,key=lambda x:x.stat().st_size)
        dest=folder/(term+".png")
        if dest.exists() and "--refresh" not in sys.argv:
            report.append({"sector":sector,"name":term,"status":"existing","source":str(p)});continue
        raw=folder/(term+".render.png")
        try:
            subprocess.run([str(blender),"--background","--factory-startup","--python-exit-code","1","--python",str(game/"tools/render_landmark.py"),"--",str(p),str(raw)],check=True,timeout=600)
            with Image.open(raw) as im:
                im=im.convert("RGBA");bbox=im.getchannel("A").getbbox()
                if not bbox:raise ValueError("Empty render")
                im=im.crop(bbox);im.thumbnail((512,512),Image.Resampling.LANCZOS);im.save(dest)
            raw.unlink(missing_ok=True)
            report.append({"sector":sector,"name":term,"status":"rendered","source":str(p)})
        except Exception as e:report.append({"sector":sector,"name":term,"status":"failed","error":str(e)})
        (root/"DECORS_REPORT.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
(root/"DECORS_REPORT.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
print("Decor report:",root/"DECORS_REPORT.json")
